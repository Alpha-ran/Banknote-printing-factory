extends Node3D
# The proprietor is separate from Chai. Following him never cancels a machine job.
const Cast=preload("res://scripts/art/bar_cast.gd")
var cast:Cast
var nav:=preload("res://scripts/core/foot.gd").new()
var game
var floor_id:=-1
var enabled:=false
var loc:=Vector2.ZERO
var phase:=0.0
var yaw:=PI
var hint:Label3D
var key:=""

func _ready()->void:
	game=get_parent()
	hide()

func reset()->void:
	floor_id=-1
	hide()
	key=""

func enter()->void:
	if cast==null:
		cast=Cast.new()
		add_child(cast)
		cast.spawn("Lead","Ton",Vector3.ONE)
		cast.dress("Lead","326d72")
		var a=game.town.a
		var marker:MeshInstance3D=a.ring(cast.people.Lead,Vector3(0,.064,0),.363,.019,"ffe59c")
		marker.material_override=a.finish("ffdc8e","neon")
		hint=a.sign_text(self,Vector3.ZERO,"E",.193,"ffdc98",true)
		hint.no_depth_test=true
	enabled=true
	floor_id=game.level
	loc=[Vector2(0,4.93),Vector2(0,1),Vector2(0,-.35),Vector2(-5,12),Vector2(0,.88),Vector2(0,1)][floor_id]
	match floor_id:
		0:nav.setup(Rect2(-9.49,2.65,19,3.84),[Rect2(-4.78,3.08,1.8,1.23)])
		1:nav.setup(Rect2(-8.78,-1.68,17.56,6.93),[Rect2(-6.27,-2.34,10.24,2.48),Rect2(-8.82,2.37,3.23,3.15),Rect2(-4.73,2.37,2.65,3.15),Rect2(2.11,2.37,2.65,3.15),Rect2(5.41,2.37,3.3,3.15)])
		2:nav.setup(Rect2(-10.2,-2.79,20.67,8.6),[Rect2(-10.74,.82,6.49,5.2),Rect2(4.67,.49,4.82,2.93),Rect2(-4.08,2.91,2.54,1.4)])
		3:nav.setup(Rect2(-13.33,8.55,11.45,4.89),[Rect2(-10.86,8.48,4.69,2.94)])
		4:nav.setup(Rect2(-8.78,-2.92,17.56,8.23),[Rect2(-3.74,-3.64,7.48,2.66),Rect2(-7.27,-2.94,2.41,2.09),Rect2(4.85,-2.94,2.41,2.09),Rect2(-8.33,2.03,4.7,3.62),Rect2(-2.35,2.03,4.7,3.62),Rect2(3.65,2.03,4.7,3.62)])
		5:nav.setup(Rect2(-8.74,-3.6,17.48,8.97),[Rect2(-3.81,-3.75,7.62,2.43),Rect2(-7.59,2.42,3.49,2.33),Rect2(-2.32,2.43,4.63,2.57),Rect2(3.74,2.44,2.14,2.35)])
	show()

func free_to_walk()->bool:
	return not game.journey.active and not game.preview_only and not game.sim.campaign.held(game.sim.s) and not game.hud.drawer and game.hud.view==""

func floor_click(origin:Vector3,ray:Vector3)->void:
	if not free_to_walk():return
	var hit=Plane(Vector3.UP,0).intersects_ray(origin,ray)
	if hit==null:return
	if floor_id!=game.level:enter()
	nav.walk(loc,Vector2(hit.x,hit.z))

func use()->void:
	if not free_to_walk() or not visible or key=="" or floor_id!=game.level:return
	nav.route.clear()
	game.choose(key,false)

func _process(dt:float)->void:
	if game.journey.active:return
	if not free_to_walk():
		if floor_id!=game.level or game.sim.campaign.held(game.sim.s):reset()
		return
	var stick:=nav.axes()
	if not enabled and stick==Vector2.ZERO:return
	if floor_id!=game.level:enter()
	var old:=loc
	loc=nav.step(loc,stick,minf(dt,.06)*(5.05 if Input.is_key_pressed(KEY_SHIFT) else 3.27))
	var d:=loc-old
	if d.length()>.001:
		yaw=lerp_angle(yaw,atan2(d.x,d.y),1-exp(-17*dt))
		phase+=d.length()*1.32
		if game.cam.step_index>0:game.cam.follow=cast.people.Lead
	cast.clock+=dt
	cast.act("Lead",Vector3(loc.x,0,loc.y),yaw,"chat",phase,minf(1,d.length()/maxf(.001,dt*2.2)))
	var best:=2.08
	key=""
	var choices:Array=game.EXITS[floor_id].keys()
	if floor_id==2:choices.append_array(["m0","m1","clients","meal","logbook"])
	if game.sim.s.chapter.has("act2"):
		for id in game.wings.marks:
			if game.wings.marks[id][0].is_visible_in_tree():choices.append("spot_"+id)
	for id in choices:
		var obj:Node3D=game.wings.marks[id.substr(5)][0] if id.begins_with("spot_") else game.town.targets[id]
		if not obj.is_visible_in_tree():continue
		var p:=obj.global_position
		var delta:=Vector2(p.x,p.z)-loc
		var distance:=delta.length()-.21*delta.normalized().dot(Vector2(sin(yaw),cos(yaw)))
		if id.begins_with("spot_"):distance-=.33
		if distance<best:
			best=distance
			key=id
			hint.position=Vector3(p.x,maxf(1.86,p.y+.74),p.z)
	hint.visible=key!="" and not game.EXITS[floor_id].has(key)
