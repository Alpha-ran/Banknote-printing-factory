extends Node3D
# Bar blocking in floor metres. Playhead comes from the saved shift, including after a reload.
var people:Dictionary={}
var rig:Dictionary={}
var cake:Node3D
var tray:Node3D
var stool:Node3D
var note:Node3D
var clock:=0.0
var meeting_now:=false
var exchange:=0.0
var cloths:Array=[]
var previous:=-1
var fraction:=0.0

func spawn(who:String, model:String, size:Vector3) -> void:
	var root:=Node3D.new()
	root.name=who
	add_child(root)
	var scene:=load("res://models/"+model+".glb") as PackedScene
	var figure:=scene.instantiate()
	root.add_child(figure)
	root.scale=size
	people[who]=root
	var map:Dictionary={}
	for key in ["Pelvis","Chest","Face","ThighL","ThighR","ShinL","ShinR","BootL","BootR","ArmL","ArmR","ForearmL","ForearmR","HandL","HandR"]:
		map[key]=figure.find_child(key,true,false)
		assert(map[key]!=null)
	if model=="Chai":
		figure.find_child("IcedTea",true,false).visible=false
	map["morphs"]=[]
	for shape in map.Face.find_children("*","MeshInstance3D",true,false):
		for index in shape.get_blend_shape_count():
			map.morphs.append([shape,index,String(shape.mesh.get_blend_shape_name(index))])
	rig[who]=map

func dress(who:String,color:String) -> void:
	for mesh in people[who].find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var original:Material=mesh.mesh.surface_get_material(i)
			if original and ("garment" in original.resource_name or "garment" in mesh.name):
				var cloth:=original.duplicate() as StandardMaterial3D
				if cloth:
					cloth.albedo_texture=null
					cloth.albedo_color=Color(color)
					mesh.set_surface_override_material(i,cloth)

func disc(parent:Node3D,at:Vector3,r:float,h:float,tint:String) -> void:
	var m:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.top_radius=r
	shape.bottom_radius=r
	shape.height=h
	shape.radial_segments=28
	m.mesh=shape
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(tint)
	mat.roughness=.39
	m.material_override=mat
	parent.add_child(m)
	m.position=at

func tailor(joint:Node3D,part:String,color:String) -> void:
	var panel:=preload("res://scripts/art/garment.gd").new()
	joint.add_child(panel)
	panel.configure(part,color)
	cloths.append(panel)

