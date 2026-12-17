extends "res://game/world/map_object.gd"

var flames: Array[MeshInstance3D] = []
var sparks: Array[MeshInstance3D] = []
var light := OmniLight3D.new()
var elapsed := 0.0
var cover_radius: float

func configure(site: Dictionary, prefab: Dictionary) -> void:
	super.configure(site, prefab)
	cover_radius = prefab.cover_radius
	clears_ground = true

func aim_point(origin: Vector3, target: Vector3) -> Vector3:
	var hit := Geometry3D.segment_intersects_sphere(origin, target, global_position, cover_radius)
	return target if hit.is_empty() else hit[0]

func _ready() -> void:
	var stones := [_paint(Color("393632")), _paint(Color("686359")), _paint(Color("94816a"))]
	for i in 16:
		var angle := i * TAU / 16.0
		var at := Vector3(0, 0.14, 1.22).rotated(Vector3.UP, angle)
		var stone := _part(self, round_part, at, Vector3(0.52, 0.43 + 0.05 * (i % 3), 0.45), stones[i % 3])
		stone.rotation = Vector3(0.1 * sin(i), angle + i * 0.4, 0.12 * cos(i))
	var bark := _paint(Color("39271e"))
	var cut := _paint(Color("96633d"))
	for i in 3:
		var log_pair := Node3D.new()
		add_child(log_pair)
		log_pair.rotation.y = i * PI / 3.0
		for side in [-1, 1]:
			var at := Vector3(0, 0.14 + 0.21 * i, side * 0.39)
			_part(log_pair, pole, at, Vector3(0.27, 1.76, 0.27), bark).rotation.z = PI / 2
			for end in [-1, 1]:
				_part(log_pair, pole, at + Vector3.RIGHT * end * 0.89, Vector3(0.21, 0.025, 0.21), cut).rotation.z = PI / 2

	var orange := _glow(Color("ff462a"))
	var gold := _glow(Color("ffab18"))
	var hot := _glow(Color("fff6a1"))
	var tongue := _profile(5, [Vector2(-0.5, 0.42), Vector2(-0.22, 1), Vector2(0.5, 0)])
	for i in 13:
		var flame := MeshInstance3D.new()
		flame.mesh = tongue
		var width := 0.78 if i < 6 else 0.56
		flame.scale = Vector3(width, 1, width)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.material_override = orange if i < 6 else (gold if i < 12 else hot)
		add_child(flame)
		flames.append(flame)
	for i in 18:
		var spark := _part(self, gem, Vector3.ZERO, Vector3.ONE, hot if i % 3 else gold)
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sparks.append(spark)
	add_child(light)
	light.position.y = 1.45
	light.light_color = Color("ff8b32")
	light.omni_range = 6.8
	light.omni_attenuation = 1.4
	_animate()

func _process(delta: float) -> void:
	elapsed += delta
	_animate()

func _animate() -> void:
	var pulse := sin(elapsed * 7.0) * 0.13 + sin(elapsed * 15.0) * 0.06
	light.light_energy = 4.0 + pulse * 3.0
	for i in flames.size():
		var flame := flames[i]
		var phase := elapsed * (6.0 + i % 4) + i * 2.4
		var height := 1.02 + 0.24 * sin(phase) + pulse
		var radius := 0.57
		if i >= 6:
			height += 0.45
			radius = 0.34
		if i == 12:
			height += 0.44
			radius = 0.0
		flame.scale.y = height
		flame.position = Vector3(0, 0.49 + height * 0.5, radius).rotated(Vector3.UP, i * TAU / 6.0 + i * 0.06)
		flame.rotation = Vector3(0.19 * cos(phase), i * 1.3, 0.18 * sin(phase))
	for i in sparks.size():
		var t := fposmod(elapsed * (0.42 + 0.06 * (i % 4)) + i * 0.618, 1.0)
		var spark := sparks[i]
		spark.position = Vector3(0, 0.93 + 2.8 * t, 0.38 + t * 0.48).rotated(Vector3.UP, i * 2.4 + t * 1.9)
		spark.position.x += t * t * 0.85
		spark.scale = Vector3(0.068, 0.136, 0.068) * (1.0 - t)
		spark.rotation.z = t * 7.0
