extends Node3D
# CHHAYA — bootstrap. Input map, quality tier, world, player, post FX, HUD.

const WORLD_SCRIPT := preload("res://scripts/World.gd")
const PLAYER := preload("res://Player.tscn")
const POSTFX := preload("res://shaders/postfx.gdshader")

var is_mobile := false
var hud: Label
var fade_rect: ColorRect
var post: ShaderMaterial


func _ready() -> void:
	is_mobile = OS.has_feature("mobile")
	_input_map()

	var world: Node3D = WORLD_SCRIPT.new()
	world.name = "World"
	add_child(world)

	var p := PLAYER.instantiate()
	var sp: Vector3 = world.get("spawn_point")
	p.position = sp
	p.set("respawn_point", sp)
	add_child(p)

	_quality()
	_post()


func _input_map() -> void:
	_add("move_forward", [KEY_W, KEY_UP])
	_add("move_back", [KEY_S, KEY_DOWN])
	_add("move_left", [KEY_A, KEY_LEFT])
	_add("move_right", [KEY_D, KEY_RIGHT])
	_add("run", [KEY_SHIFT])
	_add("crouch", [KEY_CTRL, KEY_C])
	_add("jump", [KEY_SPACE])
	_add("torch", [KEY_F, KEY_T])
	_add("interact", [KEY_E, KEY_ENTER])


func _add(action: String, keys: Array) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


func _quality() -> void:
	var vp := get_viewport()
	# 0.66 upscaled to a 1080p phone screen turns every distant joint and leaf
	# into mush. 0.82 is the quality/heat compromise; mip bias and 8x
	# anisotropy put the tooth back into the stone beyond the middle distance.
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = 0.82 if is_mobile else 1.0
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED if is_mobile else Viewport.SCREEN_SPACE_AA_FXAA
	vp.use_taa = false
	vp.texture_mipmap_bias = -0.25
	vp.set("anisotropic_filtering_level", 3)

	if is_mobile:
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
	else:
		RenderingServer.directional_shadow_atlas_set_size(4096, true)


func _post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.color = Color(1, 1, 1, 1)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post = ShaderMaterial.new()
	post.shader = POSTFX
	# less grain, less fringe, less vignette: the old values read as a soft,
	# dirty lens on a phone instead of as air
	post.set_shader_parameter("grain_amount", 0.018 if is_mobile else 0.026)
	post.set_shader_parameter("aberration", 0.0005 if is_mobile else 0.0006)
	post.set_shader_parameter("vignette_amount", 0.45)
	post.set_shader_parameter("grade_saturation", 1.10)
	post.set_shader_parameter("grade_contrast", 1.02)
	rect.material = post
	layer.add_child(rect)

	# fade in from black
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0, 0, 0, 1)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(fade_rect)

	# debug readout, small and quiet in the corner
	hud = Label.new()
	hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hud.offset_left = -230
	hud.offset_top = 6
	hud.offset_right = -8
	hud.offset_bottom = 44
	hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_theme_font_size_override("font_size", 12)
	hud.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	hud.text = ""
	fade_layer.add_child(hud)

	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 0.0, 3.2).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if hud != null:
		hud.text = "%d fps  |  %d draws" % [
			int(Engine.get_frames_per_second()),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		]
	if fade_rect != null and fade_rect.color.a > 0.0:
		post.set_shader_parameter("fade", 1.0 - fade_rect.color.a * 0.0)
