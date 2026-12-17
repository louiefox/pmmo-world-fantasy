use super::mobs::{Definition, ticks};
use super::{DT, FLOOR, Inventory, Player, Swing};
use bevy_ecs::prelude::{Component, Query};
use serde::Deserialize;
use std::sync::Arc;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(super) struct SkeletonStats {
    aggro_radius: f32,
    restore_seconds: f32,
    chase_speed: f32,
    limp_speed: f32,
    hop_speed: f32,
    stop_fraction: f32,
    windup_seconds: f32,
    punch_reach: f32,
    punch_damage: u8,
    punch_cooldown_ticks: u64,
    one_hand_cooldown_ticks: u64,
    bite_reach: f32,
    bite_damage: u8,
    bite_cooldown_ticks: u64,
    hit_tolerance: f32,
    max_target_height: f32,
    default_swing_height: f32,
}

impl SkeletonStats {
    pub(super) fn validate(&self, id: &str) {
        assert!(
            ticks(self.windup_seconds) > 0
                && self.chase_speed > 0.
                && self.limp_speed > 0.
                && self.hop_speed > 0.
                && (0.0..=1.0).contains(&self.stop_fraction),
            "Invalid movement or windup in {id}"
        );
    }
}

// Bit order matches skeleton.gd. Each side is a shoulder and arm, leg, then four ribs.
const SKULL: usize = 0;
const JAW: usize = 1;
const NECK: usize = 2;
const THORACIC: usize = 3;
const LUMBAR: usize = 4;
const PELVIS: usize = 5;
const STERNUM: usize = 6;
const SIDES: [usize; 2] = [7, 18];
const HAND: usize = 3;
const THIGH: usize = 4;
const SHIN: usize = 5;
const FOOT: usize = 6;
const RIBS: usize = 7;
const ALL: u32 = (1 << 29) - 1;

#[derive(Component)]
pub(super) struct Skeleton {
    def: Arc<Definition>,
    stats: Arc<SkeletonStats>,
    home: (f32, f32),
    pub(super) x: f32,
    pub(super) z: f32,
    pub(super) yaw: f32,
    missing: u32,
    shattered: u32,
    target: Option<u32>,
    ready: u64,
    restore_at: u64,
    phase: f32,
    stride: f32,
    flex: f32,
    lift: f32,
    attack: Option<(u64, usize)>,
    next_hand: usize,
    last_hit: Option<(u64, u32)>,
    reach: f32,
}

impl Skeleton {
    pub(super) fn new(def: Arc<Definition>, stats: Arc<SkeletonStats>, home: (f32, f32)) -> Self {
        Self {
            def,
            stats,
            home,
            x: home.0,
            z: home.1,
            yaw: std::f32::consts::PI,
            missing: 0,
            shattered: 0,
            target: None,
            ready: 0,
            restore_at: 0,
            phase: 0.,
            stride: 0.,
            flex: 0.,
            lift: 0.,
            attack: None,
            next_hand: 0,
            last_hit: None,
            reach: 0.,
        }
    }

    pub(super) fn break_bone(
        &mut self,
        bone: usize,
        attacker: u32,
        tick: u64,
    ) -> Option<Arc<Definition>> {
        if !self.intact(bone) {
            return None;
        }
        self.shattered |= 1 << bone;
        self.missing |= 1 << bone;
        for base in SIDES {
            // Only the struck bone shatters. Unsupported bones fall off intact.
            for chain in [base..=base + HAND, base + THIGH..=base + FOOT] {
                if chain.contains(&bone) {
                    for child in bone + 1..=*chain.end() {
                        self.missing |= 1 << child;
                    }
                }
            }
        }
        if SIDES
            .iter()
            .all(|base| (0..4).all(|i| !self.intact(base + RIBS + i)))
        {
            self.missing |= 1 << STERNUM;
        }
        let unsupported = SIDES.iter().all(|base| !self.intact(base + SHIN));
        let helpless = !self.intact(JAW) && SIDES.iter().all(|base| !self.intact(base + HAND));
        if matches!(bone, SKULL | NECK | THORACIC | LUMBAR | PELVIS) || unsupported || helpless {
            self.missing = ALL;
            self.target = None;
            self.attack = None;
            self.restore_at = tick + ticks(self.def.respawn_seconds);
            Some(self.def.clone())
        } else {
            if self.target != Some(attacker)
                || self.attack.is_some_and(|(_, limb)| !self.intact(limb))
            {
                self.attack = None;
                self.reach = 0.;
            }
            self.target = Some(attacker);
            self.restore_at = tick + ticks(self.stats.restore_seconds);
            None
        }
    }
}

impl Skeleton {
    fn intact(&self, bone: usize) -> bool {
        self.missing & (1 << bone) == 0
    }

