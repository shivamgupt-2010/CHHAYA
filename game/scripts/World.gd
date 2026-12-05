extends Node3D

const TEX := preload("res://scripts/Tex.gd")
const WEATHER := preload("res://scripts/Weather.gd")

# CHHAYA — Shaniwar Wada.
#
# Built to the fort's actual plan, not a fantasy castle: the north face is the
# Delhi Darwaja with its two round bastions; behind it a processional axis runs
# through a forecourt, an inner gate range and the main court to the palace
# plinth at the south. The curtain is crenellated granite with round bastions,
# the courtyard is flanked by two-storey arcades with pointed arches, and the
# Diwan-e-Aam stands ruined on its plinth west of the axis. Everything is code,
# every texture is generated; nothing is imported.
#
# Plan coordinates: Delhi Darwaja at z = 0, south wall at z = -120, side walls
# at x = ±78. Yaw 0 faces -Z (inward from the gate).

const HALF_X := 78.0
const SOUTH_Z := -120.0
const WALL_H := 11.0
const WALL_T := 1.35
const AXIS_W := 11.0
const EYE := 1.635

var spawn_point := Vector3(0.0, 0.35, 27.0)

var solids: StaticBody3D

var m_wall: StandardMaterial3D
var m_floor: StandardMaterial3D
var m_ground: StandardMaterial3D
var m_plaster: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_iron: StandardMaterial3D
var m_prop: StandardMaterial3D
var m_prop_plaster: StandardMaterial3D
var m_moss: StandardMaterial3D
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
var m_lamp: StandardMaterial3D
var m_soil: StandardMaterial3D
var m_grass: StandardMaterial3D
var m_water: StandardMaterial3D
var m_puddle: StandardMaterial3D
var m_door: StandardMaterial3D

var sky_panorama: PanoramaSkyMaterial
var environment: Environment
var sunlight: DirectionalLight3D
var moonlight: DirectionalLight3D
var fill_light: DirectionalLight3D
var weather_name := "wada_day"

var torch_lights: Array[OmniLight3D] = []
var flames: Array[MeshInstance3D] = []
var t := 0.0


func apply_weather(pname: String) -> void:
	weather_name = pname
	var p: Dictionary = WEATHER.get_preset(pname)
	WEATHER.apply(p, environment, sunlight, moonlight, sky_panorama, m_floor, m_street, m_ground)
	if fill_light != null:
		var k: float = clampf(float(p["sun_energy"]) / 3.4, 0.06, 1.25)
		fill_light.light_energy = 0.80 * k
		fill_light.light_color = (p["sun_col"] as Color).lerp(Color(0.75, 0.82, 0.95), 0.55)


func _ready() -> void:
	solids = StaticBody3D.new()
	solids.collision_layer = 1
	solids.collision_mask = 0
	add_child(solids)

	_materials()
	_environment()
	_ground()
	_walls()
	_delhi_gate()
	_inner_gate()
	_arcades()
	_diwan()
	_palace()
	_gardens()
	_stairs()
	_props()
	_trees()
	_grass()
	_ground_leaves()
	_horizon()
	_shafts()
	apply_weather(weather_name)
	_batch_static()
	print("CHHAYA: Shaniwar Wada built")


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
	var bl: Dictionary = TEX.blocks()
	var pl: Dictionary = TEX.plaster()
	var wd: Dictionary = TEX.wood()
	var ir: Dictionary = TEX.iron()

	# the authored maps cover ~4.5 m at these scales, so courses read at the
	# right size on an 11 m wall instead of repeating like wallpaper
	m_wall = _mk(bl, Color(1.0, 1.0, 1.0), 1.0, true, 0.22)
	m_wall.metallic_specular = 0.20
	m_wall.normal_scale = 1.15
	m_floor = _mk(bl, Color(1.0, 1.0, 1.0), 1.0, true, 0.34)
	m_floor.metallic_specular = 0.45
	m_floor.normal_scale = 1.25
	m_floor.roughness = 1.0
	m_floor.albedo_color = Color(0.92, 0.94, 0.97)
	m_ground = _mk(sf, Color(0.72, 0.71, 0.66), 1.0, true, 0.16)
	m_plaster = _mk(pl, Color(1.0, 0.98, 0.92), 1.0, true, 0.30)
	m_plaster.metallic_specular = 0.08
	m_wood = _mk(wd, Color(0.82, 0.72, 0.60), 1.0, false, 1.0)
	m_iron = _mk(ir, Color(0.34, 0.34, 0.36), 0.55, false, 2.0)
	m_prop = _mk(bl, Color(0.96, 0.94, 0.90), 1.0, true, 0.42)
	m_prop.normal_scale = 1.10
	m_prop_plaster = _mk(pl, Color(1.0, 0.97, 0.90), 1.0, true, 0.46)
	# damp moss at the foot of the walls: the texture carries the fine growth,
	# these are the cushions that give it a silhouette against the light
	m_moss = _mk(pl, Color(0.26, 0.40, 0.17), 1.0, true, 0.9)

	m_void = StandardMaterial3D.new()
	m_void.albedo_color = Color(0.020, 0.019, 0.021)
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

	m_cloth = _mk(TEX.cloth(), Color(0.58, 0.12, 0.10), 0.95, false, 3.0)
	m_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED

	m_street = _mk(bl, Color(0.94, 0.94, 0.93), 1.0, true, 0.30)
	m_street.normal_scale = 1.15
	m_slop_a = _mk(pl, Color(1.02, 0.96, 0.86), 1.0, true, 0.40)
	m_slop_b = _mk(pl, Color(0.92, 0.92, 0.94), 1.0, true, 0.40)
	m_cold = _mk(sf, Color(0.82, 0.87, 0.94), 1.0, true, 0.30)
	m_awning_a = _mk(TEX.cloth(), Color(0.86, 0.56, 0.22), 0.95, false, 2.2)
	m_awning_b = _mk(TEX.cloth(), Color(0.52, 0.18, 0.14), 0.95, false, 2.2)
	m_door = _mk(wd, Color(0.78, 0.66, 0.54), 0.92, false, 0.9)

	# lamp glass in daylight: pale, slightly warm, and only a breath of glow,
	# because an unshaded emissive cube is exactly the "yellow blob" problem
	m_lamp = StandardMaterial3D.new()
	m_lamp.albedo_color = Color(0.74, 0.70, 0.60)
	m_lamp.roughness = 0.16
	m_lamp.metallic = 0.0
	m_lamp.emission_enabled = true
	m_lamp.emission = Color(1.0, 0.78, 0.48)
	m_lamp.emission_energy_multiplier = 0.12

	m_soil = _mk(pl, Color(0.26, 0.20, 0.13), 0.98, true, 0.9)
	m_grass = StandardMaterial3D.new()
	m_grass.albedo_color = Color(0.205, 0.255, 0.105)
	m_grass.roughness = 1.0
	m_grass.cull_mode = BaseMaterial3D.CULL_DISABLED

	# standing rainwater: dark, almost clear, a dielectric mirror at grazing
	# angles. The sky reflection is what sells the reference's wet floor.
	m_puddle = StandardMaterial3D.new()
	m_puddle.albedo_color = Color(0.045, 0.058, 0.068, 0.72)
	m_puddle.roughness = 0.035
	m_puddle.metallic = 0.0
	m_puddle.metallic_specular = 0.85
	m_puddle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_puddle.cull_mode = BaseMaterial3D.CULL_DISABLED

	m_water = StandardMaterial3D.new()
	m_water.albedo_color = Color(0.055, 0.085, 0.075, 0.72)
	m_water.roughness = 0.09
	m_water.metallic = 0.15
	m_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _environment() -> void:
	var env := Environment.new()
	environment = env
	env.background_mode = Environment.BG_SKY
	sky_panorama = PanoramaSkyMaterial.new()
	var pano_tex: Texture2D = load("res://textures/sky_day.png") as Texture2D
	if pano_tex != null:
		sky_panorama.panorama = pano_tex
		sky_panorama.filter = true
	var sky := Sky.new()
	sky.sky_material = sky_panorama
	# a finer radiance map on desktop gives the wet floor a readable sky
	sky.radiance_size = (Sky.RADIANCE_SIZE_128 if OS.has_feature("mobile")
		else Sky.RADIANCE_SIZE_256)
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.56, 0.72)
	env.ambient_light_energy = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.tonemap_white = 2.2

	env.fog_enabled = true
	env.fog_light_color = Color(0.64, 0.73, 0.88)
	env.fog_light_energy = 0.55
	env.fog_density = 0.00055
	env.fog_sky_affect = 0.08
	env.fog_aerial_perspective = 0.06

	env.glow_enabled = true
	env.glow_intensity = 0.10
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.75
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	env.adjustment_enabled = true
	env.adjustment_contrast = 1.02
	env.adjustment_saturation = 1.18
	env.adjustment_brightness = 1.0

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 60.0, 0.0)
	sun.light_color = Color(1.0, 0.955, 0.895)
	sun.light_energy = 3.05
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 145.0
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.4
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sunlight = sun
	add_child(sun)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-38, 42, 0)
	moon.light_color = Color(0.52, 0.62, 0.92)
	moon.light_energy = 0.22
	moon.shadow_enabled = false
	moonlight = moon
	add_child(moon)

	# A shadowless warm fill from the sun's opposite quarter. At 9° the curtain
	# throws the whole court into shade; without this the stone reads black
	# instead of in shadow, which is the difference between dusk and a hole.
	var fill := DirectionalLight3D.new()
	# from the west, so the east range's colonnade gets modelling light instead
	# of reading as one flat shadowed wall
	fill.rotation_degrees = Vector3(-30.0, -128.0, 0.0)
	fill.light_color = Color(0.82, 0.86, 0.92)
	fill.light_energy = 0.38
	fill.shadow_enabled = false
	fill_light = fill
	add_child(fill)


# ------------------------------------------------------------------ geom helpers

