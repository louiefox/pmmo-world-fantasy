extends "res://game/block_model.gd"

var vehicle_id: String
var display_name: String
var settings: Dictionary
var bounds: AABB
var pilot := -1
var grounded := true
var yaw_rate := 0.0
var attitude := Vector3.ZERO
var hull := Node3D.new()
var rotor := Node3D.new()
var tail_rotor := Node3D.new()
var spin := 0.0

func _init(id: String, definition: Dictionary) -> void:
	vehicle_id = id
	display_name = definition.name
	settings = definition.settings
	bounds = AABB(Vector3(-settings.hull_half_width, 0, -settings.hull_front),
		Vector3(2.0 * settings.hull_half_width, settings.hull_height, settings.hull_front + settings.hull_back))

func sync(state: Dictionary) -> void:
	pilot = int(state.pilot) if state.pilot != null else -1
	grounded = state.grounded
	attitude = Vector3(state.pitch, state.yaw, state.roll)
	yaw_rate = float(state.yaw_rate)
	if pilot < 0:
		position = Vector3(state.parked[0], contact_offset(attitude, settings.hull_pivot), state.parked[1])

# Keep the lowest skid, rotor tip or tail above the surface, even inverted.
static func contact_offset(angles: Vector3, pivot: float) -> float:
	var sp := sin(angles.x)
	var cp := cos(angles.x)
	var up := cp * cos(angles.z)
	var side := absf(cp * sin(angles.z))
	var skids := pivot * up + 0.89 * side + maxf(1.15 * sp, -1.43 * sp)
	var disc := 2.96 * Vector2(side, sp).length() - 1.24 * up + 0.06
	var tail := 3.19 * sp - 0.5 * up + 0.62
	return maxf(skids, maxf(disc, tail)) - pivot

func _ready() -> void:
	var paint := _paint(Color(settings.paint).lerp(Color("5f686b"), 0.42), true)
	var enamel := _paint(Color(settings.trim).lerp(Color("9faaa9"), 0.5), true)
	var dark := _paint(Color("292e2b"), true)
	var metal := _paint(Color("606c74"))
	var glass := _paint(Color(settings.glass).lerp(Color("384747"), 0.52), true)
	var light := _glow(Color("fff5ac"))
	add_child(hull)
	hull.position.y = settings.hull_pivot

	# Cabin, swept windscreen and engine cowling.
	_part(hull, round_part, Vector3(0, 0, 0.03), Vector3(1.77, 1.64, 2.38), paint)
	_part(hull, round_part, Vector3(0, 0.11, -0.65), Vector3(1.69, 1.33, 1.89), glass)
	_part(hull, plate, Vector3(0, -0.31, -0.35), Vector3(1.79, 0.42, 2.52), paint)
	_part(hull, plate, Vector3(0, -0.56, -0.22), Vector3(1.47, 0.35, 2.06), dark)
	_box(hull, Vector3(0, 0.09, -1.57), Vector3(0.055, 0.49, 0.075), dark).rotation.x = 0.09
	_box(hull, Vector3(0, 0.52, -1.33), Vector3(0.055, 0.67, 0.07), dark).rotation.x = 0.92
	_part(hull, plate, Vector3(0, 0.74, 0.17), Vector3(1.03, 0.4, 1.55), enamel)
	_part(hull, pole, Vector3(0, 1.04, 0), Vector3(0.16, 0.46, 0.16), metal)
	for side in [-1, 1]:
		_box(hull, Vector3(side * 0.88, 0.1, -0.28), Vector3(0.06, 0.51, 0.085), dark)
		_box(hull, Vector3(side * 0.88, -0.18, 0), Vector3(0.06, 0.065, 0.24), enamel)
		_part(hull, round_part, Vector3(side * 0.45, -0.34, -1.49), Vector3(0.2, 0.15, 0.14), light)
		for i in 3:
			_box(hull, Vector3(side * 0.516, 0.76, 0.24 + i * 0.15), Vector3(0.03, 0.14, 0.07), dark)
		# Twin skids with upturned tips.
		for z in [-0.72, 0.56]:
			_part(hull, pole, Vector3(side * 0.67, -0.81, z), Vector3(0.1, 0.72, 0.1), metal).rotation.z = side * 0.46
		_part(hull, pole, Vector3(side * 0.82, -1.11, -0.1), Vector3(0.14, 2.38, 0.14), dark).rotation.x = PI / 2
		_part(hull, pole, Vector3(side * 0.82, -1.02, -1.4), Vector3(0.14, 0.35, 0.14), dark).rotation.x = -0.95

	var boom := _profile(8, [Vector2(-0.5, 1), Vector2(0.5, 0.36)])
	_part(hull, boom, Vector3(0, 0.21, 1.94), Vector3(0.64, 2.47, 0.64), paint).rotation.x = 1.43
	_box(hull, Vector3(0, 0.62, 3.06), Vector3(0.13, 1.02, 0.38), enamel).rotation.x = 0.34
	_box(hull, Vector3(0, 0.98, 3.19), Vector3(0.15, 0.22, 0.4), paint).rotation.x = 0.34
	_box(hull, Vector3(0, 0.3, 2.49), Vector3(1.26, 0.09, 0.31), enamel)
	_part(hull, gem, Vector3(0, 1.17, 3.24), Vector3(0.12, 0.18, 0.12), _glow(Color("ff4536")))
	hull.add_child(tail_rotor)
	tail_rotor.position = Vector3(0.16, 0.45, 3.06)
	_box(tail_rotor, Vector3.ZERO, Vector3(0.07, 1.05, 0.1), dark)
	_part(tail_rotor, round_part, Vector3.ZERO, Vector3.ONE * 0.19, paint)
	hull.add_child(rotor)
	rotor.position.y = 1.24
	rotor.rotation.y = 0.43
	_part(rotor, plate, Vector3.ZERO, Vector3(0.42, 0.2, 0.42), dark)
	for side in [-1, 1]:
		_box(rotor, Vector3(side * 1.37, 0, 0), Vector3(2.74, 0.052, 0.18), dark)
		_box(rotor, Vector3(side * 2.85, 0, 0), Vector3(0.22, 0.055, 0.18), paint)
		_box(tail_rotor, Vector3(0, side * 0.49, 0), Vector3(0.08, 0.09, 0.11), enamel)

func in_reach(point: Vector3) -> bool:
	return Vector2(point.x - position.x, point.z - position.z).length() <= settings.boarding_reach

func hit_point(start: Vector3, end: Vector3) -> Vector3:
	# Bounds are relative to the skids. Rotate around the cabin pivot, as on the server.
	var hit = bounds.intersects_segment(hull.to_local(start) + hull.position, hull.to_local(end) + hull.position)
	return Vector3.INF if hit == null else hull.to_global(hit - hull.position)

func _process(delta: float) -> void:
	spin = move_toward(spin, settings.rotor_speed if pilot >= 0 else 0.0, delta * settings.rotor_acceleration)
	rotor.rotation.y += delta * spin
	tail_rotor.rotation.x += delta * spin * settings.tail_rotor_ratio
	var blend := 1.0 - exp(-18.0 * delta)
	rotation.y = lerp_angle(rotation.y, attitude.y, blend)
	var tilt := Basis.from_euler(Vector3(attitude.x, 0, attitude.z))
	hull.basis = hull.basis.slerp(tilt, blend).orthonormalized()
