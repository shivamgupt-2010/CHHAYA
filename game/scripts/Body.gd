extends Node3D

const TEX := preload("res://scripts/Tex.gd")
# CHHAYA — Aarav's body.
# A complete procedural humanoid: pelvis, torso, chest, shoulders, arms, hands
# with fingers, thighs, shins, feet, neck, head, hair, clothing and the torch.
# The head is hidden in first person; everything else is real geometry, so it
# casts shadows and is fully visible when the player looks down.

const HIP_Y := 0.985

var hips: Node3D
var spine: Node3D
var chest: Node3D
var neck: Node3D
var head: Node3D
var shoulder_l: Node3D
var shoulder_r: Node3D
var elbow_l: Node3D
var elbow_r: Node3D
var thigh_l: Node3D
var thigh_r: Node3D
var knee_l: Node3D
var knee_r: Node3D

var torch_light: SpotLight3D
var torch_glow: OmniLight3D
var torch_flame: MeshInstance3D
var torch_flame_root: Node3D
var torch_root: Node3D
var hand_r: Node3D

var phase := 0.0
var amp := 0.0
var t := 0.0
var lit := true

var skin: StandardMaterial3D
var shirt: StandardMaterial3D
var jeans: StandardMaterial3D
var shoe: StandardMaterial3D
var hair: StandardMaterial3D
var leather: StandardMaterial3D
var metal: StandardMaterial3D
var nylon: StandardMaterial3D
var flame_mat: StandardMaterial3D


func _ready() -> void:
	_materials()
	_build()


# ------------------------------------------------------------------ materials

func _matset(d: Dictionary, col: Color, rough: float, uv: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = d["a"]
	m.normal_enabled = true
	m.normal_texture = d["n"]
	m.normal_scale = 0.8
	m.roughness = rough
	m.roughness_texture = d["r"]
	var s: float = uv
	m.uv1_scale = Vector3(s, s, s)
	return m


func _materials() -> void:
	var cloth_d: Dictionary = TEX.cloth()
	var jeans_d: Dictionary = TEX.cloth()
	var leather_d: Dictionary = TEX.wood()
	var metal_d: Dictionary = TEX.iron()

	skin = StandardMaterial3D.new()
	skin.albedo_color = Color(0.415, 0.285, 0.215)
	skin.roughness = 0.72
	skin.rim_enabled = true
	skin.rim = 0.25

	shirt = _matset(cloth_d, Color(0.278, 0.286, 0.262), 0.92, 6.0)
	jeans = _matset(jeans_d, Color(0.160, 0.175, 0.205), 0.90, 5.0)
	shoe = _matset(jeans_d, Color(0.075, 0.070, 0.066), 0.66, 4.0)
	nylon = _matset(cloth_d, Color(0.110, 0.115, 0.120), 0.85, 8.0)
	leather = _matset(leather_d, Color(0.235, 0.168, 0.115), 0.58, 4.0)
	metal = _matset(metal_d, Color(0.30, 0.30, 0.32), 0.35, 4.0)

	hair = StandardMaterial3D.new()
	hair.albedo_color = Color(0.045, 0.035, 0.030)
	hair.roughness = 0.55

	flame_mat = StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(1.0, 0.62, 0.24)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.55, 0.16)
	flame_mat.emission_energy_multiplier = 1.1
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.albedo_color.a = 0.80


# ------------------------------------------------------------------ helpers

func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	m.position = pos
	m.rotation_degrees = rot_deg
	m.scale = scl
	m.layers = 1 | 4
	parent.add_child(m)
	return m


func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return s


