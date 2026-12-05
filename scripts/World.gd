extends Node3D

const TEX := preload("res://scripts/Tex.gd")
# CHHAYA — Shaniwar Wada, night before the festival.
# Built entirely from code: gatehouse with bastions and crenellations, the
# Diwan-e-Aam hall on its plinth, side wings, a raised gallery, a well, trees,
# torches and dust-lit shafts. One static body holds every collider.

var spawn_point := Vector3(0.0, 0.35, 21.0)

var solids: StaticBody3D

var m_wall: StandardMaterial3D
var m_floor: StandardMaterial3D
var m_ground: StandardMaterial3D
var m_plaster: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_iron: StandardMaterial3D
var m_prop: StandardMaterial3D
var m_prop_plaster: StandardMaterial3D
var m_void: StandardMaterial3D
var m_shaft: StandardMaterial3D
var m_flame: StandardMaterial3D
var m_cloth: StandardMaterial3D
var m_street: StandardMaterial3D
var m_slop_a: StandardMaterial3D
var m_slop_b: StandardMaterial3D
var m_cold: StandardMaterial3D
var m_awning_a: StandardMaterial3D
var m_awning_b: StandardMaterial3D

var torch_lights: Array[OmniLight3D] = []
var flames: Array[MeshInstance3D] = []
var t := 0.0


func _ready() -> void:
	solids = StaticBody3D.new()
	solids.collision_layer = 1
	solids.collision_mask = 0
	add_child(solids)

	_materials()
	_environment()
	_ground()
	_street()
	_gatehouse()
	_hall()
	_wings()
	_gallery()
	_north_court()
	_well()
	_trees()
	_horizon()
	_props()
	_shafts()
	print("CHHAYA: world built")


# ------------------------------------------------------------------ materials

func _mk(d: Dictionary, col: Color, rough: float, tri: bool, scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = d["a"]
	m.normal_enabled = true
	m.normal_texture = d["n"]
	m.normal_scale = 1.0
	m.roughness = rough
	m.roughness_texture = d["r"]
	m.uv1_triplanar = tri
	var s: float = scale
	m.uv1_scale = Vector3(s, s, s)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _materials() -> void:
	var sw: Dictionary = TEX.stone_wall()
	var sf: Dictionary = TEX.stone_floor()
	var pl: Dictionary = TEX.plaster()
	var wd: Dictionary = TEX.wood()
	var ir: Dictionary = TEX.iron()

	m_wall = _mk(sw, Color(1, 1, 1), 0.86, true, 1.05)
	m_wall.metallic_specular = 0.2
	m_wall.normal_scale = 1.2
	m_floor = _mk(sf, Color(1, 1, 1), 0.90, true, 0.85)
	m_ground = _mk(sf, Color(0.92, 0.88, 0.82), 0.93, true, 0.30)
	m_floor.metallic_specular = 0.18
	m_plaster = _mk(pl, Color(1, 1, 1), 0.90, true, 1.30)
	m_plaster.metallic_specular = 0.12
	m_plaster.normal_scale = 1.25
	m_wood = _mk(wd, Color(1.45, 1.25, 1.05), 0.72, false, 2.0)
	m_iron = _mk(ir, Color(1, 1, 1), 0.48, false, 2.0)
	m_prop = _mk(sw, Color(0.92, 0.90, 0.86), 0.80, false, 1.4)
	m_prop_plaster = _mk(pl, Color(0.95, 0.93, 0.88), 0.90, false, 1.4)

	m_void = StandardMaterial3D.new()
	m_void.albedo_color = Color(0.012, 0.012, 0.014)
	m_void.roughness = 1.0

	m_flame = StandardMaterial3D.new()
	m_flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_flame.albedo_color = Color(1.0, 0.60, 0.22, 0.9)
	m_flame.emission_enabled = true
	m_flame.emission = Color(1.0, 0.50, 0.14)
	m_flame.emission_energy_multiplier = 4.0
	m_flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	m_shaft = StandardMaterial3D.new()
	m_shaft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_shaft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_shaft.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_shaft.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_shaft.albedo_texture = TEX.shaft()
	m_shaft.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	m_cloth = _mk(TEX.cloth(), Color(0.55, 0.10, 0.08), 0.95, false, 3.0)
	m_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED

	# zone A — the street is warmer and lighter than the fort on purpose: the
	# gate has to read as a step into shade.
	m_street = _mk(sf, Color(1.04, 0.96, 0.84), 0.96, true, 0.26)
	m_slop_a = _mk(pl, Color(1.08, 0.99, 0.87), 0.93, true, 1.15)
	m_slop_b = _mk(pl, Color(0.94, 0.94, 0.97), 0.93, true, 1.15)
	# zone D — the north court is colder stone, no firelight
	m_cold = _mk(sf, Color(0.84, 0.88, 0.94), 0.93, true, 0.80)
	m_awning_a = _mk(TEX.cloth(), Color(0.82, 0.55, 0.24), 0.95, false, 2.2)
	m_awning_a.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_awning_b = _mk(TEX.cloth(), Color(0.26, 0.33, 0.58), 0.95, false, 2.2)
	m_awning_b.cull_mode = BaseMaterial3D.CULL_DISABLED


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.105, 0.140, 0.235)
	sky_mat.sky_horizon_color = Color(0.520, 0.380, 0.300)
	sky_mat.sky_curve = 0.12
	sky_mat.ground_horizon_color = Color(0.190, 0.170, 0.160)
	sky_mat.ground_bottom_color = Color(0.045, 0.045, 0.055)
	sky_mat.sun_angle_max = 8.0
	sky_mat.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.27, 0.30, 0.39)
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.22
	env.tonemap_white = 5.5

	env.fog_enabled = true
	env.fog_light_color = Color(0.235, 0.215, 0.205)
	env.fog_light_energy = 0.9
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.35
	env.fog_aerial_perspective = 0.25

	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.35
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 0.94
	env.adjustment_brightness = 1.0

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -62, 0)
	sun.light_color = Color(1.0, 0.755, 0.520)
	sun.light_energy = 3.60
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 1.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 42, 0)
	moon.light_color = Color(0.52, 0.62, 0.92)
	moon.light_energy = 0.55
	moon.shadow_enabled = false
	add_child(moon)


