extends "res://game/block_model.gd"

const COAT := Color("895438")
const MANE := Color("433027")
const STRIKE_DURATION := 0.4
const LOOT_REACH := 3.0
const FALLEN_HEIGHT := 0.36
const MAX_WOUNDS := 8
var bar := preload("res://game/ui/health_bar.gd").new(60, 62)
var mob_name := "Creature"
var visual := ""
var wound_surfaces: Array[MeshInstance3D] = []
var coat_materials: Array[ShaderMaterial] = []
var wound_count := 0
var body := Node3D.new()
var head := Node3D.new()
var legs: Array[Node3D] = []
var stumps: Array[Node3D] = []
var blood := _paint(Color("a51a30"))
var facing := INF
var injury_tick := -1
var missing_legs := 0
var limp := 0.0
var last_point := Vector3.INF
var phase := 0.0
var gait := 0.0
var idle := 0.0
var combat_focus: Node3D
var last_strike := -1
var strike_time := 0.0
var expires := 0
var empty := false

func _ready() -> void:
	idle = position.x
	rotation.y = atan2(position.x, position.z)
	add_child(bar)
	bar.nameplate.text = mob_name
	var coat := _paint(COAT, true)
	var mane := _paint(MANE, true)
	var black := _paint(Color("221b32"))
	var nose := _paint(Color("b77460"))
	var tusk := _paint(Color("dfcda5"))
	var glint := _glow(Color("fff8dc"))
	add_child(body)
	body.position.y = 0.55
	_part(body, round_part, Vector3(0, 0, 0.035), Vector3(0.69, 0.63, 1.07), coat)
	_part(body, round_part, Vector3(0, 0.085, -0.23), Vector3(0.745, 0.64, 0.64), coat)
	for i in 4:
		var at := Vector3(0, 0.373 - 0.035 * i, -0.39 + 0.16 * i)
		_part(body, cone, at, Vector3(0.255, 0.3, 0.31), mane).rotation.x = 0.93
	_part(body, taper, Vector3(0, 0.065, 0.533), Vector3(0.06, 0.22, 0.058), mane).rotation.x = 0.5
	_part(body, gem, Vector3(0, 0.15, 0.579), Vector3(0.106, 0.14, 0.095), mane)
	body.add_child(head)
	head.position = Vector3(0, 0.06, -0.45)
	_part(head, plate, Vector3(0, 0, -0.154), Vector3(0.575, 0.53, 0.495), coat)
	_part(head, taper, Vector3(0, -0.09, -0.423), Vector3(0.41, 0.29, 0.32), coat).rotation.x = PI * 0.5
	_part(head, plate, Vector3(0, -0.1, -0.583), Vector3(0.32, 0.215, 0.108), nose)
	for side in [-1.0, 1.0]:
		var ear := _part(head, cone, Vector3(side * 0.225, 0.257, -0.14), Vector3(0.206, 0.26, 0.145), coat)
		ear.rotation.z = -side * 0.54
		_part(head, cone, Vector3(side * 0.235, 0.267, -0.19), Vector3(0.121, 0.16, 0.055), mane).rotation.z = ear.rotation.z
		_part(head, round_part, Vector3(side * 0.165, 0.052, -0.38), Vector3(0.105, 0.117, 0.085), black)
		_part(head, gem, Vector3(side * 0.159, 0.066, -0.423), Vector3.ONE * 0.03, glint)
		_part(head, plate, Vector3(side * 0.166, 0.11, -0.377), Vector3(0.176, 0.055, 0.086), mane).rotation.z = side * 0.38
		_box(head, Vector3(side * 0.075, -0.1, -0.64), Vector3(0.045, 0.085, 0.013), black)
		_part(head, cone, Vector3(side * 0.2, -0.087, -0.512), Vector3(0.102, 0.225, 0.113), tusk).rotation.z = -side * 0.32
		for z in [-0.33, 0.33]:
			var leg := Node3D.new()
			body.add_child(leg)
			leg.position = Vector3(side * 0.21, -0.14, z)
			legs.append(leg)
			_part(leg, taper, Vector3(0, -0.135, 0), Vector3(0.185, 0.37, 0.215), mane)
			_part(leg, plate, Vector3(0, -0.35, -0.02), Vector3(0.167, 0.12, 0.204), black)
			var stump := _part(body, plate, leg.position + Vector3.DOWN * 0.035, Vector3(0.19, 0.11, 0.21), blood)
			stump.hide()
			stumps.append(stump)
	var models: Dictionary = preload("res://game/items.gd").models
	if models.has(visual):
		for anchor: Node3D in [body, head] + legs:
			for part in anchor.get_children():
				if part is MeshInstance3D and part not in stumps:
					part.hide()
		build_parts(body, models[visual], {"head": head, "leg0": legs[0], "leg1": legs[1],
			"leg2": legs[2], "leg3": legs[3]})
		return
	# Each rigid piece shares its parent's wound coordinates, including the rotated snout.
	for anchor: Node3D in [body, head]:
		for child in anchor.get_children():
			var part := child as MeshInstance3D
			if part == null or part.material_override not in [coat, nose]:
				continue
			var original := part.material_override as ShaderMaterial
			var paint := ShaderMaterial.new()
			paint.shader = preload("res://worlds/campsite/client/actors/slash.gdshader")
			paint.next_pass = original.next_pass
			paint.set_shader_parameter("tint", original.get_shader_parameter("tint"))
			paint.set_shader_parameter("part_to_anchor", part.transform)
			if original == coat:
				coat_materials.append(paint)
			part.material_override = paint
			wound_surfaces.append(part)

