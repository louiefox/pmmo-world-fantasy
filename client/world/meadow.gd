extends "res://game/block_model.gd"

var rng := RandomNumberGenerator.new()
var blades := PrismMesh.new()
var batches := {}

func build(limit: float, meadow_seed: int, clearings: Array[Vector3], ground: StaticBody3D, landing_pads: bool) -> void:
	rng.seed = meadow_seed
	var shape: BoxShape3D = ground.get_node("GroundCollision").shape
	shape.size = Vector3(2 * limit + 2, 1, 2 * limit + 2)
	var mesh: PlaneMesh = ground.get_node("GroundMesh").mesh
	mesh.size = Vector2.ONE * (2 * limit + 136)
	var material: ShaderMaterial = mesh.material
	# Each texel holds one clearing's world X/Z coordinates.
	var centers := Image.create_empty(maxi(1, clearings.size()), 1, false, Image.FORMAT_RGF)
	for i in clearings.size():
		centers.set_pixel(i, 0, Color(clearings[i].x, clearings[i].z, 0))
	material.set_shader_parameter("fire_centers", ImageTexture.create_from_image(centers))
	material.set_shader_parameter("fire_count", clearings.size())
	ground.show()
	blades.size = Vector3.ONE
	var bare_ground := clearings.duplicate()
	if landing_pads and limit >= 60.0:
		for side in 4:
			var pad := Vector3(0, 0, limit * 0.76).rotated(Vector3.UP, side * PI / 2)
			bare_ground.append(pad)
			_landing_pad(pad)
	_grass(limit, bare_ground)
	for center in clearings:
		_scatter(center)
	_boundary(limit + 0.45)
	_hills(limit)
	for part in batches:
		_add_batch(part, batches[part])
	batches.clear()

