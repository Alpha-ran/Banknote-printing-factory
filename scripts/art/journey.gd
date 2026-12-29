extends Node3D

var tour:=preload("res://scripts/core/tour.gd").new()
var foot:=preload("res://scripts/core/foot.gd").new()
var rooms:=preload("res://scripts/art/tour_rooms.gd").new()
const TourSet=preload("res://scripts/art/tour_set.gd")
var stage:TourSet
var active:=false
var game
var world
var cam
var hud:=CanvasLayer.new()
var heading:Label
var purse:Label
var task:Label
var prompt:Label
var note:Label
var intent:=""
var alternate:=false
var yaw:=PI
var stride:=0.0
var restore:={}
var dirty:=false
var zoom_old:Dictionary={}
var home_level:=0
var board:Label
var paused:=false

func label(sz:int,col:String)->Label:
	var t:=Label.new()
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("11171ee6")
	bg.set_corner_radius_all(5)
	bg.content_margin_left=15
	bg.content_margin_right=15
	bg.content_margin_top=8
	bg.content_margin_bottom=8
	t.add_theme_stylebox_override("normal",bg)
	t.add_theme_font_override("font",world.a.font)
	t.add_theme_font_size_override("font_size",sz)
	t.add_theme_color_override("font_color",Color(col))
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud.add_child(t)
	return t

func _ready()->void:
	game=get_parent()
	world=game.town
	cam=game.cam
	add_child(hud)
	hud.layer=12
	heading=label(16,"ffcf8d")
	task=label(15,"eff5ed")
	purse=label(16,"ade9dc")
	prompt=label(15,"ffdc98")
	note=label(16,"fff4dc")
	board=label(17,"fff2c7")
	hud.hide()
	hide()

func start(old:Dictionary)->void:
	if stage==null:
		stage=TourSet.new()
		add_child(stage)
		stage.build(world.a)
	var real:bool=not old.is_empty()
	tour.path=tour.FILE
	if not real and not FileAccess.file_exists(tour.path) and not FileAccess.file_exists(tour.path+".bak"):
		tour.path="user://penang-demo.sav"
	var exists:bool=FileAccess.file_exists(tour.path) or FileAccess.file_exists(tour.path+".bak")
	if exists and not tour.resume():
		game.hud.toast("第三章存档无效，已保留原件。")
		return
	if not exists:tour.begin(old)
	home_level=game.level
	zoom_old=cam.capture()
	game.roam.hide()
	game.hud.hide()
	active=true
	paused=false
	show()
	hud.show()
	for id in ["west","cinema","up","alley","screen","outside","enter","van","return_room"]:
		dim(world.targets[id])
	for p in [world.cast,world.actor,game.wings.troupe,game.wings.puppet,game.wings.letter,game.wings.album,game.wings.snapshot]:dim(p)
	for p in game.wings.marks.values():dim(p[0])
	refresh(true)
	persist()

func dim(p:Node3D)->void:
	restore[p]=p.visible
	p.hide()

func persist()->bool:
	dirty=not tour.save()
	if dirty:tour.line="保存失败，正在保留现场。"
	return not dirty

func leave()->void:
	if not persist():return
	active=false
	hide()
	hud.hide()
	for p in restore:p.visible=restore[p]
	restore.clear()
	world.show_level(home_level)
	cam.go(home_level)
	cam.restore(zoom_old,world.actor)
	game.hud.show()
	game.present(0.0)
	game.roam.reset()

func refresh(change:=false)->void:
	var s:=tour.s
	intent=""
	foot.route.clear()
	if change:
		var level:int=[0 if s.ending=="shut" else 4,3,2,-1,-1,-1,-1,-1][s.room]
		world.show_level(level)
		for p in [world.rear_sign,world.return_sign,world.street_sign]:p.hide()
		cam.go(1 if level<0 else level)
		cam.reset_view()
	rooms.setup(stage,foot,s)
	stage.pose(s.hero,yaw,0,stride,s.picked,.016)
	render()