    pub(super) fn snapshot(&self) -> serde_json::Value {
        serde_json::json!({
            "name": self.def.name,
            "x": self.x, "z": self.z, "yaw": self.yaw,
            "missing": self.missing, "shattered": self.shattered, "target": self.target,
            "stride": self.stride, "flex": self.flex, "lift": self.lift,
            "attack": self.attack.map(|(_, bone)| bone), "reach": self.reach,
            "hit": self.last_hit,
        })
    }

    pub(super) fn step(&mut self, tick: u64, players: &mut Query<(&mut Player, &Inventory)>) {
        if self.missing == ALL {
            if tick >= self.restore_at {
                *self = Self::new(self.def.clone(), self.stats.clone(), self.home);
            }
            return;
        }
        let stats = self.stats.clone();
        let windup = ticks(stats.windup_seconds);
        let distance = |p: &Player| (self.x - p.x).hypot(self.z - p.z);
        let victim = players
            .iter_mut()
            .filter(|(p, _)| {
                p.hp > 0
                    && p.vehicle.is_none()
                    && (p.x - self.home.0).hypot(p.z - self.home.1) <= self.def.leash
                    && (Some(p.id) == self.target || distance(p) <= stats.aggro_radius)
            })
            .min_by_key(|(p, _)| (Some(p.id) != self.target, (distance(p) * 100.) as u32, p.id));
        let target = victim.as_ref().map(|(p, _)| p.id);
        if target != self.target {
            self.attack = None;
            self.ready = tick + windup;
            self.target = target;
        }
        let (x, z) = victim.as_ref().map_or(self.home, |(p, _)| (p.x, p.z));
        let (dx, dz) = (x - self.x, z - self.z);
        let gap = dx.hypot(dz);
        if gap > 0.001 {
            self.yaw = (-dx).atan2(-dz);
        } else if target.is_none() {
            self.yaw = std::f32::consts::PI;
        }
        let mut hands = SIDES.map(|base| base + HAND);
        hands.rotate_left(self.next_hand);
        let armed = hands.iter().any(|&hand| self.intact(hand));
        let range = if armed {
            stats.punch_reach
        } else {
            stats.bite_reach
        };
        self.reach = 0.;
        if let Some((mut p, inventory)) = victim {
            if gap <= range && self.attack.is_none() && tick >= self.ready {
                let bone = hands
                    .into_iter()
                    .find(|&hand| self.intact(hand))
                    .unwrap_or(JAW);
                self.attack = Some((tick, bone));
                self.next_hand ^= 1;
                let cooldown = if !armed {
                    stats.bite_cooldown_ticks
                } else if hands.iter().all(|&hand| self.intact(hand)) {
                    stats.punch_cooldown_ticks
                } else {
                    stats.one_hand_cooldown_ticks
                };
                self.ready = tick + cooldown;
            }
            if let Some((start, bone)) = self.attack {
                let elapsed = tick - start;
                if elapsed >= 2 * windup {
                    self.attack = None;
                } else {
                    self.reach =
                        (elapsed as f32 * std::f32::consts::FRAC_PI_2 / windup as f32).sin();
                    if elapsed == windup
                        && gap <= range + stats.hit_tolerance
                        && p.y - FLOOR < stats.max_target_height
                    {
                        let damage = if bone == JAW {
                            stats.bite_damage
                        } else {
                            stats.punch_damage
                        };
                        p.take_damage(damage.saturating_sub(inventory.armor()), tick);
                        self.last_hit = Some((tick, p.id));
                    }
                }
            }
        } else if gap < 0.01 && self.missing != 0 && tick >= self.restore_at {
            *self = Self::new(self.def.clone(), self.stats.clone(), self.home);
            return;
        }
        let stop = if target.is_some() {
            range * stats.stop_fraction
        } else {
            0.
        };
        let hopping = SIDES.iter().any(|base| !self.intact(base + SHIN));
        let limping = SIDES.iter().any(|base| !self.intact(base + FOOT));
        let speed = if hopping {
            stats.hop_speed
        } else if limping {
            stats.limp_speed
        } else {
            stats.chase_speed
        };
        let travel = (gap - stop).clamp(0., speed * DT);
        if travel > 0. {
            self.x += dx * travel / gap;
            self.z += dz * travel / gap;
            self.phase += travel * if hopping { 5. } else { 3.8 };
        }
        let (wave, swing) = if travel > 0.001 {
            self.phase.sin_cos()
        } else {
            (0., 0.)
        };
        self.stride = wave * if hopping { 0.13 } else { 0.38 };
        self.flex = if hopping { 0. } else { swing * 0.46 };
        // Keep the stance foot planted as the other knee bends forward.
        self.lift = if hopping {
            wave.abs() * 0.14
        } else {
            0.8 * (1. - self.stride.cos())
        };
    }

