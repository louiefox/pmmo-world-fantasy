extends "res://game/block_model.gd"

const Items := preload("res://game/items.gd")
const HUMAN = preload("res://game/actors/human.gd")
const CLOAK := preload("res://worlds/campsite/client/actors/cloak.gd")
const STEEL := Color("929fa5")
const IRON := Color("505c65")
const EDGE := Color("cdd3ce")
const LEATHER := Color("895737")
const DARK := Color("493429")
const CANVAS := Color("6c724c")
const STOCK := Vector3(0, 0.095, 0.27)
const MUZZLE := Vector3(0, STOCK.y, -0.625)

static var helm := _contour(12, [
	Vector4(-0.076, 0.367, 0.369, 0), Vector4(0.002, 0.362, 0.368, 0),
	Vector4(0.067, 0.31, 0.323, 0), Vector4(0.111, 0.208, 0.248, 0.013),
	Vector4(0.139, 0.074, 0.117, 0.018)])
static var breastplate := _contour(10, [
	Vector4(-0.158, 0.36, 0.27, 0), Vector4(-0.113, 0.422, 0.326, -0.009),
	Vector4(-0.028, 0.496, 0.371, -0.013), Vector4(0.042, 0.515, 0.349, -0.009),
	Vector4(0.112, 0.465, 0.298, 0), Vector4(0.155, 0.269, 0.241, 0)])
static var pauldron := _profile(10, [
	Vector2(-0.5, 1), Vector2(-0.23, 0.987), Vector2(0.18, 0.866),
	Vector2(0.417, 0.612), Vector2(0.5, 0.34)])
static var blade := _profile(4, [
	Vector2(-0.5, 1), Vector2(0.33, 0.77), Vector2(0.5, 0)])
# Along the stock from the tube to the butt, with a raised comb and flared heel.
static var stock_blank := _contour(8, [
	Vector4(0.091, 0.049, 0.05, 0), Vector4(0.119, 0.068, 0.066, -0.002),
	Vector4(0.187, 0.072, 0.068, -0.003), Vector4(0.221, 0.067, 0.09, 0.012),
	Vector4(0.25, 0.071, 0.141, 0.041)])

var worn: Dictionary = {}
var weapon_data: Dictionary = {}
var mounts: Dictionary = {}
var steel := _paint(STEEL, true)
var iron := _paint(IRON)
var edge := _paint(EDGE)
var slate := _paint(Color("687884"))
var leather := _paint(LEATHER, true)
var dark := _paint(DARK)
var lining := _paint(Color("393b34"))
var red := _paint(CLOAK.CRIMSON, true)
var canvas := _paint(CANVAS, true)
var roll := _paint(Color("cbb995"))
var wood := _paint(Color("a46d44"))

func sync(gear: Dictionary) -> void:
	if worn == gear:
		return
	var model = get_parent()
	weapon_data = Items.catalog.get(gear.get("main", ""), {})
	model.dress(gear)
	for slot in worn:
		if worn[slot] != gear.get(slot):
			for part in mounts[slot]:
				part.queue_free()
			mounts.erase(slot)
	for slot in gear:
		if gear[slot] != worn.get(slot):
			mounts[slot] = build_item(slot, Items.catalog[gear[slot]].model)
	worn = gear

func _mount(parts: Array[Node3D], parent: Node3D, offset := Vector3.ZERO) -> Node3D:
	var root := Node3D.new()
	parent.add_child(root)
	root.position = offset
	parts.append(root)
	return root