func _place(mesh: Mesh, at: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	if not batches.has(mesh):
		batches[mesh] = []
	var basis_3d := Basis(Vector3.UP, yaw) * Basis.from_scale(size)
	batches[mesh].append([Transform3D(basis_3d, at), color])

func _add_batch(mesh: Mesh, items: Array) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = items.size()
	for i in items.size():
		batch.set_instance_transform(i, items[i][0])
		batch.set_instance_color(i, items[i][1])
	var group := MultiMeshInstance3D.new()
	group.multimesh = batch
	group.material_override = _paint(Color.WHITE)
	if mesh == blades:
		group.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(group)

func _landing_pad(center: Vector3) -> void:
	var paint := Color("c4baa0")
	_place(cube, center, Vector3(9, 0.024, 9), Color("4d4b42"))
	for side in [-1, 1]:
		_place(cube, center + Vector3(side * 1.35, 0.02, 0), Vector3(0.7, 0.01, 4.6), paint)
		_place(cube, center + Vector3(side * 4, 0.02, 0), Vector3(0.18, 0.01, 8.2), paint)
		_place(cube, center + Vector3(0, 0.02, side * 4), Vector3(7.8, 0.01, 0.18), Color("bf893b"))
	_place(cube, center + Vector3(0, 0.02, 0), Vector3(2, 0.01, 0.7), paint)

func _grass(limit: float, clearings: Array[Vector3]) -> void:
	var flowers := [Color("caba8d"), Color("c28a36"), Color("a36142")]
	# Preserve detail around camp and bound the instance count in the outer field.
	for i in clampi(roundi(limit * 68), 1600, 8000):
		var reach := minf(limit, 22.0) if i < 1600 else limit
		var center := Vector3(rng.randf_range(-reach, reach), 0, rng.randf_range(-reach, reach))
		if clearings.any(func(at: Vector3): return center.distance_to(at) < 7.0):
			continue
		var green := Color("3c512d").lerp(Color("b4a259"), rng.randf())
		for j in 3:
			var yaw := rng.randf() * TAU
			var height := rng.randf_range(0.12, 0.3)
			var at := center + Vector3(0.11, height * 0.5, 0).rotated(Vector3.UP, yaw)
			_place(blades, at, Vector3(0.11, height, 0.035), green, yaw)
		if i % 13 == 0:
			var color: Color = flowers[rng.randi_range(0, flowers.size() - 1)]
			for j in 3:
				var height := rng.randf_range(0.16, 0.31)
				var at := center + Vector3(0.16, 0, 0).rotated(Vector3.UP, j * TAU / 3.0)
				_place(cube, at + Vector3.UP * height * 0.5, Vector3(0.025, height, 0.025), green)
				_place(gem, at + Vector3.UP * height, Vector3(0.16, 0.12, 0.16), color, j * 0.5)

func _scatter(center: Vector3) -> void:
	for i in 84:
		var yaw := rng.randf() * TAU
		var radius := rng.randf_range(1.65, 5.8)
		var at := center + Vector3(0, 0.006, radius).rotated(Vector3.UP, yaw)
		var sand := Color("504334").lerp(Color("ae936e"), rng.randf())
		var width := rng.randf_range(0.07, 0.21)
		_place(round_part, at, Vector3(width, width * 0.29, width * 0.7), sand, yaw)

func _boundary(edge: float) -> void:
	var rail := Color("85654a")
	var wood := Color("544333")
	var sections := ceili(edge * 2 / 3.3)
	var span := edge * 2 / sections
	for side in 4:
		var yaw := side * PI / 2.0
		for i in sections:
			var post := Vector3(i * span - edge, 0, edge).rotated(Vector3.UP, yaw)
			var height := rng.randf_range(0.98, 1.27)
			_place(pole, post + Vector3.UP * height * 0.5, Vector3(0.21, height, 0.21), wood)
			_place(cone, post + Vector3.UP * (height + 0.05), Vector3(0.221, 0.11, 0.221), rail)
			var mid := post + Vector3.RIGHT.rotated(Vector3.UP, yaw) * span * 0.5
			for y in [0.36, 0.85]:
				var timber := rail.lerp(wood, rng.randf() * 0.72)
				_place(cube, mid + Vector3.UP * (y + rng.randf_range(-0.06, 0.06)), Vector3(span, 0.13, 0.1), timber, yaw)
		for i in ceili(edge * 1.15):
			var trunk := Vector3(rng.randf_range(-edge - 5, edge + 5), 0, edge + rng.randf_range(5.6, 14))
			trunk = trunk.rotated(Vector3.UP, yaw)
			var height := rng.randf_range(3.5, 8.5)
			_place(pole, trunk + Vector3.UP * height * 0.2, Vector3(0.46, height * 0.4, 0.46), wood)
			var needles := Color("243b32").lerp(Color("53623e"), rng.randf())
			for tier in 3:
				var width := height * (0.57 - 0.09 * tier)
				var mid := trunk + Vector3.UP * height * (0.39 + tier * 0.2)
				var tint := needles.lerp(Color("969154"), tier * 0.145)
				_place(cone, mid, Vector3(width, height * 0.47, width), tint, tier * 0.5)
			var stone := trunk - Vector3(0, 0, 2.0).rotated(Vector3.UP, yaw)
			var size := rng.randf_range(0.52, 2.6)
			_place(round_part, stone, Vector3(size * 1.3, size, size), Color("666257"), rng.randf() * TAU)

func _hills(limit: float) -> void:
	var count := maxi(26, ceili(limit * 0.5))
	for i in count:
		var height := rng.randf_range(8, 21)
		var width := rng.randf_range(28, 46)
		var radial := Vector3.BACK.rotated(Vector3.UP, i * TAU / count)
		var center := radial * ((limit + rng.randf_range(27, 41)) / maxf(absf(radial.x), absf(radial.z)))
		center.y = height * 0.5 - 1
		var color := Color("424d4d").lerp(Color("817d70"), rng.randf())
		_place(cone, center, Vector3(width, height, width), color, i * 0.5)
		if height > 14.0:
			var cap := rng.randf_range(0.17, 0.32)
			var summit := center + Vector3.UP * height * (1.0 - cap) * 0.5
			_place(cone, summit, Vector3(width * 1.06, height, width * 1.06) * cap, Color("ccc8b6"), i * 0.5)
