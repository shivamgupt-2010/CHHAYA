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
	{"name": "01_street", "pos": Vector3(0.0, 0.45, 84.0), "yaw": 0.0, "pitch": 3.0},
	{"name": "02_gateway", "pos": Vector3(0.0, 0.45, 41.0), "yaw": 0.0, "pitch": 5.0},
	{"name": "03_spawn", "pos": Vector3(0.0, 0.45, 21.0), "yaw": 0.0, "pitch": -1.0},
	{"name": "04_courtyard", "pos": Vector3(0.0, 0.45, 2.0), "yaw": 0.0, "pitch": 4.0},
	{"name": "05_hall", "pos": Vector3(0.0, 0.45, -7.0), "yaw": 0.0, "pitch": 3.0},
	{"name": "06_hall_back", "pos": Vector3(0.0, 0.45, -16.0), "yaw": 180.0, "pitch": 0.0},
	{"name": "07_wing", "pos": Vector3(13.0, 0.45, 2.0), "yaw": 90.0, "pitch": 0.0},
	{"name": "08_neck", "pos": Vector3(0.0, 0.45, -27.0), "yaw": 0.0, "pitch": 0.0},
	{"name": "09_north", "pos": Vector3(0.0, 0.45, -40.0), "yaw": 0.0, "pitch": 2.0},
	{"name": "10_body", "pos": Vector3(0.0, 0.45, 14.0), "yaw": 0.0, "pitch": -38.0},
]

const SETTLE_FRAMES := 22
const SAMPLE_FRAMES := 90

var _lines: Array = []


func _ready() -> void:
	if player == null:
		return
	# stop physics so the pose stays exactly where we put it
	set_physics_process(false)
	await get_tree().process_frame

	var made: int = DirAccess.make_dir_recursive_absolute("res://shots")
	if made != OK and made != ERR_ALREADY_EXISTS:
		print("CAPTURE: cannot create shots dir, err=", made)

	# let the world finish building, textures upload and the fade finish
	await get_tree().create_timer(2.5).timeout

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
	for l in _lines:
		f.store_line(String(l))
	f.close()