func _box(pos: Vector3, size: Vector3, mat: Material, collide: bool = true,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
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


func _cyl(pos: Vector3, r: float, h: float, mat: Material, collide: bool = true,
		seg: int = 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r * 1.04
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


func _quad(pos: Vector3, size: Vector3, mat: Material,
		rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(size.x, size.y)
	mi.mesh = q
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	return mi


func _sph(pos: Vector3, r: float, sy: float, mat: Material,
		collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = Vector3(1.0, sy, 1.0)
	add_child(mi)
	if collide:
		var cs := CollisionShape3D.new()
		var ss := SphereShape3D.new()
		ss.radius = r
		cs.shape = ss
		cs.position = pos
		solids.add_child(cs)
	return mi


func _cyl_rot(pos: Vector3, r_top: float, r_bot: float, h: float, mat: Material,
		rot: Vector3 = Vector3.ZERO, seg: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	return mi


func _barrel(p: Vector3, r: float, h: float, yaw: float = 0.0) -> void:
	# A coopered barrel: three truncated staves stacked so the belly bulges,
	# with three iron hoops holding it. Cheap, and it reads instantly as a
	# working fort rather than a diagram.
	var belly: float = r * 1.12
	_cyl_rot(p + Vector3(0, h * 0.16, 0), belly, r * 0.93, h * 0.32, m_wood,
		Vector3(0, yaw, 0), 14)
	_cyl_rot(p + Vector3(0, h * 0.50, 0), belly, belly, h * 0.38, m_wood,
		Vector3(0, yaw, 0), 14)
	_cyl_rot(p + Vector3(0, h * 0.84, 0), r * 0.93, belly, h * 0.32, m_wood,
		Vector3(0, yaw, 0), 14)
	for fy in [0.20, 0.50, 0.80]:
		_cyl_rot(p + Vector3(0, h * float(fy), 0), belly + 0.018, belly + 0.018,
			h * 0.055, m_iron, Vector3(0, yaw, 0), 14)


func _wheel(center: Vector3, r: float, yaw: float, lean: float = 0.0,
		mat: Material = null) -> void:
	# A cart wheel standing in its own plane: torus rim, eight spokes, iron hub.
	# The pivot carries the whole wheel so a leaning spare is one transform.
	var m: Material = m_wood if mat == null else mat
	var pivot := Node3D.new()
	pivot.position = center
	# YXZ Euler: lean about the wheel's own horizontal axis first, then yaw the
	# whole wheel into place, so a spare wheel genuinely leans on the stone.
	pivot.rotation_degrees = Vector3(lean, yaw, 0.0)
	add_child(pivot)

	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = r * 0.76
	tm.outer_radius = r
	tm.rings = 8
	tm.ring_segments = 22
	rim.mesh = tm
	rim.material_override = m
	# the torus lies in XZ with its axis on Y; stand it up so its axis is Z
	rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	pivot.add_child(rim)

	for i in range(8):
		var s := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.052, r * 1.72, 0.052)
		s.mesh = bm
		s.material_override = m
		s.rotation_degrees = Vector3(0.0, 0.0, float(i) * 22.5)
		pivot.add_child(s)

	var hub := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = r * 0.17
	hm.bottom_radius = r * 0.17
	hm.height = 0.16
	hm.radial_segments = 12
	hub.mesh = hm
	hub.material_override = m_iron
	hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	pivot.add_child(hub)


func _cart(p: Vector3, yaw: float) -> void:
	# A two-wheeled bullock cart, tipped back on its shafts. The wheels are the
	# real thing: spoked, iron-tyred, taller than a person's waist.
	var ry: float = deg_to_rad(yaw)
	var side := Vector3(sin(ry), 0.0, cos(ry))
	var fwd := Vector3(cos(ry), 0.0, -sin(ry))
	var r: float = 0.78
	for s in [-1.0, 1.0]:
		_wheel(p + side * (0.86 * float(s)) + Vector3(0.0, r, 0.0), r, yaw)
	# axle and bed
	_cyl_rot(p + Vector3(0.0, r, 0.0), 0.07, 0.07, 1.84, m_iron,
		Vector3(90.0, yaw, 0.0), 8)
	_box(p + Vector3(0.0, r + 0.34, 0.0), Vector3(2.30, 0.12, 1.30), m_wood, true,
		Vector3(0.0, yaw, 0.0))
	for s2 in [-1.0, 1.0]:
		_box(p + Vector3(0.0, r + 0.52, 0.0) + side * (0.62 * float(s2)),
			Vector3(2.30, 0.24, 0.07), m_wood, false, Vector3(0.0, yaw, 0.0))
		_box(p + Vector3(0.0, r + 0.52, 0.0) + fwd * (1.12 * float(s2)),
			Vector3(0.07, 0.24, 1.24), m_wood, false, Vector3(0.0, yaw, 0.0))
	# the shafts, resting on the ground toward the front
	for s3 in [-1.0, 1.0]:
		_box(p + fwd * 1.55 + side * (0.55 * float(s3)) + Vector3(0.0, 0.46, 0.0),
			Vector3(1.50, 0.10, 0.10), m_wood, false, Vector3(0.0, yaw, 0.0))


func _planter(p: Vector3, w: float) -> void:
	# A square basalt trough with dark soil and a shock of monsoon weeds. The
	# reference has these against the arcade and the palace steps.
	_box(p + Vector3(0.0, 0.26, 0.0), Vector3(w, 0.52, w), m_prop, true)
	_box(p + Vector3(0.0, 0.50, 0.0), Vector3(w * 0.84, 0.10, w * 0.84), m_prop, false)
	_box(p + Vector3(0.0, 0.55, 0.0), Vector3(w * 0.70, 0.04, w * 0.70), m_soil, false)
	_grass_materials()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(7):
		var off := Vector3(_rng.randf_range(-0.30, 0.30), 0.0, _rng.randf_range(-0.30, 0.30)) * w
		_clump(st, p + off + Vector3(0.0, 0.56, 0.0), _rng.randf_range(0.34, 0.62))
	var mesh: ArrayMesh = st.commit()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _grass_mat
	add_child(mi)


func _bracket(p: Vector3, side: float) -> void:
	# Carved teak corbel under the first-floor slab, the dark timber that frames
	# every arcade bay in the reference. Projects out over the colonnade.
	var ang: float = 34.0 * (1.0 if side > 0.0 else -1.0)
	_box(p + Vector3(-side * 0.52, 0.02, 0.0), Vector3(1.18, 0.20, 0.26), m_wood,
		false, Vector3(0.0, 0.0, ang))
	_box(p + Vector3(-side * 1.02, -0.22, 0.0), Vector3(0.16, 0.44, 0.24), m_wood,
		false, Vector3(0.0, 0.0, ang * 0.35))
	_sph(p + Vector3(-side * 1.02, -0.48, 0.0), 0.10, 1.25, m_wood)


func _pillar(pos: Vector3, r: float, h: float, seg: int = 12) -> void:
	_cyl(pos + Vector3(0, h * 0.5, 0), r, h, m_wall, true, seg)
	_box(pos + Vector3(0, 0.12, 0), Vector3(r * 3.0, 0.24, r * 3.0), m_prop, false)
	_box(pos + Vector3(0, h - 0.16, 0), Vector3(r * 2.9, 0.32, r * 2.9), m_prop, false)
	_box(pos + Vector3(0, h - 0.44, 0), Vector3(r * 2.3, 0.24, r * 2.3), m_prop, false)


func _arch_point(cx: float, y: float, cz: float, lx: float, yaw_deg: float) -> Vector3:
	var ry: float = deg_to_rad(yaw_deg)
	return Vector3(cx + lx * cos(ry), y, cz - lx * sin(ry))


func _pointed_arch(cx: float, base_y: float, cz: float, half_w: float,
		depth: float, mat: Material, yaw_deg: float = 0.0) -> void:
	# A two-centred pointed arch. `half_w` is to the springing; the apex lands at
	# about 1.34 * half_w above it. Voussoirs are radial blocks, which is what
	# makes the outline read as masonry instead of a painted curve.
	var R: float = 1.42 * half_w
	var max_th: float = acos(clampf((R - half_w) / R, -1.0, 1.0))
	for k in range(9):
		var th: float = max_th * float(k) / 8.0
		var dx: float = (half_w - R) + R * cos(th)
		var dy: float = R * sin(th)
		var zrot: float = rad_to_deg(th)
		var p1: Vector3 = _arch_point(cx, base_y + dy, cz, dx, yaw_deg)
		_box(p1, Vector3(0.62, 0.92, depth), mat, false,
			Vector3(0.0, yaw_deg, zrot))
		var p2: Vector3 = _arch_point(cx, base_y + dy, cz, -dx, yaw_deg)
		_box(p2, Vector3(0.62, 0.92, depth), mat, false,
			Vector3(0.0, yaw_deg, -zrot))


func _arch_rise(half_w: float) -> float:
	var R: float = 1.42 * half_w
	return sqrt(maxf(R * R - (R - half_w) * (R - half_w), 0.0))


func _battlements(from: Vector3, to: Vector3, y: float, step: float = 2.3) -> void:
	var d: Vector3 = to - from
	var L: float = d.length()
	if L < step:
		return
	var n: int = int(L / step)
	var yaw: float = atan2(d.x, d.z)
	for i in range(n + 1):
		var p: Vector3 = from.lerp(to, float(i) / float(maxi(n, 1)))
		_box(Vector3(p.x, y, p.z), Vector3(0.95, 1.15, 0.85), m_wall, false,
			Vector3(0.0, rad_to_deg(yaw), 0.0))


func _arrow_slits(from: Vector3, to: Vector3, y: float, step: float = 6.0) -> void:
	var d: Vector3 = to - from
	var L: float = d.length()
	var n: int = int(L / step)
	var yaw: float = atan2(d.x, d.z)
	for i in range(n):
		var p: Vector3 = from.lerp(to, (float(i) + 0.5) / float(maxi(n, 1)))
		_box(Vector3(p.x, y, p.z), Vector3(0.22, 1.4, 0.26), m_void, false,
			Vector3(0.0, rad_to_deg(yaw), 0.0))


func _dome(pos: Vector3, r: float) -> void:
	_sph(pos, r, 0.62, m_prop)
	_cyl(pos + Vector3(0, r * 0.66, 0), 0.10, 0.55, m_iron, false, 8)
	_sph(pos + Vector3(0, r * 0.62 + 0.62, 0), 0.13, 0.9, m_iron)


func _chhatri(pos: Vector3, half: float, col_h: float = 2.7) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_cyl(pos + Vector3(float(sx) * half, col_h * 0.5, float(sz) * half),
				0.17, col_h, m_prop, false, 8)
	_box(pos + Vector3(0, col_h + 0.14, 0), Vector3(half * 2.5, 0.28, half * 2.5), m_prop, false)
	_box(pos + Vector3(0, col_h + 0.40, 0), Vector3(half * 2.1, 0.26, half * 2.1), m_prop, false)
	_dome(pos + Vector3(0, col_h + 0.55, 0), half * 1.15)


# ------------------------------------------------------------------ ground

func _ground() -> void:
	# The plain beyond the walls and the fort floor. Both are SOLID: these are
	# the two surfaces the whole level stands on, and without collision the
	# player simply falls out of the world the moment the game starts.
	_box(Vector3(0.0, -0.90, -40.0), Vector3(380.0, 1.6, 320.0), m_ground, true)
	_box(Vector3(0.0, -0.06, -59.0), Vector3(HALF_X * 2.0, 0.16, 120.0), m_floor, true)

	# A wide, plain apron outside the gate, so the approach is walkable all the
	# way to the horizon instead of dropping off the causeway onto a hill face.
	_box(Vector3(0.0, -0.32, 52.0), Vector3(150.0, 0.5, 60.0), m_ground, true)
	# the processional axis: gate -> forecourt -> inner gate -> main court -> palace
	_box(Vector3(0.0, 0.035, -57.0), Vector3(AXIS_W, 0.07, 112.0), m_street, false)
	_box(Vector3(0.0, 0.045, -40.0), Vector3(30.0, 0.09, 4.2), m_street, false)
	_box(Vector3(0.0, 0.045, -106.0), Vector3(44.0, 0.09, 5.0), m_street, false)
	# cross paths
	_box(Vector3(-34.0, 0.040, -40.0), Vector3(40.0, 0.08, 4.0), m_street, false)
	_box(Vector3(34.0, 0.040, -40.0), Vector3(40.0, 0.08, 4.0), m_street, false)

	# the approach: a stone causeway on a raised embankment, with parapets
	_box(Vector3(0.0, 0.10, 16.5), Vector3(14.0, 0.34, 29.0), m_street)
	for sx in [-1, 1]:
		_box(Vector3(float(sx) * 6.55, 0.52, 16.5), Vector3(0.5, 0.86, 29.0), m_prop)
	# three steps down from the causeway to the plain
	for i in range(4):
		var y: float = 0.24 - float(i) * 0.075
		_box(Vector3(0.0, y, 31.2 + float(i) * 0.55), Vector3(14.0, 0.16, 0.55), m_floor)
	# a dry ditch under the causeway
	_box(Vector3(0.0, -0.55, 6.0), Vector3(160.0, 0.9, 6.0), m_ground, true)


# ------------------------------------------------------------------ curtain

func _walls() -> void:
	# north curtain, either side of the gate block (which spans x ±15.5)
	_wall_x(-46.5, 0.0, 62.0, WALL_H)
	_wall_x(46.5, 0.0, 62.0, WALL_H)
	# east and west curtains
	_wall_z(-HALF_X, -59.0, 120.0, WALL_H)
	_wall_z(HALF_X, -59.0, 120.0, WALL_H)
	# south curtain with a closed water gate in the middle
	_wall_x(-54.0, SOUTH_Z, 46.0, WALL_H)
	_wall_x(54.0, SOUTH_Z, 46.0, WALL_H)
	_box(Vector3(0.0, 8.6, SOUTH_Z), Vector3(62.0, 4.8, WALL_T), m_wall, false)
	_box(Vector3(0.0, 3.4, SOUTH_Z), Vector3(5.2, 6.8, 0.3), m_void, false)
	_box(Vector3(0.0, 3.4, SOUTH_Z + 0.55), Vector3(5.6, 7.0, 0.22), m_door, false)

	# round bastions: the corners, the middle of each curtain, and the gate pair
	for sx in [-1.0, 1.0]:
		var x: float = float(sx)
		_bastion(x * 11.0, 0.0, 4.7, 16.0, false)
		_bastion(x * 44.0, 0.0, 4.3, 13.0, false)
		_bastion(x * HALF_X, 0.0, 4.6, 14.0, true)
		_bastion(x * HALF_X, -38.0, 4.0, 12.5, false)
		_bastion(x * HALF_X, -80.0, 4.0, 12.5, false)
		_bastion(x * HALF_X, SOUTH_Z, 4.8, 15.0, true)
		_bastion(x * 40.0, SOUTH_Z, 4.2, 13.0, false)
		_bastion(x * 15.0, SOUTH_Z, 4.0, 12.0, false)


func _wall_x(cx: float, cz: float, length: float, h: float) -> void:
	_box(Vector3(cx, h * 0.5, cz), Vector3(length, h, WALL_T), m_wall)
	# rampart walk, inside the wall
	_box(Vector3(cx, h - 0.30, cz), Vector3(length, 0.34, 3.4), m_floor, false)
	# crenellations on the outer face
	var sgn: float = 1.0 if cz > -60.0 else -1.0
	var z_out: float = cz + (WALL_T * 0.5 + 0.45) * sgn
	_battlements(Vector3(cx - length * 0.5, h + 0.32, z_out),
		Vector3(cx + length * 0.5, h + 0.32, z_out), h + 0.32)
	_arrow_slits(Vector3(cx - length * 0.5, h * 0.58, z_out + 0.55 * sgn),
		Vector3(cx + length * 0.5, h * 0.58, z_out + 0.55 * sgn),
		h * 0.58, 7.0)


func _wall_z(cx: float, cz: float, length: float, h: float) -> void:
	_box(Vector3(cx, h * 0.5, cz), Vector3(WALL_T, h, length), m_wall)
	_box(Vector3(cx, h - 0.30, cz), Vector3(3.4, 0.34, length), m_floor, false)
	var x_out: float = cx + (WALL_T * 0.5 + 0.45) * (1.0 if cx > 0.0 else -1.0)
	_battlements(Vector3(x_out, h + 0.32, cz - length * 0.5),
		Vector3(x_out, h + 0.32, cz + length * 0.5), h + 0.32)
	_arrow_slits(Vector3(x_out + (0.9 if cx > 0.0 else -0.9), h * 0.58, cz - length * 0.5),
		Vector3(x_out + (0.9 if cx > 0.0 else -0.9), h * 0.58, cz + length * 0.5),
		h * 0.58, 7.0)


func _bastion(px: float, pz: float, r: float, h: float, chhatri: bool) -> void:
	_cyl(Vector3(px, h * 0.5, pz), r, h, m_wall, true, 28)
	_cyl(Vector3(px, h + 0.16, pz), r + 0.22, 0.34, m_prop, false, 28)
	for i in range(12):
		var a: float = TAU * float(i) / 12.0
		_box(Vector3(px + cos(a) * (r - 0.15), h + 0.85, pz + sin(a) * (r - 0.15)),
			Vector3(0.95, 1.15, 0.85), m_wall, false, Vector3(0.0, -rad_to_deg(a), 0.0))
	for i in range(6):
		var a2: float = TAU * float(i) / 6.0 + 0.35
		_box(Vector3(px + cos(a2) * (r + 0.02), h * 0.56, pz + sin(a2) * (r + 0.02)),
			Vector3(0.22, 1.5, 0.3), m_void, false, Vector3(0.0, -rad_to_deg(a2), 0.0))
	if chhatri:
		_chhatri(Vector3(px, h + 0.34, pz), 1.55, 2.2)


# ------------------------------------------------------------------ gate

func _delhi_gate() -> void:
	# the gate block: two solid shoulders and the wall above the arch
	for sx in [-1.0, 1.0]:
		_box(Vector3(float(sx) * 5.55, 8.2, 0.0), Vector3(3.9, 16.4, 4.6), m_wall)
	_box(Vector3(0.0, 12.1, 0.0), Vector3(7.2, 7.9, 4.6), m_wall)
	# the passage: side walls, a flat stone ceiling, a stone floor
	for sx in [-1.0, 1.0]:
		_box(Vector3(float(sx) * 4.05, 4.1, -5.2), Vector3(1.4, 8.2, 15.0), m_wall)
	_box(Vector3(0.0, 8.25, -5.2), Vector3(9.5, 0.7, 15.0), m_wall, false)
	_box(Vector3(0.0, 0.08, -5.2), Vector3(8.0, 0.16, 15.0), m_floor, true)
	_box(Vector3(0.0, 0.24, 2.6), Vector3(8.4, 0.48, 0.9), m_prop)

	# pointed arch on both faces
	_pointed_arch(0.0, 3.35, 2.30, 3.55, 0.55, m_prop)
	_pointed_arch(0.0, 3.35, -10.55, 3.55, 0.55, m_prop)
	# impost bands
	for sx in [-1.0, 1.0]:
		_box(Vector3(float(sx) * 3.55, 3.30, 2.28), Vector3(0.7, 0.28, 0.7), m_prop, false)
		_box(Vector3(float(sx) * 3.55, 3.30, -10.53), Vector3(0.7, 0.28, 0.7), m_prop, false)

	# two decorative panels either side of the arch
	for sx in [-1.0, 1.0]:
		var px: float = float(sx) * 5.55
		_box(Vector3(px, 6.6, 2.34), Vector3(2.1, 3.2, 0.16), m_void, false)
		_box(Vector3(px, 8.25, 2.44), Vector3(2.5, 0.30, 0.30), m_prop, false)
		_box(Vector3(px, 4.95, 2.44), Vector3(2.5, 0.30, 0.30), m_prop, false)
		_box(Vector3(px, 6.6, 2.42), Vector3(0.26, 3.2, 0.24), m_prop, false)
		_pointed_arch(px, 5.55, 2.40, 0.62, 0.22, m_prop)

	# machicolation gallery over the arch, on corbels
	_box(Vector3(0.0, 10.7, 2.55), Vector3(9.0, 0.5, 1.5), m_prop, false)
	for i in range(9):
		var x: float = -4.0 + float(i)
		_box(Vector3(x, 10.28, 2.35), Vector3(0.5, 0.5, 0.9), m_prop, false)
	_battlements(Vector3(-4.4, 11.05, 2.7), Vector3(4.4, 11.05, 2.7), 11.05, 1.6)

	# teak doors, standing open inward
	_box(Vector3(-2.55, 3.0, -9.4), Vector3(0.18, 6.0, 4.2), m_door, false, Vector3(0.0, 54.0, 0.0))
	_box(Vector3(2.55, 3.0, -9.4), Vector3(0.18, 6.0, 4.2), m_door, false, Vector3(0.0, -54.0, 0.0))
	for sx in [-1.0, 1.0]:
		_box(Vector3(float(sx) * 3.5, 5.5, -9.2), Vector3(0.3, 0.3, 3.6), m_iron, false,
			Vector3(0.0, float(sx) * 26.0, 0.0))

	# wall torches inside the passage
	_wall_torch(Vector3(-3.2, 3.4, -2.0), Vector3(0, 0, 0), true)
	_wall_torch(Vector3(3.2, 3.4, -2.0), Vector3(0, 0, 0), true)
	_wall_torch(Vector3(-3.2, 3.4, -8.0), Vector3(0, 0, 0), false)
	_wall_torch(Vector3(3.2, 3.4, -8.0), Vector3(0, 0, 0), false)

	# two banners hanging from the gallery
	_quad(Vector3(-5.6, 8.9, 2.62), Vector3(1.5, 3.6, 1), m_cloth)
	_quad(Vector3(5.6, 8.9, 2.62), Vector3(1.5, 3.6, 1), m_cloth)

	# a bell under the gallery
	_cyl(Vector3(0.0, 9.55, 2.15), 0.26, 0.42, m_iron, false, 14)
	_box(Vector3(0.0, 10.15, 2.15), Vector3(0.10, 1.0, 0.10), m_iron, false)


# ------------------------------------------------------------------ inner gate

func _inner_gate() -> void:
	var z: float = -40.0
	# the gate range: a long stone building across the forecourt with a passage
	_box(Vector3(-17.0, 5.0, z), Vector3(26.0, 10.0, 6.0), m_wall)
	_box(Vector3(17.0, 5.0, z), Vector3(26.0, 10.0, 6.0), m_wall)
	_box(Vector3(0.0, 7.9, z), Vector3(8.0, 4.2, 6.0), m_wall)
	_box(Vector3(0.0, 6.0, z), Vector3(8.0, 0.6, 6.0), m_wall, false)
	for sx in [-1.0, 1.0]:
		_box(Vector3(float(sx) * 2.9, 3.4, z - 3.0), Vector3(1.0, 6.8, 6.4), m_wall)
	_pointed_arch(0.0, 2.55, z + 3.05, 2.35, 0.5, m_prop)
	_pointed_arch(0.0, 2.55, z - 3.05, 2.35, 0.5, m_prop)
	_box(Vector3(0.0, 0.12, z), Vector3(6.2, 0.24, 6.2), m_floor, false)

	# flanking towers
	for sx in [-1.0, 1.0]:
		_cyl(Vector3(float(sx) * 6.6, 6.4, z), 2.5, 12.8, m_wall, true, 22)
		_cyl(Vector3(float(sx) * 6.6, 12.95, z), 2.7, 0.3, m_prop, false, 22)
		_chhatri(Vector3(float(sx) * 6.6, 13.15, z), 1.15, 2.0)
	# arcaded niches on the side ranges
	for sx in [-1.0, 1.0]:
		for i in range(4):
			var bx: float = float(sx) * (10.5 + float(i) * 4.6)
			_box(Vector3(bx, 2.5, z + 3.02), Vector3(2.0, 4.2, 0.22), m_void, false)
			_pointed_arch(bx, 2.3, z + 3.08, 1.0, 0.22, m_prop)
			_box(Vector3(bx, 0.55, z + 3.1), Vector3(2.6, 0.4, 0.5), m_prop, false)
	# crenellations
	_battlements(Vector3(-30.0, 10.25, z - 2.6), Vector3(-8.0, 10.25, z - 2.6), 10.25, 2.2)
	_battlements(Vector3(8.0, 10.25, z - 2.6), Vector3(30.0, 10.25, z - 2.6), 10.25, 2.2)

	_wall_torch(Vector3(-2.4, 3.0, z + 3.4), Vector3(0, 0, 0), false)
	_wall_torch(Vector3(2.4, 3.0, z + 3.4), Vector3(0, 0, 0), false)


# ------------------------------------------------------------------ arcades

func _arcades() -> void:
	for side in [-1.0, 1.0]:
		_arcade(float(side))


func _arcade(side: float) -> void:
	# A two-storey range against the east or west curtain: an open colonnade
	# facing the court on the ground floor, a closed gallery above, both with
	# pointed arches, and a roof terrace behind a parapet.
	var wx: float = HALF_X * side
	var inner_x: float = wx - side * 9.0
	var z0: float = -42.0
	var z1: float = -100.0
	var mid: float = (z0 + z1) * 0.5
	var length: float = absf(z1 - z0)
	var yaw: float = 90.0 if side > 0.0 else -90.0

	# rear wall (against the curtain), with deep niches
	_box(Vector3(wx - side * 0.95, 5.6, mid), Vector3(0.9, 11.2, length), m_wall)
	for i in range(9):
		var z: float = lerpf(z0 + 3.0, z1 - 3.0, float(i) / 8.0)
		_box(Vector3(wx - side * 1.45, 2.4, z), Vector3(0.5, 4.2, 1.9), m_void, false)
		_pointed_arch(wx - side * 1.5, 2.2, z, 0.95, 0.2, m_prop, yaw)

	# ground floor: piers + arches
	var bays: int = 12
	var spacing: float = length / float(bays)
	for i in range(bays + 1):
		var z: float = z0 + spacing * float(i)
		_cyl(Vector3(inner_x, 2.5, z), 0.44, 5.0, m_wall, true, 10)
		_box(Vector3(inner_x, 0.22, z), Vector3(1.2, 0.44, 1.2), m_prop, false)
		_box(Vector3(inner_x, 4.85, z), Vector3(1.1, 0.3, 1.1), m_prop, false)
		_bracket(Vector3(inner_x, 4.82, z), side)
	for i in range(bays):
		var za: float = z0 + spacing * (float(i) + 0.5)
		var hw: float = spacing * 0.5 - 0.44
		_pointed_arch(inner_x, 2.55, za, hw, 0.5, m_prop, yaw)

	# first floor slab and upper storey
	_box(Vector3(wx - side * 4.8, 5.2, mid), Vector3(9.8, 0.5, length), m_prop, false)
	for i in range(bays + 1):
		var z2: float = z0 + spacing * float(i)
		_box(Vector3(inner_x, 6.9, z2), Vector3(0.85, 3.4, 0.85), m_wall, false)
	for i in range(bays):
		var zb: float = z0 + spacing * (float(i) + 0.5)
		var hw2: float = spacing * 0.5 - 0.42
		_pointed_arch(inner_x, 6.35, zb, hw2, 0.45, m_prop, yaw)
		_box(Vector3(inner_x, 6.75, zb), Vector3(0.4, 2.4, hw2 * 1.5), m_void, false)

	# roof, parapet, merlons
	_box(Vector3(wx - side * 4.8, 9.0, mid), Vector3(10.0, 0.5, length), m_prop, false)
	_box(Vector3(inner_x, 9.45, mid), Vector3(0.6, 0.9, length), m_prop, false)
	_battlements(Vector3(inner_x, 10.05, z0 + 0.5), Vector3(inner_x, 10.05, z1 - 0.5), 10.05, 2.4)

	# a couple of doorways into the upper gallery
	for i in [3, 8]:
		var zd: float = z0 + spacing * (float(i) + 0.5)
		_box(Vector3(inner_x + side * 0.35, 7.4, zd), Vector3(0.5, 2.6, 1.2), m_void, false)


# ------------------------------------------------------------------ diwan

func _diwan() -> void:
	# Diwan-e-Aam: the ruined audience hall on its plinth, west of the axis.
	var cx: float = -26.0
	var cz: float = -70.0
	var w: float = 34.0
	var d: float = 21.0
	_box(Vector3(cx, 0.72, cz), Vector3(w, 1.44, d), m_wall)
	_box(Vector3(cx, 1.50, cz), Vector3(w - 0.6, 0.16, d - 0.6), m_floor, true)
	# steps up the east face, toward the axis
	for i in range(5):
		var h: float = 0.26 * float(i + 1)
		_box(Vector3(cx + w * 0.5 + (4.5 - float(i)) * 0.55, h * 0.5, cz),
			Vector3(0.56, h, 8.0), m_floor)
	# north approach steps
	for i in range(5):
		var h2: float = 0.26 * float(i + 1)
		_box(Vector3(cx, h2 * 0.5, cz + d * 0.5 + (4.5 - float(i)) * 0.55),
			Vector3(9.0, h2, 0.56), m_floor)

	# colonnade: 4 x 6, with some columns broken or missing
	var cols: int = 6
	var rows: int = 4
	var broken: Array = [2, 5, 7, 9, 14, 16, 19]
	for ri in range(rows):
		for ci in range(cols):
			if (ri * cols + ci) % 7 == 3:
				continue
			var x: float = cx - w * 0.5 + 2.6 + float(ci) * 5.6
			var z: float = cz - d * 0.5 + 2.4 + float(ri) * 5.2
			var h: float = 6.4
			if broken.has(ri * cols + ci):
				h = 1.4 + 0.8 * float((ri + ci) % 3)
			_pillar(Vector3(x, 1.55, z), 0.42, h)
	# rear wall with three pointed niches
	_box(Vector3(cx, 4.6, cz - d * 0.5 + 1.0), Vector3(w - 1.0, 6.2, 0.8), m_wall)
	for i in [-1, 0, 1]:
		var nx: float = cx + float(i) * 7.0
		_box(Vector3(nx, 3.8, cz - d * 0.5 + 1.5), Vector3(3.6, 4.6, 0.3), m_void, false)
		_pointed_arch(nx, 2.7, cz - d * 0.5 + 1.55, 1.7, 0.3, m_prop)
	# a surviving piece of roof over the west third
	_box(Vector3(cx - w * 0.31, 8.1, cz + 2.0), Vector3(10.5, 0.5, d - 2.0), m_prop, false)
	for i in range(3):
		_box(Vector3(cx - w * 0.31, 8.5, cz - 6.0 + float(i) * 6.0), Vector3(10.2, 0.4, 0.5), m_wood, false)
	# parapet fragments
	for zn in [-1.0, 1.0]:
		_battlements(Vector3(cx - w * 0.42, 1.75, cz + float(zn) * (d * 0.5 - 0.4)),
			Vector3(cx - w * 0.22, 1.75, cz + float(zn) * (d * 0.5 - 0.4)), 1.75, 2.2)
	# fallen blocks on the courtyard side
	for i in range(9):
		var fx: float = cx + w * 0.5 + 1.5 + float(i % 3) * 1.3
		var fz: float = cz - 7.0 + float(i) * 1.7
		_box(Vector3(fx, 0.26, fz), Vector3(0.9, 0.5, 0.7), m_wall, true,
			Vector3(0.0, float(i) * 37.0, 6.0))


# ------------------------------------------------------------------ palace

func _palace() -> void:
	# The south palace: a long plinth, a hall of columns, three chhatris and a
	# broken roofline. From the gate it is the thing on the axis.
	var cz: float = -109.0
	var w: float = 52.0
	var d: float = 18.0
	_box(Vector3(0.0, 0.80, cz), Vector3(w, 1.6, d), m_wall)
	_box(Vector3(0.0, 1.66, cz), Vector3(w - 0.8, 0.16, d - 0.8), m_floor, true)
	for i in range(6):
		var h: float = 0.3 * float(i + 1)
		_box(Vector3(0.0, h * 0.5, cz + d * 0.5 + (5.5 - float(i)) * 0.62),
			Vector3(16.0, h, 0.62), m_floor)
	# columns, three rows
	for ri in range(3):
		for ci in range(9):
			var x: float = -23.0 + float(ci) * 5.75
			var z: float = cz - 6.0 + float(ri) * 5.5
			if (ri * 9 + ci) % 11 == 4:
				continue
			_pillar(Vector3(x, 1.72, z), 0.40, 6.2)
	# rear wall and side returns
	_box(Vector3(0.0, 5.2, cz - d * 0.5 + 0.9), Vector3(w - 2.0, 7.0, 1.0), m_wall)
	_box(Vector3(-w * 0.5 + 0.9, 5.2, cz), Vector3(1.0, 7.0, d), m_wall)
	_box(Vector3(w * 0.5 - 0.9, 5.2, cz), Vector3(1.0, 7.0, d), m_wall)
	# rear niches
	for i in [-2, 0, 2]:
		var nx: float = float(i) * 8.0
		_box(Vector3(nx, 4.2, cz - d * 0.5 + 1.5), Vector3(4.4, 5.2, 0.3), m_void, false)
		_pointed_arch(nx, 2.9, cz - d * 0.5 + 1.55, 2.05, 0.3, m_prop)
	# roof over the rear two thirds, broken at the front
	_box(Vector3(0.0, 8.1, cz - 2.0), Vector3(w - 3.0, 0.55, d * 0.6), m_prop, false)
	_box(Vector3(0.0, 8.5, cz - d * 0.28), Vector3(w - 3.2, 0.45, 0.6), m_wood, false)
	# three chhatris on the roof
	for i in [-1, 0, 1]:
		_chhatri(Vector3(float(i) * 15.0, 8.4, cz - 1.0), 2.6, 2.9)
	# jali screens between the front columns
	for i in range(6):
		var x: float = -20.0 + float(i) * 8.0
		for k in range(5):
			_box(Vector3(x, 3.0 + float(k) * 0.9, cz + d * 0.5 - 0.8),
				Vector3(1.6, 0.5, 0.16), m_prop, false)
	# side pavilions
	for sx in [-1.0, 1.0]:
		_box(Vector3(float(sx) * (w * 0.5 + 3.5), 3.6, cz + 1.0),
			Vector3(6.0, 7.2, 12.0), m_wall)
		_chhatri(Vector3(float(sx) * (w * 0.5 + 3.5), 7.4, cz + 1.0), 1.7, 2.3)


# ------------------------------------------------------------------ gardens

func _gardens() -> void:
	# four walled garden plots: soil, a stone kerb, shrubs. The court is not
	# empty: the reference has grass in every joint and trees over the ruins.
	_plot(Vector3(-38.0, 0.0, -21.0), 18.0, 20.0)
	_plot(Vector3(38.0, 0.0, -21.0), 18.0, 20.0)
	_plot(Vector3(-56.0, 0.0, -62.0), 12.0, 24.0)
	_plot(Vector3(38.0, 0.0, -60.0), 16.0, 26.0)
	_fountain(Vector3(27.0, 0.0, -49.0), 3.4)


func _plot(c: Vector3, w: float, d: float) -> void:
	_box(Vector3(c.x, 0.06, c.z), Vector3(w, 0.12, d), m_soil, false)
	for sx in [-1.0, 1.0]:
		_box(Vector3(c.x + float(sx) * w * 0.5, 0.26, c.z), Vector3(0.5, 0.52, d), m_prop, false)
		_box(Vector3(c.x, 0.26, c.z + float(sx) * d * 0.5), Vector3(w, 0.52, 0.5), m_prop, false)
	# shrubs: low, dark, irregular
	var rng := RandomNumberGenerator.new()
	rng.seed = int(c.x * 13.0 + c.z * 7.0)
	for i in range(9):
		var px: float = c.x + rng.randf_range(-w * 0.42, w * 0.42)
		var pz: float = c.z + rng.randf_range(-d * 0.42, d * 0.42)
		_sph(Vector3(px, 0.42, pz), rng.randf_range(0.35, 0.75), 0.75, m_grass)


func _fountain(c: Vector3, r: float) -> void:
	# an octagonal basin: eight kerb blocks, water inside, a central jet
	for i in range(8):
		var a: float = TAU * float(i) / 8.0
		var p: Vector3 = c + Vector3(cos(a) * r, 0.0, sin(a) * r)
		_box(Vector3(p.x, 0.36, p.z), Vector3(r * 0.85, 0.72, 0.35), m_prop, true,
			Vector3(0.0, rad_to_deg(a) + 22.5, 0.0))
	_box(Vector3(c.x, 0.12, c.z), Vector3(r * 2.0, 0.24, r * 2.0), m_floor, false)
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 1.85, r * 1.85)
	water.mesh = pm
	water.material_override = m_water
	water.position = c + Vector3(0, 0.30, 0)
	add_child(water)
	_cyl(Vector3(c.x, 0.65, c.z), 0.32, 1.0, m_prop, true, 10)
	_sph(Vector3(c.x, 1.35, c.z), 0.34, 0.5, m_prop)


# ------------------------------------------------------------------ stairs

func _stairs() -> void:
	# stair up to the east rampart, at the south end of the arcade
	_stair_run(Vector3(60.0, 0.0, -104.0), Vector3(76.0, 0.0, -104.0), 4.2, 36, 0.30)
	# and one on the west, north of the arcade
	_stair_run(Vector3(-60.0, 0.0, -6.0), Vector3(-76.0, 0.0, -6.0), 4.2, 36, 0.30)


func _stair_run(from: Vector3, to: Vector3, width: float, steps: int,
		rise: float = 0.30) -> void:
	var d: Vector3 = (to - from) / float(steps)
	var side: Vector3 = Vector3(-d.z, 0.0, d.x).normalized() * (width * 0.5)
	var along_x: bool = absf(d.x) > absf(d.z)
	for i in range(steps):
		var h: float = rise * float(i + 1)
		var p: Vector3 = from + d * (float(i) + 0.5)
		var size: Vector3
		if along_x:
			size = Vector3(absf(d.x) + 0.06, h, width)
		else:
			size = Vector3(width, h, absf(d.z) + 0.06)
		_box(Vector3(p.x, h * 0.5, p.z), size, m_floor, true)
	# side walls, so it reads as a stair and not a ramp
	for k in [-1.0, 1.0]:
		for i in range(steps):
			var h2: float = rise * float(i + 1)
			var p2: Vector3 = from + d * (float(i) + 0.5) + side * k
			var s2: Vector3 = Vector3(absf(d.x) + 0.06, h2, 0.24) if along_x else Vector3(0.24, h2, absf(d.z) + 0.06)
			_box(Vector3(p2.x, h2 * 0.5, p2.z), s2, m_prop, false)


# ------------------------------------------------------------------ props

func _wall_torch(pos: Vector3, rot: Vector3, light: bool = true) -> void:
	_box(pos, Vector3(0.16, 0.16, 0.5), m_iron, false, rot)
	var flame := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.10
	sm.height = 0.28
	sm.radial_segments = 10
	sm.rings = 6
	flame.mesh = sm
	flame.material_override = m_flame
	flame.position = pos + Vector3(0, 0.19, 0)
	add_child(flame)
	flames.append(flame)
	if light:
		var lt := OmniLight3D.new()
		lt.position = pos + Vector3(0, 0.28, 0)
		lt.light_color = Color(1.0, 0.62, 0.30)
		lt.light_energy = 2.4
		lt.omni_range = 12.0
		lt.omni_attenuation = 1.4
		add_child(lt)
		torch_lights.append(lt)


func _lamp(pos: Vector3) -> void:
	# A cast-iron street lamp of the kind that actually stands on the approach:
	# stepped base, fluted column, glazed lantern in a four-post frame, pyramid
	# cap. Nearly five metres to the finial, so it reads as street furniture and
	# not as a garden light.
	var p := pos
	_cyl(p + Vector3(0.0, 0.10, 0.0), 0.42, 0.20, m_iron, true, 12)
	_cyl(p + Vector3(0.0, 0.34, 0.0), 0.32, 0.28, m_iron, false, 12)
	_cyl(p + Vector3(0.0, 0.60, 0.0), 0.21, 0.26, m_iron, false, 12)
	_cyl(p + Vector3(0.0, 0.79, 0.0), 0.25, 0.12, m_iron, false, 12)
	# fluted shaft: a slim column with three collars, so the silhouette has
	# something to catch the light all the way up
	_cyl(p + Vector3(0.0, 2.32, 0.0), 0.085, 2.94, m_iron, false, 12)
	for i in range(3):
		_cyl(p + Vector3(0.0, 1.18 + float(i) * 0.94, 0.0), 0.115, 0.09, m_iron, false, 12)
	_cyl(p + Vector3(0.0, 3.84, 0.0), 0.17, 0.14, m_iron, false, 12)
	# scroll brackets under the lantern
	for sx in [-1.0, 1.0]:
		_box(p + Vector3(float(sx) * 0.16, 3.96, 0.0), Vector3(0.32, 0.05, 0.05), m_iron, false)
		_box(p + Vector3(float(sx) * 0.31, 4.06, 0.0), Vector3(0.05, 0.22, 0.05), m_iron, false)
	# lantern: four glass panes in a cast frame
	_cyl(p + Vector3(0.0, 4.04, 0.0), 0.35, 0.08, m_iron, false, 4)
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			_box(p + Vector3(float(cx) * 0.225, 4.32, float(cz) * 0.225),
				Vector3(0.055, 0.56, 0.055), m_iron, false)
	for cx2 in [-1.0, 1.0]:
		_box(p + Vector3(float(cx2) * 0.215, 4.32, 0.0), Vector3(0.018, 0.50, 0.42),
			m_lamp, false)
	for cz2 in [-1.0, 1.0]:
		_box(p + Vector3(0.0, 4.32, float(cz2) * 0.215), Vector3(0.42, 0.50, 0.018),
			m_lamp, false)
	_cyl(p + Vector3(0.0, 4.60, 0.0), 0.37, 0.06, m_iron, false, 4)
	# cap: a squat pyramid, then the ball finial
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.36
	cm.height = 0.34
	cm.radial_segments = 4
	cap.mesh = cm
	cap.material_override = m_iron
	cap.position = p + Vector3(0.0, 4.80, 0.0)
	cap.rotation.y = PI * 0.25
	add_child(cap)
	_sph(p + Vector3(0.0, 5.04, 0.0), 0.075, 1.0, m_iron)


func _street_furniture() -> void:
	# The approach in every photograph of the Wada is a normal working street:
	# cast-iron lamps along the kerb, benches on the verge, a low plinth wall.
	# Not a bazaar canyon — just the furniture that is actually there.
	# the causeway surface is at 0.27, so the lamp feet stand on it, not in it
	for i in range(3):
		for sx in [-1.0, 1.0]:
			_lamp(Vector3(float(sx) * 5.80, 0.27, 7.0 + float(i) * 9.5))
	for sx2 in [-1.0, 1.0]:
		_lamp(Vector3(float(sx2) * 5.80, 0.27, 3.0))
	# benches on the plain either side of the causeway
	for sx2 in [-1.0, 1.0]:
		var bx: float = float(sx2) * 11.0
		_box(Vector3(bx, 0.26, 22.0), Vector3(0.62, 0.10, 2.1), m_wood, true)
		_box(Vector3(bx - float(sx2) * 0.28, 0.62, 22.0), Vector3(0.10, 0.62, 2.1), m_wood,
			false, Vector3(0.0, 0.0, float(sx2) * 12.0))
		for sz in [-1.0, 1.0]:
			_box(Vector3(bx, 0.14, 22.0 + float(sz) * 0.85), Vector3(0.52, 0.30, 0.08),
				m_iron, false)
	# a low stone plinth and iron railing along the west verge
	_box(Vector3(-13.6, 0.28, 18.0), Vector3(0.55, 0.56, 26.0), m_wall, true)
	for i in range(14):
		var rz: float = 6.0 + float(i) * 1.85
		_box(Vector3(-13.6, 0.90, rz), Vector3(0.07, 0.70, 0.07), m_iron, false)
		_box(Vector3(-13.6, 1.24, rz + 0.9), Vector3(0.05, 0.05, 1.85), m_iron, false)


func _props() -> void:
	_street_furniture()
	_floor_wear()
	_puddles()
	_wall_moss()

	# barrels by the gate and the arcade: the fort is inhabited, not a diagram
	for i in range(3):
		_barrel(Vector3(-7.0 + float(i) * 1.05, 0.0, 4.0 + float(i % 2) * 0.7),
			0.36, 0.90, float(i) * 31.0)
	_barrel(Vector3(72.0, 0.0, -52.4), 0.40, 1.00, 12.0)
	_barrel(Vector3(72.6, 0.0, -54.0), 0.34, 0.86, 63.0)
	_barrel(Vector3(-71.8, 0.0, -77.0), 0.38, 0.94, 24.0)
	# a bullock cart, and two spare wheels leaning on the stone
	_cart(Vector3(8.9, 0.0, 5.4), 22.0)
	_wheel(Vector3(8.2, 0.77, 2.9), 0.77, 98.0, 11.0)
	_wheel(Vector3(70.2, 0.73, -60.0), 0.73, 86.0, -12.0)
	# stone planters flanking the inner gate
	for px in [-12.0, 12.0]:
		_planter(Vector3(px, 0.0, -36.6), 1.15)
	_planter(Vector3(-19.0, 0.0, -47.5), 1.05)
	_planter(Vector3(19.0, 0.0, -49.0), 1.05)
	# benches along the arcade
	for i in range(4):
		var z: float = -48.0 - float(i) * 11.0
		_box(Vector3(-60.0, 0.34, z), Vector3(1.0, 0.44, 3.0), m_prop, true)
		_box(Vector3(60.0, 0.34, z), Vector3(1.0, 0.44, 3.0), m_prop, true)
	# pots at the inner gate
	for i in range(4):
		var px: float = -4.2 + float(i) * 2.8
		_cyl(Vector3(px, 0.34, -36.4), 0.28, 0.68, m_prop, true, 12)
	# a few fallen beams on the Diwan plinth
	for i in range(3):
		_box(Vector3(-30.0 + float(i) * 2.0, 1.78, -64.0 + float(i) * 0.6),
			Vector3(0.35, 0.35, 5.0), m_wood, false, Vector3(0, float(i) * 14.0, 0))
	# the well
	var wp: Vector3 = Vector3(24.0, 0.0, -37.0)
	_cyl(wp + Vector3(0, 0.5, 0), 1.9, 1.0, m_wall, true, 22)
	_cyl(wp + Vector3(0, 1.02, 0), 2.05, 0.12, m_prop, false, 22)
	_cyl(wp + Vector3(0, 0.98, 0), 1.55, 0.02, m_void, false, 22)
	_box(wp + Vector3(-1.7, 1.7, 0), Vector3(0.2, 2.4, 0.2), m_wood, false)
	_box(wp + Vector3(1.7, 1.7, 0), Vector3(0.2, 2.4, 0.2), m_wood, false)
	_box(wp + Vector3(0, 2.85, 0), Vector3(3.7, 0.2, 0.2), m_wood, false)
	_cyl(wp + Vector3(0, 2.65, 0), 0.08, 0.35, m_iron, false, 8)
	_box(wp + Vector3(0, 1.95, 0), Vector3(0.04, 1.3, 0.04), m_iron, false)
	# a stone bench and a broken pillar in the forecourt
	_box(Vector3(-12.0, 0.3, -14.0), Vector3(4.0, 0.4, 1.0), m_prop, true)
	_box(Vector3(14.0, 0.9, -26.0), Vector3(0.8, 1.8, 0.8), m_wall, true, Vector3(0, 18, 9))


func _floor_wear() -> void:
	# Two centuries of settlement. Thin slabs ride a centimetre proud or sink a
	# centimetre low, a degree or two off level; the edges catch the sun and the
	# court floor stops reading as one flat plane. No collision: they are too
	# shallow to trip on.
	_rng.seed = 5150
	for i in range(78):
		var px: float = _rng.randf_range(-66.0, 66.0)
		var pz: float = _rng.randf_range(-108.0, -9.0)
		var sy: float = _rng.randf_range(0.030, 0.055)
		var sxz: float = _rng.randf_range(0.50, 1.15)
		var y: float = 0.010 + _rng.randf_range(0.0, 0.022)
		_box(Vector3(px, y, pz), Vector3(sxz, sy, sxz * _rng.randf_range(0.65, 1.35)),
			m_floor, false, Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf_range(0.0, 180.0),
				_rng.randf_range(-1.6, 1.6)))
	# a handful of larger flags that have lifted at one corner
	for i in range(14):
		var lx: float = _rng.randf_range(-40.0, 40.0)
		var lz: float = _rng.randf_range(-96.0, -14.0)
		var ls: float = _rng.randf_range(1.25, 2.10)
		_box(Vector3(lx, 0.018, lz), Vector3(ls, 0.045, ls * _rng.randf_range(0.75, 1.25)),
			m_floor, false, Vector3(_rng.randf_range(-0.9, 0.9), _rng.randf_range(0.0, 180.0),
				_rng.randf_range(-0.9, 0.9)))
	# fallen masonry, half sunk into the ground along the wall feet
	for i in range(30):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var rx2: float = side * _rng.randf_range(64.0, 73.5)
		var rz2: float = _rng.randf_range(-112.0, -8.0)
		var s2: float = _rng.randf_range(0.22, 0.60)
		_box(Vector3(rx2, s2 * 0.30, rz2), Vector3(s2, s2 * 0.62, s2 * 0.82),
			m_prop, false, Vector3(_rng.randf_range(-14.0, 14.0), _rng.randf_range(0.0, 180.0),
				_rng.randf_range(-14.0, 14.0)))


func _puddles() -> void:
	# The reference's courtyard is wet: broad shallow pools that hold a mirror
	# of the blue sky. They are flat polygons a few millimetres thick, so they
	# cost one draw and no collision.
	_rng.seed = 3391
	var spots: Array[Vector3] = [
		Vector3(-9.0, 0.0, 2.0), Vector3(8.5, 0.0, -3.0), Vector3(-15.0, 0.0, -8.0),
		Vector3(10.5, 0.0, -21.0), Vector3(-17.0, 0.0, -31.0), Vector3(6.0, 0.0, -45.0),
		Vector3(-9.0, 0.0, -58.0), Vector3(23.0, 0.0, -71.0), Vector3(-29.0, 0.0, -84.0),
		Vector3(4.5, 0.0, -96.0), Vector3(32.0, 0.0, -53.0), Vector3(-42.0, 0.0, -66.0),
		Vector3(17.0, 0.0, -100.0), Vector3(-6.0, 0.0, -76.0),
	]
	for c in spots:
		# keep off the processional axis, which is a raised paved strip
		if absf(c.x) < 6.2:
			c.x += 7.2 * (1.0 if c.x >= 0.0 else -1.0)
		_puddle(Vector3(c.x, 0.042, c.z), _rng.randf_range(0.55, 1.65))


func _puddle(c: Vector3, r: float) -> void:
	var n: int = 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector3] = []
	var phase: float = _rng.randf() * TAU
	for i in range(n):
		var a: float = TAU * float(i) / float(n)
		var rr: float = r * (0.72 + 0.28 * sin(a * 3.0 + phase)
			+ 0.16 * sin(a * 5.0 - phase * 0.7))
		pts.append(c + Vector3(cos(a) * rr, 0.0, sin(a) * rr * _rng.randf_range(0.72, 1.0)))
	for i in range(n):
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[(i + 1) % n]
		# one flat fan; the winding is chosen so it faces up
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(c)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(p1)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p0)
	var mesh: ArrayMesh = st.commit()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m_puddle
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _wall_moss() -> void:
	# Moss grows where water sits: along the foot of the curtain walls and the
	# south face, in low cushions of different sizes. 60 clumps, one draw after
	# batching.
	_rng.seed = 8823
	for i in range(46):
		var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var r: float = _rng.randf_range(0.22, 0.46)
		var mx: float = side * (77.30 - r * 0.55)
		var mz: float = _rng.randf_range(-116.0, -5.0)
		_sph(Vector3(mx, 0.06 + r * 0.10, mz), r, 0.30, m_moss)
	for i in range(22):
		var sx: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var r2: float = _rng.randf_range(0.20, 0.42)
		var mxx: float = sx * _rng.randf_range(33.0, 74.0)
		_sph(Vector3(mxx, 0.05 + r2 * 0.10, -119.30 + r2 * 0.55), r2, 0.28, m_moss)