func build_item(slot: String, visual: String) -> Array[Node3D]:
	var parts: Array[Node3D] = []
	var model = get_parent()
	if Items.models.has(visual):
		var mount: Node3D = model.weapon if slot == "main" else (model.head if slot == "helmet" else model.body)
		build_parts(_mount(parts, mount), Items.models[visual])
		return parts
	match slot:
		"main":
			_weapon(_mount(parts, model.weapon), visual)
		"helmet":
			_helmet(_mount(parts, model.head))
		"chestplate":
			_chest(_mount(parts, model.body))
			for arm in model.arms:
				var sleeve := _mount(parts, arm)
				_part(sleeve, HUMAN.upper_arm, Vector3(0, -0.12, 0), Vector3(0.177, 0.414, 0.195), lining)
				_part(sleeve, pole, Vector3(0, -0.267, 0), Vector3(0.154, 0.055, 0.178), iron)
		"shoulders":
			for i in 2:
				var pad := _mount(parts, model.arms[i])
				pad.rotation.z = -0.15 if i == 0 else 0.15
				_part(pad, taper, Vector3(0, -0.12, 0), Vector3(0.225, 0.128, 0.258), iron)
				_part(pad, pauldron, Vector3(0, -0.076, 0), Vector3(0.238, 0.123, 0.284), steel)
				_part(pad, pauldron, Vector3.ZERO, Vector3(0.266, 0.21, 0.31), steel if i == 0 else slate)
				var side := -1.0 if i == 0 else 1.0
				_part(pad, pole, Vector3(side * 0.133, -0.055, 0), Vector3(0.039, 0.018, 0.039), iron).rotation.z = PI / 2
				_part(pad, pole, Vector3(side * 0.145, -0.055, 0), Vector3(0.019, 0.01, 0.019), edge).rotation.z = PI / 2
		"gloves":
			for i in 2:
				var cuff := _mount(parts, model.elbows[i])
				_part(cuff, HUMAN.forearm, Vector3(0, -0.123, 0), Vector3(0.151, 0.313, 0.159), dark)
				_part(cuff, taper, Vector3(0, -0.14, 0), Vector3(0.165, 0.206, 0.18), steel)
				_part(cuff, pole, Vector3(0, -0.208, 0), Vector3(0.148, 0.042, 0.162), leather if i == 0 else roll).rotation.z = 0.09
				var glove := _mount(parts, model.elbows[i], HUMAN.GRIP)
				glove.rotation.x = -HUMAN.ELBOW_ANGLE
				_part(glove, plate, Vector3.ZERO, Vector3(0.129, 0.164, 0.15), leather)
				_part(glove, plate, Vector3(0.049 if i == 0 else -0.049, 0, -0.045), Vector3(0.062, 0.092, 0.081), dark)
				_part(glove, plate, Vector3(-0.054 if i == 0 else 0.054, 0, 0), Vector3(0.052, 0.116, 0.141), steel)
		"leggings":
			var hips := _mount(parts, model.body)
			_part(hips, plate, Vector3.ZERO, Vector3(0.406, 0.218, 0.295), lining)
			_part(hips, pole, Vector3(0, 0.076, 0), Vector3(0.414, 0.066, 0.301), dark)
			_box(hips, Vector3(0, 0.076, -0.155), Vector3(0.087, 0.051, 0.018), steel)
			for i in 2:
				var thigh := _mount(parts, model.thighs[i])
				_part(thigh, HUMAN.thigh_mesh, Vector3.ZERO, Vector3(0.197, HUMAN.LEG, 0.219), lining)
				_part(thigh, taper, Vector3(0, 0.019, -0.01), Vector3(0.21, 0.288, 0.244), steel)
				_part(thigh, pole, Vector3(0, -0.096, -0.005), Vector3(0.182, 0.04, 0.214), leather)
				var knee := _mount(parts, model.knees[i])
				_part(knee, round_part, Vector3.ZERO, Vector3(0.159, 0.19, 0.175), lining)
				_part(knee, plate, Vector3(0, 0, -0.052), Vector3(0.192, 0.178, 0.16), slate if i == 0 else steel)
		"boots":
			for i in 2:
				var boot := _mount(parts, model.shins[i])
				_part(boot, HUMAN.calf, Vector3.ZERO, Vector3(1.21, HUMAN.LEG, 1.18), dark)
				_part(boot, taper, Vector3(0, -0.023, -0.021), Vector3(0.183, 0.346, 0.192), steel)
				_part(boot, pole, Vector3(0, 0.131, 0.003), Vector3(0.192, 0.057, 0.209), iron)
				_part(boot, pole, Vector3(0, -0.095, -0.021), Vector3(0.172, 0.046, 0.18), dark).rotation.z = 0.12
				var shoe := _mount(parts, model.feet[i])
				_part(shoe, HUMAN.foot, Vector3.ZERO, Vector3(1.32, 1, 1.2), dark)
				_part(shoe, plate, Vector3(0, -0.021, -0.135), Vector3(0.185, 0.097, 0.168), steel)
				_part(shoe, plate, Vector3(0, 0.007, -0.066), Vector3(0.179, 0.122, 0.122), iron)
		"backpack":
			_backpack(_mount(parts, model.body), visual == "large_pack")
		"cloak":
			var collar := _mount(parts, model.body)
			_part(collar, plate, Vector3(0, 0.52, 0.023), Vector3(0.456, 0.104, 0.41), red)
			_part(collar, pole, Vector3(0, 0.509, -0.188), Vector3(0.064, 0.025, 0.064), iron).rotation.x = PI / 2
			collar.add_child(CLOAK.new())
	return parts