func aim_point(origin: Vector3, ray: Vector3, melee := true) -> Vector3:
	var nearest := Vector3.INF
	var target: Node3D
	for group: Node3D in [body, head] + legs:
		if not group.visible:
			continue
		var point := _aim_group(group, origin, ray)
		if origin.distance_squared_to(point) < origin.distance_squared_to(nearest):
			nearest = point
			target = group
	if melee and nearest.is_finite():
		var height := nearest.y - global_position.y
		var leg_hit := target != body and target != head
		if expires > 0:
			# The fallen boar's left and right legs now lie at different heights.
			if leg_hit:
				height = maxf(0.16, FALLEN_HEIGHT + target.position.x)
			else:
				height = clampf(height, 0.16, FALLEN_HEIGHT + (0.28 if target == head else 0.33))
		else:
			# A grazing snout can dip into the leg band, and a raised hoof can leave it.
			height = clampf(height, 0.16, 0.33) if leg_hit else clampf(height, 0.36, 0.84)
		nearest.y = global_position.y + height
	return nearest

func sync_injuries(yaw: float, mask: int, wounds: Array, tick: int, animate: bool) -> void:
	facing = yaw
	if not animate:
		rotation.y = yaw
	if missing_legs != mask:
		limp = 0.0
		for i in legs.size():
			var missing := (mask & (1 << i)) != 0
			if missing:
				limp -= signf(legs[i].position.x)
				if animate and legs[i].visible:
					_sever(legs[i], stumps[i])
			legs[i].visible = not missing
			stumps[i].visible = missing
		missing_legs = mask
	if wounds.size() != wound_count or (not wounds.is_empty() and int(wounds.back()[0]) > injury_tick):
		_sync_wounds(body, wounds, animate)
		_sync_wounds(head, wounds, animate)
		wound_count = wounds.size()
	injury_tick = tick

func _sync_wounds(anchor: Node3D, wounds: Array, animate: bool) -> void:
	var centers := PackedVector3Array()
	var axes := PackedVector3Array()
	var normals := PackedVector3Array()
	centers.resize(MAX_WOUNDS)
	axes.resize(MAX_WOUNDS)
	normals.resize(MAX_WOUNDS)
	var count := 0
	for wound in wounds:
		if (wound[1] == "head") != (anchor == head) or count >= MAX_WOUNDS:
			continue
		var point := Vector3(wound[2], wound[3], wound[4])
		var center_z := float(wound[5]) if wound.size() >= 8 else (-0.25 if anchor == head else 0.0)
		var center_y := 0.085 if anchor == body and center_z < 0 else 0.0
		var normal := (point - Vector3(0, center_y, center_z)).normalized()
		# A zero axis draws a round projectile impact instead of a blade cut.
		if wound.size() >= 8 and wound[6] != null:
			var yaw := float(wound[6])
			var slope := 0.35 * sin(float(wound[0]) * 0.31)
			var blade := Vector3(cos(yaw), slope, -sin(yaw))
			if wound[7]:
				blade = blade.rotated(Vector3.BACK, -PI * 0.5)
			var axis := blade.slide(normal)
			if axis.length_squared() < 0.01:
				axis = normal.cross(Vector3.UP)
			axes[count] = axis.normalized()
		else:
			axes[count] = Vector3.ZERO
		centers[count] = point
		normals[count] = normal
		count += 1
		if animate and int(wound[0]) > injury_tick:
			_spray_blood(anchor, anchor.to_global(point), anchor.global_basis * normal)
	for part in wound_surfaces:
		if part.get_parent() == anchor:
			var paint := part.material_override as ShaderMaterial
			paint.set_shader_parameter("cut_count", count)
			paint.set_shader_parameter("centers", centers)
			paint.set_shader_parameter("axes", axes)
			paint.set_shader_parameter("normals", normals)

func _sever(leg: Node3D, stump: Node3D) -> void:
	var out := body.global_basis * Vector3(signf(leg.position.x), -0.45, signf(leg.position.z) * 0.45)
	out.y = maxf(out.y, 0.0)
	_spray_blood(body, stump.global_position + out * 0.07, out, true)
	# Center the rigid body halfway down the leg and collide only with terrain.
	var fallen := RigidBody3D.new()
	fallen.top_level = true
	fallen.collision_layer = 0
	fallen.collision_mask = 2
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.18, 0.43, 0.21)
	collision.shape = shape
	fallen.add_child(collision)
	var piece := leg.duplicate() as Node3D
	fallen.add_child(piece)
	piece.transform = Transform3D(Basis.IDENTITY, Vector3.UP * 0.18)
	_part(piece, plate, Vector3.UP * 0.045, Vector3(0.15, 0.03, 0.18), blood)
	add_child(fallen)
	fallen.global_transform = leg.global_transform.translated_local(Vector3.DOWN * 0.18)
	fallen.linear_velocity = out * 1.8 + Vector3.UP * 2.1
	fallen.angular_velocity = out.cross(Vector3.UP) * 10.0 + Vector3.UP * 3.0
	var cleanup := fallen.create_tween()
	cleanup.tween_interval(7.0)
	cleanup.tween_property(piece, "scale", Vector3.ONE * 0.01, 0.4)
	cleanup.tween_callback(fallen.queue_free)