# ------------------------------------------------------------------ trees

var _bark: StandardMaterial3D
var _leaf_mat: ShaderMaterial
var _leaf_sprig := false
var _rng := RandomNumberGenerator.new()


func _tree_materials() -> void:
	# Built before the first branch, not lazily: a null material renders as
	# default white, which is exactly how the court tree lost its bark.
	if _bark == null:
		_bark = _mk(TEX.bark(), Color(0.90, 0.87, 0.80), 0.97, true, 2.2)
		_bark.uv1_triplanar = true
	if _leaf_mat == null:
		_leaf_mat = ShaderMaterial.new()
		_leaf_mat.shader = load("res://shaders/leaf.gdshader") as Shader
		_leaf_sprig = ResourceLoader.exists("res://textures/leaf_sprig.png")
		if _leaf_sprig:
			_leaf_mat.set_shader_parameter("albedo_tex", TEX.sprig())
			_leaf_mat.set_shader_parameter("scissor", 0.32)
		else:
			# the single-leaf fallback needs many more, smaller cards to read
			_leaf_mat.set_shader_parameter("albedo_tex", TEX.leaf())
			_leaf_mat.set_shader_parameter("scissor", 0.42)
		_leaf_mat.set_shader_parameter("sway", 1.0)


func _branch(a: Vector3, b: Vector3, r0: float, r1: float, seg: int = 7) -> void:
	var d: Vector3 = b - a
	var L: float = d.length()
	if L < 0.02:
		return
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r1
	cm.bottom_radius = r0
	cm.height = L
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = _bark
	mi.position = (a + b) * 0.5
	var dir: Vector3 = d / L
	var up := Vector3(0, 1, 0)
	var axis: Vector3 = up.cross(dir)
	var ang: float = acos(clampf(up.dot(dir), -1.0, 1.0))
	if axis.length() > 0.0001:
		mi.transform.basis = Basis(axis.normalized(), ang)
	add_child(mi)


