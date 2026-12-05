extends RefCounted
# CHHAYA — authored time of day and weather.
#
# Nothing in this game simulates a sun. Every scene is lit at one fixed moment,
# because a moving sun destroys composition and costs frames. Twelve presets
# cover all 26 scenes; a scene asks for a name and gets the whole atmosphere.
#
# The rule the presets obey: weather is the emotional barometer. `wada_golden`
# (the first frame) and `rakhgarh_overcast` (the last day) are the two poles.

const SKY_DIR := "res://textures/sky_%s.png"

# Field guide:
#   sky        which baked panorama (golden / day / overcast / night)
#   sky_energy brightness of the panorama itself (dusk dims the same golden sky)
#   elev       sun elevation in degrees; 0 = on the horizon, 90 = overhead
#   yaw        sun compass; -74 puts it behind the player at the gate
#   shadows    whether the sun casts at all (Rakhgarh is the only "no")
#   wet        damp stone: darker albedo, much lower roughness
const WET := {
	"pune_morning": {
		"sky": "golden", "sky_energy": 1.0,
		"elev": 10.0, "yaw": -120.0, "shadows": true,
		"sun_col": Color(1.0, 0.74, 0.50), "sun_energy": 2.9,
		"moon_energy": 0.45,
		"ambient_col": Color(0.30, 0.34, 0.44), "ambient_energy": 2.40,
		"fog_col": Color(0.46, 0.40, 0.34), "fog_density": 0.0032, "fog_height": 6.0,
		"exposure": 1.12, "contrast": 1.02, "saturation": 1.06,
		"wet": 0.45, "dust": 0.15, "mist": 0.10, "wind": 0.15,
	},
	"pune_hard_noon": {
		"sky": "day", "sky_energy": 1.0,
		"elev": 72.0, "yaw": 40.0, "shadows": true,
		"sun_col": Color(1.0, 0.96, 0.88), "sun_energy": 4.0,
		"moon_energy": 0.35,
		"ambient_col": Color(0.36, 0.40, 0.48), "ambient_energy": 2.60,
		"fog_col": Color(0.56, 0.54, 0.50), "fog_density": 0.0026, "fog_height": 8.0,
		"exposure": 1.02, "contrast": 1.08, "saturation": 0.98,
		"wet": 0.0, "dust": 0.65, "mist": 0.0, "wind": 0.10,
	},
	"hotel_afternoon": {
		"sky": "day", "sky_energy": 1.05,
		"elev": 46.0, "yaw": 62.0, "shadows": true,
		"sun_col": Color(1.0, 0.92, 0.80), "sun_energy": 3.0,
		"moon_energy": 0.40,
		"ambient_col": Color(0.38, 0.40, 0.46), "ambient_energy": 2.70,
		"fog_col": Color(0.55, 0.53, 0.50), "fog_density": 0.0018, "fog_height": 10.0,
		"exposure": 1.12, "contrast": 0.99, "saturation": 1.02,
		"wet": 0.0, "dust": 0.25, "mist": 0.0, "wind": 0.05,
	},
	# The default: a clear, ordinary afternoon. Everything the player will lose.
	"wada_day": {
		"sky": "day", "sky_energy": 1.0,
		"elev": 50.0, "yaw": 60.0, "shadows": true,
		"sun_col": Color(1.0, 0.955, 0.895), "sun_energy": 3.05,
		"moon_energy": 0.22,
		"ambient_col": Color(0.46, 0.56, 0.72), "ambient_energy": 1.15,
		"fog_col": Color(0.64, 0.73, 0.88), "fog_density": 0.00055, "fog_height": 14.0,
		"exposure": 1.06, "contrast": 1.02, "saturation": 1.18,
		"wet": 0.10, "dust": 0.25, "mist": 0.0, "wind": 0.15,
	},
	"wada_golden": {
		"sky": "golden", "sky_energy": 1.0,
		"elev": 9.0, "yaw": -74.0, "shadows": true,
		"sun_col": Color(1.0, 0.70, 0.435), "sun_energy": 3.6,
		"moon_energy": 0.50,
		"ambient_col": Color(0.245, 0.235, 0.240), "ambient_energy": 2.70,
		"fog_col": Color(0.36, 0.30, 0.235), "fog_density": 0.0042, "fog_height": 4.0,
		"exposure": 1.14, "contrast": 1.02, "saturation": 1.02,
		"wet": 0.85, "dust": 0.30, "mist": 0.0, "wind": 0.10,
	},
	"wada_dusk": {
		"sky": "golden", "sky_energy": 0.62,
		"elev": 2.0, "yaw": -88.0, "shadows": true,
		"sun_col": Color(1.0, 0.46, 0.26), "sun_energy": 1.6,
		"moon_energy": 0.45,
		"ambient_col": Color(0.200, 0.195, 0.235), "ambient_energy": 2.10,
		"fog_col": Color(0.26, 0.25, 0.34), "fog_density": 0.0055, "fog_height": 3.0,
		"exposure": 1.16, "contrast": 1.05, "saturation": 1.05,
		"wet": 0.75, "dust": 0.20, "mist": 0.10, "wind": 0.05,
	},
	"wada_night": {
		"sky": "night", "sky_energy": 1.0,
		"elev": 38.0, "yaw": 24.0, "shadows": true,
		"sun_col": Color(0.52, 0.62, 0.92), "sun_energy": 0.04,
		"moon_energy": 0.50,
		"ambient_col": Color(0.10, 0.13, 0.22), "ambient_energy": 0.75,
		"fog_col": Color(0.10, 0.12, 0.20), "fog_density": 0.0055, "fog_height": 3.0,
		"exposure": 1.10, "contrast": 1.12, "saturation": 0.90,
		"wet": 0.45, "dust": 0.15, "mist": 0.15, "wind": 0.05,
	},
	"vijay_sunset": {
		"sky": "golden", "sky_energy": 0.92,
		"elev": 6.0, "yaw": -110.0, "shadows": true,
		"sun_col": Color(1.0, 0.60, 0.34), "sun_energy": 3.4,
		"moon_energy": 0.40,
		"ambient_col": Color(0.24, 0.24, 0.32), "ambient_energy": 2.40,
		"fog_col": Color(0.42, 0.33, 0.26), "fog_density": 0.0050, "fog_height": 5.0,
		"exposure": 1.10, "contrast": 1.04, "saturation": 1.04,
		"wet": 0.35, "dust": 0.35, "mist": 0.0, "wind": 0.55,
	},
	"vijay_moon": {
		"sky": "night", "sky_energy": 1.0,
		"elev": 56.0, "yaw": 18.0, "shadows": true,
		"sun_col": Color(0.56, 0.66, 0.96), "sun_energy": 0.03,
		"moon_energy": 0.55,
		"ambient_col": Color(0.09, 0.11, 0.18), "ambient_energy": 0.70,
		"fog_col": Color(0.12, 0.14, 0.22), "fog_density": 0.0060, "fog_height": 2.5,
		"exposure": 1.08, "contrast": 1.14, "saturation": 0.86,
		"wet": 0.30, "dust": 0.10, "mist": 0.25, "wind": 0.35,
	},
	"vijay_fog": {
		"sky": "overcast", "sky_energy": 0.30,
		"elev": -2.0, "yaw": -100.0, "shadows": false,
		"sun_col": Color(0.40, 0.46, 0.58), "sun_energy": 0.0,
		"moon_energy": 0.35,
		"ambient_col": Color(0.20, 0.23, 0.30), "ambient_energy": 1.60,
		"fog_col": Color(0.30, 0.32, 0.36), "fog_density": 0.020, "fog_height": 1.6,
		"exposure": 1.16, "contrast": 1.00, "saturation": 0.78,
		"wet": 0.90, "dust": 0.0, "mist": 1.0, "wind": 0.40,
	},
	"kuldhara_noon": {
		"sky": "day", "sky_energy": 1.06,
		"elev": 78.0, "yaw": 28.0, "shadows": true,
		"sun_col": Color(1.0, 0.97, 0.90), "sun_energy": 4.6,
		"moon_energy": 0.30,
		"ambient_col": Color(0.46, 0.44, 0.40), "ambient_energy": 2.60,
		"fog_col": Color(0.68, 0.62, 0.52), "fog_density": 0.0016, "fog_height": 12.0,
		"exposure": 0.98, "contrast": 1.10, "saturation": 0.82,
		"wet": 0.0, "dust": 1.0, "mist": 0.0, "wind": 0.25,
	},
	"kuldhara_night": {
		"sky": "night", "sky_energy": 1.0,
		"elev": 12.0, "yaw": -62.0, "shadows": true,
		"sun_col": Color(0.62, 0.70, 1.00), "sun_energy": 0.03,
		"moon_energy": 0.62,
		"ambient_col": Color(0.09, 0.11, 0.17), "ambient_energy": 0.70,
		"fog_col": Color(0.11, 0.12, 0.18), "fog_density": 0.0040, "fog_height": 3.0,
		"exposure": 1.10, "contrast": 1.14, "saturation": 0.84,
		"wet": 0.0, "dust": 0.20, "mist": 0.10, "wind": 0.0,
	},
	"rakhgarh_overcast": {
		"sky": "overcast", "sky_energy": 1.0,
		"elev": 34.0, "yaw": 60.0, "shadows": false,
		"sun_col": Color(0.72, 0.75, 0.80), "sun_energy": 0.0,
		"moon_energy": 0.70,
		"ambient_col": Color(0.40, 0.42, 0.46), "ambient_energy": 3.20,
		"fog_col": Color(0.50, 0.51, 0.53), "fog_density": 0.0065, "fog_height": 5.0,
		"exposure": 1.10, "contrast": 0.94, "saturation": 0.86,
		"wet": 0.70, "dust": 0.0, "mist": 0.25, "wind": 0.20,
	},
}


