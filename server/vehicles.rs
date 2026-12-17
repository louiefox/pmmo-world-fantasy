use super::{DT, FLOOR, Player};
use crate::data::Package;
use bevy_ecs::prelude::{Component, Entity, Query};

use serde::{Deserialize, Serialize};
use serde_json::{Map, Value, json};
use std::{collections::BTreeMap, sync::Arc};

pub(super) type Fleet<'w, 's> = Query<'w, 's, (Entity, &'static mut Vehicle)>;

#[derive(Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
pub(super) struct HelicopterSettings {
    paint: String,
    trim: String,
    glass: String,
    rotor_speed: f32,
    rotor_acceleration: f32,
    tail_rotor_ratio: f32,
    boarding_reach: f32,
    exit_offset: f32,
    pub parked_radius: f32,
    pub hull_pivot: f32,
    pub hull_half_width: f32,
    pub hull_height: f32,
    pub hull_front: f32,
    pub hull_back: f32,
    boundary_margin: f32,
    ceiling: f32,
    landing_clearance: f32,
    obstacle_height: f32,
    max_pitch: f32,
    max_roll: f32,
    tilt_seconds: f32,
    yaw_clearance: f32,
    turn_speed: f32,
    pedal_rate: f32,
    pedal_reduction: f32,
    bank_turn_rate: f32,
    yaw_response: f32,
    gravity: f32,
    idle_thrust: f32,
    lift_boost: f32,
    lift_cut: f32,
    drag: f32,
    speed_drag: f32,
    lateral_drag: f32,
    vertical_drag: f32,
}

impl HelicopterSettings {
    fn validate(&self, kind: &str) {
        for color in [&self.paint, &self.trim, &self.glass] {
            assert!(
                color.len() == 6 && color.bytes().all(|c| c.is_ascii_hexdigit()),
                "Invalid paint on {kind}"
            );
        }
        assert!(
            self.parked_radius > 0.
                && self.boarding_reach > self.parked_radius
                && self.exit_offset > self.parked_radius
                && self.exit_offset <= self.boarding_reach
                && self.hull_half_width > 0.
                && self.hull_height > 0.
                && self.hull_front > 0.
                && self.hull_back > 0.
                && self.landing_clearance > 0.
                && self.obstacle_height > 0.
                && self.ceiling >= self.obstacle_height + 4.
                && self.ceiling <= 1000.
                && self.hull_pivot.abs() <= 2.
                && self.boundary_margin >= 0.,
            "Invalid vehicle dimensions or clearance for {kind}"
        );
        assert!(
            self.max_roll > 0.
                && self.max_pitch > 0.
                && self.tilt_seconds >= 0.02
                && self.turn_speed >= 0.01
                && self.turn_speed > 0.
                && self.yaw_clearance > 0.
                && self.yaw_response > 0.
                && self.gravity > 0.
                && self.idle_thrust + self.lift_boost > self.gravity
                && self.idle_thrust - self.lift_cut < self.gravity
                && (0.0..=5.).contains(&self.drag)
                && self.gravity <= 100.
                && self.lift_boost.abs() <= 100.
                && self.lift_cut.abs() <= 100.
                && self.idle_thrust.abs() <= 100.
                && self.speed_drag <= 0.1
                && self.lateral_drag <= 10.
                && self.vertical_drag <= 10.
                && self.yaw_response <= 30.
                && self.speed_drag >= 0.
                && self.lateral_drag >= 0.
                && self.vertical_drag >= 0.
                && self.rotor_speed > 0.
                && self.rotor_acceleration > 0.,
            "Invalid flight settings for {kind}"
        );
    }
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Variant {
    base: String,
    name: String,
    #[serde(default)]
    overrides: Map<String, Value>,
}

#[derive(Serialize)]
pub(super) struct Definition {
    base: String,
    name: String,
    settings: Arc<HelicopterSettings>,
}

pub(super) fn prepare(files: &Package) -> BTreeMap<String, Definition> {
    let bases = files.definitions::<Map<String, Value>>("vehicle_bases");
    files
        .definitions::<Variant>("vehicles")
        .into_iter()
        .map(|(kind, variant)| {
            assert_eq!(
                variant.base, "helicopter",
                "Unsupported vehicle base for {kind}"
            );
            let mut values = bases
                .get(&variant.base)
                .unwrap_or_else(|| panic!("Missing base for {kind}"))
                .clone();
            values.extend(variant.overrides);
            let settings: HelicopterSettings = serde_json::from_value(Value::Object(values))
                .unwrap_or_else(|e| panic!("Invalid vehicle {kind}: {e}"));
            settings.validate(&kind);
            (
                kind,
                Definition {
                    base: variant.base,
                    name: variant.name,
                    settings: Arc::new(settings),
                },
            )
        })
        .collect()
}

// The pilot's position and velocities are the flight state while occupied.
#[derive(Clone, Component, Serialize)]
pub(super) struct Vehicle {
    pub(super) id: Arc<str>,
    kind: Arc<str>,
    #[serde(skip)]
    pub settings: Arc<HelicopterSettings>,
    pub pilot: Option<u32>,
    pub parked: (f32, f32),
    grounded: bool,
    pub yaw: f32,
    pub pitch: f32,
    pub roll: f32,
    yaw_rate: f32,
    #[serde(skip)]
    pub pedals: f32,
}

pub(super) fn spawn(map: &super::map::Map, types: &BTreeMap<String, Definition>) -> Vec<Vehicle> {
    let mut fleet = Vec::new();
    for spawn in &map.vehicles {
        let definition = types
            .get(&spawn.kind)
            .unwrap_or_else(|| panic!("Unknown vehicle type {}", spawn.kind));
        let settings = &definition.settings;
        let vehicle = Vehicle {
            id: Arc::from(spawn.id.as_str()),
            kind: Arc::from(spawn.kind.as_str()),
            settings: settings.clone(),
            pilot: None,
            parked: (spawn.x, spawn.z),
            grounded: true,
            yaw: spawn.yaw,
            pitch: 0.,
            roll: 0.,
            yaw_rate: 0.,
            pedals: 0.,
        };
        let limit = map.field_limit - settings.boundary_margin;
        assert!(
            !vehicle.id.is_empty()
                && limit > 0.
                && spawn.x.abs() <= limit
                && spawn.z.abs() <= limit
                && spawn.yaw.is_finite()
                && vehicle.minimum_y(map, fleet.iter(), spawn.x, spawn.z) == FLOOR,
            "Invalid vehicle spawn {}",
            vehicle.id
        );
        fleet.push(vehicle);
    }
    fleet.sort_by(|a, b| a.id.cmp(&b.id));
    assert!(
        fleet.windows(2).all(|pair| pair[0].id != pair[1].id),
        "Duplicate vehicle ID"
    );
    fleet
}

pub(super) fn write_snapshot(
    vehicles: &Query<&Vehicle>,
    state: &mut Value,
    types: Option<&BTreeMap<String, Definition>>,
) {
    if let Some(types) = types {
        state["vehicle_catalog"] = json!(types);
    }
    let mut fleet: Vec<_> = vehicles.iter().collect();
    fleet.sort_unstable_by(|a, b| a.id.cmp(&b.id));
    // Older clients can only address the first helicopter.
    if let Some(first) = fleet.first() {
        state["helicopter"] = json!(first);
    }
    state["vehicles"] = json!(fleet);
}

impl Vehicle {
    pub(super) fn handle_action(
        fleet: &mut Fleet,
        p: &mut Player,
        action: &Value,
        can_board: bool,
    ) -> bool {
        let command = action
            .get("vehicle")
            .or_else(|| action.get("helicopter"))
            .and_then(Value::as_str);
        if let Some(entity) = p.vehicle {
            if command == Some("exit") {
                fleet.get_mut(entity).unwrap().1.exit(p);
            }
            return true;
        }
        if command != Some("enter") {
            return false;
        }
        if can_board {
            Self::board(fleet, action.get("vehicle_id"), p);
        }
        true
    }

    fn board(fleet: &mut Fleet, id: Option<&Value>, p: &mut Player) {
        let Some((entity, mut craft)) = fleet
            .iter_mut()
            .filter(|(_, v)| id.is_none_or(|id| id.as_str() == Some(v.id.as_ref())))
            .min_by_key(|(_, v)| v.id.clone())
        else {
            return;
        };
        let (x, z) = craft.parked;
        if craft.pilot.is_some()
            || p.vehicle.is_some()
            || p.y != FLOOR
            || (p.x - x).hypot(p.z - z) > craft.settings.boarding_reach
        {
            return;
        }
        craft.pilot = Some(p.id);
        p.vehicle = Some(entity);
        p.last_swing = None;
        p.relocate(x, z);
        p.y = FLOOR + craft.contact_offset();
    }

    fn exit(&mut self, p: &mut Player) {
        if self.pilot != Some(p.id) || !self.grounded {
            return;
        }
        self.pilot = None;
        p.vehicle = None;
        self.parked = (p.x, p.z);
        self.pedals = 0.;
        self.yaw_rate = 0.;
        p.y = FLOOR;
        let (sin, cos) = self.yaw.sin_cos();
        let offset = self.settings.exit_offset;
        p.relocate(p.x + offset * cos, p.z - offset * sin);
    }

    pub(super) fn disconnect(map: &super::map::Map, fleet: &mut Fleet, entity: Entity) {
        let mut craft = fleet.get(entity).unwrap().1.clone();
        // Another pilot may have landed on the departure pad while we were airborne.
        if !craft.grounded {
            let limit = map.field_limit - craft.settings.boundary_margin;
            let free = map.vehicles.iter().filter(|pad| {
                pad.x.abs() <= limit
                    && pad.z.abs() <= limit
                    && craft.minimum_y(map, fleet.iter().map(|(_, v)| v), pad.x, pad.z) == FLOOR
            });
            if let Some(pad) = free.min_by_key(|pad| pad.id != craft.id.as_ref()) {
                craft.parked = (pad.x, pad.z);
                craft.yaw = pad.yaw;
            }
            craft.pitch = 0.;
            craft.roll = 0.;
        }
        craft.pilot = None;
        craft.grounded = true;
        craft.yaw_rate = 0.;
        craft.pedals = 0.;
        *fleet.get_mut(entity).unwrap().1 = craft;
    }

    fn minimum_y<'a>(
        &self,
        map: &super::map::Map,
        mut fleet: impl Iterator<Item = &'a Self>,
        x: f32,
        z: f32,
    ) -> f32 {
        let clearance = self.settings.landing_clearance;
        let blocked = map
            .obstacles()
            .any(|(cx, cz, radius)| (x - cx).hypot(z - cz) < radius + clearance);
        let occupied = fleet.any(|other| {
            other.id != self.id
                && other.grounded
                && (x - other.parked.0).hypot(z - other.parked.1)
                    < other.settings.landing_clearance + clearance
        });
        if blocked || occupied {
            FLOOR + self.settings.obstacle_height
        } else {
            FLOOR
        }
    }

    // Project the skids, main rotor disc and tail onto world down around the cabin pivot.
    pub(super) fn contact_offset(&self) -> f32 {
        let (sp, cp) = self.pitch.sin_cos();
        let (sr, cr) = self.roll.sin_cos();
        let up = cp * cr;
        let side = (cp * sr).abs();
        let pivot = self.settings.hull_pivot;
        let skids = pivot * up + 0.89 * side + (1.15 * sp).max(-1.43 * sp);
        let rotor = 2.96 * side.hypot(sp) - 1.24 * up + 0.06;
        let tail = 3.19 * sp - 0.5 * up + 0.62;
        skids.max(rotor).max(tail) - pivot
    }

    // Mirrored in player.gd. Cyclic tilts the rotor in body axes, while
    // momentum stays in world space even when the pilot turns in place.
    pub(super) fn fly(&mut self, map: &super::map::Map, p: &mut Player, fleet: &Fleet) {
        let cfg = &self.settings;
        let limit = map.field_limit - cfg.boundary_margin;
        let ceiling = FLOOR + cfg.ceiling;
        let (right, aft, collective) = p.input;
        let (vx, vz) = p.horizontal;
        let (s, c) = self.yaw.sin_cos();
        let sideways = c * vx - s * vz;
        let backward = s * vx + c * vz;
        // The catalog angles define travel per tilt interval.
        let wrap = |angle: f32| {
            use std::f32::consts::{PI, TAU};
            if angle.abs() > PI {
                angle - angle.signum() * TAU
            } else {
                angle
            }
        };
        let step = DT / cfg.tilt_seconds;
        self.pitch = wrap(self.pitch + aft * cfg.max_pitch * step);
        self.roll = wrap(self.roll - right * cfg.max_roll * step);
        let forward = (-backward / cfg.turn_speed).clamp(0., 1.);
        let turn = self.pedals * (cfg.pedal_rate - cfg.pedal_reduction * forward)
            + self.roll.sin() * cfg.bank_turn_rate * forward;
        self.yaw_rate += (turn - self.yaw_rate) * cfg.yaw_response * DT;
        self.yaw = wrap(self.yaw + self.yaw_rate * DT);

        // Idle lift allows a gradual descent.
        let (sp, cp) = self.pitch.sin_cos();
        let (sr, cr) = self.roll.sin_cos();
        let up = cp * cr;
        let thrust = cfg.idle_thrust
            + cfg.lift_boost * collective.max(0.)
            + cfg.lift_cut * collective.min(0.);
        let drag = cfg.drag + cfg.speed_drag * vx.hypot(vz);
        let ax = -sr * thrust - sideways * (drag + cfg.lateral_drag);
        let az = sp * cr * thrust - backward * drag;
        let mut vx = vx + (c * ax + s * az) * DT;
        let mut vz = vz + (c * az - s * ax) * DT;
        p.vy += (thrust * up - cfg.gravity - cfg.vertical_drag * p.vy) * DT;
        let offset = self.contact_offset();
        let surface = self.minimum_y(map, fleet.iter().map(|(_, v)| v), p.x, p.z);
        let minimum = surface + offset;
        p.y = (p.y + p.vy * DT).clamp(minimum, ceiling);
        if p.y == minimum && p.vy <= 0. {
            // A hard impact rebounds. Sliding friction removes speed over time.
            p.vy = if p.vy < -3. { -0.28 * p.vy } else { 0. };
            let friction = (1. - 8. * DT / vx.hypot(vz).max(0.001)).max(0.);
            vx *= friction;
            vz *= friction;
        } else if p.y == ceiling {
            p.vy = 0.;
        }
        let x = (p.x + vx * DT).clamp(-limit, limit);
        let z = (p.z + vz * DT).clamp(-limit, limit);
        if p.y >= self.minimum_y(map, fleet.iter().map(|(_, v)| v), x, z) + offset {
            (p.x, p.z) = (x, z);
            p.horizontal = (
                if x.abs() == limit { 0. } else { vx },
                if z.abs() == limit { 0. } else { vz },
            );
        } else {
            p.horizontal = (0., 0.);
        }
        self.grounded = surface == FLOOR && p.y == minimum && p.vy == 0.;
        if self.grounded {
            self.parked = (p.x, p.z);
        }
    }
}
