extends MeshInstance3D

const COLS := 7
const ROWS := 11
const STEP := 1.0 / 60.0
const LENGTH := 0.112
const CRIMSON := Color("963f30")
const SHADOW := Color("6f3026")

var cloth := ImmediateMesh.new()
var points := PackedVector3Array()
var previous := PackedVector3Array()
var last_frame := Transform3D.IDENTITY
var elapsed := 0.0
var still_time := 0.0

func _ready() -> void:
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://worlds/campsite/client/actors/cloak.gdshader")
	mesh = cloth
	material_override = fabric
	points.resize(COLS * ROWS)
	_reset()
	_draw_cloth()

func _width(row: int) -> float:
	return 0.081 + row * 0.004

func _reset() -> void:
	last_frame = global_transform
	for row in ROWS:
		for col in COLS:
			var pleat: float = 0.014 * (col % 2)
			points[row * COLS + col] = Vector3(
				(col - 3) * _width(row), 0.52 - row * LENGTH,
				0.208 + pleat + maxf(0, row - 4) * 0.031)
	previous = points.duplicate()

func _process(delta: float) -> void:
	if last_frame.is_equal_approx(global_transform):
		still_time += delta
		if still_time > 2.0:
			return
	else:
		still_time = 0.0
	elapsed += delta
	if elapsed < STEP:
		return
	if elapsed > 0.12 or last_frame.origin.distance_to(global_position) > 1.5:
		_reset()
		elapsed = 0.0
	else:
		var steps := int(elapsed / STEP)
		elapsed -= steps * STEP
		var start := last_frame
		for i in steps:
			_simulate(start.interpolate_with(global_transform, float(i + 1) / steps))
	_draw_cloth()

func _simulate(frame: Transform3D) -> void:
	# Carry both Verlet positions into the moving torso's reference frame.
	var change := frame.affine_inverse() * last_frame
	last_frame = frame
	var gravity := frame.basis.inverse() * Vector3.DOWN * 13.0
	var wind := change.origin / STEP
	var force := gravity + Vector3(wind.x * 1.4, wind.y * 0.5, maxf(0, wind.z) * 3.4)
	for i in range(COLS, points.size()):
		var p := change * points[i]
		var velocity := (p - change * previous[i]).limit_length(0.14)
		previous[i] = p
		points[i] = p + velocity * 0.955 + force * STEP * STEP

	# Keep the neckline pinned. Structural and diagonal links resist stretch and shear.
	for iteration in 4:
		for row in range(1, ROWS):
			var width := _width(row)
			var diagonal := Vector2(width, LENGTH).length()
			for col in COLS:
				var i: int = row * COLS + col
				_link(i, i - COLS, LENGTH)
				if col > 0:
					_link(i, i - 1, width)
					_link(i, i - COLS - 1, diagonal)
				if col < COLS - 1:
					_link(i, i - COLS + 1, diagonal)
		for row in range(1, ROWS):
			for col in COLS:
				var i: int = row * COLS + col
				var p := points[i]
				# Guide the upper cloth between the cuirass and pack, then clear the stride.
				if row <= 4 or p.y > 0.04:
					p.z = clampf(p.z, 0.208, 0.239)
				else:
					p.z = maxf(p.z, 0.212 + (row - 4) * 0.04)
				p.y = minf(p.y, points[i - COLS].y - 0.018)
				p.x = clampf(p.x, (col - 3) * _width(row) - row * 0.04, (col - 3) * _width(row) + row * 0.04)
				points[i] = p

func _link(a: int, b: int, rest: float) -> void:
	var offset := points[b] - points[a]
	var correction := offset * (1.0 - rest / maxf(0.0001, offset.length()))
	if b < COLS:
		points[a] += correction
	else:
		points[a] += correction * 0.5
		points[b] -= correction * 0.5

func _draw_cloth() -> void:
	cloth.clear_surfaces()
	cloth.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for row in ROWS - 1:
		# Join rows with zero-area triangles to keep the whole cape in one surface.
		if row > 0:
			cloth.surface_add_vertex(points[row * COLS - 1])
			cloth.surface_add_vertex(points[(row + 1) * COLS])
		for col in COLS:
			var i: int = row * COLS + col
			var across := points[i + 1] - points[i] if col < COLS - 1 else points[i] - points[i - 1]
			var normal := (points[i + COLS] - points[i]).cross(across).normalized()
			var dye := SHADOW if col % 2 == 0 else CRIMSON
			cloth.surface_set_normal(normal)
			cloth.surface_set_color(dye)
			var uv := Vector2(col, row) / Vector2(COLS - 1, ROWS - 1)
			cloth.surface_set_uv(uv + Vector2.DOWN / (ROWS - 1))
			cloth.surface_add_vertex(points[i + COLS])
			cloth.surface_set_uv(uv)
			cloth.surface_add_vertex(points[i])
	cloth.surface_end()
