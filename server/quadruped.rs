use super::mobs::{Definition, ticks};
use super::{DT, FLOOR, Inventory, Player, Swing};
use crate::inventory::LootTable;
use bevy_ecs::prelude::{Component, Query};
use serde::{Deserialize, Serialize};
use std::sync::Arc;

const MAX_WOUNDS: usize = 8;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(super) struct QuadrupedStats {
    pub max_hp: u8,
    chase_speed: f32,
    turn_rate: f32,
    speed_per_missing_leg: f32,
    patrol_speed: f32,
    patrol_path: Vec<(f32, f32)>,
    patrol_pause_seconds: f32,
    patrol_stagger_ticks: u64,
    return_pause_seconds: f32,
    pub ranged_heal_delay_seconds: f32,
    reaction_seconds: f32,
    attack: Attack,
    pub body: Arc<Body>,
    pub corpse_seconds: f32,
    #[serde(rename = "loot")]
    pub drops: Vec<String>,
    #[serde(skip)]
    pub loot: LootTable,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Attack {
    reach: f32,
    damage: u8,
    height: f32,
    height_loss_per_leg: f32,
    low_height: f32,
    low_damage: u8,
    cooldown_seconds: f32,
    strike_ticks: u64,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct Body {
    pub standing_height: f32,
    pub fallen_height: f32,
    head_offset_y: f32,
    head_offset_z: f32,
    head_melee_multiplier: f32,
    pub head_projectile_multiplier: u8,
    pub(super) sections: Vec<Section>,
    pub legs: [(f32, f32); 4],
    pub leg_heights: Vec<f32>,
    pub leg_radius: f32,
    low_sweep_height: f32,
    leg_sweep_radius: f32,
    fallen_leg_radius: f32,
    fallen_leg_span: [f32; 2],
}

#[derive(Clone, Copy, Deserialize, Serialize, PartialEq)]
#[serde(rename_all = "snake_case")]
pub(crate) enum Part {
    Head,
    Body,
}

#[derive(Clone, Copy, Deserialize)]
#[serde(deny_unknown_fields)]
pub(super) struct Section {
    pub part: Part,
    pub z: f32,
    pub y: f32,
    pub radius: f32,
}

impl QuadrupedStats {
    pub(super) fn validate(&self, id: &str) {
        assert!(
            self.max_hp > 0
                && self.body.head_projectile_multiplier > 0
                && self.body.sections.len() <= 32
                && self.body.leg_heights.len() <= 16
                && self.chase_speed > 0.
                && self.patrol_speed > 0.
                && self.speed_per_missing_leg > 0.
                && ticks(self.attack.cooldown_seconds) > 0,
            "Invalid movement or combat stats in {id}"
        );
        let body = &self.body;
        assert!(
            !body.sections.is_empty()
                && body.sections.iter().all(|s| s.radius > 0.)
                && body.fallen_leg_span[0] <= body.fallen_leg_span[1]
                && body.leg_radius > 0.,
            "Invalid hit volumes in {id}"
        );
    }
}

impl Body {
    // Wounds are stored relative to the matching anchor in the client model.
    pub(super) fn anchor(&self, part: Part) -> (f32, f32) {
        match part {
            Part::Head => (
                self.standing_height + self.head_offset_y,
                self.head_offset_z,
            ),
            Part::Body => (self.standing_height, 0.),
        }
    }
}

// Tick, anchor, local contact, section center Z, blade yaw (absent for bullets), pose.
type Wound = (u64, Part, f64, f64, f64, f64, Option<f64>, bool);

#[derive(Default)]
pub(crate) struct Injuries {
    pub missing_legs: u8,
    pub wounds: Vec<Wound>,
}

#[derive(Component)]
pub(super) struct Quadruped {
    pub def: Arc<Definition>,
    pub stats: Arc<QuadrupedStats>,
    pub corpse: Option<u64>,
    home: (f32, f32),
    pub x: f32,
    pub z: f32,
    pub yaw: f32,
    pub injuries: Injuries,
    pub hp: u8,
    waypoint: usize,
    pub resume_at: u64,
    target: Option<u32>,
    // Tick, victim and strike height above the victim's feet.
    last_strike: Option<(u64, u32, f32)>,
    returning: bool,
    pub heal_at: u64,
}

impl Injuries {
    pub(super) fn wound(
        &mut self,
        tick: u64,
        part: Part,
        [x, y, z]: [f32; 3],
        center_z: f32,
        blade_yaw: Option<f32>,
        fallen: bool,
    ) {
        if self.wounds.len() == MAX_WOUNDS {
            self.wounds.remove(0);
        }
        // Keep millimetres and milliradians without f32-to-f64 noise in every snapshot.
        let compact = |v: f32| (f64::from(v) * 1000.).round() / 1000.;
        self.wounds.push((
            tick,
            part,
            compact(x),
            compact(y),
            compact(z),
            compact(center_z),
            blade_yaw.map(compact),
            fallen,
        ));
    }

    pub(super) fn cut(
        &mut self,
        body: &Body,
        player: &Player,
        swing: Swing,
        tick: u64,
        (x, z, yaw): (f32, f32, f32),
        fallen: bool,
    ) -> Option<u8> {
        let (dx, dz) = (player.x - x, player.z - z);
        let distance = dx.hypot(dz);
        let (sin, cos) = swing.yaw.sin_cos();
        if distance > swing.attack.reach || sin * dx + cos * dz < distance * swing.half_angle_cos {
            return None;
        }
        // Transform the attacker and sweep into the target's frame (-Z is forward).
        let (sin, cos) = yaw.sin_cos();
        let (ax, az) = (cos * dx - sin * dz, sin * dx + cos * dz);
        let blade_yaw = swing.yaw - yaw;
        let (sin, cos) = blade_yaw.sin_cos();
        let height = swing.height.unwrap_or(body.standing_height) + player.y - FLOOR;
        // Take one contact per target. Prefer the part under the crosshair, then
        // the nearer side of the animal when several parts line up.
        let score = |x: f32, z: f32, radius: f32| {
            let (dx, dz) = (x - ax, z - az);
            let distance = dx.hypot(dz);
            let forward = -sin * dx - cos * dz;
            if distance - radius > swing.attack.reach || forward < distance * swing.half_angle_cos {
                return f32::INFINITY;
            }
            let lateral = (cos * dx - sin * dz).abs();
            let depth = swing.focus.map_or(0., |focus| forward - focus);
            (lateral.hypot(depth) - radius).max(0.) + distance * 0.18
        };
        let low_sweep = !fallen && height < body.low_sweep_height;
        let mut best = f32::INFINITY;
        let mut leg = 0;
        if fallen || low_sweep {
            // The array order defines the client's missing-leg bit mask.
            for (i, &(side, z)) in body.legs.iter().enumerate() {
                let bit = 1_u8 << i;
                if self.missing_legs & bit != 0 {
                    continue;
                }
                // Rolled 90 degrees about +Z, legs extend along +X in two rows.
                let x = if fallen {
                    if (height - body.fallen_height - side).abs() > body.fallen_leg_radius {
                        continue;
                    }
                    (ax - sin * swing.focus.unwrap_or(0.))
                        .clamp(body.fallen_leg_span[0], body.fallen_leg_span[1])
                } else {
                    side
                };
                let cost = score(x, z, body.leg_sweep_radius);
                if cost < best {
                    best = cost;
                    leg = bit;
                }
            }
        }
        if low_sweep {
            return self.sever(leg, swing.attack.damage);
        }

        // Overlapping round sections follow the head, shoulders and rump.
        let mut contact = None;
        for &Section {
            part,
            z,
            y: standing_y,
            radius,
        } in &body.sections
        {
            let (x, y) = if fallen {
                (body.standing_height - standing_y, body.fallen_height)
            } else {
                (0., standing_y)
            };
            let dy = height - y;
            if dy.abs() >= radius {
                continue;
            }
            let r = (radius * radius - dy * dy).sqrt();
            let cost = score(x, z, r);
            if cost < best {
                best = cost;
                let (mut nx, mut nz) = (ax - x, az - z);
                if let Some(focus) = swing.focus {
                    let (x, z) = (nx - sin * focus, nz - cos * focus);
                    if x.hypot(z) > 0.04 && x * nx + z * nz > 0. {
                        (nx, nz) = (x, z);
                    }
                }
                if nx.hypot(nz) < 0.001 {
                    (nx, nz) = (sin, cos);
                }
                let scale = r / nx.hypot(nz);
                let (local_x, local_y) = if fallen {
                    (dy, body.standing_height - x - nx * scale)
                } else {
                    (nx * scale, height)
                };
                let (anchor_y, anchor_z) = body.anchor(part);
                let center_z = z - anchor_z;
                let point = [local_x, local_y - anchor_y, center_z + nz * scale];
                contact = Some((part, point, center_z));
            }
        }
        let Some((part, point, center_z)) = contact else {
            return self.sever(leg, swing.attack.damage);
        };
        self.wound(tick, part, point, center_z, Some(blade_yaw), fallen);
        // Older clients only send yaw and keep their original flat damage.
        Some(if part == Part::Head && swing.height.is_some() {
            (swing.attack.damage as f32 * body.head_melee_multiplier).round() as u8
        } else {
            swing.attack.damage
        })
    }

    fn sever(&mut self, leg: u8, damage: u8) -> Option<u8> {
        if leg == 0 {
            return None;
        }
        self.missing_legs |= leg;
        Some(damage)
    }
}

impl Quadruped {
    pub(super) fn new(
        def: Arc<Definition>,
        stats: Arc<QuadrupedStats>,
        index: usize,
        home: (f32, f32),
    ) -> Self {
        Self {
            def,
            stats: stats.clone(),
            corpse: None,
            home,
            x: home.0,
            z: home.1,
            yaw: home.0.atan2(home.1),
            injuries: Injuries::default(),
            hp: stats.max_hp,
            waypoint: index,
            resume_at: index as u64 * stats.patrol_stagger_ticks,
            target: None,
            last_strike: None,
            returning: false,
            heal_at: 0,
        }
    }

    pub(super) fn snapshot(&self) -> serde_json::Value {
        serde_json::json!([
            self.x,
            self.z,
            self.hp,
            self.target,
            self.last_strike.map(|s| s.0),
            self.corpse,
            self.yaw,
            self.injuries.missing_legs,
            self.injuries.wounds,
            self.last_strike,
            self.stats.max_hp,
            self.def.name,
            self.def.model
        ])
    }

    pub(super) fn hit_by(&mut self, attacker: u32, tick: u64, damage: u8) {
        self.hp = self.hp.saturating_sub(damage);
        self.returning = false;
        if self.hp == 0 {
            self.target = None;
            self.resume_at = tick + ticks(self.def.respawn_seconds);
            return;
        }
        // Allow a short reaction time on the first hit without delaying subsequent attacks.
        if self.target.is_none() {
            self.resume_at = tick + ticks(self.stats.reaction_seconds);
        }
        self.target = Some(attacker);
    }

    fn face(&mut self, x: f32, z: f32) {
        if self.x != x || self.z != z {
            let target = (self.x - x).atan2(self.z - z);
            let (sin, cos) = (target - self.yaw).sin_cos();
            self.yaw += sin.atan2(cos) * (1.0 - (-self.stats.turn_rate * DT).exp());
        }
    }

    fn move_towards(&mut self, x: f32, z: f32, speed: f32) -> bool {
        self.face(x, z);
        let dx = x - self.x;
        let dz = z - self.z;
        let distance = dx.hypot(dz);
        let step = speed
            * DT
            * self
                .stats
                .speed_per_missing_leg
                .powi(self.injuries.missing_legs.count_ones() as i32);
        if distance <= step {
            (self.x, self.z) = (x, z);
            return true;
        }
        self.x += dx * step / distance;
        self.z += dz * step / distance;
        false
    }

    pub(super) fn step(&mut self, tick: u64, players: &mut Query<(&mut Player, &Inventory)>) {
        let stats = self.stats.clone();
        let attack = &stats.attack;
        if self
            .last_strike
            .is_some_and(|(start, _, _)| tick - start >= attack.strike_ticks)
        {
            self.last_strike = None;
        }
        if let Some(id) = self.target {
            let victim = players.iter_mut().find(|(p, _)| {
                p.id == id
                    && p.hp > 0
                    && p.vehicle.is_none()
                    && (p.x - self.home.0).hypot(p.z - self.home.1) <= self.def.leash
            });
            if let Some((mut p, inventory)) = victim {
                if (p.x - self.x).hypot(p.z - self.z) > attack.reach {
                    self.move_towards(p.x, p.z, stats.chase_speed);
                } else {
                    self.face(p.x, p.z);
                    let height = attack.height
                        - (p.y - FLOOR)
                        - attack.height_loss_per_leg
                            * self.injuries.missing_legs.count_ones() as f32;
                    if tick >= self.resume_at && height >= 0.0 {
                        let damage = if height < attack.low_height {
                            attack.low_damage
                        } else {
                            attack.damage
                        };
                        p.take_damage(damage.saturating_sub(inventory.armor()), tick);
                        self.last_strike = Some((tick, id, height));
                        self.resume_at = tick + ticks(attack.cooldown_seconds);
                    }
                }
                if p.hp > 0 {
                    return;
                }
            }
            self.target = None;
            self.returning = true;
        }
        if self.returning {
            if self.move_towards(self.home.0, self.home.1, stats.chase_speed)
                && tick >= self.heal_at
            {
                self.returning = false;
                self.hp = stats.max_hp;
                self.injuries = Injuries::default();
                self.resume_at = tick + ticks(stats.return_pause_seconds);
            }
            return;
        }
        if tick < self.resume_at {
            return;
        }
        if self.hp == 0 {
            (self.x, self.z) = self.home;
            self.corpse = None;
            self.hp = stats.max_hp;
            self.injuries = Injuries::default();
        }
        let path = &stats.patrol_path;
        if path.is_empty() {
            return;
        }
        let (x, z) = path[self.waypoint % path.len()];
        if self.move_towards(self.home.0 + x, self.home.1 + z, stats.patrol_speed) {
            self.waypoint += 1;
            self.resume_at = tick + ticks(stats.patrol_pause_seconds);
        }
    }
}