func build(a) -> void:
	spawn("May","May",Vector3(.94,.96,.95))
	spawn("Chai","Chai",Vector3.ONE)
	spawn("Officer","Officer",Vector3.ONE*1.042)
	spawn("Riot","Brawler",Vector3(1.04,1.02,1))
	spawn("Witness","Guest",Vector3(.95,.98,1))
	spawn("Waitress","Server",Vector3.ONE*.955)
	spawn("Bartender","Guest",Vector3(1.06,1.02,1.06))
	for i in 6:
		spawn("Seat"+str(i),["Nok","Som","Lek","Dara","Fon","Ton"][i],Vector3.ONE*[.95,1.02,.99,.978,.92,1.044][i])
	for i in 6:
		assert(not rig["Seat"+str(i)].morphs.is_empty())
	dress("Bartender","f2dfb1")
	tailor(rig.May.Pelvis,"hem","903446")
	tailor(rig.Waitress.Chest,"apron","135c54")
	for side in ["L","R"]:
		tailor(rig.May["Arm"+side],"sleeve","6a2435")
		tailor(rig.Chai["Arm"+side],"sleeve","2e2125")
	cake=a.group(people.May,Vector3(0,1.09,.438),"BakeryBox")
	# Closed pastry carton, carried under the base with both palms.
	a.box(cake,Vector3(0,.093,0),Vector3(.361,.187,.342),"ebcda6")
	a.box(cake,Vector3(0,.011,0),Vector3(.368,.019,.348),"b68354")
	a.box(cake,Vector3(0,.185,0),Vector3(.376,.043,.361),"fff1d4")
	for side in [-1,1]:
		a.box(cake,Vector3(side*.181,.089,0),Vector3(.004,.142,.031),"ad3546")
		a.box(cake,Vector3(0,.091,side*.172),Vector3(.031,.144,.005),"ad3546")
		a.box(cake,Vector3(side*.188,.185,0),Vector3(.005,.045,.031),"ba3d56")
		a.box(cake,Vector3(0,.185,side*.181),Vector3(.031,.045,.005),"ba3d56")
		var folded=a.box(cake,Vector3(.096*side,.216,.035),Vector3(.132,.005,.028),"b83150")
		folded.rotation.y=-side*.42
		for j in 14:
			var t:float=j*TAU/14.0
			var loop=a.box(cake,Vector3(side*(.049+.048*cos(t)),.235+.024*sin(t),0),Vector3(.026,.006,.028),"d3405c")
			loop.rotation.z=atan2(.024*cos(t),-.048*side*sin(t))
	a.box(cake,Vector3(0,.209,0),Vector3(.38,.004,.031),"ba3d56")
	a.box(cake,Vector3(0,.213,0),Vector3(.031,.004,.365),"ba3d56")
	a.box(cake,Vector3(0,.232,0),Vector3(.033,.035,.047),"8c1833")
	disc(cake,Vector3(-.105,.209,-.092),.042,.006,"dca151")
	a.box(cake,Vector3(-.105,.214,-.092),Vector3(.041,.003,.012),"fff2d8")
	tray=a.group(people.Waitress,Vector3(.208,1.11,.44),"Service")
	disc(tray,Vector3.ZERO,.21,.021,"9f7944")
	for x in [-.077,.077]:
		disc(tray,Vector3(x,.09,0),.043,.164,"b95821")
		disc(tray,Vector3(x,.174,0),.044,.023,"ffe2bb")
		disc(tray,Vector3(x+.017,.217,0),.004,.097,"e92237")
	stool=a.group(self,Vector3(0,.98,.45),"LooseStool")
	disc(stool,Vector3.ZERO,.215,.103,"99252a")
	disc(stool,Vector3.DOWN*.32,.048,.57,"b68a46")
	disc(stool,Vector3.DOWN*.62,.218,.036,"443637")
	note=a.group(people.Witness,Vector3(0,1.12,.44),"Paper")
	a.box(note,Vector3.ZERO,Vector3(.245,.016,.194),"eddfc4","wood")
	for i in 4:
		a.box(note,Vector3(.0,.01,-.053+.027*i),Vector3(.163,.003,.005),"614c3a","wood")
	var key:=OmniLight3D.new()
	key.position=Vector3(4.5,2.34,1.19)
	key.light_color=Color("ffe2bd")
	key.omni_range=2.46
	key.light_energy=.83
	add_child(key)
	var rim:=OmniLight3D.new()
	rim.position=Vector3(2.94,2.11,-.43)
	rim.light_color=Color("9fb7ed")
	rim.omni_range=2.1
	rim.light_energy=.79
	add_child(rim)
	print("SOI17_PORTRAIT ",rig.May.morphs.size())
	print("SOI17_BAR_CAST ",people.size())