# ------------------------------------------------------------------ geometry

func _box(pos: Vector3, size: Vector3, mat: Material, collide: bool = true, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.position = pos
		cs.rotation_degrees = rot
		solids.add_child(cs)
	return mi


func _cyl(pos: Vector3, r: float, h: float, mat: Material, collide: bool = true, seg: int = 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r * 1.03
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		cs.position = pos
		solids.add_child(cs)
	return mi


func _quad(pos: Vector3, size: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size.x, size.y)
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	return mi


func _pillar(pos: Vector3, r: float, h: float) -> void:
	_cyl(pos + Vector3(0, h * 0.5, 0), r, h, m_wall)
	_box(pos + Vector3(0, 0.14, 0), Vector3(r * 2.9, 0.28, r * 2.9), m_prop, false)
	_box(pos + Vector3(0, h - 0.16, 0), Vector3(r * 2.9, 0.32, r * 2.9), m_prop, false)
	_box(pos + Vector3(0, h - 0.42, 0), Vector3(r * 2.2, 0.22, r * 2.2), m_prop, false)


func _crenel_row(x0: float, x1: float, y: float, z: float, step: float = 2.4) -> void:
	var n: int = int(absf(x1 - x0) / step)
	for i in range(n + 1):
		var x: float = lerpf(x0, x1, float(i) / float(maxi(n, 1)))
		_box(Vector3(x, y, z), Vector3(1.1, 1.0, 1.3), m_wall, false)


# ------------------------------------------------------------------ ground

func _ground() -> void:
	_box(Vector3(0, -0.65, 10), Vector3(210, 1.3, 210), m_ground)
	_box(Vector3(0, 0.02, 14), Vector3(46, 0.14, 36), m_floor)
	# boundary walls run the whole length of the enlarged Wada, z +38 … −70
	_box(Vector3(-25, 3.0, -16), Vector3(1.2, 6.0, 108), m_plaster)
	_box(Vector3(25, 3.0, -16), Vector3(1.2, 6.0, 108), m_plaster)
	# the outer curtain, with a fourteen-metre mouth where the bazaar begins
	_box(Vector3(-16, 2.5, 38), Vector3(18.0, 5.0, 1.2), m_plaster)
	_box(Vector3(16, 2.5, 38), Vector3(18.0, 5.0, 1.2), m_plaster)
	# the far wall of the north court
	_box(Vector3(0, 3.4, -70), Vector3(50.0, 6.8, 1.2), m_plaster)


# ------------------------------------------------------------------ gatehouse

func _gatehouse() -> void:
	var z: float = 31.0
	# wall either side of the gate
	_box(Vector3(-14, 3.9, z), Vector3(20, 7.8, 1.4), m_plaster)
	_box(Vector3(14, 3.9, z), Vector3(20, 7.8, 1.4), m_plaster)
	# above the opening
	_box(Vector3(0, 6.0, z), Vector3(8, 3.6, 1.4), m_plaster)
	# stone base course
	_box(Vector3(0, 0.5, z + 0.75), Vector3(48, 1.0, 0.35), m_wall, false)

	# pointed arch of voussoirs over the gate
	for i in range(13):
		var a: float = PI * float(i) / 12.0
		var px: float = cos(a) * 4.25
		var py: float = sin(a) * 3.0
		if a > PI * 0.5:
			py = sin(a) * 2.0
		_box(Vector3(px, 4.15 + py, z + 0.72), Vector3(0.95, 1.5, 1.5), m_prop, false, Vector3(0, 0, rad_to_deg(a) - 90.0))

	# bastions
	for sx in [-1.0, 1.0]:
		_cyl(Vector3(sx * 8.6, 4.5, z + 0.4), 3.2, 9.0, m_wall, true, 24)
		_box(Vector3(sx * 8.6, 9.15, z + 0.4), Vector3(7.0, 0.5, 7.0), m_prop, false)
		for i in range(6):
			var a2: float = TAU * float(i) / 6.0
			_box(Vector3(sx * 8.6 + cos(a2) * 3.0, 9.75, z + 0.4 + sin(a2) * 3.0), Vector3(1.2, 1.1, 1.2), m_wall, false, Vector3(0, -rad_to_deg(a2), 0))

	# crenellations along the top
	_crenel_row(-23.0, -6.0, 8.25, z)
	_crenel_row(6.0, 23.0, 8.25, z)

	# teak doors, standing open
	_box(Vector3(-3.35, 2.05, z - 0.9), Vector3(0.16, 4.1, 3.4), m_wood, false, Vector3(0, 38, 0))
	_box(Vector3(3.35, 2.05, z - 0.9), Vector3(0.16, 4.1, 3.4), m_wood, false, Vector3(0, -38, 0))
	_box(Vector3(-3.1, 4.3, z - 0.4), Vector3(0.3, 0.3, 3.4), m_iron, false, Vector3(0, 22, 0))
	_box(Vector3(3.1, 4.3, z - 0.4), Vector3(0.3, 0.3, 3.4), m_iron, false, Vector3(0, -22, 0))

	# banners
	_quad(Vector3(-6.5, 6.2, z - 0.75), Vector3(1.6, 3.4, 1), m_cloth)
	_quad(Vector3(6.5, 6.2, z - 0.75), Vector3(1.6, 3.4, 1), m_cloth)

	# torch bracket either side of the gate
	_wall_torch(Vector3(-5.2, 3.1, z - 0.8), Vector3(0, 0, 0))
	_wall_torch(Vector3(5.2, 3.1, z - 0.8), Vector3(0, 0, 0))

	# steps up to the gate threshold
	for i in range(3):
		_box(Vector3(0, 0.11 + float(i) * 0.16, z - 1.2 - float(i) * 0.55), Vector3(9.0, 0.16, 0.6), m_floor, false)


# ------------------------------------------------------------------ hall

func _hall() -> void:
	# plinth
	_box(Vector3(0, 0.6, -14), Vector3(36, 1.2, 22), m_wall)
	# steps up the front — solid, because the player has to climb them
	for i in range(5):
		var h: float = 0.24 * float(i + 1)
		var zs: float = -2.90 + float(4 - i) * 0.50
		_box(Vector3(0.0, h * 0.5, zs), Vector3(12.0, h, 0.50), m_floor, true)
	_box(Vector3(0.0, 1.14, -2.6), Vector3(12.0, 0.08, 0.8), m_prop, false)

	# back and side walls — the back wall is cut by the door into the north court
	_box(Vector3(-9.8, 4.9, -25.0), Vector3(16.4, 8.6, 0.9), m_plaster)
	_box(Vector3(9.8, 4.9, -25.0), Vector3(16.4, 8.6, 0.9), m_plaster)
	_box(Vector3(0.0, 6.9, -25.0), Vector3(3.2, 5.4, 0.9), m_plaster)
	_box(Vector3(-18.0, 4.9, -14.0), Vector3(0.9, 8.6, 22.0), m_plaster)
	_box(Vector3(18.0, 4.9, -14.0), Vector3(0.9, 8.6, 22.0), m_plaster)
	# stone dado
	_box(Vector3(-10.4, 1.85, -24.5), Vector3(15.2, 1.3, 0.4), m_wall, false)
	_box(Vector3(10.4, 1.85, -24.5), Vector3(15.2, 1.3, 0.4), m_wall, false)
	_box(Vector3(-17.5, 1.85, -14.0), Vector3(0.4, 1.3, 22.0), m_wall, false)
	_box(Vector3(17.5, 1.85, -14.0), Vector3(0.4, 1.3, 22.0), m_wall, false)

	# pillars: two outer rows, two inner
	for zi in range(4):
		var z: float = -6.5 - float(zi) * 5.2
		for xi in range(4):
			var x: float = -11.5 + float(xi) * 7.66
			if xi == 1:
				x = -3.9
			elif xi == 2:
				x = 3.9
			else:
				x = -11.5 if xi == 0 else 11.5
			_pillar(Vector3(x, 1.2, z), 0.44, 6.6)

	# beams and roof
	_box(Vector3(0, 7.95, -14), Vector3(36, 0.55, 22), m_wood, false)
	for zi in range(5):
		var z2: float = -4.0 - float(zi) * 5.2
		_box(Vector3(0, 7.45, z2), Vector3(35, 0.34, 0.5), m_wood, false)
	_box(Vector3(-11.5, 7.45, -14), Vector3(0.34, 0.34, 21), m_wood, false)
	_box(Vector3(11.5, 7.45, -14), Vector3(0.34, 0.34, 21), m_wood, false)
	_box(Vector3(0, 7.45, -14), Vector3(0.40, 0.34, 21), m_wood, false)

	# rear niches with dark insides; the centre bay is now a doorway
	for x2 in [-9.0, 9.0]:
		_box(Vector3(x2, 3.05, -24.4), Vector3(3.0, 3.7, 0.35), m_void, false)
		_arch_ring(Vector3(x2, 4.9, -24.2), 1.5, 1.5, 0.4, m_prop)
		_box(Vector3(x2, 1.25, -24.1), Vector3(3.6, 0.35, 0.5), m_prop, false)

	# the north door: teak frame, iron strap, a step down beyond
	_arch_ring(Vector3(0.0, 4.2, -24.4), 1.6, 1.6, 0.4, m_prop)
	_box(Vector3(0.0, 1.32, -24.55), Vector3(3.6, 0.24, 0.7), m_prop, false)
	_box(Vector3(-1.62, 1.35, -24.6), Vector3(0.22, 2.7, 0.7), m_wood, false)
	_box(Vector3(1.62, 1.35, -24.6), Vector3(0.22, 2.7, 0.7), m_wood, false)

	# plaster patches / string course
	_box(Vector3(0, 5.6, -24.3), Vector3(36, 0.22, 0.3), m_prop, false)

	_wall_torch(Vector3(-11.5, 3.2, -8.0), Vector3(0, 90, 0), true)
	_wall_torch(Vector3(11.5, 3.2, -8.0), Vector3(0, -90, 0), true)
	_wall_torch(Vector3(-11.5, 3.2, -18.0), Vector3(0, 90, 0), false)
	_wall_torch(Vector3(11.5, 3.2, -18.0), Vector3(0, -90, 0), false)

	# warm interior fill so the hall reads as a room, not a hole
	for p in [Vector3(-7.0, 6.2, -8.0), Vector3(7.0, 6.2, -8.0), Vector3(-7.0, 6.2, -19.0), Vector3(7.0, 6.2, -19.0)]:
		var room := OmniLight3D.new()
		room.position = p
		room.light_color = Color(1.0, 0.70, 0.42)
		room.light_energy = 3.2
		room.omni_range = 17.0
		room.omni_attenuation = 1.1
		add_child(room)


func _arch_ring(pos: Vector3, radius: float, w: float, depth: float, mat: Material) -> void:
	for i in range(9):
		var a: float = PI * float(i) / 8.0
		var px: float = cos(a) * radius
		var py: float = sin(a) * radius
		_box(pos + Vector3(px, py, 0), Vector3(w * 0.42, w, depth), mat, false, Vector3(0, 0, rad_to_deg(a) - 90.0))


# ------------------------------------------------------------------ wings

func _wings() -> void:
	# west wing: long arcade facing the courtyard
	_box(Vector3(-21.0, 4.2, -4.0), Vector3(8.0, 8.4, 30.0), m_plaster)
	for zi in range(4):
		var z: float = 6.0 - float(zi) * 5.6
		_box(Vector3(-16.7, 2.6, z), Vector3(0.55, 5.2, 3.4), m_void, false)
		_arch_ring(Vector3(-16.7, 3.7, z), 1.7, 1.7, 0.45, m_prop)
		_pillar(Vector3(-16.4, 0.0, z - 2.8), 0.34, 5.2)

	# east wing, same but with two doorways
	_box(Vector3(21.0, 4.2, -4.0), Vector3(8.0, 8.4, 30.0), m_plaster)
	for zi in range(4):
		var z2: float = 6.0 - float(zi) * 5.6
		_box(Vector3(16.7, 2.6, z2), Vector3(0.55, 5.2, 3.4), m_void, false)
		_arch_ring(Vector3(16.7, 3.7, z2), 1.7, 1.7, 0.45, m_prop)
		_pillar(Vector3(16.4, 0.0, z2 - 2.8), 0.34, 5.2)

	# parapets on the wings
	_box(Vector3(-21.0, 8.6, -4.0), Vector3(8.4, 0.5, 30.4), m_prop, false)
	_box(Vector3(21.0, 8.6, -4.0), Vector3(8.4, 0.5, 30.4), m_prop, false)


# ------------------------------------------------------------------ street

func _street() -> void:
	# Zone A — the bazaar approach outside the gate. Deliberately the brightest
	# and most populated space in the game: the player should want to stay out
	# here. Everything past the gate is shade.
	var z0: float = 31.0
	var z1: float = 97.0
	var zc_mid: float = (z0 + z1) * 0.5
	_box(Vector3(0.0, 0.02, zc_mid), Vector3(34.0, 0.14, z1 - z0), m_street)
	# worn stone spine, and two open gutters either side of it
	_box(Vector3(0.0, 0.06, zc_mid), Vector3(2.4, 0.10, z1 - z0 - 8.0), m_floor, false)
	_box(Vector3(-9.0, 0.095, zc_mid), Vector3(1.2, 0.02, z1 - z0 - 8.0), m_void, false)
	_box(Vector3(9.0, 0.095, zc_mid), Vector3(1.2, 0.02, z1 - z0 - 8.0), m_void, false)

	# six frontages a side, stepped heights so the skyline is not a wall
	var hts: Array = [5.6, 7.8, 4.9, 8.6, 6.2, 5.4]
	for i in range(6):
		var zc: float = 43.0 + float(i) * 9.2
		var hw: float = float(hts[i])
		var he: float = float(hts[(i + 3) % 6])
		var mw: StandardMaterial3D = m_slop_a if i % 2 == 0 else m_slop_b
		var me: StandardMaterial3D = m_slop_b if i % 2 == 0 else m_slop_a
		_box(Vector3(-22.5, hw * 0.5, zc), Vector3(11.0, hw, 8.6), mw)
		_box(Vector3(22.5, he * 0.5, zc), Vector3(11.0, he, 8.6), me)

		# shopfront: one dark doorway, and a shuttered window on alternate blocks
		_box(Vector3(-17.15, 1.35, zc + 2.2), Vector3(0.5, 2.7, 1.9), m_void, false)
		_box(Vector3(17.15, 1.35, zc - 2.2), Vector3(0.5, 2.7, 1.9), m_void, false)
		if i % 2 == 0:
			_box(Vector3(-17.15, 3.9, zc - 2.0), Vector3(0.45, 1.5, 1.3), m_void, false)
			_box(Vector3(17.15, 3.9, zc + 2.0), Vector3(0.45, 1.5, 1.3), m_void, false)

		# cloth awning tilted out over the street
		var aw: StandardMaterial3D = m_awning_a if i % 3 == 0 else m_awning_b
		_box(Vector3(-15.4, 3.25, zc), Vector3(3.2, 0.10, 2.6), aw, false, Vector3(0, 0, -20))
		_box(Vector3(15.4, 3.25, zc), Vector3(3.2, 0.10, 2.6), aw, false, Vector3(0, 0, 20))

	# two bracket lamps on the frontages
	_wall_torch(Vector3(-16.6, 3.5, 58.0), Vector3(0, 90, 0))
	_wall_torch(Vector3(16.6, 3.5, 74.0), Vector3(0, -90, 0))

	# trees at the widest point, so the street has vertical silhouettes
	_tree(Vector3(12.4, 0.0, 63.0), 1.35)
	_tree(Vector3(-13.0, 0.0, 51.0), 1.05)

	# the torana at the far end: two piers and a lintel framing the city beyond
	_box(Vector3(-8.6, 4.0, 93.0), Vector3(1.8, 8.0, 1.8), m_wall)
	_box(Vector3(8.6, 4.0, 93.0), Vector3(1.8, 8.0, 1.8), m_wall)
	_box(Vector3(0.0, 8.3, 93.0), Vector3(19.0, 1.1, 1.4), m_wall, false)
	_box(Vector3(0.0, 7.4, 93.2), Vector3(17.0, 0.35, 1.8), m_prop, false)
	for i in range(5):
		var bx: float = -8.0 + float(i) * 4.0
		_box(Vector3(bx, 9.15, 93.0), Vector3(1.2, 0.7, 1.3), m_wall, false)

	# beyond the torana the city keeps going, unlit and undetailed
	for i in range(7):
		var x: float = -27.0 + float(i) * 9.0
		var h: float = 5.0 + float(i % 3) * 2.4
		_box(Vector3(x, h * 0.5, 103.0 + float(i % 2) * 4.0), Vector3(8.0, h, 10.0), m_slop_b, false)


# ------------------------------------------------------------------ north court

func _north_court() -> void:
	# Zone D — behind the Diwan-e-Aam, reached only through the north door.
	# Colder, emptier, no firelight: the fort getting older as the player walks in.
	var nz: float = -51.5

	# the neck: eight metres of low passage with no light of its own
	_box(Vector3(0.0, 0.02, -29.0), Vector3(10.0, 0.14, 8.0), m_cold)
	_box(Vector3(-5.4, 2.2, -29.0), Vector3(0.8, 4.4, 8.0), m_plaster)
	_box(Vector3(5.4, 2.2, -29.0), Vector3(0.8, 4.4, 8.0), m_plaster)
	_box(Vector3(0.0, 4.0, -29.0), Vector3(11.6, 0.8, 8.0), m_wood, false)
	# four steps down out of the hall
	for i in range(4):
		var sh: float = 1.20 - 0.28 * float(i + 1)
		_box(Vector3(0.0, sh * 0.5, -25.65 - float(i) * 0.55), Vector3(9.0, sh, 0.55), m_prop, true)
	# service mass either side of the neck, so behind the hall is solid, not a seam
	_box(Vector3(-15.2, 2.2, -29.0), Vector3(19.6, 4.4, 8.0), m_plaster)
	_box(Vector3(15.2, 2.2, -29.0), Vector3(19.6, 4.4, 8.0), m_plaster)

	# the court
	_box(Vector3(0.0, 0.02, nz), Vector3(50.0, 0.14, 37.0), m_cold)

	# arcade along the north side: five plain pillars, a beam, a low roof
	for i in range(5):
		var px: float = -12.0 + float(i) * 6.0
		_cyl(Vector3(px, 2.6, -64.0), 0.42, 5.2, m_wall, true, 12)
	_box(Vector3(0.0, 5.35, -64.0), Vector3(25.5, 0.55, 0.75), m_prop, false)
	_box(Vector3(0.0, 4.95, -66.8), Vector3(26.0, 0.30, 6.4), m_wood, false)

	# kitchen block, east: three open doors, two chimneys
	_box(Vector3(21.0, 3.0, -50.0), Vector3(8.0, 6.0, 26.0), m_slop_b)
	for kz: float in [-44.0, -50.0, -56.0]:
		_box(Vector3(16.9, 1.35, kz), Vector3(0.5, 2.7, 1.8), m_void, false)
	_box(Vector3(19.0, 6.6, -46.0), Vector3(1.1, 1.4, 1.1), m_prop, false)
	_box(Vector3(23.0, 6.9, -54.0), Vector3(1.1, 1.8, 1.1), m_prop, false)

	# storerooms, west: two doors
	_box(Vector3(-21.0, 3.4, -52.0), Vector3(8.0, 6.8, 22.0), m_slop_a)
	for sz: float in [-47.0, -55.0]:
		_box(Vector3(-16.9, 1.35, sz), Vector3(0.5, 2.7, 1.8), m_void, false)

	# the dead tank in the middle of the court
	_box(Vector3(0.0, 0.09, -46.0), Vector3(9.0, 0.06, 9.0), m_void, false)
	_box(Vector3(0.0, 0.42, -41.6), Vector3(9.6, 0.84, 0.6), m_prop, false)
	_box(Vector3(0.0, 0.42, -50.4), Vector3(9.6, 0.84, 0.6), m_prop, false)
	_box(Vector3(-4.6, 0.42, -46.0), Vector3(0.6, 0.84, 9.6), m_prop, false)
	_box(Vector3(4.6, 0.42, -46.0), Vector3(0.6, 0.84, 9.6), m_prop, false)

	# the way down to the channels: a black stair mouth in the north-west corner
	_box(Vector3(-16.0, 0.30, -60.0), Vector3(4.4, 0.60, 3.6), m_prop, false)
	_box(Vector3(-16.0, 0.62, -60.0), Vector3(4.0, 0.06, 3.2), m_void, false)

	# one cold lamp, far away, so the scale of the court reads at all
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 3.6, -37.0)
	lamp.light_color = Color(0.60, 0.70, 0.98)
	lamp.light_energy = 0.60
	lamp.omni_range = 18.0
	lamp.omni_attenuation = 1.7
	add_child(lamp)


func _gallery() -> void:
	# raised stone gallery along the east side of the courtyard
	_box(Vector3(14.0, 1.6, 8.0), Vector3(5.0, 3.2, 18.0), m_wall)
	_box(Vector3(14.0, 3.28, 8.0), Vector3(5.2, 0.16, 18.2), m_floor, false)
	# parapet
	_box(Vector3(11.7, 3.85, 8.0), Vector3(0.35, 1.1, 18.0), m_prop, false)
	for i in range(8):
		_box(Vector3(11.7, 4.42, -0.5 + float(i) * 2.4), Vector3(0.75, 0.30, 0.9), m_prop, false)
	# stairs down to the courtyard
	for i in range(10):
		_box(Vector3(14.0, 0.16 + float(i) * 0.30, 23.3 - float(i) * 0.62), Vector3(5.0, 0.30, 0.62), m_wall, true)
	# lamp at the top of the stairs
	_wall_torch(Vector3(12.2, 5.0, 16.2), Vector3(0, -90, 0), false)


# ------------------------------------------------------------------ well

func _well() -> void:
	var p := Vector3(-11.5, 0.0, 22.0)
	_cyl(p + Vector3(0, 0.55, 0), 2.6, 1.1, m_wall, true, 24)
	_cyl(p + Vector3(0, 1.12, 0), 2.75, 0.14, m_prop, false, 24)
	_cyl(p + Vector3(0, 1.05, 0), 2.2, 0.02, m_void, false, 24)
	# posts and beam
	_box(p + Vector3(-2.2, 2.0, 0), Vector3(0.24, 2.6, 0.24), m_wood, false)
	_box(p + Vector3(2.2, 2.0, 0), Vector3(0.24, 2.6, 0.24), m_wood, false)
	_box(p + Vector3(0, 3.25, 0), Vector3(4.8, 0.22, 0.22), m_wood, false)
	_cyl(p + Vector3(0, 3.05, 0), 0.10, 0.4, m_iron, false, 10)
	# rope
	_box(p + Vector3(0, 2.2, 0), Vector3(0.05, 1.7, 0.05), m_iron, false)
	# bucket
	_cyl(p + Vector3(0, 1.25, 0), 0.22, 0.30, m_wood, false, 12)


# ------------------------------------------------------------------ trees

func _tree(pos: Vector3, scale_k: float) -> void:
	var h: float = 5.2 * scale_k
	_cyl(pos + Vector3(0, h * 0.5, 0), 0.30 * scale_k, h, m_wood, true, 10)
	for i in range(5):
		var a: float = TAU * float(i) / 5.0 + 0.7
		var r: float = (1.7 + 0.5 * float(i % 2)) * scale_k
		var cy: float = h - 0.4 + float(i % 3) * 0.7 * scale_k
		var leaf := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 1.65
		sm.radial_segments = 12
		sm.rings = 6
		leaf.mesh = sm
		leaf.material_override = _leaf_mat()
		leaf.position = pos + Vector3(cos(a) * 1.5 * scale_k, cy, sin(a) * 1.5 * scale_k)
		add_child(leaf)


var _leaf: StandardMaterial3D

func _leaf_mat() -> StandardMaterial3D:
	if _leaf == null:
		_leaf = StandardMaterial3D.new()
		_leaf.albedo_color = Color(0.085, 0.115, 0.070)
		_leaf.roughness = 0.95
		_leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _leaf


func _trees() -> void:
	_tree(Vector3(-19.5, 0.0, 26.0), 1.25)
	_tree(Vector3(19.0, 0.0, 25.0), 1.05)
	_tree(Vector3(-22.0, 0.0, 12.0), 0.95)
	_tree(Vector3(22.5, 0.0, 18.0), 0.85)


# ------------------------------------------------------------------ props

func _wall_torch(pos: Vector3, rot: Vector3, light: bool = true) -> void:
	_box(pos, Vector3(0.16, 0.16, 0.5), m_iron, false, rot)
	var flame := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.11
	sm.height = 0.30
	sm.radial_segments = 10
	sm.rings = 6
	flame.mesh = sm
	flame.material_override = m_flame
	flame.position = pos + Vector3(0, 0.20, 0)
	flame.scale = Vector3(1.0, 1.0, 1.0)
	add_child(flame)
	flames.append(flame)

	if light:
		var lt := OmniLight3D.new()
		lt.position = pos + Vector3(0, 0.30, 0)
		lt.light_color = Color(1.0, 0.62, 0.30)
		lt.light_energy = 2.6
		lt.omni_range = 11.0
		lt.omni_attenuation = 1.4
		add_child(lt)
		torch_lights.append(lt)


func _props() -> void:
	# stone benches along the wings
	for i in range(3):
		var z: float = 2.0 - float(i) * 6.0
		_box(Vector3(-14.0, 0.34, z), Vector3(1.0, 0.4, 3.2), m_prop, true)
		_box(Vector3(14.0, 0.34, z), Vector3(1.0, 0.4, 3.2), m_prop, true)

	# drums by the gate
	_cyl(Vector3(-6.0, 0.45, 27.0), 0.45, 0.9, m_wood, true, 16)
	_cyl(Vector3(-4.9, 0.40, 27.4), 0.40, 0.8, m_wood, true, 16)
	_cyl(Vector3(-5.6, 0.28, 26.2), 0.28, 0.56, m_wood, true, 14)

	# broken cart
	_box(Vector3(7.5, 0.62, 24.0), Vector3(2.6, 0.22, 1.3), m_wood, true, Vector3(0, 18, 4))
	_cyl(Vector3(6.4, 0.55, 24.6), 0.55, 0.16, m_wood, true, 16)
	_cyl(Vector3(8.7, 0.52, 23.4), 0.55, 0.16, m_wood, true, 16)
	_box(Vector3(7.4, 1.15, 24.0), Vector3(0.14, 1.2, 0.14), m_wood, false, Vector3(14, 18, 8))

	# stacked crates near the hall steps
	for i in range(3):
		_box(Vector3(-7.5 + float(i) * 1.15, 0.45, 1.5), Vector3(0.95, 0.9, 0.95), m_wood, true, Vector3(0, 8.0 * float(i), 0))
	_box(Vector3(-6.4, 1.35, 1.6), Vector3(0.9, 0.8, 0.9), m_wood, true, Vector3(0, -14, 0))

	# hanging bell at the gate arch
	_cyl(Vector3(0, 5.2, 30.2), 0.30, 0.45, m_iron, false, 14)
	_box(Vector3(0, 6.1, 30.2), Vector3(0.12, 1.6, 0.12), m_iron, false)


func _horizon() -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.045, 0.055, 0.065)
	m.roughness = 1.0
	for i in range(16):
		var x: float = -120.0 + float(i) * 16.0
		var z: float = -78.0 - 14.0 * float(i % 3)
		var r: float = 18.0 + 9.0 * float(i % 4)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		sm.radial_segments = 10
		sm.rings = 5
		mi.mesh = sm
		mi.material_override = m
		mi.position = Vector3(x, -r * 0.72, z)
		mi.scale = Vector3(1.0, 0.55, 1.0)
		add_child(mi)


func _shafts() -> void:
	# sun coming through the gate and the hall front
	_quad(Vector3(2.0, 3.2, 27.0), Vector3(4.0, 12.0, 1), m_shaft, Vector3(-38, -12, 8))
	_quad(Vector3(-3.0, 3.4, 26.0), Vector3(3.2, 11.0, 1), m_shaft, Vector3(-36, 8, -8))
	_quad(Vector3(6.5, 4.0, 1.0), Vector3(3.6, 10.0, 1), m_shaft, Vector3(-40, -22, 12))
	_quad(Vector3(-6.0, 4.2, 0.0), Vector3(3.0, 10.0, 1), m_shaft, Vector3(-38, 16, -10))


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	t += delta
	for i in range(torch_lights.size()):
		var lt: OmniLight3D = torch_lights[i]
		var ph: float = t * 9.0 + float(i) * 2.1
		lt.light_energy = 1.85 + sin(ph) * 0.14 + sin(ph * 2.7) * 0.08
		if i < flames.size():
			var f: MeshInstance3D = flames[i]
			f.scale = Vector3(1.0, 0.95 + sin(ph * 1.7) * 0.10, 1.0)