func _cyl(top: float, bottom: float, h: float, seg: int = 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


func _boxs(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n


func _limb(parent: Node3D, length: float, r_top: float, r_bot: float, mat: Material) -> void:
	_mi(parent, _cyl(r_top, r_bot, length), mat, Vector3(0, -length * 0.5, 0))
	_mi(parent, _sph(r_top), mat, Vector3.ZERO)
	_mi(parent, _sph(r_bot), mat, Vector3(0, -length, 0))


# ------------------------------------------------------------------ build

func _build() -> void:
	hips = Node3D.new()
	hips.position = Vector3(0, HIP_Y, 0)
	add_child(hips)

	# pelvis + belt
	_mi(hips, _sph(0.155), jeans, Vector3(0, 0.01, 0), Vector3.ZERO, Vector3(1.0, 0.95, 0.80))
	_mi(hips, _cyl(0.158, 0.163, 0.075), leather, Vector3(0, 0.115, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.82))
	_mi(hips, _boxs(0.055, 0.045, 0.02), metal, Vector3(0, 0.115, -0.128))

	spine = _pivot(hips, Vector3(0, 0.10, 0))
	chest = _pivot(spine, Vector3(0, 0.06, 0))

	# torso: shirt, tapered and flattened front to back
	_mi(chest, _cyl(0.170, 0.132, 0.36), shirt, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.64))
	_mi(chest, _sph(0.132), shirt, Vector3(0, -0.02, 0), Vector3.ZERO, Vector3(1.0, 0.9, 0.66))
	# shirt hem hangs over the belt
	_mi(chest, _cyl(0.150, 0.158, 0.09), shirt, Vector3(0, -0.03, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.72))

	# open overshirt front edges
	_mi(chest, _boxs(0.050, 0.32, 0.024), shirt, Vector3(-0.074, 0.15, -0.094), Vector3(0, 8, 0))
	_mi(chest, _boxs(0.050, 0.32, 0.024), shirt, Vector3(0.074, 0.15, -0.094), Vector3(0, -8, 0))

	# backpack straps on the chest
	_mi(chest, _boxs(0.040, 0.30, 0.016), nylon, Vector3(-0.100, 0.19, -0.100), Vector3(-6, 12, 0))
	_mi(chest, _boxs(0.040, 0.30, 0.016), nylon, Vector3(0.100, 0.19, -0.100), Vector3(-6, -12, 0))
	_mi(chest, _cyl(0.011, 0.011, 0.09), metal, Vector3(-0.066, 0.05, -0.106), Vector3(0, 0, 78))

	# collar
	_mi(chest, _cyl(0.056, 0.070, 0.05), shirt, Vector3(0, 0.352, 0))

	# neck
	neck = _pivot(chest, Vector3(0, 0.362, 0))
	_mi(neck, _cyl(0.050, 0.058, 0.10), skin, Vector3(0, 0.045, 0))
	_mi(neck, _sph(0.050), skin, Vector3(0, 0.095, 0))

	# head (hidden in first person)
	head = _pivot(neck, Vector3(0, 0.105, 0))
	_mi(head, _sph(0.096), skin, Vector3(0, 0.075, 0), Vector3.ZERO, Vector3(0.94, 1.06, 1.00))
	_mi(head, _boxs(0.115, 0.085, 0.10), skin, Vector3(0, 0.028, -0.012))
	_mi(head, _sph(0.042), skin, Vector3(-0.092, 0.075, 0), Vector3.ZERO, Vector3(0.5, 1.2, 0.9))
	_mi(head, _sph(0.042), skin, Vector3(0.092, 0.075, 0), Vector3.ZERO, Vector3(0.5, 1.2, 0.9))
	_mi(head, _sph(0.100), hair, Vector3(0, 0.088, 0.010), Vector3.ZERO, Vector3(0.96, 0.92, 1.02))
	_mi(head, _sph(0.070), hair, Vector3(0, 0.120, 0.052), Vector3.ZERO, Vector3(1.1, 0.55, 0.9))
	head.visible = false

	# ---- arms
	shoulder_l = _pivot(chest, Vector3(-0.176, 0.315, 0))
	_mi(shoulder_l, _sph(0.082), shirt, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.95, 0.95))
	_limb(shoulder_l, 0.295, 0.060, 0.046, shirt)
	elbow_l = _pivot(shoulder_l, Vector3(0, -0.295, 0))
	elbow_l.rotation_degrees = Vector3(0, 0, 0)
	_mi(elbow_l, _sph(0.052), skin, Vector3.ZERO)
	_mi(elbow_l, _cyl(0.056, 0.053, 0.05), shirt, Vector3(0, -0.028, 0))
	_limb(elbow_l, 0.245, 0.044, 0.033, skin)
	_hand(elbow_l, Vector3(0, -0.245, 0), false)

	shoulder_r = _pivot(chest, Vector3(0.176, 0.315, 0))
	_mi(shoulder_r, _sph(0.082), shirt, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.95, 0.95))
	_limb(shoulder_r, 0.295, 0.060, 0.046, shirt)
	elbow_r = _pivot(shoulder_r, Vector3(0, -0.295, 0))
	_mi(elbow_r, _sph(0.052), skin, Vector3.ZERO)
	_mi(elbow_r, _cyl(0.056, 0.053, 0.05), shirt, Vector3(0, -0.028, 0))
	_limb(elbow_r, 0.245, 0.044, 0.033, skin)
	hand_r = _hand(elbow_r, Vector3(0, -0.245, 0), true)

	# watch on the left wrist
	_mi(elbow_l, _cyl(0.050, 0.050, 0.022), metal, Vector3(0, -0.188, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.85))

	# ---- torch. It hangs from the hand but stays upright: parenting it to the
	# forearm made it point straight at the camera whenever the elbow bent.
	torch_root = Node3D.new()
	add_child(torch_root)
	_mi(torch_root, _cyl(0.021, 0.024, 0.30), leather, Vector3(0, 0.13, 0))
	_mi(torch_root, _cyl(0.030, 0.030, 0.032), leather, Vector3(0, 0.292, 0))
	_mi(torch_root, _cyl(0.027, 0.022, 0.05), leather, Vector3(0, -0.015, 0))
	torch_flame_root = Node3D.new()
	torch_root.add_child(torch_flame_root)
	torch_flame = _mi(torch_flame_root, _sph(0.020), flame_mat, Vector3(0, 0.335, 0), Vector3.ZERO, Vector3(0.75, 0.75, 1.75))
	_mi(torch_flame_root, _sph(0.015), flame_mat, Vector3(0, 0.360, 0), Vector3.ZERO, Vector3(0.70, 1.30, 0.70))

	torch_light = SpotLight3D.new()
	torch_light.position = Vector3(0, 0.35, 0)
	# shine down the path ahead, not into the player's face
	torch_light.rotation_degrees = Vector3(-62, 0, 0)
	torch_light.light_color = Color(1.0, 0.86, 0.66)
	torch_light.light_energy = 2.6
	torch_light.spot_range = 26.0
	torch_light.spot_angle = 38.0
	torch_light.spot_angle_attenuation = 0.55
	torch_light.spot_attenuation = 1.15
	torch_light.shadow_enabled = true
	torch_light.shadow_bias = 0.03
	torch_light.shadow_normal_bias = 1.4
	torch_root.add_child(torch_light)

	torch_glow = OmniLight3D.new()
	torch_glow.position = Vector3(0, 0.34, 0)
	torch_glow.light_color = Color(1.0, 0.65, 0.32)
	torch_glow.light_energy = 0.55
	torch_glow.omni_range = 2.6
	torch_root.add_child(torch_glow)

	# ---- legs
	thigh_l = _pivot(hips, Vector3(-0.105, -0.02, 0))
	_limb(thigh_l, 0.435, 0.098, 0.072, jeans)
	knee_l = _pivot(thigh_l, Vector3(0, -0.435, 0))
	_limb(knee_l, 0.405, 0.070, 0.047, jeans)
	_mi(knee_l, _cyl(0.072, 0.076, 0.055), jeans, Vector3(0, -0.375, 0))
	_mi(knee_l, _boxs(0.098, 0.072, 0.26), shoe, Vector3(0, -0.442, -0.055))
	_mi(knee_l, _boxs(0.104, 0.030, 0.27), shoe, Vector3(0, -0.472, -0.055))

	thigh_r = _pivot(hips, Vector3(0.105, -0.02, 0))
	_limb(thigh_r, 0.435, 0.098, 0.072, jeans)
	knee_r = _pivot(thigh_r, Vector3(0, -0.435, 0))
	_limb(knee_r, 0.405, 0.070, 0.047, jeans)
	_mi(knee_r, _cyl(0.072, 0.076, 0.055), jeans, Vector3(0, -0.375, 0))
	_mi(knee_r, _boxs(0.098, 0.072, 0.26), shoe, Vector3(0, -0.442, -0.055))
	_mi(knee_r, _boxs(0.104, 0.030, 0.27), shoe, Vector3(0, -0.472, -0.055))