func act(who:String,at:Vector3,yaw:float,mode:String,phase:float,walk:float=0.0,seat:float=0.0) -> void:
	var body:Node3D=people[who]
	var j:Dictionary=rig[who]
	body.visible=true
	body.position=at
	body.rotation.y=yaw
	var t:=clock+phase
	var active_voice:=smoothstep(-.32,.32,sin(.98*clock+phase*1.13)+.22*sin(2.12*t))
	var pair:=meeting_now and who in ["May","Chai"]
	var glance:=0.0
	var response:=0.0
	if pair:
		var speaking:=smoothstep(2.05,2.45,exchange)*(1.0-smoothstep(4.52,4.89,exchange))
		var answer:=smoothstep(5.08,5.41,exchange)*(1.0-smoothstep(7.56,7.91,exchange))
		active_voice=speaking if who=="Chai" else answer
		var moment:=exchange-(.31 if who=="May" else 0.0)
		glance=smoothstep(3.77,4.06,moment)*(1-smoothstep(4.68,4.99,moment))
		response=smoothstep(7.67,8.55,exchange)
	elif who.begins_with("Seat"):
		var idx:=int(who.right(1))
		var cue:=sin(clock*.94+floori(idx/2.0)*2.37)+.21*sin(clock*1.63)
		active_voice=smoothstep(.11,.38,cue*(1 if idx%2==0 else -1))
	var talk:=(sin(t*2.45)+.27*sin(t*4.71))*(.34+.66*active_voice)
	var blink_time:=fmod(t+phase*.71,3.91+.22*cos(phase))
	var blink:=smoothstep(0,.076,blink_time)*(1.0-smoothstep(.076,.194,blink_time))
	var words:=maxf(0,.55+.25*sin(t*15.71)+.21*sin(t*23.7))*active_voice
	var worry:=.09
	var relief:=.16+.32*active_voice
	if who=="May":
		worry=.61+.13*sin(.95*t) if not meeting_now else .39+.24*active_voice-.27*response
		relief=.52*response
		words*=1-walk
	if mode=="hurt" or mode=="argue":
		worry=.91
		relief=0
	var fixation:=.15*sin(1.27*t)+.07*sin(t*5.73)
	if pair:
		fixation+=(-.21 if who=="Chai" else .25)*glance
		blink=maxf(blink,1-smoothstep(.0,.114,absf(exchange-(5.18 if who=="May" else 4.75))))
	for slot in j.morphs:
		var strength:=0.0
		match slot[2]:
			"Blink":strength=blink
			"LookLeft":strength=maxf(0,-fixation)*(1-blink)
			"LookRight":strength=maxf(0,fixation)*(1-blink)
			"LookDown":strength=glance*(1-blink)
			"Listen":strength=.57*(1-active_voice)*(1-blink)
			"Speak":strength=words
			"Worry":strength=worry
			"Relief":strength=relief
		slot[0].set_blend_shape_value(slot[1],strength)
	var beat:=smoothstep(-.4,.85,sin(t*1.62))
	var swing:=sin(phase*5.22)*walk
	var sitting:=seat>0
	var carry:=mode in ["cake","serve","paper","chair"]
	var alarm:=mode=="chair"
	var h:=seat/body.scale.y+.09 if sitting else .914-.033*swing*swing
	j.Pelvis.position=Vector3(.011*sin(t),h,.0)
	j.Pelvis.rotation.y=.062*swing
	j.Chest.rotation=Vector3((.106 if sitting else .042)+.015*talk+(.13*beat if alarm else .0),.084*sin(t*1.34)-.137*swing,.025*sin(t*1.19))
	j.Face.rotation=Vector3(.052*talk+(.23 if mode=="hurt" else -.05),.175*sin(t*.93),.048*sin(t*.71))
	if sitting:
		j.Chest.rotation.x+=.075*(1.0-active_voice)+.034*sin(t*.91)
		j.Face.rotation.y*=.48
		j.Face.rotation.x+=.032*sin(4.1*t)*(1-active_voice)
	if who=="May":
		j.Face.rotation.x+=.16*smoothstep(.19,.91,sin(t*1.55))-.055
		j.Face.rotation.z-=.043
		j.Chest.rotation.y*=.35
	if pair:
		var nod:=sin((exchange-7.7)*6)*response
		j.Face.rotation.x=(.067 if who=="Chai" else -.106)+.19*glance+.036*talk+.066*nod
		j.Face.rotation.y=-j.Chest.rotation.y+.037*sin(t*1.32)
		j.Face.rotation.z=.047*(1-active_voice)*sin(t*.76)
		j.Chest.rotation.x+=.056*(1-active_voice)+.047*glance
	if mode=="hurt":
		j.Chest.rotation.x+=.36
	for d in [-1.0,1.0]:
		var side:String="L" if d>0 else "R"
		var flex:float=.78*pow(maxf(0.0,d*cos(phase*5.22-.24)),1.6)*walk
		var leg:float=-1.49 if sitting else -.433*swing*d-.47*flex
		var knee:float=1.65 if sitting else flex
		j["Thigh"+side].rotation=Vector3(leg,.0,d*(.13 if sitting else .056))
		j["Shin"+side].rotation.x=knee
		j["Boot"+side].rotation.x=-leg-.7*knee
		var upper:float=.39*swing*d-.068+.047*sin(t+d)
		var elbow:float=-.19-.087*cos(t)-.175*walk
		var spread:float=.122
		var turn:float=-.06
		if sitting or mode in ["chat","stop","hurt","argue"]:
			var emphasis:float=(beat if d>0 else 1.0-beat)*(.15+.85*active_voice)
			upper=-.37-.34*emphasis
			elbow=-.79-.57*emphasis
			turn=-.29
			if sitting:
				# Balance the chest lean so a listening hand clears the seated thigh.
				var reach:float=.5+.5*sin(t*1.23+d)
				upper=-.41-.19*emphasis+.038*reach
				elbow=-1.22-j.Chest.rotation.x-.29*emphasis-.083*reach
				spread=.166+.064*reach
				turn=-.23-.11*reach
			if mode=="stop" and d>0:
				upper=-1.06-.19*beat
				elbow=-.47
			if mode=="hurt":
				elbow=-2.16
				upper=-.56
			if mode=="argue":
				spread=.29+.23*emphasis
				elbow=-1.53-.4*emphasis
		if carry and (mode!="serve" or d>0):
			upper=-.286-(.96*beat if alarm else 0.0)
			elbow=-1.26+(.4*beat if alarm else 0.0)
			turn=0.0 if mode=="serve" else -.205
			spread=.035
			if mode=="cake":
				upper+=.044*sin(t*1.48)+.017*d
				elbow-=.046*sin(t*1.48)+.04*d
				turn=-.154
				spread=.067
		if pair and who=="Chai":
			var explain:=active_voice*(.38+.62*beat) if d<0 else active_voice*.25
			upper=-.18-.36*explain-.17*glance
			elbow=-.54-.98*explain-.45*response
			spread=.14+.21*explain
			turn=-.24
		j["Arm"+side].rotation=Vector3(upper,d*turn,d*spread)
		j["Forearm"+side].rotation.x=elbow
		j["Hand"+side].rotation=Vector3(-.18 if mode=="stop" else .09,0,d*.04)
		if mode=="cake" or (mode=="serve" and d>0):
			j["Hand"+side].rotation=Vector3(-.055,d*1.54,.04*d)
		elif pair and who=="Chai":
			j["Hand"+side].rotation.y=d*(.42+.71*active_voice)
	if who=="Riot":
		stool.visible=true
		if alarm:
			stool.position=body.transform*Vector3(0,1.07+.35*beat,.475+.105*beat)
			stool.rotation=Vector3(-.26-.43*beat,yaw,0)
		else:
			stool.position=Vector3(-1.61,.66,1.1)
			stool.rotation=Vector3.ZERO
	if who=="May":
		var left:Vector3=body.to_local(j.HandL.to_global(Vector3(0,-.077,0)))
		var right:Vector3=body.to_local(j.HandR.to_global(Vector3(0,-.077,0)))
		cake.position=(left+right)*.5+Vector3(0,.025,.009)
		cake.rotation.z=clampf(atan2(left.y-right.y,left.x-right.x),-.11,.11)
	if who=="Waitress":
		tray.position=body.to_local(j.HandL.to_global(Vector3(0,-.072,0)))+Vector3(0,.029,.009)