func _helmet(root: Node3D) -> void:
	_part(root, helm, Vector3(0, 0.139, 0), Vector3.ONE, steel)
	_part(root, pole, Vector3(0, 0.075, 0), Vector3(0.38, 0.035, 0.388), iron)
	_part(root, plate, Vector3(0, 0.182, 0.006), Vector3(0.036, 0.223, 0.336), iron)
	_part(root, plate, Vector3(0, 0.004, -0.194), Vector3(0.037, 0.166, 0.028), steel)
	_part(root, plate, Vector3(0, -0.012, 0.12), Vector3(0.336, 0.244, 0.15), iron)
	_part(root, pole, Vector3(0, 0.115, 0), Vector3(0.383, 0.048, 0.39), dark)
	_box(root, Vector3(-0.022, 0.113, 0.198), Vector3(0.094, 0.059, 0.014), slate).rotation.z = -0.08
	for side in [-1.0, 1.0]:
		_part(root, pole, Vector3(-0.022 + side * 0.03, 0.113, 0.207), Vector3(0.015, 0.01, 0.015), edge).rotation.x = PI / 2
		var cheek := _part(root, taper, Vector3(side * 0.145, -0.031, -0.041), Vector3(0.094, 0.234, 0.232), steel)
		cheek.rotation = Vector3(0.23, -side * 0.22, side * 0.19)

func _chest(root: Node3D) -> void:
	_part(root, pole, Vector3(0, 0.157, 0), Vector3(0.389, 0.214, 0.278), lining)
	for i in 3:
		var band := _part(root, taper, Vector3(0, 0.111 + i * 0.059, 0), Vector3(0.47 - i * 0.017, 0.119, 0.346), iron if i == 0 else steel)
		band.rotation.x = PI
	_part(root, breastplate, Vector3(0, 0.385, 0), Vector3.ONE, steel)
	_part(root, taper, Vector3(0, 0.517, 0), Vector3(0.332, 0.091, 0.292), iron).rotation.x = PI
	# The two halves of the salvage strip follow the ridge of the breastplate.
	for side in [-1.0, 1.0]:
		var strap := _box(root, Vector3(side * 0.084, 0.385, -0.187), Vector3(0.17, 0.054, 0.018), dark)
		strap.rotation.y = -side * 0.24
		_part(root, pole, Vector3(side * 0.124, 0.385, -0.19), Vector3(0.022, 0.014, 0.022), edge).rotation.x = PI / 2
	_box(root, Vector3(0, 0.385, -0.213), Vector3(0.074, 0.078, 0.02), slate).rotation.z = -0.07

func _backpack(root: Node3D, large: bool) -> void:
	var cloth := canvas if large else leather
	var width := 0.415 if large else 0.344
	_part(root, plate, Vector3(0, 0.27, 0.344), Vector3(width, 0.442, 0.204), dark)
	_part(root, plate, Vector3(0, 0.27, 0.375), Vector3(width - 0.018, 0.431, 0.188), cloth)
	_part(root, plate, Vector3(0, 0.385, 0.445), Vector3(width, 0.174, 0.098), cloth)
	_part(root, plate, Vector3(0, 0.165, 0.447), Vector3(width * 0.76, 0.148, 0.095), cloth)
	var patch := Node3D.new()
	root.add_child(patch)
	patch.position = Vector3(-0.016, 0.382, 0.495)
	patch.rotation.z = -0.16
	_box(patch, Vector3.ZERO, Vector3(0.107, 0.072, 0.009), leather if large else canvas)
	for i in 4:
		_box(patch, Vector3(i * 0.023 - 0.034, 0.032, 0.006), Vector3(0.008, 0.024, 0.006), roll).rotation.z = -0.28
	for side in [-1.0, 1.0]:
		var x: float = width * 0.29 * side
		_box(root, Vector3(x, 0.307, 0.495), Vector3(0.041, 0.317, 0.022), dark)
		_box(root, Vector3(x, 0.274, 0.51), Vector3(0.055, 0.043, 0.018), slate if side < 0 else steel)
		_part(root, plate, Vector3(side * 0.164, 0.47, 0.086), Vector3(0.056, 0.088, 0.508), dark)
	if large:
		_part(root, plate, Vector3(0, 0.516, 0.357), Vector3(0.145, 0.54, 0.151), roll).rotation.z = PI / 2
		for x in [-0.143, 0.143]:
			_part(root, pole, Vector3(x, 0.516, 0.357), Vector3(0.155, 0.046, 0.164), dark).rotation.z = PI / 2