func _hand(parent: Node3D, pos: Vector3, grip: bool) -> Node3D:
	var h := _pivot(parent, pos)
	_mi(h, _boxs(0.076, 0.092, 0.032), skin, Vector3(0, -0.042, 0), Vector3.ZERO, Vector3(1.0, 1.0, 0.9))
	_mi(h, _sph(0.040), skin, Vector3(0, -0.086, 0), Vector3.ZERO, Vector3(0.95, 0.72, 0.9))
	if grip:
		# fingers wrap around a handle running along the forearm
		for i in range(4):
			var fy: float = -0.058 - float(i) * 0.026
			var f := _mi(h, _cyl(0.0102, 0.0094, 0.072), skin, Vector3(0.006, fy, -0.016))
			f.rotation_degrees = Vector3(0, 0, 82)
		var th := _mi(h, _cyl(0.0125, 0.0105, 0.062), skin, Vector3(-0.032, -0.048, -0.012))
		th.rotation_degrees = Vector3(0, 0, 42)
	else:
		for i in range(4):
			var fx2: float = -0.027 + float(i) * 0.018
			var l: float = 0.070 if i < 2 else 0.060
			_mi(h, _cyl(0.0102, 0.0088, l), skin, Vector3(fx2, -0.126, 0))
		var th2 := _mi(h, _cyl(0.0125, 0.0105, 0.060), skin, Vector3(-0.042, -0.070, -0.008))
		th2.rotation_degrees = Vector3(0, 0, 34)
	return h


