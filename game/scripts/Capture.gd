extends Node
# CHHAYA — dev-only capture + performance harness.
#
# Why this exists: every visual check used to need a swipe on the phone and a
# timed screencap, and the Vulkan surface dies if the wait is too long. Instead
# the game now teleports itself through a fixed set of poses, writes a PNG and a
# perf line for each, then quits. Same poses every day, so two builds can be
# compared honestly.
#
# Use:  touch res://.capture   ->  press Run in the editor. Delete the file
#       again for normal play.
# Output: res://shots/NN_name.png  and  res://shots/perf.txt

var player: Node3D

# Pose list. pos is the feet position, yaw/pitch in degrees.
# yaw 0 looks down -Z (into the fort from the gate), yaw 180 looks back at the gate.
const POSES: Array = [
	{"name": "01_gate", "pos": Vector3(0.0, 0.30, 30.0), "yaw": 0.0, "pitch": 2.0},
	{"name": "02_gate_up", "pos": Vector3(0.0, 0.30, 9.5), "yaw": 0.0, "pitch": 15.0},
	{"name": "03_passage", "pos": Vector3(0.0, 0.02, -4.0), "yaw": 0.0, "pitch": 0.0},
	{"name": "04_forecourt", "pos": Vector3(0.0, 0.02, -22.0), "yaw": 0.0, "pitch": 2.0},
	{"name": "05_inner_gate", "pos": Vector3(0.0, 0.02, -33.0), "yaw": 0.0, "pitch": 4.0},
	{"name": "06_court", "pos": Vector3(0.0, 0.02, -50.0), "yaw": 38.0, "pitch": 0.0},
	{"name": "07_diwan", "pos": Vector3(-4.0, 0.02, -56.0), "yaw": 54.0, "pitch": 5.0},
	{"name": "08_palace", "pos": Vector3(0.0, 0.02, -88.0), "yaw": 0.0, "pitch": 4.0},
	{"name": "09_arcade", "pos": Vector3(50.0, 0.02, -70.0), "yaw": -80.0, "pitch": 2.0},
	{"name": "10_body", "pos": Vector3(0.0, 0.02, -20.0), "yaw": 0.0, "pitch": -55.0},
	{"name": "11_body_side", "pos": Vector3(0.0, 0.02, -20.0), "yaw": 66.0, "pitch": -18.0},
]

const SETTLE_FRAMES := 22
const SAMPLE_FRAMES := 90

var _lines: Array = []
var _drop := ""


func _ready() -> void:
	if player == null:
		return
	# Stop the player's own physics so every pose sits at exactly the height we
	# asked for instead of sinking during the settle frames.
	player.set_physics_process(false)
	await get_tree().process_frame

	var made: int = DirAccess.make_dir_recursive_absolute("res://shots")
	if made != OK and made != ERR_ALREADY_EXISTS:
		print("CAPTURE: cannot create shots dir, err=", made)

	# let the world finish building, textures upload and the fade finish
	await get_tree().create_timer(2.5).timeout

	# --- drop test: does the floor actually hold the player up? -------------
	# The whole point of this harness is to catch things a screenshot cannot
	# show. A missing ground collider looks perfect in a still and ruins the
	# game in motion, so the first thing each run does is let the player fall
	# onto the floor at the real spawn and report where it landed.
	player.position = Vector3(0.0, 2.2, 27.0)
	player.set("velocity", Vector3.ZERO)
	player.set_physics_process(true)
	for i in range(70):
		await get_tree().physics_frame
	var rest: Vector3 = player.global_position
	var on_floor: bool = bool(player.call("is_on_floor"))
	player.set_physics_process(false)
	_drop = "drop test: rest_y=%.3f  on_floor=%s  (expected ~0.27)" % [rest.y, on_floor]
	print("CAPTURE: " + _drop)

	for i in range(POSES.size()):
		await _shoot(POSES[i], i + 1)

	_write_perf()
	print("CAPTURE: done, %d shots" % POSES.size())
	await get_tree().create_timer(0.4).timeout
	get_tree().quit()


func _shoot(p: Dictionary, idx: int) -> void:
	var yaw_node: Node3D = player.get("yaw") as Node3D
	var pitch_node: Node3D = player.get("pitch") as Node3D
	var yaw_deg: float = float(p["yaw"])
	var pitch_deg: float = float(p["pitch"])
	var pos: Vector3 = p["pos"]
	if yaw_node != null:
		yaw_node.rotation.y = deg_to_rad(yaw_deg)
	if pitch_node != null:
		pitch_node.rotation.x = deg_to_rad(pitch_deg)

	player.set("velocity", Vector3.ZERO)
	player.position = pos

	# shadows, glow and the torch need a moment to catch up with the teleport
	for i in range(SETTLE_FRAMES):
		await get_tree().process_frame

	# measure a real average instead of reading an instantaneous value
	var t0: int = Time.get_ticks_usec()
	for i in range(SAMPLE_FRAMES):
		await get_tree().process_frame
	var elapsed: float = float(Time.get_ticks_usec() - t0) / 1000000.0
	var fps: float = float(SAMPLE_FRAMES) / maxf(elapsed, 0.0001)

	var draws: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var objs: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	var vmem: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0

	var name: String = String(p["name"])
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png("res://shots/%s.png" % name)
	else:
		print("CAPTURE: %s produced no image" % name)

	var line: String = "%s  fps=%.1f  draws=%d  prims=%d  objs=%d  vmem=%.0fMB" % [
		name, fps, draws, prims, objs, vmem,
	]
	_lines.append(line)
	print("CAPTURE ", line)


func _write_perf() -> void:
	var f := FileAccess.open("res://shots/perf.txt", FileAccess.WRITE)
	if f == null:
		return
	f.store_line("CHHAYA capture — %s" % Time.get_datetime_string_from_system())
	f.store_line("engine %s   renderer %s" % [
		Engine.get_version_info()["string"],
		ProjectSettings.get_setting("rendering/renderer/rendering_method", "?"),
	])
	f.store_line("window %s   scale %.2f" % [
		str(get_viewport().get_visible_rect().size),
		float(get_viewport().scaling_3d_scale),
	])
	f.store_line("")
	f.store_line(_drop)
	f.store_line("")
	for l in _lines:
		f.store_line(String(l))
	f.close()