func _weapon(root: Node3D, visual: String) -> void:
	if visual == "rifle":
		_m4(root)
		return
	if visual == "axe":
		_part(root, pole, Vector3(0, 0, -0.33), Vector3(0.06, 0.99, 0.06), wood).rotation.x = PI / 2
		_part(root, pole, Vector3(0, 0, -0.573), Vector3(0.075, 0.092, 0.075), roll).rotation.x = PI / 2
		_part(root, pole, Vector3(0, 0, -0.552), Vector3(0.081, 0.023, 0.081), dark).rotation.x = 1.69
		_part(root, plate, Vector3(0, 0, 0.134), Vector3(0.081, 0.081, 0.065), iron)
		_part(root, plate, Vector3(0, 0, -0.694), Vector3(0.113, 0.26, 0.15), iron)
		_part(root, taper, Vector3(0, -0.163, -0.694), Vector3(0.087, 0.232, 0.31), steel).rotation.x = PI
		_part(root, plate, Vector3(0, -0.265, -0.694), Vector3(0.05, 0.052, 0.324), edge)
		return
	_part(root, pole, Vector3.ZERO, Vector3(0.059, 0.328, 0.059), dark).rotation.x = PI / 2
	for z in [0.093, 0.122, -0.091]:
		_part(root, pole, Vector3(0, 0, z), Vector3(0.067, 0.026, 0.067), roll).rotation.x = 1.68
	_part(root, plate, Vector3(0, 0, 0.164), Vector3(0.088, 0.108, 0.079), iron)
	_part(root, plate, Vector3(0, 0, -0.143), Vector3(0.081, 0.333, 0.059), steel)
	_part(root, blade, Vector3(0, 0, -0.574), Vector3(0.035, 0.856, 0.108), edge).rotation.x = -PI / 2
	_part(root, blade, Vector3(0, 0, -0.536), Vector3(0.046, 0.778, 0.066), steel).rotation.x = -PI / 2

