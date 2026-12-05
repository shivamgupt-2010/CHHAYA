extends CharacterBody3D
# CHHAYA — first-person controller.
# Desktop: WASD + mouse, shift run, ctrl/c crouch, space jump, F torch, esc release.
# Phone: left half joystick, right half look.
# The visible body lives in Body.gd and is parented under the yaw pivot.

const SPEED_WALK := 2.30
const SPEED_RUN := 4.25
const SPEED_CROUCH := 1.25
const ACCEL := 12.0
const AIR_ACCEL := 2.6
const GRAVITY := 20.0
const JUMP_V := 4.8
const EYE := 1.635
const EYE_Z := -0.09

const BODY_SCRIPT := preload("res://scripts/Body.gd")

var yaw: Node3D
var pitch: Node3D
var cam: Camera3D
var body: Node3D

var crouch_k := 0.0
var look_sens := 0.0023
var cam_bob := 0.0
var sway := Vector2.ZERO

var joy_id := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var joy_base: Panel
var joy_knob: Panel
var look_id := -1
var torch_on := false
# If anything ever does open a hole in the level, the player is put back on the
# gate approach instead of falling forever. Cheap insurance, invisible in play.
var respawn_point := Vector3(0.0, 0.45, 27.0)
const FALL_LIMIT := -18.0


func _ready() -> void:
	_build_rig()
	_build_ui()
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _build_rig() -> void:
	var cap := CapsuleShape3D.new()
	cap.radius = 0.27
	cap.height = 1.68
	var cs := CollisionShape3D.new()
	cs.shape = cap
	cs.position = Vector3(0, 0.86, 0)
	add_child(cs)

	yaw = Node3D.new()
	add_child(yaw)

	body = BODY_SCRIPT.new()
	body.name = "Body"
	yaw.add_child(body)
	body.call("set_torch", torch_on)

	pitch = Node3D.new()
	pitch.position = Vector3(0, EYE, EYE_Z)
	yaw.add_child(pitch)

	cam = Camera3D.new()
	cam.fov = 74.0
	cam.near = 0.035
	cam.far = 320.0
	pitch.add_child(cam)
	cam.current = true

	# small fill that only touches the player body (cull mask 4 = layer 3),
	# so hands and clothes read without washing out the world
	var fill := OmniLight3D.new()
	fill.position = Vector3(0.06, -0.20, -0.50)
	fill.light_color = Color(0.80, 0.84, 0.95)
	fill.light_energy = 0.42
	fill.omni_range = 2.4
	fill.omni_attenuation = 2.0
	fill.light_cull_mask = 4
	pitch.add_child(fill)


# ------------------------------------------------------------------ touch ui

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)

	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.30)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.offset_left = -1.5
	dot.offset_top = -1.5
	dot.offset_right = 1.5
	dot.offset_bottom = 1.5
	layer.add_child(dot)

	if not OS.has_feature("mobile"):
		return

	joy_base = Panel.new()
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_base.offset_left = 42
	joy_base.offset_top = -210
	joy_base.offset_right = 182
	joy_base.offset_bottom = -70
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.045)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(70)
	joy_base.add_theme_stylebox_override("panel", sb)
	layer.add_child(joy_base)

	joy_knob = Panel.new()
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_knob.size = Vector2(56, 56)
	joy_knob.position = Vector2(42, 42)
	var kb := StyleBoxFlat.new()
	kb.bg_color = Color(1, 1, 1, 0.20)
	kb.set_corner_radius_all(28)
	joy_knob.add_theme_stylebox_override("panel", kb)
	joy_base.add_child(joy_knob)


# ------------------------------------------------------------------ input