func update_combat(victim: Node3D, targeting_local: bool, strike: Variant, tick: int) -> void:
	combat_focus = victim
	bar.nameplate.self_modulate = Color("ff7966") if targeting_local else Color.WHITE
	if strike != null and int(strike) > last_strike:
		last_strike = int(strike)
		if tick - last_strike < 18:
			strike_time = STRIKE_DURATION

func update_health(hp: int, animate := true) -> void:
	if hp == bar.value:
		return
	if animate and hp < bar.value:
		Sfx.play_at(Sfx.HIT, body.global_position, -7.0)
		var flash := create_tween().set_parallel()
		for paint in coat_materials:
			paint.set_shader_parameter("tint", Color("ff9776"))
			flash.tween_property(paint, "shader_parameter/tint", COAT, 0.22)
	bar.value = hp

func become_corpse(expiry: int, animate: bool) -> void:
	expires = expiry
	combat_focus = null
	bar.hide()
	bar.nameplate.reparent(self, false)
	bar.nameplate.hide()
	if is_finite(facing):
		rotation.y = facing
	body.position.z = 0
	head.rotation.x = 0.0
	for leg in legs:
		leg.rotation.x = 0.0
	if animate:
		update_health(0)
		var fall := create_tween()
		fall.tween_property(body, "rotation:z", PI * 0.5, 0.24)
		fall.parallel().tween_property(body, "position:y", FALLEN_HEIGHT, 0.24)
	else:
		bar.value = 0
		body.rotation.z = PI * 0.5
		body.position.y = FALLEN_HEIGHT

func distance_to_looter(player: Vector3) -> float:
	return Vector2(player.x - position.x, player.z - position.z).length()

func show_loot_prompt(player: Vector3, active: bool, focused: bool, prompts: Array[Rect2]) -> void:
	var camera := get_viewport().get_camera_3d()
	var anchor := global_position + Vector3.UP * 0.98
	var distance := distance_to_looter(player)
	var label := bar.nameplate
	label.visible = active and distance <= 6.0 and not camera.is_position_behind(anchor)
	if not label.visible:
		return
	label.self_modulate = Color("ffd47a") if focused else Color("c1cada")
	var caption := mob_name
	if empty:
		caption += "  ·  Empty"
	elif distance > LOOT_REACH:
		caption += "  ·  Move closer"
	if label.text != caption:
		label.text = caption
		label.reset_size()
	var rect := Rect2((camera.unproject_position(anchor) - label.size * 0.5).round(), label.size)
	# Several kills can land on the same patch of ground.
	var index := 0
	while index < prompts.size():
		if rect.intersects(prompts[index]):
			rect.position.y = prompts[index].end.y + 3
			index = 0
		else:
			index += 1
	label.position = rect.position
	prompts.append(rect)

func _process(delta: float) -> void:
	if bar.value == 0:
		return
	bar.place(global_position + Vector3.UP * 1.17, 17.0)
	var travel := position - last_point
	last_point = position
	var walking := travel.is_finite() and travel.length() > 0.0001
	var fighting := is_instance_valid(combat_focus)
	var direction := combat_focus.global_position - global_position if fighting else travel
	if is_finite(facing):
		rotation.y = lerp_angle(rotation.y, facing, 1.0 - exp(-30.0 * delta))
	elif (fighting or (walking and strike_time <= 0.0)) and (direction.x != 0.0 or direction.z != 0.0):
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-15.0 * delta))
	if walking:
		phase += travel.length() * TAU / (1.1 if fighting else 0.72)
	gait = move_toward(gait, float(walking), 6.0 * delta)
	idle += delta
	strike_time = maxf(0.0, strike_time - delta)
	var lunge := sin(PI * sqrt(1.0 - strike_time / STRIKE_DURATION))
	body.position.z = -0.25 * lunge
	body.position.y = 0.55 + 0.022 * gait * absf(sin(phase)) + 0.045 * lunge
	body.rotation.z = limp * (0.09 + gait * 0.08 * sin(phase))
	if missing_legs != 0:
		body.position.y -= 0.04 + gait * 0.04 * maxf(0.0, sin(phase))
	var grazing := 0.0 if fighting else (1.0 - gait) * (0.22 + 0.22 * sin(idle * 2.8))
	head.rotation.x = -0.18 - grazing + 0.65 * lunge
	for i in legs.size():
		if legs[i].visible:
			legs[i].rotation.x = sin(phase) * gait * (0.44 if i == 0 or i == 3 else -0.44)
