extends Camera3D
# Fixed north-up map projection. Coordinates in the screen plane are measured in metres.
const TILT := PI * 46.0 / 180.0
const SCALES := [10.8, 9.0, 7.2, 5.4]
const FACTORY := Rect2(-12.0,-7.19,24.0,13.87)
const ROOM := Rect2(-9.68,-4.57,19.36,10.95)
const ALLEY := Rect2(-16.5,-12.4,31.5,9.3)
const STREET := Rect2(-10.75,-7.08,21.5,13.90)
const WHOLE := Vector2(0.0,0.92)
const FRONT := Vector2(0.0,-0.18)
var level := 0
var step_index := 0
var follow: Node3D
var aim := FRONT
var center := FRONT
var basis_up := Vector3(0.0,cos(TILT),-sin(TILT))
var back := Vector3(0.0,sin(TILT),cos(TILT))

func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	keep_aspect = Camera3D.KEEP_HEIGHT
	near = 0.1
	far = 65.0
	current = true
	reset_view()
	get_viewport().size_changed.connect(frame_map)

func home() -> Vector2:
	if level==3:
		return Vector2(-7.58,-7.45)
	if level==2:
		return Vector2(0,-0.25)
	return FRONT if level == 0 else WHOLE

func reset_view() -> void:
	step_index = 0
	follow = null
	aim = home()
	frame_map()

func go(to: int) -> void:
	level = to
	follow = null
	aim = home()
	frame_map()

func point_at(target: Node3D, tracking := false) -> void:
	if not is_instance_valid(target) or not target.is_visible_in_tree():
		return
	follow = target if tracking else null
	aim = project_subject(target)
	frame_map()

func project_subject(target: Node3D) -> Vector2:
	var pos := target.global_position + Vector3.UP*0.86
	return Vector2(pos.x, pos.dot(basis_up))

func zoom(steps: int) -> void:
	step_index = clampi(step_index-steps,0,SCALES.size()-1)
	frame_map()

func focus_subject(target: Node3D) -> void:
	step_index = maxi(step_index,2)
	point_at(target,target==follow)

func advance(_delta: float) -> void:
	if is_instance_valid(follow) and follow.is_visible_in_tree():
		aim = project_subject(follow)
	else:
		follow = null
	frame_map()

func limited(value: float, lo: float, hi: float, half_span: float, middle: float) -> float:
	if hi-lo<=2.0*half_span:
		return middle
	return clampf(value,lo+half_span,hi-half_span)

func frame_map() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.y<=0 or vp.x<=0:
		return
	var aspect := vp.x/vp.y
	var bounds: Rect2 = [STREET,ROOM,FACTORY,ALLEY,ROOM,ROOM][level]
	var base := home()
	var height: float = SCALES[step_index]
	if level==2:
		height*=1.25
	elif level==3:
		height*=.702
	# The small interiors fit the screen at the default scale. Only larger maps scroll.
	size = minf(height,height*16.0/9.0/aspect) if level!=0 else maxf(height,height*1.35/aspect)
	var half_w := size*aspect*0.5
	var half_h := size*0.5
	center.x = limited(aim.x,bounds.position.x,bounds.end.x,half_w,base.x)
	center.y = limited(aim.y,bounds.position.y,bounds.end.y,half_h,base.y)
	if step_index==0:
		center = base
	var origin := Vector3.RIGHT*center.x + basis_up*center.y + back*28.0
	transform = Transform3D(Basis(Vector3.RIGHT,basis_up,back),origin)

func capture() -> Dictionary:
	return {"map":1,"x":center.x,"y":0.0,"z":center.y,"yaw":0.0,"pitch":TILT,"r":float(SCALES[step_index]),"tracking":is_instance_valid(follow)}

func restore(v: Dictionary, actor: Node3D) -> void:
	# Old perspective coordinates and angles have no equivalent on the map.
	reset_view()
	if v.get("map",0)!=1:
		if level==2:
			point_at(actor,true)
		return
	step_index = maxi(0,SCALES.find(v.r))
	aim = Vector2(v.x,v.z)
	if level==2 and v.get("tracking",false) is bool and v.get("tracking",false):
		point_at(actor,true)
	frame_map()