    // Sample the same articulated chains for blade and projectile contacts.
    pub(super) fn volumes(&self, mut visit: impl FnMut(usize, [f32; 3], f32)) {
        if self.missing == ALL {
            return;
        }
        let attack = self.attack.map(|(_, bone)| bone);
        let bite = if attack == Some(JAW) { self.reach } else { 0. };
        let mut sphere = |bone, x, y: f32, z, radius| {
            if self.intact(bone) {
                visit(bone, [x, y + self.lift, z], radius);
            }
        };
        sphere(SKULL, 0., 1.735, -0.065 - 0.15 * bite, 0.181);
        for x in [-0.075, 0., 0.075] {
            sphere(JAW, x, 1.535 - 0.03 * bite, -0.136 - 0.15 * bite, 0.056);
            sphere(PELVIS, x * 1.5, 0.89, 0., 0.093);
        }
        sphere(NECK, 0., 1.515, 0.036, 0.068);
        for i in 0..5 {
            sphere(THORACIC, 0., 1.14 + i as f32 * 0.072, 0.095, 0.056);
            sphere(STERNUM, 0., 1.17 + i as f32 * 0.055, -0.152, 0.043);
        }
        for y in [0.985, 1.05, 1.105] {
            sphere(LUMBAR, 0., y, 0.055, 0.061);
        }
        for (base, side) in SIDES.into_iter().zip([-1., 1.]) {
            for i in 0..5 {
                sphere(base, side * (0.04 + i as f32 * 0.056), 1.445, 0., 0.044);
            }
            for row in 0..4 {
                let width = [0.19, 0.213, 0.205, 0.174][row];
                for i in 0..=10 {
                    let (s, c) = (i as f32 * std::f32::consts::PI / 10.).sin_cos();
                    sphere(
                        base + RIBS + row,
                        side * (0.025 + width * s),
                        1.378 - row as f32 * 0.08 - s * 0.027,
                        0.124 * c - 0.025,
                        0.036,
                    );
                }
            }
            let swing = side * self.stride;
            let bend = 0.1 + (side * self.flex).max(0.);
            let punch = if attack == Some(base + HAND) {
                self.reach
            } else {
                0.
            };
            let upper = 0.12 - swing + 1.38 * punch;
            for (first, x, mut y, length, angles) in [
                (
                    base + 1,
                    side * 0.29,
                    1.44,
                    0.315,
                    [upper, upper + 0.46 - 0.33 * punch],
                ),
                (
                    base + THIGH,
                    side * 0.119,
                    0.87,
                    0.4,
                    [swing + bend, swing - bend],
                ),
            ] {
                let mut z = 0.;
                let turn = if first == base + 1 {
                    side * 0.36 * punch
                } else {
                    0.
                };
                let (sin, cos) = turn.sin_cos();
                let mut contact = |id, y, z, radius| sphere(id, x + sin * z, y, cos * z, radius);
                for (i, angle) in angles.into_iter().enumerate() {
                    let (s, c) = angle.sin_cos();
                    for j in 0..5 {
                        let d = length * (j as f32 + 0.5) / 5.;
                        contact(first + i, y - c * d, z - s * d, 0.064);
                    }
                    y -= c * length;
                    z -= s * length;
                }
                if first == base + THIGH {
                    for dz in [0., -0.08, -0.16] {
                        contact(base + FOOT, y - 0.012, z + dz, 0.07);
                    }
                } else {
                    let (s, c) = angles[1].sin_cos();
                    contact(base + HAND, y - c * 0.07, z - s * 0.07, 0.092);
                }
            }
        }
    }

    pub(super) fn cut(&self, player: &Player, swing: Swing) -> Option<usize> {
        let (dx, dz) = (self.x - player.x, self.z - player.z);
        if dx.hypot(dz) > swing.attack.reach {
            return None;
        }
        let height = swing.height.unwrap_or(self.stats.default_swing_height) + player.y - FLOOR;
        let (s, c) = self.yaw.sin_cos();
        let (sin, cos) = swing.yaw.sin_cos();
        let mut best = f32::INFINITY;
        let mut hit = None;
        self.volumes(|bone, [x, y, z], radius| {
            let (x, z) = (dx + c * x + s * z, dz - s * x + c * z);
            let forward = -sin * x - cos * z;
            let distance = x.hypot(z);
            let vertical = (height - y).abs();
            if distance - radius > swing.attack.reach
                || forward < distance * swing.half_angle_cos
                || vertical > radius + 0.045
            {
                return;
            }
            let lateral = cos * x - sin * z;
            let depth = swing.focus.map_or(0., |focus| forward - focus);
            let miss = lateral.hypot(depth).hypot(vertical);
            let score = (miss - radius).max(0.) + vertical * 0.4 + distance * 0.08;
            if score < best {
                best = score;
                hit = Some(bone);
            }
        });
        hit
    }
}
