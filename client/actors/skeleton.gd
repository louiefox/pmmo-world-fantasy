extends "res://game/block_model.gd"

# The server sends one bit per detachable piece, in this order.
enum { SKULL, JAW, NECK, THORACIC, LUMBAR, PELVIS, STERNUM }
const SIDES := [7, 18]
const HAND := 3
const THIGH := 4
const SHIN := 5
const FOOT := 6
const RIBS := 7
const COUNT := 29
const ALL := (1 << COUNT) - 1
var ivory := _paint(Color("c6b691"), true)
var joint := _paint(Color("927554"))
var enamel := _paint(Color("e1d2af"))
var socket := _paint(Color("251e1a"))
var ember := _glow(Color("57ffe0"))
var bones: Array[Node3D] = []
var bounds: Array[AABB] = []
var bar := preload("res://game/ui/health_bar.gd").new(COUNT, 74)
var mob_name := "Skeleton"
var missing := -1
var reaching := false

static var shaft := _profile(8, [
	Vector2(-0.5, 0.55), Vector2(-0.43, 1), Vector2(-0.28, 0.6),
	Vector2(0.18, 0.50), Vector2(0.41, 1), Vector2(0.5, 0.68)])
static var cranium := _contour(10, [
	Vector4(-0.144, 0.21, 0.20, -0.038), Vector4(-0.095, 0.34, 0.305, -0.018),
	Vector4(0.027, 0.393, 0.355, 0), Vector4(0.111, 0.345, 0.318, 0.012),
	Vector4(0.17, 0.217, 0.206, 0.014)])

func _ready() -> void:
	for i in COUNT:
		var bone := Node3D.new()
		add_child(bone)
		bones.append(bone)
	_build_head()
	_build_trunk()
	for base: int in SIDES:
		_build_side(base, -1.0 if base == SIDES[0] else 1.0)
	for bone in bones:
		var box: AABB
		for part: MeshInstance3D in bone.get_children():
			var volume := part.transform * part.get_aabb()
			box = box.merge(volume) if box.has_volume() else volume
		bounds.append(box)
	bar.nameplate.text = mob_name
	add_child(bar)

func _build_head() -> void:
	var skull := bones[SKULL]
	var jaw := bones[JAW]
	_part(skull, cranium, Vector3.ZERO, Vector3.ONE, ivory)
	_part(skull, cone, Vector3(0, -0.079, -0.174), Vector3(0.053, 0.062, 0.04), socket)
	_part(jaw, plate, Vector3.ZERO, Vector3(0.243, 0.065, 0.165), ivory)
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.087, -0.025, -0.153)
		_part(skull, plate, eye, Vector3(0.132, 0.118, 0.071), socket).rotation.z = side * 0.2
		_part(skull, gem, eye + Vector3(0, 0, -0.038), Vector3(0.042, 0.067, 0.028), ember)
		_part(skull, plate, eye + Vector3(0, 0.057, -0.021), Vector3(0.164, 0.039, 0.06), ivory).rotation.z = side * 0.29
		_part(skull, plate, Vector3(side * 0.118, -0.093, -0.126), Vector3(0.081, 0.047, 0.071), enamel)
		_part(jaw, taper, Vector3(side * 0.102, 0.032, 0.053), Vector3(0.044, 0.12, 0.065), joint).rotation.x = 0.49
	for i in 5:
		var x := (i - 2) * 0.037
		_box(skull, Vector3(x, -0.143, -0.157), Vector3(0.031, 0.05, 0.049), enamel)
		_box(jaw, Vector3(x, 0.033, -0.048), Vector3(0.031, 0.042, 0.045), enamel)

func _build_trunk() -> void:
	bones[NECK].position = Vector3(0, 1.52, 0.036)
	bones[THORACIC].position = Vector3(0, 1.282, 0.095)
	bones[LUMBAR].position = Vector3(0, 1.045, 0.055)
	for id: int in [NECK, THORACIC, LUMBAR]:
		var rings := 6 if id == THORACIC else 3
		_part(bones[id], pole, Vector3.ZERO, Vector3(0.081, rings * 0.06, 0.084), joint)
		for i in rings:
			var y := (i - (rings - 1) * 0.5) * 0.056
			_part(bones[id], plate, Vector3.UP * y, Vector3(0.112, 0.049, 0.123), ivory)
	bones[PELVIS].position.y = 0.89
	_part(bones[PELVIS], taper, Vector3.ZERO, Vector3(0.238, 0.159, 0.19), joint)
	for side: float in [-1.0, 1.0]:
		_part(bones[PELVIS], taper, Vector3(side * 0.118, 0, 0), Vector3(0.139, 0.181, 0.19), ivory).rotation.z = -side * 0.42
	bones[STERNUM].position = Vector3(0, 1.286, -0.152)
	_part(bones[STERNUM], taper, Vector3.ZERO, Vector3(0.084, 0.289, 0.055), ivory)
	_part(bones[STERNUM], gem, Vector3(0, 0.044, -0.034), Vector3(0.055, 0.102, 0.035), ember)

