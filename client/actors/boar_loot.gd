extends "res://game/block_model.gd"

const BOAR := preload("res://worlds/campsite/client/actors/boar.gd")

func build_hide() -> void:
	var fur := _paint(BOAR.COAT, true)
	var mane := _paint(BOAR.MANE)
	var leather := _paint(Color("b18659"))
	var pelt := _contour(8, [
		Vector4(-0.43, 0.28, 0.052, 0.03), Vector4(-0.31, 0.58, 0.084, 0),
		Vector4(-0.09, 0.51, 0.11, 0.01), Vector4(0.19, 0.6, 0.13, 0),
		Vector4(0.31, 0.52, 0.09, 0.014), Vector4(0.44, 0.24, 0.06, 0.035)])
	_part(self, pelt, Vector3(0, -0.012, -0.022), Vector3(1.07, 1.04, 1), leather)
	_part(self, pelt, Vector3.ZERO, Vector3.ONE, fur)
	for side in [-1.0, 1.0]:
		for end in [-1.0, 1.0]:
			var limb := _part(self, taper, Vector3(side * 0.298, end * 0.3, 0.012),
				Vector3(0.19, 0.35, 0.074), fur)
			limb.rotation.z = -side * end * 0.88
		_part(self, gem, Vector3(side * 0.16, 0.17, 0.054),
			Vector3(0.09, 0.33, 0.04), leather).rotation.z = -side * 0.46
	for i in 4:
		var tuft := _part(self, gem, Vector3(0, 0.29 - i * 0.16, 0.072),
			Vector3(0.19 - i * 0.023, 0.36, 0.085), mane)
		tuft.rotation.x = -0.16

func build_meat() -> void:
	var bone := _paint(Color("d9c8a4"), true)
	var rind := _paint(Color("81352b"), true)
	var fat := _paint(Color("d6a27d"))
	var flesh := _paint(Color("ae4c3e"))
	_part(self, pole, Vector3(0.29, 0, 0), Vector3(0.092, 0.36, 0.092), bone).rotation.z = PI / 2
	for y in [-0.052, 0.052]:
		_part(self, round_part, Vector3(0.46, y, 0), Vector3(0.14, 0.14, 0.15), bone)
	var haunch := _profile(10, [
		Vector2(-0.5, 0.88), Vector2(-0.34, 1), Vector2(0.09, 0.91),
		Vector2(0.38, 0.56), Vector2(0.5, 0.35)])
	_part(self, haunch, Vector3(-0.08, 0, 0), Vector3(0.47, 0.64, 0.48), rind).rotation.z = -PI / 2
	_part(self, pole, Vector3(-0.4, 0, 0), Vector3(0.41, 0.035, 0.42), fat).rotation.z = PI / 2
	_part(self, pole, Vector3(-0.42, 0, 0), Vector3(0.35, 0.018, 0.36), flesh).rotation.z = PI / 2
	_part(self, pole, Vector3(-0.43, -0.025, 0), Vector3(0.095, 0.02, 0.095), bone).rotation.z = PI / 2
