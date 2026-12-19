extends Camera3D

const DEFAULTS = [
	[Vector3(0, 1.65, 1.35), -0.29, 0.39, 13.0, 5.0, 19.0],
	[Vector3(0, 0.62, 0.1), 0.27, 0.67, 12.1, 2.4, 16.0],
	[Vector3(0, 0.72, 0.0), -0.18, 0.59, 11.2, 2.0, 15.0]
]
var level := 0
var focus := Vector3.ZERO
var azimuth := 0.0
var elevation := 0.0
var radius := 0.0
var anchor := Vector3.ZERO
var view_angle := 0.0
var slope := 0.0
var distance := 0.0
var follow: Node3D
var history := {}
var rotate_gain := 1.0
var pan_gain := 1.0
var zoom_gain := 1.0

func _ready() -> void:
	fov = 48
	near = 0.05
	far = 100.0
	current = true
	var prefs := ConfigFile.new()
	if prefs.load("user://camera.cfg") == OK:
		rotate_gain = clampf(prefs.get_value("input", "orbit", 1.0), 0.25, 3.0)
		pan_gain = clampf(prefs.get_value("input", "pan", 1.0), 0.25, 3.0)
		zoom_gain = clampf(prefs.get_value("input", "zoom", 1.0), 0.25, 3.0)
	reset_view()

func set_gain(value: float) -> void:
	rotate_gain = value
	pan_gain = value
	zoom_gain = value
	var prefs := ConfigFile.new()
	for key in ["orbit", "pan", "zoom"]:
		prefs.set_value("input", key, value)
	if prefs.save("user://camera.cfg") != OK:
		push_warning("无法保存相机偏好")

func reset_view() -> void:
	follow = null
	var d: Array = DEFAULTS[level]
	focus = d[0]
	azimuth = d[1]
	elevation = d[2]
	radius = d[3]
	place(1.0)

func go(to: int) -> void:
	follow = null
	history[level] = [focus, azimuth, elevation, radius]
	level = to
	if history.has(to):
		var saved: Array = history[to]
		focus = saved[0]
		azimuth = saved[1]
		elevation = saved[2]
		radius = saved[3]
		place(1.0)
	else:
		reset_view()

func point_at(target: Node3D, tracking := false) -> void:
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	follow = target if tracking else null
	focus = target.global_position + Vector3.UP * 0.9
	if level == 0:
		focus = Vector3(0,1.95,1.42)
		azimuth = -0.18
	radius = 4.8 if tracking else 5.1
	elevation = 0.43

func move_on_plane(axes: Vector2, scale_factor: float) -> void:
	follow = null
	focus += Vector3(axes.x, 0, axes.y).rotated(Vector3.UP, azimuth) * scale_factor * pan_gain
	var w := 6.0 if level == 0 else 4.85
	focus.x = clampf(focus.x, -w, w)
	focus.z = clampf(focus.z, -2.7 if level else -0.5, 2.7 if level else 4.0)

func mouse_drag(relative: Vector2, rotating: bool) -> void:
	if rotating:
		azimuth -= relative.x * 0.007 * rotate_gain
		elevation = clampf(elevation + relative.y * 0.006 * rotate_gain, 0.20, 1.34)
	else:
		move_on_plane(-relative, radius / get_viewport().get_visible_rect().size.y)

func zoom(steps: float) -> void:
	radius = clampf(radius * exp(steps * zoom_gain * 0.14), DEFAULTS[level][4], DEFAULTS[level][5])

func advance(delta: float) -> void:
	var axes := Input.get_vector("cam_left", "cam_right", "cam_forward", "cam_back")
	if not axes.is_zero_approx():
		move_on_plane(axes, delta * radius * 0.64)
	if is_instance_valid(follow) and follow.is_visible_in_tree():
		focus = follow.global_position + Vector3.UP * 0.95
	else:
		follow = null
	place(1.0 - exp(-12.0 * delta))

func place(weight: float) -> void:
	anchor = anchor.lerp(focus, weight)
	view_angle = lerp_angle(view_angle, azimuth, weight)
	slope = lerpf(slope, elevation, weight)
	distance = lerpf(distance, radius, weight)
	var ray := Vector3(0, sin(slope), cos(slope)).rotated(Vector3.UP, view_angle)
	position = anchor + ray * distance
	look_at(anchor, Vector3.UP)

func capture() -> Dictionary:
	return {"x":focus.x, "y":focus.y, "z":focus.z, "yaw":azimuth, "pitch":elevation, "r":radius}

func restore(v: Dictionary) -> void:
	follow = null
	history.clear()
	focus = Vector3(v.x, v.y, v.z)
	azimuth = v.yaw
	elevation = v.pitch
	radius = clampf(v.r, DEFAULTS[level][4], DEFAULTS[level][5])
	place(1.0)