func _build_side(base: int, side: float) -> void:
	bones[base].position = Vector3(side * 0.15, 1.445, 0)
	_part(bones[base], shaft, Vector3.ZERO, Vector3(0.091, 0.318, 0.095), ivory).rotation.z = PI / 2
	for offset: int in [1, 2, THIGH, SHIN]:
		var length := 0.315 if offset < THIGH else 0.4
		var width := 0.099 if offset < THIGH else 0.119
		var bone := bones[base + offset]
		_part(bone, shaft, Vector3.DOWN * length * 0.5, Vector3(width, length, width), ivory)
		_part(bone, round_part, Vector3.ZERO, Vector3.ONE * width * 1.12, joint)
	var hand := bones[base + HAND]
	_part(hand, plate, Vector3(0, -0.06, 0), Vector3(0.108, 0.152, 0.131), ivory)
	for i in 3:
		_part(hand, taper, Vector3(-side * 0.043, -0.105, (i - 1) * 0.04), Vector3(0.069, 0.082, 0.038), enamel)
	var foot := bones[base + FOOT]
	_part(foot, plate, Vector3(0, -0.013, -0.055), Vector3(0.139, 0.105, 0.219), ivory)
	for i in 3:
		_part(foot, plate, Vector3((i - 1) * 0.045, -0.039, -0.158), Vector3(0.042, 0.064, 0.11), enamel)
	for row in 4:
		var rib := bones[base + RIBS + row]
		rib.position.y = 1.378 - row * 0.08
		_part(rib, _rib(side, [0.19, 0.213, 0.205, 0.174][row]), Vector3.ZERO, Vector3.ONE, ivory)