func move(who:String,a:Vector3,b:Vector3,time:float,yaw:float,mode:String,seed_value:float) -> void:
	var path:=b-a
	var progress:=clampf(time,0,1)
	var weight:=smoothstep(0,.08,progress)*(1.0-smoothstep(.89,1,progress))
	var angle:=lerp_angle(atan2(path.x,path.z),yaw,smoothstep(.78,1,progress))
	if who=="Waitress" or who=="Bartender":
		angle=lerp_angle(PI-yaw if who=="Waitress" else yaw,angle,smoothstep(.0,.18,progress))
	act(who,a.lerp(b,progress),angle,mode,seed_value+path.length()*progress,weight)

func update(sim,dt:float) -> bool:
	var s:Dictionary=sim.s
	if previous!=s.tick:
		fraction=0
		previous=s.tick
	else:
		fraction=minf(.099,fraction+dt*s.speed)
	clock=float(s.tick%28800)*.1+fraction
	for person in people.values():
		person.visible=false
	var kind:String=s.pending.get("kind","")
	var age:float=(s.tick-int(s.pending.get("start",s.tick)))*.1+fraction
	var elapsed:=age
	var after:=false
	var accepted:=false
	if kind=="" and not s.history.is_empty():
		var last:Dictionary=s.history.back()
		age=(s.tick-last.tick)*.1+fraction
		if age<10.0:
			after=true
			elapsed=(s.tick-last.start)*.1+fraction
			kind=last.kind
			accepted=last.result==sim.STORIES[kind][2][0]
	var fight:=kind=="fight"
	stool.visible=false
	var family:=kind in ["may","cake"]
	var meeting:=family and after and accepted
	meeting_now=meeting
	exchange=age
	if not is_visible_in_tree():
		for panel in cloths:
			panel.active=false
		return meeting
	for i in 4:
		var table:float=[-3.29,-3.29,3.29,3.29][i]
		var side:=1.0 if i%2==0 else -1.0
		act("Seat"+str(i),Vector3(table-side*1.013,0,3.39+.21*side),side*PI*.5,"chat",i*2.78,0,.735)
	for i in 2:
		act("Seat"+str(4+i),Vector3(-4.19+i*2.46,0,-.94),PI+(.44 if fight else .06)*sin(clock*.55+i),"chat",i*3.18,0,.84)
	var route:=fmod(clock,20.0)
	move("Bartender",Vector3(-3.66,0,-3.59),Vector3(1.63,0,-3.59),clampf((10.0-absf(route-10.0)-2.0)/6.0,0,1),0,"chat",.89)
	if route>10:
		move("Bartender",Vector3(1.63,0,-3.59),Vector3(-3.66,0,-3.59),(route-12.0)/6.0,0,"chat",.89)
	var start:=Vector3(-4.39,0,.19)
	var end:=Vector3(-3.31,0,1.52)
	if route<10:
		move("Waitress",start,end,(route-1.0)/3.2,0,"serve",2.5)
	else:
		move("Waitress",end,start,(route-11.0)/3.2,PI,"serve",2.5)
	var door:=Vector3(0,0,5.32)
	note.visible=false
	if family:
		var spot:=Vector3(3.61,0,.45)
		var face:=1.99
		if after and not accepted:
			var turn_at:=Vector3(.26,0,.87)
			if age<2.9:
				move("May",spot,turn_at,age/2.9,0,"cake",.6)
			else:
				move("May",turn_at,door,(age-2.9)/3.1,0,"cake",.6)
			people.May.visible=age<6
		else:
			if elapsed>=3.8:
				move("May",Vector3(.26,0,.87),spot,(elapsed-3.8)/2.9,face,"cake",.64)
			else:
				move("May",door,Vector3(.26,0,.87),elapsed/3.8,1.62,"cake",.29)
			if meeting:
				move("Chai",Vector3(4.44,.07,-.46),Vector3(4.57,0,-.05),age/1.1,-1.09,"argue" if age<5 else "chat",.14)
			else:
				act("Witness",Vector3(4.7,0,-.1),-1.08,"stop",2.15)
	elif fight:
		var trouble:=Vector3(-1.32,0,.58)
		var victim:=Vector3(.24,0,.38)
		var post:=Vector3(-.17,0,1.39)
		act("Riot",trouble,1.53,"chair" if not after and age<5.6 else "argue",1.46)
		if age>=5.1 and age<5.6 and not after:
			var lower:=smoothstep(5.1,5.6,age)
			stool.position=stool.position.lerp(Vector3(-1.61,.66,1.1),lower)
			stool.rotation.x*=1-lower
		act("Witness",victim,-1.46,"hurt" if after or age>3.7 else "stop",.74)
		move("Officer",door,post,(elapsed-2.1)/3.65,-2.2 if not after or not accepted else 2.7,"stop" if elapsed>5.3 else "walk",2.21)
		people.Officer.visible=elapsed>2.1
		if after:
			move("Riot",trouble,Vector3(-3.1,0,.61),age/3.6,1.62,"walk" if age<3.6 else "chat",.34)
	elif kind!="" and kind!="tea":
		note.visible=kind in ["lease","dues","glass","quiet","shift","call"]
		var point:=Vector3(1.05,0,.67)
		var mode:="paper" if note.visible else "chat"
		if after:
			move("Witness",point,door,age/4.4,PI,mode,.77)
			people.Witness.visible=age<4.4
		else:
			move("Witness",door,point,age/4.4,-1.5,mode,.77)
		act("Riot",Vector3(-.22,0,.68),1.51,"chat" if accepted else "argue",2.79)
		stool.visible=false
	for panel in cloths:
		panel.advance(dt*int(s.speed))
	return meeting
