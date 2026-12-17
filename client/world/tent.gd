extends "res://game/world/map_object.gd"

# Local model dimensions. Each tent's transform scales both the art and hit planes.
const CANVAS := Vector3(2.6, 2, 2.45)
const SLOPE := CANVAS.x * 0.5 / CANVAS.y
static var tent_planes: Array[Plane] = [
	Plane(Vector3(1, SLOPE, 0), CANVAS.x * 0.5).normalized(),
	Plane(Vector3(-1, SLOPE, 0), CANVAS.x * 0.5).normalized(),
	Plane(Vector3.FORWARD, CANVAS.z * 0.5), Plane(Vector3.BACK, CANVAS.z * 0.5), Plane(Vector3.DOWN, 0)
]

func _canvas(at: Vector3, size: Vector3, color: Color) -> void:
	var panel := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = size
	panel.mesh = mesh
	panel.material_override = _paint(color, true)
	add_child(panel)
	panel.position = at

func configure(site: Dictionary, prefab: Dictionary) -> void:
	super.configure(site, prefab)
	var color := Color(site.get("color", prefab.color)).lerp(Color("675b44"), 0.46)
	var dimensions: Array = prefab["size"]
	scale = Vector3(dimensions[0], dimensions[1], dimensions[2]) / CANVAS
	var timber := _paint(Color("66442d"))
	var trim := _paint(Color("ae946b"))
	_canvas(Vector3.UP * CANVAS.y * 0.5, CANVAS, color)
	_canvas(Vector3(0, 0.84, 1.23), Vector3(1.6, 1.68, 0.025), Color("29251e"))
	_part(self, pole, Vector3(0, 2, 0), Vector3(0.11, 2.96, 0.11), timber).rotation.x = PI / 2
	var hem := _paint(color.darkened(0.34))
	var patch := _paint(Color("746c4b"))
	var buckle := _paint(Color("566069"))
	for side in [-1, 1]:
		var slope := Node3D.new()
		add_child(slope)
		slope.position = Vector3(side * 0.65, 1, 0)
		slope.rotation.z = side * 0.576
		_box(slope, Vector3(side * 0.01, -0.93, 0), Vector3(0.026, 0.25, 2.45), hem)
		_box(slope, Vector3(side * 0.02, -0.79, 0), Vector3(0.025, 0.043, 2.45), trim)
		for z in [-0.66, 0.66]:
			_box(slope, Vector3(side * 0.018, 0, z), Vector3(0.022, 2.36, 0.055), hem)
			_box(slope, Vector3(side * 0.04, -0.78, z), Vector3(0.03, 0.15, 0.1), buckle)
		var repair := Node3D.new()
		slope.add_child(repair)
		repair.position = Vector3(side * 0.014, 0.16 * side, -0.23 * side)
		repair.rotation.x = 0.17 * side
		_box(repair, Vector3.ZERO, Vector3(0.02, 0.37, 0.47), patch)
		for i in 5:
			_box(repair, Vector3(side * 0.013, 0.171, i * 0.083 - 0.167), Vector3(0.012, 0.085, 0.027), trim).rotation.x = 0.32
		_box(self, Vector3(side * 1.28, 0.08, 0), Vector3(0.1, 0.16, 2.5), trim)
		for z in [-1.23, 1.23]:
			_box(self, Vector3(side * 0.65, 1, z), Vector3(0.11, 2.48, 0.1), trim).rotation.z = side * 0.576
		_box(self, Vector3(side * 0.4, 0.84, 1.25), Vector3(0.065, 1.89, 0.07), timber).rotation.z = side * 0.445
	# A lantern hangs from the end of the ridge pole.
	var glow := _glow(Color("ffe985"))
	_box(self, Vector3(0, 1.86, 1.41), Vector3(0.025, 0.26, 0.025), timber)
	_part(self, plate, Vector3(0, 1.63, 1.41), Vector3(0.21, 0.23, 0.21), glow)
	for y in [1.5, 1.76]:
		_part(self, pole, Vector3(0, y, 1.41), Vector3(0.2, 0.045, 0.2), timber)
	_box(self, Vector3(0, 0.075, 1.41), Vector3(1.16, 0.15, 0.32), patch)
	for x in [-0.36, 0.36]:
		_box(self, Vector3(x, 0.08, 1.41), Vector3(0.09, 0.16, 0.33), timber)

func aim_point(origin: Vector3, target: Vector3) -> Vector3:
	var hit := Geometry3D.segment_intersects_convex(to_local(origin), to_local(target), tent_planes)
	return target if hit.is_empty() else to_global(hit[0])

func camera_offset(pivot: Vector3, offset: Vector3) -> Vector3:
	var bounds := AABB(Vector3(-1.32, 0, -1.27), Vector3(2.64, 2.1, 2.7))
	var hit = bounds.intersects_segment(to_local(pivot), to_local(pivot + offset))
	if hit != null:
		return offset.normalized() * maxf(0.5, pivot.distance_to(to_global(hit)) - 0.15)
	return offset