func render()->void:
	var s:=tour.s
	var vp:=get_viewport().get_visible_rect().size
	var cash:="฿%s   ·   路费 %s / 6,000   ·   %02d:%02d"%[s.cash,tour.total(),int(s.clock/60),s.clock%60] if s.room<3 else "RM %d    /    回程已留 ฿%d"%[s.ringgit,s.reserve]
	heading.text="III    /    第 %d 夜     %s     ·     %s"%[s.night,tour.TITLES[s.night],tour.place()]
	task.text=tour.goal()
	purse.text=cash
	var k:=closest()
	var clue:="WASD 移动   Shift 跑   点击前往   E 互动   Tab 行程   Esc 保存退出"
	if k!="":clue="E    "+rooms.dots[k].label+"     ·     Tab 行程"
	if intent!="":clue="正在前往    "+rooms.dots[intent].label
	if s.picked:clue="手持  "+tour.ITEMS[s.picked]+"      /      "+clue
	prompt.text=clue
	note.text=tour.line
	note.visible=not tour.line.is_empty()
	for t in [heading,task,purse,note,prompt]:t.reset_size()
	heading.position=Vector2(18,16)
	task.position=Vector2(18,60)
	purse.position=Vector2(vp.x-purse.size.x-18,16)
	prompt.position=Vector2((vp.x-prompt.size.x)*.5,vp.y-58)
	note.position=Vector2((vp.x-note.size.x)*.5,vp.y-103)
	board.visible=paused
	if paused:
		board.text="  %s    /    暂停                               Tab 继续\n\n"%tour.TITLES[s.night]
		board.text+=tour.goal()+"\n\n"
		if s.room<3:
			board.text+="东厅  ← 车站装箱买票   → 地下室派工\n去、住、台、回各一杯。饼干盒可一次存入全部余款。\n路费 ฿%d   待付工钱 ฿%d   今夜固定支出和分红 ฿%d\n随班 ฿2,400 需搭两次台。包车 ฿6,000 可直接开演。"%[tour.total(),s.debt,tour.pending_cost()]
		else:
			board.text+="修补间  ←  五脚基  →  戏棚  →  后台  →  修补间\n                     ↓ 木栈桥\n"
			board.text+="支线    "+("鼓手已作证" if s.delivered else ("后台找鼓手" if s.evidence else ["五脚基接咖啡差事","把咖啡送到栈桥","到修补间找旧照片"][s.side]))+"\n"
			board.text+="合租    "+("已拿钥匙" if s.handover else "结戏后在修补间付 RM300")+"    ·    曼谷结余 ฿%d"%s.cash
		board.text+="\n\n金色菱形可互动   青色空心为支线   箭头切换房间\n点击自动走近   右键或 Q 备用动作   滚轮调镜头"
		if s.done and (tour.path=="user://penang-demo.sav" or game.sim.s.chapter.get("phase","")=="ii_end"):board.text+="\nR 重玩本章   ·   将替换本次结算"
		board.reset_size()
		board.position=(vp-board.size)*.5

func closest()->String:
	var key:=""
	var best:=1.64
	for k in rooms.dots:
		var d:Vector2=rooms.dots[k].p-tour.s.hero
		var weight:=d.length()-.19*Vector2(sin(yaw),cos(yaw)).dot(d.normalized())
		if weight<best and d.length()<=1.66:
			best=weight
			key=k
	return key

func action(k:String,alt:=false)->void:
	var s:=tour.s
	var dot:Dictionary=rooms.dots[k]
	var prev:int=s.room
	if dot.dest>=0:
		s.room=dot.dest
		s.hero=[Vector2(0,4.23 if s.ending=="shut" else .67),Vector2(-4,12),Vector2(0,.52),Vector2(0,2.21),Vector2(0,3.12),Vector2(0,.64),Vector2(.0,.57),Vector2(0,.68)][s.room]
		tour.line=""
		yaw=PI
	else:
		var dir:Vector2=dot.p-s.hero
		yaw=atan2(dir.x,dir.y)
		if alt and k.begins_with("press"):
			tour.advance(2.0*s.press.max())
		else:
			tour.use(k,alt)
	refresh(s.room!=prev)
	persist()