# ------------------------------------------------------------------ animation

func animate(dt: float, hspeed: float, crouch: float, pitch: float) -> void:
	t += dt
	var moving: float = clampf(hspeed / 2.4, 0.0, 1.6)
	amp = move_toward(amp, moving, dt * 6.0)
	if hspeed > 0.12:
		phase += dt * (4.1 + hspeed * 1.65)
	var s: float = sin(phase)
	var c: float = cos(phase)
	var gait: float = clampf(amp, 0.0, 1.2)

	# hips: height, sway, rotation
	hips.position = Vector3(0, HIP_Y - crouch * 0.40 + absf(s) * 0.021 * gait, 0)
	hips.rotation.y = -s * 0.055 * gait
	hips.rotation.z = s * 0.018 * gait

	# spine leans with crouch and a little with speed
	spine.rotation.x = crouch * 0.36 + 0.012 + gait * 0.03
	spine.rotation.y = s * 0.05 * gait

	# legs
	var swing: float = 0.47 * gait
	thigh_l.rotation.x = s * swing - crouch * 0.62
	thigh_r.rotation.x = -s * swing - crouch * 0.62
	knee_l.rotation.x = maxf(0.0, -c) * 0.98 * clampf(amp, 0.0, 1.0) + crouch * 1.30
	knee_r.rotation.x = maxf(0.0, c) * 0.98 * clampf(amp, 0.0, 1.0) + crouch * 1.30

	# right arm carries the torch; it follows the head a little
	shoulder_r.rotation.x = 0.30 + pitch * 0.22 - s * 0.02 * gait
	shoulder_r.rotation.z = 0.40
	elbow_r.rotation.x = 1.42 - pitch * 0.10
	elbow_r.rotation.y = 0.0

	# left arm swings, and reaches forward when looking down
	shoulder_l.rotation.x = 0.26 - s * 0.26 * gait + pitch * 0.30
	shoulder_l.rotation.z = -0.10
	elbow_l.rotation.x = 0.62 + maxf(0.0, s) * 0.16 * gait
	elbow_l.rotation.y = 0.10

	# breathing
	var br: float = sin(t * 1.65) * 0.5 + 0.5
	chest.scale = Vector3(1.0 + br * 0.006, 1.0 + br * 0.011, 1.0 + br * 0.004)
	chest.position.x = sin(t * 0.7) * 0.004

	# the torch rides with the fist but is never rotated by the arm
	if torch_root != null and hand_r != null:
		torch_root.position = to_local(hand_r.global_position) + Vector3(0.0, -0.055, 0.0)

	# head bobs against the camera so the neck never feels welded
	neck.rotation.x = -pitch * 0.18 + c * 0.012 * gait


func _process(delta: float) -> void:
	if torch_light == null:
		return
	var flick: float = sin(t * 12.7) * 0.05 + sin(t * 27.3 + 1.7) * 0.03 + sin(t * 5.1) * 0.02
	torch_light.light_energy = (2.6 + flick * 2.6) if lit else 0.0
	torch_glow.light_energy = (0.55 + flick * 0.6) if lit else 0.0
	torch_flame_root.visible = lit
	if lit:
		torch_flame.scale = Vector3(0.85, 0.85 + sin(t * 9.0) * 0.05, 1.7 + sin(t * 7.0) * 0.12)


func set_torch(on: bool) -> void:
	lit = on
	if torch_flame_root != null:
		torch_flame_root.visible = on