# A curved, diamond-section rib from the spine around to the breastbone.
func _rib(side: float, width: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var previous: Array[Vector3] = []
	for i in 11:
		var angle := PI * (i if side > 0 else 10 - i) / 10.0
		var outward := Vector3(side * sin(angle), 0, cos(angle))
		var center := Vector3(side * 0.025, -0.027 * sin(angle), -0.025) + outward * Vector3(width, 0, 0.124)
		var ring: Array[Vector3] = [center + Vector3.UP * 0.025, center + outward * 0.022,
			center + Vector3.DOWN * 0.025, center - outward * 0.022]
		if i > 0:
			for j in 4:
				var next := (j + 1) % 4
				_face(surface, previous[j], ring[j], ring[next])
				_face(surface, previous[j], ring[next], previous[next])
		previous = ring
	surface.generate_normals()
	return surface.commit()

func alive() -> bool:
	return missing >= 0 and missing != ALL

func render(a: Dictionary, b: Dictionary, t: float, local_id: int) -> void:
	var start := Vector3(a.x, 0, a.z)
	var end := Vector3(b.x, 0, b.z)
	if int(a.missing) == ALL or int(b.missing) == ALL:
		t = 0.0
	position = start.lerp(end, t)
	rotation.y = lerp_angle(a.yaw, b.yaw, t)
	var stride := lerpf(a.stride, b.stride, t)
	var flex := lerpf(a.flex, b.flex, t)
	var lift := lerpf(a.lift, b.lift, t)
	var reach := lerpf(a.reach, b.reach, t)
	var attack := int(a.attack) if a.attack != null else -1
	if int(a.missing) != ALL:
		position.y = lift
		_pose(stride, flex, attack, reach)
		if reach > 0.8 and not reaching:
			Sfx.play_at(Sfx.SWORD, global_position + Vector3.UP, -13.0, 22.0, 1.4)
	reaching = reach > 0.8
	if missing != int(a.missing):
		_sync_damage(int(a.missing), int(a.shattered))
	if alive():
		bar.nameplate.self_modulate = Color("ff7966") if a.target == local_id else Color.WHITE
		bar.place(global_position + Vector3.UP * 2.09, 19.0)

func _pose(stride: float, flex: float, attack: int, reach: float) -> void:
	var bite := reach if attack == JAW else 0.0
	var sway := sin(Time.get_ticks_msec() * 0.0025)
	bones[SKULL].rotation.z = 0.065 * sway
	bones[JAW].rotation.z = bones[SKULL].rotation.z
	bones[SKULL].position = Vector3(0, 1.735, -0.065 - 0.15 * bite)
	bones[JAW].position = Vector3(0, 1.535 - 0.03 * bite + 0.008 * sway, -0.136 - 0.15 * bite)
	for base: int in SIDES:
		var side := -1.0 if base == SIDES[0] else 1.0
		var swing := stride * side
		var punch := reach if attack == base + HAND else 0.0
		var upper := 0.12 - swing + 1.38 * punch
		_chain(base + 1, Vector3(0.29 * side, 1.44, 0), 0.315, upper, upper + 0.46 - 0.33 * punch, side * 0.36 * punch)
		bones[base + HAND].basis = bones[base + 2].basis
		var bend := 0.10 + maxf(0.0, side * flex)
		_chain(base + THIGH, Vector3(0.119 * side, 0.87, 0), 0.4, swing + bend, swing - bend)

func _chain(first: int, root: Vector3, length: float, upper: float, lower: float, turn := 0.0) -> void:
	bones[first].position = root
	bones[first].rotation = Vector3(upper, turn, 0)
	bones[first + 1].position = root - bones[first].basis.y * length
	bones[first + 1].rotation = Vector3(lower, turn, 0)
	bones[first + 2].position = bones[first + 1].position - bones[first + 1].basis.y * length

func aim_point(origin: Vector3, ray: Vector3, _melee := true) -> Vector3:
	var nearest := Vector3.INF
	for i in COUNT:
		var bone := bones[i]
		if not bone.visible:
			continue
		var local := bone.global_transform.affine_inverse()
		if bounds[i].intersects_ray(local * origin, local.basis * ray) == null:
			continue
		var hit := _aim_group(bone, origin, ray)
		if origin.distance_squared_to(hit) < origin.distance_squared_to(nearest):
			nearest = hit
	return nearest

func _sync_damage(mask: int, shattered: int) -> void:
	var remaining := 0
	for i in COUNT:
		var attached := (mask & (1 << i)) == 0
		if attached:
			remaining += 1
		elif missing >= 0 and bones[i].visible:
			if shattered & (1 << i):
				_shatter(i)
			else:
				_drop(i)
		bones[i].visible = attached
	if missing >= 0 and mask == ALL:
		Sfx.play_at(Sfx.LAND, global_position, -7.0, 28.0, 1.6)
	missing = mask
	bar.value = remaining
	bar.visible = alive()

func _shatter(i: int) -> void:
	var center := bones[i].to_global(bounds[i].get_center())
	Sfx.play_at(Sfx.HIT, center, -6.0, 32.0, 1.6)
	var burst := CPUParticles3D.new()
	burst.emitting = false
	burst.one_shot = true
	burst.amount = 24
	burst.lifetime = 0.48
	burst.explosiveness = 0.94
	burst.local_coords = false
	burst.direction = Vector3.UP
	burst.spread = 125.0
	burst.gravity = Vector3.DOWN * 13.0
	burst.initial_velocity_min = 0.8
	burst.initial_velocity_max = 3.4
	burst.angular_velocity_max = 720
	burst.scale_amount_min = 0.025
	burst.scale_amount_max = 0.095
	burst.mesh = gem
	burst.material_override = enamel
	add_child(burst)
	burst.global_position = center
	burst.finished.connect(burst.queue_free)
	burst.emitting = true

func _drop(i: int) -> void:
	var bone := bones[i]
	var debris := RigidBody3D.new()
	debris.top_level = true
	debris.collision_layer = 0
	debris.collision_mask = 2
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bounds[i].size
	collider.shape = shape
	debris.add_child(collider)
	var center := bounds[i].get_center()
	var piece := bone.duplicate() as Node3D
	piece.transform = Transform3D(Basis.IDENTITY, -center)
	for part: MeshInstance3D in piece.get_children():
		if part.material_override == ember:
			part.hide()
	debris.add_child(piece)
	add_child(debris)
	debris.global_transform = bone.global_transform.translated_local(center)
	var outward := (debris.global_position - global_position).slide(Vector3.UP).normalized()
	debris.linear_velocity = outward * randf_range(0.35, 1.25) + Vector3.UP * randf_range(0.05, 0.85)
	debris.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-4, 4), randf_range(-7, 7))
	var cleanup := debris.create_tween()
	cleanup.tween_interval(7.0)
	cleanup.tween_property(piece, "scale", Vector3.ONE * 0.01, 0.4)
	cleanup.tween_callback(debris.queue_free)