func _m4(root: Node3D) -> void:
	var gunmetal := _paint(Color("38434b"))
	var black := _paint(Color("26292b"))
	# A carved stock with a tied canvas cheek pad.
	_part(root, pole, Vector3(0, STOCK.y, 0.115), Vector3(0.043, 0.22, 0.043), iron).rotation.x = PI / 2
	_part(root, stock_blank, Vector3(0, 0.093, 0), Vector3.ONE, wood).rotation.x = PI / 2
	_box(root, Vector3(0, 0.04, 0.182), Vector3(0.046, 0.031, 0.153), slate).rotation.x = 0.53
	_box(root, Vector3(0, 0.053, 0.26), Vector3(0.078, 0.151, 0.02), black)
	_part(root, pole, Vector3(0, 0.096, 0.156), Vector3(0.08, 0.06, 0.079), roll).rotation.x = PI / 2
	for z in [0.135, 0.177]:
		_part(root, pole, Vector3(0, 0.096, z), Vector3(0.085, 0.011, 0.084), dark).rotation.x = 1.63
	_part(root, pole, Vector3(0, 0.025, 0.239), Vector3(0.021, 0.078, 0.021), steel).rotation.z = PI / 2

	# Mismatched receiver halves and a riveted repair on the left.
	_box(root, Vector3(0, 0.102, -0.061), Vector3(0.076, 0.056, 0.233), gunmetal)
	_box(root, Vector3(0, 0.056, -0.059), Vector3(0.069, 0.039, 0.218), iron)
	_box(root, Vector3(0.039, 0.098, -0.065), Vector3(0.007, 0.027, 0.081), black)
	_box(root, Vector3(0.044, 0.093, -0.065), Vector3(0.006, 0.009, 0.067), steel)
	_box(root, Vector3(-0.039, 0.087, -0.068), Vector3(0.009, 0.047, 0.098), slate).rotation.x = -0.08
	for z in [-0.104, -0.033]:
		_part(root, pole, Vector3(-0.045, 0.087, z), Vector3(0.013, 0.008, 0.013), steel).rotation.z = PI / 2
	_part(root, pole, Vector3(0, 0.086, 0.022), Vector3(0.02, 0.086, 0.02), steel).rotation.z = PI / 2
	_box(root, Vector3(0, -0.011, 0.008), Vector3(0.05, 0.151, 0.057), dark).rotation.x = -0.28
	_box(root, Vector3(0, -0.059, 0.022), Vector3(0.055, 0.031, 0.063), black).rotation.x = -0.34
	_box(root, Vector3(0, -0.003, -0.051), Vector3(0.017, 0.011, 0.072), gunmetal)
	_box(root, Vector3(0, 0.02, -0.045), Vector3(0.012, 0.035, 0.011), steel).rotation.x = -0.24
	_box(root, Vector3(0, 0.023, -0.125), Vector3(0.07, 0.063, 0.091), iron)
	_box(root, Vector3(0, -0.041, -0.128), Vector3(0.054, 0.094, 0.078), gunmetal).rotation.x = 0.09
	_box(root, Vector3(0, -0.119, -0.146), Vector3(0.054, 0.084, 0.077), gunmetal).rotation.x = 0.34
	_box(root, Vector3(0, -0.159, -0.16), Vector3(0.06, 0.016, 0.086), steel).rotation.x = 0.34
	_box(root, Vector3(0, -0.114, -0.145), Vector3(0.059, 0.04, 0.084), canvas).rotation.x = 0.26
	_box(root, Vector3(0, -0.129, -0.151), Vector3(0.061, 0.012, 0.086), roll).rotation.x = 0.4

	# Carry handle and front sight.
	for z in [0.021, -0.098]:
		_box(root, Vector3(0, 0.15, z), Vector3(0.039, 0.057, 0.025), gunmetal).rotation.x = -0.31
	_box(root, Vector3(0, 0.178, -0.045), Vector3(0.044, 0.024, 0.158), iron)
	_box(root, Vector3(0, 0.199, 0.012), Vector3(0.046, 0.025, 0.033), gunmetal)
	_box(root, Vector3(0, 0.151, -0.423), Vector3(0.021, 0.118, 0.024), gunmetal)
	_box(root, Vector3(0, 0.15, -0.397), Vector3(0.019, 0.106, 0.019), iron).rotation.x = -0.55

	# Leather laces cross over the linen wrap between the two collars.
	_part(root, pole, Vector3(0, STOCK.y, -0.3), Vector3(0.068, 0.26, 0.068), black).rotation.x = PI / 2
	for side in [-1.0, 1.0]:
		_part(root, plate, Vector3(0, STOCK.y + side * 0.022, -0.3), Vector3(0.083, 0.236, 0.039), wood).rotation.x = PI / 2
	_part(root, pole, Vector3(0, STOCK.y, -0.193), Vector3(0.096, 0.033, 0.094), iron).rotation.x = PI / 2
	_part(root, pole, Vector3(0, STOCK.y, -0.396), Vector3(0.095, 0.027, 0.095), slate).rotation.x = PI / 2
	_part(root, pole, Vector3(0, STOCK.y, -0.315), Vector3(0.098, 0.062, 0.097), roll).rotation.x = PI / 2
	for side in [-1.0, 1.0]:
		var lace := _part(root, pole, Vector3(0, STOCK.y, -0.315), Vector3(0.103 + side * 0.002, 0.011, 0.098), dark)
		lace.rotation.x = PI / 2 + side * 0.41
	_part(root, pole, Vector3(0, STOCK.y, -0.508), Vector3(0.032, 0.196, 0.032), iron).rotation.x = PI / 2
	_part(root, pole, Vector3(0, STOCK.y, -0.563), Vector3(0.041, 0.019, 0.041), steel).rotation.x = PI / 2
	_part(root, pole, MUZZLE + Vector3.BACK * 0.029, Vector3(0.046, 0.058, 0.046), gunmetal).rotation.x = PI / 2