func _leaf_canopy(centre: Vector3, rx: float, ry: float, rz: float, k: float,
		pendant: bool = false) -> void:
	# Each card carries a whole spray of leaves (tools/gen_leafs.py), not a
	# single leaf. The crown is still sampled as an even shell, but every
	# triangle now contributes twenty leaves, so the silhouette is fine and the
	# gaps between cards are small. Same triangle budget, far more foliage.
	var total: int = int((1400.0 if _leaf_sprig else 2250.0) * clampf(k * k, 0.16, 2.40))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(total):
		var u: float = _rng.randf() * TAU
		var v: float = acos(clampf(_rng.randf_range(-1.0, 1.0), -1.0, 1.0))
		var shell: bool = _rng.randf() < 0.82
		var rr: float = 1.0 if shell else pow(_rng.randf(), 0.40) * 0.90
		var dy: float = cos(v)
		if dy < 0.0:
			dy *= 0.84
		var off := Vector3(sin(v) * cos(u) * rx * rr, dy * ry * rr, sin(v) * sin(u) * rz * rr)
		if off.y < -ry * 0.66 and _rng.randf() < 0.45:
			continue
		var jitter: float = 0.26 * k
		var pp: Vector3 = centre + off + Vector3(_rng.randfn(0.0, jitter),
			_rng.randfn(0.0, jitter * 0.8), _rng.randfn(0.0, jitter))

		var hk: float = clampf((off.y / maxf(ry, 0.05) * 0.5 + 0.5)
			+ _rng.randf_range(-0.16, 0.16), 0.0, 1.0)
		# the texture already carries the green; this only lifts the sunlit top
		var warm: float = 0.88 + 0.22 * hk
		var col := Color(warm * _rng.randf_range(0.97, 1.03),
			warm * _rng.randf_range(0.99, 1.06), warm * _rng.randf_range(0.93, 1.00))
		if _rng.randf() < 0.045:
			col = col.lerp(Color(1.22, 0.94, 0.52), _rng.randf_range(0.30, 0.70))

		var sz: float = _rng.randf_range(0.58, 0.86) * (0.90 + 0.12 * k)
		if not _leaf_sprig:
			sz = _rng.randf_range(0.36, 0.52) * (0.88 + 0.16 * k)
		var outward: Vector3 = off.normalized() if off.length() > 0.001 else Vector3.UP
		var nrm: Vector3 = (outward * _rng.randf_range(0.35, 0.95)
			+ Vector3(_rng.randfn(0.0, 0.55), _rng.randfn(0.0, 0.42), _rng.randfn(0.0, 0.55))).normalized()
		var tang: Vector3 = nrm.cross(Vector3(0.0, 1.0, 0.0))
		if tang.length() < 0.15:
			tang = nrm.cross(Vector3(1.0, 0.0, 0.0))
		tang = tang.normalized()
		var bit: Vector3 = nrm.cross(tang).normalized()
		var roll: float = _rng.randf() * TAU
		var t2: Vector3 = (tang * cos(roll) + bit * sin(roll)).normalized()
		var b2: Vector3 = nrm.cross(t2).normalized()
		var hw: float = sz * 0.5
		var p0: Vector3 = pp - t2 * hw - b2 * hw
		var p1: Vector3 = pp + t2 * hw - b2 * hw
		var p2: Vector3 = pp + t2 * hw + b2 * hw
		var p3: Vector3 = pp - t2 * hw + b2 * hw
		_quad_uv(st, p0, p1, p2, p3, nrm, col)

	if pendant:
		# banyan: sprays hanging below the crown rim
		for i in range(12):
			var a2: float = TAU * float(i) / 12.0 + 0.7
			var pc: Vector3 = centre + Vector3(cos(a2) * rx * 0.78, -ry * _rng.randf_range(0.34, 0.86),
				sin(a2) * rz * 0.78)
			for j in range(5):
				var q: Vector3 = pc + Vector3(_rng.randfn(0.0, 0.42), _rng.randfn(0.0, 0.40),
					_rng.randfn(0.0, 0.42))
				var n2 := Vector3(_rng.randfn(0.0, 0.7), _rng.randfn(0.0, 0.5), _rng.randfn(0.0, 0.7)).normalized()
				var t3: Vector3 = n2.cross(Vector3(0.0, 1.0, 0.0))
				if t3.length() < 0.15:
					t3 = n2.cross(Vector3(1.0, 0.0, 0.0))
				t3 = t3.normalized()
				var b3: Vector3 = n2.cross(t3).normalized()
				var s2: float = _rng.randf_range(0.62, 0.92) * (0.85 + 0.15 * k)
				var h3: float = s2 * 0.5
				var q0: Vector3 = q - t3 * h3 - b3 * h3
				var q1: Vector3 = q + t3 * h3 - b3 * h3
				var q2: Vector3 = q + t3 * h3 + b3 * h3
				var q3v: Vector3 = q - t3 * h3 + b3 * h3
				_quad_uv(st, q0, q1, q2, q3v, n2, Color(0.84, 0.92, 0.84))

	var mesh: ArrayMesh = st.commit()
	if mesh == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _leaf_mat
	add_child(mi)