func _apply_look(rel: Vector2) -> void:
	yaw.rotate_y(-rel.x * look_sens)
	pitch.rotation.x = clampf(pitch.rotation.x - rel.y * look_sens, deg_to_rad(-86), deg_to_rad(86))
	sway = sway.lerp(Vector2(-rel.x, -rel.y) * 0.00002, 0.35)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative)
		return

	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenTouch:
		var half: float = get_viewport().get_visible_rect().size.x * 0.44
		if event.pressed:
			if event.position.x < half and joy_id == -1:
				joy_id = event.index
				joy_origin = event.position
			elif look_id == -1:
				look_id = event.index
		else:
			if event.index == joy_id:
				joy_id = -1
				joy_vec = Vector2.ZERO
				if joy_knob != null:
					joy_knob.position = Vector2(42, 42)
			if event.index == look_id:
				look_id = -1
		return

	if event is InputEventScreenDrag:
		var ed := event as InputEventScreenDrag
		if ed.index == joy_id:
			var d: Vector2 = (ed.position - joy_origin) / 62.0
			joy_vec = d.limit_length(1.0)
			if joy_knob != null:
				joy_knob.position = Vector2(42, 42) + joy_vec * 44.0
		elif ed.index == look_id:
			_apply_look(ed.relative * 1.2)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("torch"):
		torch_on = not torch_on
		body.call("set_torch", torch_on)
	elif event.is_action_pressed("ui_cancel"):
		if not OS.has_feature("mobile"):
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# ------------------------------------------------------------------ loop

const STEP_HEIGHT := 0.42
const STEP_PROBE := 0.26


func _try_step() -> void:
	# CharacterBody3D has no stair climbing of its own. Without this the hall
	# plinth, the gate threshold and every doorway become invisible walls.
	if not is_on_floor():
		return
	var push := Vector3(velocity.x, 0.0, velocity.z)
	if push.length() < 0.35:
		return
	var dir: Vector3 = push.normalized()
	if not test_move(global_transform, dir * STEP_PROBE):
		return
	var lift := Vector3(0.0, STEP_HEIGHT, 0.0)
	if test_move(global_transform, lift):
		return
	var lifted := global_transform.translated(lift)
	if test_move(lifted, dir * (STEP_PROBE + 0.10)):
		return
	global_position += lift + dir * (STEP_PROBE + 0.06)


func _physics_process(delta: float) -> void:
	var dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if joy_vec.length() > 0.14:
		dir = joy_vec

	var running: bool = Input.is_action_pressed("run")
	var crouching: bool = Input.is_action_pressed("crouch")

	var speed: float = SPEED_WALK
	if crouching:
		speed = SPEED_CROUCH
	elif running:
		speed = SPEED_RUN
	speed *= clampf(dir.length(), 0.0, 1.0)

	var wish := Vector3.ZERO
	if dir.length() > 0.05:
		wish = (yaw.global_transform.basis * Vector3(dir.x, 0.0, dir.y)).normalized() * speed
		wish.y = 0.0

	var a: float = ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, wish.x, a * delta)
	velocity.z = move_toward(velocity.z, wish.z, a * delta)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_V

	move_and_slide()
	if global_position.y < FALL_LIMIT:
		global_position = respawn_point
		velocity = Vector3.ZERO
	_try_step()

	crouch_k = move_toward(crouch_k, 1.0 if crouching else 0.0, delta * 7.0)
	pitch.position.y = EYE - crouch_k * 0.40

	var hspeed: float = Vector2(velocity.x, velocity.z).length()

	if body != null:
		body.call("animate", delta, hspeed, crouch_k, pitch.rotation.x)

	# camera bob and sway
	var moving: float = clampf(hspeed / SPEED_WALK, 0.0, 1.4)
	cam_bob += delta * (6.0 + hspeed * 1.8) * (1.0 if hspeed > 0.15 else 0.0)
	var bob: float = sin(cam_bob) * 0.021 * moving
	var roll: float = sin(cam_bob * 0.5) * 0.0045 * moving
	cam.position = Vector3(sway.x * 4.0, bob, 0.0)
	cam.rotation.z = roll + sway.y * 3.0
	sway = sway.lerp(Vector2.ZERO, delta * 6.0)