func target(k:String,alt:=false)->void:
	var dot:Dictionary=rooms.dots[k]
	if dot.dest>=0 or tour.s.hero.distance_to(dot.p)<=1.47:
		action(k,alt)
	elif foot.walk(tour.s.hero,dot.p):
		intent=k
		alternate=alt
	else:
		intent=""
		tour.line="前面被挡住了。"

func point(screen:Vector2,alt:=false)->void:
	var best:=INF
	var key:=""
	for k in rooms.dots:
		var dot:Dictionary=rooms.dots[k]
		var high:Vector2=cam.unproject_position(dot.at)
		var low:Vector2=cam.unproject_position(stage.v(dot.p,.51))
		var d:=screen.distance_to(Geometry2D.get_closest_point_to_segment(screen,high,low))
		if d<best and d<maxf(24,get_viewport().get_visible_rect().size.y*.392/cam.size):
			best=d
			key=k
	if key!="":
		target(key,alt)
		return
	intent=""
	var p=Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(screen),cam.project_ray_normal(screen))
	if p!=null:foot.walk(tour.s.hero,Vector2(p.x,p.z))

func _unhandled_input(ev:InputEvent)->void:
	if not active:return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode==KEY_R and paused and tour.s.done and (tour.path=="user://penang-demo.sav" or game.sim.s.chapter.get("phase","")=="ii_end"):
			tour.begin(game.sim.s if game.sim.s.chapter.get("phase","")=="ii_end" else {})
			paused=false
			refresh(true)
			persist()
		elif ev.keycode==KEY_TAB:
			paused=not paused
			render()
		elif ev.keycode==KEY_ESCAPE:
			if paused:paused=false
			else:leave()
		elif not paused and ev.keycode in [KEY_Q,KEY_E,KEY_SPACE]:
			var k:=closest()
			if k!="":action(k,ev.keycode==KEY_Q)
	if ev is InputEventMouseButton and ev.pressed and not paused:
		if ev.button_index in [1,2]:point(ev.position,ev.button_index==2)
		if ev.button_index in [4,5]:
			cam.zoom(1 if ev.button_index==4 else -1)
			cam.point_at(stage.cast.people.Lead,true)

func move_step(dt:float,stick:Vector2,run:bool)->void:
	var s:=tour.s
	var old:Vector2=s.hero
	if stick!=Vector2.ZERO:intent=""
	var speed:=2.53 if s.picked else (5.05 if run else 3.27)
	s.hero=foot.step(old,stick,speed*minf(dt,.06))
	var d:Vector2=s.hero-old
	if d.length()>.001:
		yaw=lerp_angle(yaw,atan2(d.x,d.y),1.0-exp(-17*dt))
		stride+=d.length()*1.32
	if intent!="":
		var reach:=1.65 if foot.route.is_empty() else 1.35
		if s.hero.distance_to(rooms.dots[intent].p)<=reach:
			action(intent,alternate)
			return
		if foot.route.is_empty():
			intent=""
			tour.line="靠近一点再试。"
	stage.pose(s.hero,yaw,minf(1,d.length()/maxf(.001,dt*2.2)),stride,s.picked,dt)

func _process(dt:float)->void:
	if not active or paused:return
	var s:=tour.s
	var before:=tour.stamp
	tour.advance(dt)
	if before!=tour.stamp:
		refresh()
		persist()
	move_step(dt,foot.axes(),Input.is_key_pressed(KEY_SHIFT))
	cam.advance(dt)
	var light:float=[.84,.64,.43,.12,.94,.72,.78,.36][s.room]
	world.update_view(cam,"",light,dt)
	if s.room>=3:
		world.environment.ambient_light_energy=[.573,.45,.446,.58,.54][s.room-3]
		world.sun.light_energy=[1.027,.29,.271,.71,.448][s.room-3]
		world.sun.light_color=Color("ffdbb5") if s.room in [3,6] else Color("b9cdeb")
		if s.room==7:world.environment.ambient_light_color=Color("b6d5d6")
	if s.room==2:
		for i in 2:world.machines[i].animate(world.a,"运转" if s.press[i] else "待命",dt)
	render()