func _quad_uv(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3,
		n: Vector3, col: Color) -> void:
	# a two-triangle card with the texture mapped once across it, corners in order
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(p0)
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2(1.0, 1.0))
	st.add_vertex(p1)
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(p2)
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 1.0))
	st.add_vertex(p0)
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2(1.0, 0.0))
	st.add_vertex(p2)
	st.set_color(col)
	st.set_normal(n)
	st.set_uv(Vector2(0.0, 0.0))
	st.add_vertex(p3)


func _leaf_particles(pos: Vector3, radius: float, crown_y: float, count: int) -> void:
	# Falling leaves. A continuous emitter under the crown, drifting on the
	# wind: the court is never completely still.
	var p := GPUParticles3D.new()
	p.amount = count
	p.lifetime = 19.0
	p.preprocess = 12.0
	p.position = pos + Vector3(0, crown_y, 0)
	p.visibility_aabb = AABB(Vector3(-radius * 2.5, -crown_y - 1.0, -radius * 2.5),
		Vector3(radius * 5.0, crown_y + 2.5, radius * 5.0))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(radius * 0.85, radius * 0.55, radius * 0.85)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 36.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.26
	pm.gravity = Vector3(0.20, -0.46, 0.06)
	pm.angular_velocity_min = -180.0
	pm.angular_velocity_max = 180.0
	pm.scale_min = 0.5
	pm.scale_max = 1.0
	pm.color = Color(0.46, 0.47, 0.24, 0.96)
	# a leaf does not fall in a straight line: it stalls, slips sideways and
	# catches every eddy. Cheap curl noise gives each one its own path.
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.55
	pm.turbulence_noise_scale = 3.2
	pm.turbulence_noise_speed = Vector3(0.06, 0.02, 0.05)
	pm.turbulence_influence_min = 0.04
	pm.turbulence_influence_max = 0.14
	pm.damping_min = 0.02
	pm.damping_max = 0.10
	# green leaves fade to straw as they dry on the way down
	var grad := Gradient.new()
	grad.set_color(0, Color(0.42, 0.47, 0.20, 1.0))
	grad.set_color(1, Color(0.62, 0.48, 0.20, 1.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.105, 0.075)
	var lm := StandardMaterial3D.new()
	lm.albedo_texture = TEX.leaf()
	lm.vertex_color_use_as_albedo = true
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	lm.roughness = 0.9
	quad.material = lm
	p.draw_pass_1 = quad
	add_child(p)


func _tree(pos: Vector3, scale_k: float, kind: int = 0) -> void:
	# Two living habits: a broad banyan (kind 0) with a low wide crown, hanging
	# mass and aerial roots, and a taller neem (kind 1) with a narrow high
	# canopy. Kind 2 is the third stage of a tree's life: dead, barkless, no
	# leaves, the limbs silver where the weather has scoured them.
	var dead: bool = kind == 2
	_rng.seed = int(pos.x * 31.0 + pos.z * 17.0 + scale_k * 100.0 + float(kind) * 7.0)
	var h: float = (6.4 if kind == 0 else (5.4 if dead else 7.6)) * scale_k
	var trunk_r: float = (0.46 if kind == 0 else (0.42 if dead else 0.32)) * scale_k
	var base: Vector3 = pos
	var lean := Vector3(_rng.randf_range(-0.28, 0.28), 0.0, _rng.randf_range(-0.28, 0.28)) * scale_k

	var rx: float = (4.7 if kind == 0 else (3.6 if dead else 2.6)) * scale_k
	var ry: float = (2.95 if kind == 0 else (2.55 if dead else 2.05)) * scale_k
	var rz: float = rx * 0.94
	var crown: Vector3 = pos + Vector3(lean.x, h * (0.86 if kind == 0 else 1.00), lean.z)

	# buttress roots: a real banyan sits in a flare of root, not on a pole
	var n_but: int = 5 if kind == 0 else (4 if dead else 3)
	for i in range(n_but):
		var ba: float = TAU * float(i) / float(n_but) + _rng.randf_range(-0.40, 0.40)
		_branch(base + Vector3(cos(ba) * trunk_r * 0.75, 0.06, sin(ba) * trunk_r * 0.75),
			base + Vector3(cos(ba) * trunk_r * (2.05 if kind == 0 else 1.55), 0.58 * scale_k,
				sin(ba) * trunk_r * (2.05 if kind == 0 else 1.55)),
			trunk_r * 0.52, trunk_r * 0.11, 6)

	# root flare, then the bole, slightly leaning
	_branch(base, base + Vector3(0, 0.60, 0) * scale_k, trunk_r * 1.45, trunk_r * 1.08, 9)
	_branch(base + Vector3(0, 0.50, 0) * scale_k, base + Vector3(0, h * 0.54, 0) + lean,
		trunk_r * 1.04, trunk_r * 0.60, 9)
	var fork: Vector3 = base + Vector3(0, h * 0.52, 0) + lean

	# primary limbs, each forking once; the tips are where the leaf sprays sit
	var n_branch: int = 5 if kind == 0 else 4
	for bi in range(n_branch):
		var a: float = TAU * float(bi) / float(n_branch) + _rng.randf_range(-0.35, 0.35)
		var reach: float = (_rng.randf_range(1.9, 3.2) if kind == 0 else _rng.randf_range(1.2, 2.2)) * scale_k
		var up: float = _rng.randf_range(0.30, 0.72) * h
		var tip: Vector3 = fork + Vector3(cos(a) * reach, up, sin(a) * reach)
		_branch(fork, tip, trunk_r * 0.52, trunk_r * 0.15, 7)
		var a2: float = a + _rng.randf_range(-0.65, 0.65)
		var tip2: Vector3 = tip + Vector3(cos(a2) * reach * 0.42,
			_rng.randf_range(0.25, 0.85) * scale_k, sin(a2) * reach * 0.42)
		_branch(tip, tip2, trunk_r * 0.19, trunk_r * 0.055, 5)

	# limbs that reach into the crown: bare wood seen through leaves is what
	# stops a canopy reading as a green ball floating on a stick
	for bi in range(4 if dead else (3 if kind == 0 else 2)):
		var ia: float = TAU * float(bi) / 3.0 + _rng.randf_range(-0.6, 0.6)
		var iend: Vector3 = crown + Vector3(cos(ia) * rx * _rng.randf_range(0.30, 0.68),
			_rng.randf_range(-0.30, 0.40) * ry, sin(ia) * rz * _rng.randf_range(0.30, 0.68))
		_branch(fork, iend, trunk_r * 0.30, trunk_r * 0.055, 5)

	# aerial roots: the banyan's signature. Thin, tapered, hanging free below
	# the crown, never touching the ground, so they read as roots and not as
	# scaffolding.
	if kind == 0 and not dead:
		for i in range(18):
			var ra: float = _rng.randf() * TAU
			var rr2: float = rx * _rng.randf_range(0.35, 0.92)
			var start: Vector3 = crown + Vector3(cos(ra) * rr2, -ry * _rng.randf_range(0.05, 0.55),
				sin(ra) * rr2 * 0.9)
			var hang: float = _rng.randf_range(0.7, 2.3) * scale_k
			var drift := Vector3(_rng.randf_range(-0.18, 0.18), 0.0, _rng.randf_range(-0.18, 0.18))
			var midp: Vector3 = start + Vector3(0, -hang * 0.62, 0) + drift
			var endp: Vector3 = midp + Vector3(drift.x * 0.6, -hang * 0.38, drift.z * 0.6) \
				+ Vector3(_rng.randf_range(-0.10, 0.10), 0.0, _rng.randf_range(-0.10, 0.10))
			_branch(start, midp, 0.042 * scale_k, 0.022 * scale_k, 5)
			_branch(midp, endp, 0.022 * scale_k, 0.006 * scale_k, 4)

	if not dead:
		_leaf_canopy(crown, rx, ry, rz, scale_k, kind == 0)
		_leaf_particles(pos, rx * 0.82, h * 0.86,
			int((60 if kind == 0 else 40) * clampf(scale_k, 0.45, 1.4)))


func _trees() -> void:
	_tree_materials()
	# the big court tree (the reference's silhouette), garden trees either side
	_tree(Vector3(-10.0, 0.0, -55.0), 1.55, 0)
	_tree(Vector3(-46.0, 0.0, -62.0), 1.08, 1)
	_tree(Vector3(40.0, 0.0, -64.0), 1.00, 1)
	_tree(Vector3(-40.0, 0.0, -23.0), 0.92, 0)
	_tree(Vector3(40.0, 0.0, -20.0), 0.82, 1)
	_tree(Vector3(-14.0, -0.10, 14.0), 0.85, 0)
	_tree(Vector3(16.0, -0.10, 18.0), 0.72, 1)
	# further back along the plain, so the approach has depth instead of two
	# specimen trees on an empty field
	_tree(Vector3(24.0, -0.10, 30.0), 0.80, 1)
	_tree(Vector3(-23.0, -0.10, 33.0), 0.76, 0)
	_tree(Vector3(31.0, -0.10, 9.0), 0.66, 1)
	# the other stages of a tree's life, so the avenue is a grove and not a
	# row of clones: a dead banyan struck by lightning, and two young trees
	_tree(Vector3(-24.0, -0.10, 8.0), 0.70, 2)
	_tree(Vector3(19.5, -0.10, 12.0), 0.40, 1)
	_tree(Vector3(13.0, -0.07, 27.5), 0.34, 0)


var _grass_mat: ShaderMaterial
var _groundleaf_mat: ShaderMaterial


func _grass_materials() -> void:
	if _grass_mat == null:
		_grass_mat = ShaderMaterial.new()
		_grass_mat.shader = load("res://shaders/leaf.gdshader") as Shader
		_grass_mat.set_shader_parameter("albedo_tex", TEX.grass())
		_grass_mat.set_shader_parameter("sway", 1.7)
		_grass_mat.set_shader_parameter("scissor", 0.34)
	if _groundleaf_mat == null:
		_groundleaf_mat = ShaderMaterial.new()
		_groundleaf_mat.shader = load("res://shaders/leaf.gdshader") as Shader
		_groundleaf_mat.set_shader_parameter("albedo_tex", TEX.leaf())
		_groundleaf_mat.set_shader_parameter("sway", 0.0)
		_groundleaf_mat.set_shader_parameter("scissor", 0.42)


func _add_card(st: SurfaceTool, base: Vector3, dir: Vector3, w: float, h: float,
		col: Color, lean: Vector3 = Vector3.ZERO) -> void:
	var side: Vector3 = Vector3(-dir.z, 0.0, dir.x).normalized() * (w * 0.5)
	var top: Vector3 = base + Vector3(0.0, h, 0.0) + lean
	var n: Vector3 = dir.cross(Vector3.UP).normalized()
	var bl: Vector3 = base - side
	var br: Vector3 = base + side
	var tr: Vector3 = top + side
	var tl: Vector3 = top - side
	_quad_uv(st, bl, br, tr, tl, n, col)


func _clump(st: SurfaceTool, p: Vector3, size: float) -> void:
	# two crossed cards make a tuft that reads from every angle for four tris
	var a: float = _rng.randf() * TAU
	var tone: float = _rng.randf_range(0.82, 1.12)
	var col := Color(tone * 1.02, tone * 1.04, tone * 0.88)
	var lean := Vector3(_rng.randf_range(-0.10, 0.10), 0.0, _rng.randf_range(-0.10, 0.10)) * size
	_add_card(st, p, Vector3(cos(a), 0.0, sin(a)), size * 0.78, size,
		Color(col.r, col.g, col.b), lean)
	_add_card(st, p, Vector3(cos(a + 1.57), 0.0, sin(a + 1.57)), size * 0.78, size * 0.88,
		Color(col.r * 0.92, col.g * 0.94, col.b * 0.90), lean * 0.6)


func _grass_patch(st: SurfaceTool, p: Vector3, size: float, n: int = 6) -> void:
	for i in range(n):
		var off := Vector3(_rng.randf_range(-0.35, 0.35), 0.0, _rng.randf_range(-0.35, 0.35)) * size
		_clump(st, p + off, size * _rng.randf_range(0.55, 1.15))


func _grass() -> void:
	# The reference photograph is mostly verge: wild monsoon grass along every
	# wall foot, around the garden kerbs and up the sides of the approach. This
	# is what stops the court reading as a car park with a fort on it.
	_grass_materials()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rng.seed = 771

	# along the inside of the curtain walls
	for i in range(260):
		var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var x: float = side * _rng.randf_range(72.6, 77.0)
		var z: float = _rng.randf_range(-118.0, -4.0)
		_grass_patch(st, Vector3(x, 0.02, z), _rng.randf_range(0.65, 1.15), 4)

	# the approach: both sides of the causeway, at plain level
	for i in range(300):
		var side2: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var x2: float = side2 * _rng.randf_range(7.3, 15.0)
		var z2: float = _rng.randf_range(2.5, 34.0)
		_grass_patch(st, Vector3(x2, -0.10, z2), _rng.randf_range(0.7, 1.3), 4)

	# in front of the gate, tufts through the paving joints
	for i in range(120):
		var x3: float = _rng.randf_range(-13.0, 13.0)
		var z3: float = _rng.randf_range(3.0, 30.0)
		if absf(x3) < 7.2:
			continue
		_grass_patch(st, Vector3(x3, -0.10, z3), _rng.randf_range(0.4, 0.8), 2)

	# garden edges
	for i in range(160):
		var gx: float = _rng.randf_range(-12.0, 12.0)
		var gz: float = _rng.randf_range(-12.0, 12.0)
		_grass_patch(st, Vector3(gx - 38.0, 0.12, gz - 21.0), _rng.randf_range(0.35, 0.75), 2)
		_grass_patch(st, Vector3(gx + 38.0, 0.12, gz - 21.0), _rng.randf_range(0.35, 0.75), 2)

	# joints and cracks across the main court: sparse, low
	for i in range(620):
		var px: float = _rng.randf_range(-72.0, 72.0)
		var pz: float = _rng.randf_range(-116.0, -3.0)
		if absf(px) < AXIS_W * 0.5 + 0.8 and pz > -100.0:
			continue
		if _rng.randf() > 0.35:
			continue
		_grass_patch(st, Vector3(px, 0.02, pz), _rng.randf_range(0.20, 0.42), 1)

	# a thick ring of grass at the foot of the great court tree
	for i in range(220):
		var a: float = _rng.randf() * TAU
		var r: float = _rng.randf_range(4.6, 8.2)
		_grass_patch(st, Vector3(-10.0 + cos(a) * r, 0.03, -55.0 + sin(a) * r),
			_rng.randf_range(0.55, 1.0), 2)

	# verges along the processional axis, where the paving meets the gardens
	for i in range(260):
		var side3: float = -1.0 if _rng.randf() < 0.5 else 1.0
		var ax: float = side3 * _rng.randf_range(5.6, 7.6)
		var az: float = _rng.randf_range(-104.0, -6.0)
		_grass_patch(st, Vector3(ax, 0.03, az), _rng.randf_range(0.30, 0.62), 2)

	var mesh: ArrayMesh = st.commit()
	if mesh != null:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _grass_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _ground_leaves() -> void:
	# Fallen leaves drift into the corners near the trees. Flat cards an
	# millimetre above the paving, so the court is not a clean swept floor.
	_grass_materials()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_rng.seed = 4411
	var pilots: Array[Vector3] = [Vector3(-10.0, 0.0, -55.0), Vector3(-46.0, 0.0, -62.0),
		Vector3(40.0, 0.0, -64.0), Vector3(-40.0, 0.0, -23.0), Vector3(40.0, 0.0, -20.0),
		Vector3(-14.0, 0.0, 14.0), Vector3(16.0, 0.0, 18.0), Vector3(24.0, 0.0, 30.0),
		Vector3(-23.0, 0.0, 33.0), Vector3(31.0, 0.0, 9.0)]
	for i in range(460):
		var c: Vector3 = pilots[_rng.randi() % pilots.size()]
		var r: float = _rng.randf_range(0.5, 5.5)
		var a: float = _rng.randf() * TAU
		var p := Vector3(c.x + cos(a) * r, 0.03, c.z + sin(a) * r)
		if absf(p.x) > 76.0 or p.z < -117.0 or p.z > 40.0:
			continue
		# the plain outside the gate sits 10 cm below the fort floor: dropped
		# leaves follow the surface they land on instead of hanging in the air
		if p.z > 1.5 and absf(p.x) > 7.1:
			p.y = -0.052 if p.z > 22.0 else -0.082
		var yaw: float = _rng.randf() * TAU
		var dir := Vector3(cos(yaw), 0.0, sin(yaw))
		var warm: float = _rng.randf()
		var col := Color(0.62, 0.50, 0.24).lerp(Color(0.92, 0.78, 0.42), warm)
		col = col.lerp(Color(0.34, 0.32, 0.16), _rng.randf() * 0.45)
		var sz: float = _rng.randf_range(0.10, 0.19)
		# a flat card lying on the ground: build it in the horizontal plane
		var side := Vector3(-dir.z, 0.0, dir.x).normalized() * (sz * 0.5)
		var fwd: Vector3 = dir * (sz * 0.34)
		var p0: Vector3 = p - side - fwd
		var p1: Vector3 = p + side - fwd
		var p2: Vector3 = p + side + fwd
		var p3: Vector3 = p - side + fwd
		var n := Vector3.UP
		_quad_uv(st, p0, p1, p2, p3, n, col)

	var mesh: ArrayMesh = st.commit()
	if mesh != null:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _groundleaf_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


# ------------------------------------------------------------------ horizon

func _horizon() -> void:
	# a low, hazy tree line and the roofs of the old city beyond the walls
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.095, 0.105, 0.090)
	m.roughness = 1.0
	for i in range(26):
		var a: float = TAU * float(i) / 26.0
		var r: float = 108.0 + 18.0 * float(i % 4)
		var px: float = cos(a) * r
		var pz: float = -55.0 + sin(a) * r
		var rad: float = 7.0 + 3.0 * float(i % 5)
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rad
		sm.height = rad * 2.0
		sm.radial_segments = 10
		sm.rings = 5
		mi.mesh = sm
		mi.material_override = m
		mi.position = Vector3(px, -rad * 0.55, pz)
		mi.scale = Vector3(1.0, 0.6, 1.0)
		add_child(mi)