static func names() -> Array:
	var out: Array = WET.keys()
	out.sort()
	return out


static func get_preset(pname: String) -> Dictionary:
	if WET.has(pname):
		return WET[pname] as Dictionary
	push_warning("Weather: unknown preset '%s', using wada_golden" % pname)
	return WET["wada_golden"] as Dictionary


static func apply(p: Dictionary, env: Environment, sun: DirectionalLight3D, moon: DirectionalLight3D,
		sky_mat: PanoramaSkyMaterial, m_floor: StandardMaterial3D, m_street: StandardMaterial3D,
		m_ground: StandardMaterial3D) -> void:
	# ---- sky
	var tex: Texture2D = load(SKY_DIR % String(p["sky"])) as Texture2D
	if tex != null and sky_mat != null:
		sky_mat.panorama = tex
	env.background_energy_multiplier = float(p["sky_energy"])

	# ---- sun and moon
	var elev: float = float(p["elev"])
	var yaw: float = float(p["yaw"])
	if sun != null:
		sun.rotation_degrees = Vector3(-elev, yaw, 0.0)
		sun.light_color = p["sun_col"] as Color
		sun.light_energy = float(p["sun_energy"])
		sun.shadow_enabled = bool(p["shadows"]) and float(p["sun_energy"]) > 0.02
	if moon != null:
		moon.light_energy = float(p["moon_energy"])
		moon.visible = float(p["moon_energy"]) > 0.01

	# ---- air
	env.ambient_light_color = p["ambient_col"] as Color
	env.ambient_light_energy = float(p["ambient_energy"])
	env.fog_light_color = p["fog_col"] as Color
	env.fog_density = float(p["fog_density"])
	env.fog_height = float(p["fog_height"])
	env.fog_sky_affect = clampf(0.30 - float(p["mist"]) * 0.20, 0.05, 0.5)

	# ---- grade
	env.tonemap_exposure = float(p["exposure"])
	env.adjustment_contrast = float(p["contrast"])
	env.adjustment_saturation = float(p["saturation"])

	# ---- wet stone: darker, far glossier. This is the single most photographic
	# thing the game does, so it is driven off one number per scene.
	var wet: float = float(p["wet"])
	var k: float = 1.0 - 0.38 * wet
	if m_floor != null:
		m_floor.albedo_color = Color(k, k * 0.99, k * 0.97)
		m_floor.roughness = lerpf(1.0, 0.30, wet)
	if m_street != null:
		m_street.albedo_color = Color(0.97 * k, 0.96 * k, 0.94 * k)
		m_street.roughness = lerpf(1.0, 0.34, wet)
	if m_ground != null:
		m_ground.albedo_color = Color(0.74 * k, 0.72 * k, 0.67 * k)
		m_ground.roughness = lerpf(1.0, 0.55, wet)