func _shafts() -> void:
	# sun coming through the gate and the inner gate
	_quad(Vector3(1.6, 3.2, 3.4), Vector3(4.2, 11.0, 1), m_shaft, Vector3(-34, -10, 6))
	_quad(Vector3(-1.8, 3.2, 2.2), Vector3(3.2, 10.0, 1), m_shaft, Vector3(-33, 8, -7))
	_quad(Vector3(1.2, 3.0, -37.0), Vector3(3.0, 9.0, 1), m_shaft, Vector3(-32, -8, 5))


# ------------------------------------------------------------------ batching

func _batch_static() -> void:
	var groups := {}
	_collect(self, groups)

	var merged: int = 0
	var draws: int = 0
	for mat in groups.keys():
		var items: Array = groups[mat]
		if items.size() < 2:
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi in items:
			var mesh: Mesh = mi.mesh
			var xf: Transform3D = mi.global_transform
			for si in range(mesh.get_surface_count()):
				st.append_from(mesh, si, xf)
		st.index()
		var out: ArrayMesh = st.commit()
		if out == null:
			continue
		var node := MeshInstance3D.new()
		node.mesh = out
		node.material_override = mat
		node.layers = 1 | 4
		add_child(node)
		for mi in items:
			merged += 1
			mi.get_parent().remove_child(mi)
			mi.queue_free()
		draws += 1
	print("CHHAYA: batched %d meshes into %d draws" % [merged, draws])


func _collect(node: Node, groups: Dictionary) -> void:
	for c in node.get_children():
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var mat: Material = mi.material_override
			if mat != null and mi.mesh != null and not (mi.mesh is QuadMesh) and not (mi.mesh is PlaneMesh):
				var ok: bool = true
				var sm := mat as StandardMaterial3D
				if sm != null and sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					ok = false
				if ok:
					if not groups.has(mat):
						groups[mat] = []
					groups[mat].append(mi)
					continue
		if c.get_child_count() > 0:
			_collect(c, groups)


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	t += delta
	for i in range(torch_lights.size()):
		var lt: OmniLight3D = torch_lights[i]
		var ph: float = t * 9.0 + float(i) * 2.1
		lt.light_energy = 1.85 + sin(ph) * 0.14 + sin(ph * 2.7) * 0.08
		if i < flames.size():
			var f: MeshInstance3D = flames[i]
			var s: float = 0.92 + sin(ph * 1.7) * 0.08
			f.scale = Vector3(s, s * (1.0 + sin(ph) * 0.06), s)
