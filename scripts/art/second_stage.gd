extends RefCounted

const POS:={"desk":Vector3(0,.84,3.82),"stall":Vector3(-3.88,.9,3.67),"album":Vector3(0,.79,3.82),"return_photo":Vector3(5.02,1.09,3.43),"phone":Vector3(5.94,1.14,-1.73),"long":Vector3(0,1.04,-2.33),"file":Vector3(-6.2,.91,-1.75),"invite":Vector3(5.89,.76,3.84),"bowl":Vector3(0,1,-2.33),"dial":Vector3(5.94,1.14,-1.73),"show":Vector3(-6,1.68,3.22),"left":Vector3(-1.18,1.1,3.3),"right":Vector3(1.18,1.1,3.3),"amp":Vector3(4.33,1.75,-1.62),"lead":Vector3(-1.57,1.95,-1.81),"duet":Vector3(1.57,1.95,-1.81),"mic":Vector3(1.57,1.95,-1.81),"curtain":Vector3(0,2.1,-4.6),"van2":Vector3(-5.55,.93,10.28),"chairs":Vector3(-4.06,.7,9.1),"pay":Vector3(-1.21,1.28,-2.47),"sign":Vector3(7.05,.99,1.86),"mail":Vector3(3.91,1.03,3.92),"lamp":Vector3(-4.18,1.35,3.45),"photo":Vector3(5.02,1.09,3.43)}
var downpour:=CPUParticles3D.new()
var marquee:Label3D
var troupe:=preload("res://scripts/art/bar_cast.gd").new()
var reading:Node3D
var lamp_head:Node3D
var stall_light:Node3D
var album:Node3D
var snapshot:Node3D
var marks:={}
var bulbs:=[]
var booth:Node3D
var lane:Node3D
var gear:Node3D
var letter:Node3D
var debt:Node3D
var bowls:=[]
var puppet:Node3D
var curtain:Node3D
var still:Label3D
var tint:Node3D
var lamp:Node3D
var faders:=[]
var time:=0.0

func build(t)->void:
	var a=t.a
	t.add_child(troupe)
	# A borrowed table, an exercise book and a task light at the fruit stall.
	reading=a.group(t.levels[0],Vector3(-3.88,0,3.67),"Homework")
	a.box(reading,Vector3(0,.735,0),Vector3(1.42,.082,.74),"975434")
	for x in [-.58,.58]:
		for z in [-.28,.28]:
			a.box(reading,Vector3(x,.36,z),Vector3(.055,.72,.056),"503b2e")
	for side in [-1,1]:
		a.box(reading,Vector3(side*.16,.79,0),Vector3(.307,.026,.394),"f6e8bd")
		for line in 6:
			a.box(reading,Vector3(side*.16,.805,.05*line-.13),Vector3(.25,.008,.009),"788a9a")
	a.box(reading,Vector3(.4,.798,.05),Vector3(.025,.03,.29),"f9b94b").rotation.y=.25
	a.round_part(reading,Vector3(-.51,.805,0),.108,.054,"314436")
	a.round_part(reading,Vector3(-.51,1.06,0),.019,.49,"987849")
	a.round_part(reading,Vector3(-.51,1.34,0),.135,.12,"215842")
	lamp_head=a.ball(reading,Vector3(-.51,1.257,0),Vector3.ONE*.119,"ffd674","neon")
	stall_light=a.lamp(reading,Vector3(-.36,1.19,0),"ffbc56",2.84,2.56)
	album=a.group(t,POS.album,"Programme")
	a.box(album,Vector3.ZERO,Vector3(1,.057,.599),"652632")
	for dx in [-.233,.233]:
		a.box(album,Vector3(dx,.037,0),Vector3(.432,.035,.55),"d9c696")
		a.box(album,Vector3(dx,.069,0),Vector3(.28,.02,.14),"ba5236" if dx>0 else "508e74").rotation.y=dx
	snapshot=a.group(t,POS.photo,"FamilyPrint")
	a.box(snapshot,Vector3.ZERO,Vector3(.426,.023,.31),"ffecbe")
	a.box(snapshot,Vector3(0,.016,0),Vector3(.39,.019,.26),"624334")
	for x in [-.096,.096]:
		a.round_part(snapshot,Vector3(x,.031,0),.059,.015,"d19d66")
	for row in [["Dao","Dara","39786e"],["Pa","Nok","9f3935"],["Man","Guest","856452"],["Girl","Fon","9c654f"],["Tech","Lek","374462"],["Host","Som","60513c"]]:
		troupe.spawn(row[0],row[1],Vector3.ONE)
		troupe.dress(row[0],row[2])
	for k in POS:
		var id:String="spot_"+k
		var mark:Node3D=a.group(t,POS[k],id)
		t.targets[id]=mark
		var area:Area3D=a.pick(mark,id,Vector3.UP*.18,Vector3(1.57,1.5,1.39),0)
		var rim:MeshInstance3D=a.ring(mark,Vector3.UP*.07,.49,.031,"ffd778")
		rim.material_override=a.finish("ffc16a","neon")
		var icon:Label3D=a.sign_text(mark,Vector3.UP*.74,"◇",.41,"ffda81",true)
		icon.no_depth_test=true
		marks[k]=[mark,area,icon]
		mark.hide()
	lamp=a.ball(t.levels[4],Vector3(6.08,1.063,-1.88),Vector3.ONE*.07,"ff325f","neon")
	for x in [-1.18,1.18]:
		faders.append(a.box(t.levels[5],Vector3(x,1.112,3.76),Vector3(.23,.07,.13),"ff8651","neon"))
	curtain=a.group(t.levels[5],Vector3(0,2.12,-4.64),"LiveTitles")
	still=a.sign_text(curtain,Vector3(0,0,.02),"๑๗   /   สายลม",.4,"413039")
	tint=a.lamp(t.levels[5],Vector3(0,2.29,-3.41),"ffedc1",2.45,4.14)
	for j in 2:
		var reel:Node3D=a.group(t.levels[5],Vector3(-6.51+1.04*j,1.96,3.77),"Rolling")
		a.box(reel,Vector3(0,.31,0),Vector3(.065,.19,.035),"f1c18e")
		bulbs.append(reel)
	booth=a.group(t.levels[0],Vector3(2.97,0,4.68),"StreetStall")
	lane=a.group(t.levels[3],Vector3(-4.21,0,11.87),"StreetCinema")
	for p in [booth,lane]:
		a.box(p,Vector3(0,.88,0),Vector3(3.65,.09,1.05),"774735")
		for x in [-1.54,1.54]:
			for z in [-.39,.39]:
				a.box(p,Vector3(x,.44,z),Vector3(.055,.88,.06),"71604d")
			a.box(p,Vector3(x,1.32,-.57),Vector3(.05,2.64,.05),"937442")
		a.box(p,Vector3(0,2.52,-.52),Vector3(3.54,.05,.42),"9f3e28")
		a.box(p,Vector3(-.81,1.11,0),Vector3(.71,.37,.51),"1e2125")
		for x in [-1.02,-.63]:
			a.box(p,Vector3(x,1.13,.261),Vector3(.24,.13,.014),"dfb477")
		a.lamp(p,Vector3(0,2,-.32),"ffd684",1.8,3.13)
	a.box(lane,Vector3(0,1.71,-.59),Vector3(3.07,1.51,.04),"f5deba")
	marquee=a.sign_text(lane,Vector3(0,1.9,-.55),"สายลม   /   ๑๗",.23,"513737")
	for x in [-1.38,1.38]:
		a.box(lane,Vector3(x,2.46,-.55),Vector3(.085,.18,.091),"593c27")
	for j in 9:
		var x:float=-1.49+j*.37
		a.ball(booth,Vector3(x,2.36+.035*cos(j*.8),-.4),Vector3.ONE*.082,"ffe5ad","neon")
	var streak:=BoxMesh.new()
	streak.size=Vector3(.012,.29,.012)
	var rain_mat:=StandardMaterial3D.new()
	rain_mat.albedo_color=Color(.73,.83,.95,.32)
	rain_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.material=rain_mat
	downpour.mesh=streak
	downpour.emitting=false
	downpour.amount=740
	downpour.lifetime=.68
	downpour.preprocess=.65
	downpour.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	downpour.emission_box_extents=Vector3(9,.26,7)
	downpour.direction=Vector3(-.16,-1,0)
	downpour.spread=3
	downpour.initial_velocity_min=10
	downpour.initial_velocity_max=13
	downpour.local_coords=true
	downpour.rotation.z=-.12
	t.add_child(downpour)
	gear=a.group(t.levels[3],Vector3(-5.55,0,10.28),"FilmCrate")
	a.box(gear,Vector3(0,.394,0),Vector3(1.22,.788,.814),"252833")
	for x in [-.52,.52]:
		a.box(gear,Vector3(x,.392,0),Vector3(.058,.814,.846),"dabc8d")
	for j in 3:
		a.round_part(gear,Vector3(.21,.843+j*.116,0),.315,.106,"909497")
	for j in 3:
		var x:float=1.02+j*.69
		a.box(gear,Vector3(x,.45,-1.18),Vector3(.56,.1,.49),"2f6393")
		for u in [-.205,.205]:
			for v in [-.181,.181]:
				a.box(gear,Vector3(x+u,.215,-1.18+v),Vector3(.062,.43,.063),"345472")
	letter=a.group(t.levels[0],POS.mail,"Registered")
	a.box(letter,Vector3.ZERO,Vector3(.53,.046,.31),"ffecbe")
	a.box(letter,Vector3(.18,.03,-.081),Vector3(.084,.016,.096),"9b3934")
	debt=a.group(t.levels[1],POS.pay,"Envelopes")
	for j in 3:
		a.box(debt,Vector3((j-1)*.47,0,0),Vector3(.41,.046,.273),"fff2bd")
		a.box(debt,Vector3((j-1)*.47,.035,0),Vector3(.08,.03,.283),"af4837")
		var bowl:Node3D=a.group(t.levels[4],Vector3((j-1)*1.1,.99,-2.27),"Supper")
		a.round_part(bowl,Vector3.ZERO,.22,.156,"e1c99c")
		a.round_part(bowl,Vector3(0,.087,0),.18,.032,"995534")
		bowls.append(bowl)
	puppet=a.group(t,Vector3.ZERO,"GlovePuppet")
	a.ball(puppet,Vector3(0,.24,0),Vector3(.27,.32,.23),"d5965b")
	a.ball(puppet,Vector3(0,.38,0),Vector3(.312,.123,.284),"24212e")
	a.box(puppet,Vector3.ZERO,Vector3(.31,.34,.24),"c0372b")
	for x in [-1,1]:
		a.ball(puppet,Vector3(x*.054,.27,.112),Vector3.ONE*.032,"26132a")
		a.box(puppet,Vector3(x*.216,.074,0),Vector3(.171,.123,.108),"ce963f")

func valid_click(t,key:String)->bool:
	return t.targets.has(key) and t.targets[key].is_visible_in_tree()

func sync(t,g,dt:float)->void:
	var c:Dictionary=g.s.chapter
	var d:Dictionary=c.get("act2",{})
	var locked:bool=not d.is_empty() and c.ending=="shut"
	var n:int=d.get("night",0)
	var level:int=t.active
	time+=dt
	var book=g.campaign.second
	t.targets.outside.visible=locked
	t.targets.enter.visible=not locked
	t.targets.screen.visible=not locked
	t.return_sign.visible=level==3 and not locked
	t.targets.return_room.visible=not locked
	if n>0 and c.resigned and g.s.task<0:
		t.actor.hide()
	var keys:Array=book.tasks(c) if n>0 else []
	if n>0 and d.side!="":
		keys.append(d.side)
	for k in marks:
		var marker:Node3D=marks[k][0]
		marker.visible=k in keys and book.venue(c,k)==level and not c.ready
		if marker.visible:
			marks[k][1].collision_layer=1<<level
			marker.position=POS[k]
			if locked:
				var dx:float=-.86 if k in ["left","lead","pay","invite"] else (.86 if k in ["right","duet","sign","amp","photo","lamp"] else 0.0)
				marker.position=(lane.position if level==3 else booth.position)+Vector3(dx,1.17,0)
				if k in ["photo","return_photo"]:
					marker.position=lane.position+Vector3(1.25,1.15,.19)
				elif k in ["album","desk"]:
					marker.position=booth.position+Vector3(1.24,1.06,.12)
				elif k in ["stall","lamp"]:
					marker.position=POS[k]
				elif k=="chairs":
					marker.position.z+=1.8
			marks[k][2].position.y=.75+.09*sin(time*3.2)
	reading.visible=n in [2,3] and d.borrowed
	lamp_head.visible=d.get("lamp",false)
	stall_light.visible=lamp_head.visible
	album.visible=n==6 and d.side=="album" and level==(0 if locked else 4)
	album.position=booth.position+Vector3(1.24,1.01,.12) if locked else POS.album
	snapshot.visible=n==6 and d.side in ["photo","return_photo"] and level==(3 if locked else 5)
	if snapshot.visible:
		snapshot.position=lane.position+Vector3(1.25,1.04,.19) if locked else Vector3(5.12,1.03,3.07)
	marquee.text="฿  1,000   __________" if n==6 else "สายลม   /   ๑๗"
	downpour.position=Vector3(-7.5,7,10) if level==3 else Vector3(0,7,2)
	downpour.visible=n==4 and d.step=="rain" and level in [0,3]
	downpour.emitting=downpour.visible
	booth.visible=locked
	lane.visible=locked
	gear.visible=not locked and n in [2,3,4] and not c.ready and (n!=4 or d.step=="rain")
	letter.visible=n==7 and d.step=="mail" and not locked
	debt.visible=n==4 and d.step=="rain" and not d.answered
	lamp.visible=n in [1,7] and sin(time*6)>0
	for j in 3:
		bowls[j].visible=n==5
		if n==5:
			bowls[j].rotation.x=0 if d.paid&(1<<j) else PI
	for j in 2:
		faders[j].position.z=3.47 if n==2 and d.mix&(1<<j) else 3.76
		if n in [2,6]:
			bulbs[j].rotation.z+=dt*2
	tint.visible=n in [2,3,6]
	still.text="๑๗   /   สายลม" if n!=6 else ("฿  1,000   ___________________" if d.record>0 else "____________________")
	for actor in troupe.people.values():
		actor.hide()
	troupe.clock=time
	if level==4:
		troupe.act("Man",Vector3(-5.41,0,2.68),.16,"chat",.21,0,.534)
		troupe.act("Girl",Vector3(-5.27,0,4.9),PI,"chat",3.14,0,.49)

		if n in [2,3] and d.side=="desk":
			troupe.act("Host",Vector3(.61,0,2.7),.18,"chat",.21,0,.534)
		troupe.act("Dao",Vector3(.58,0,-1.24),.39,"chat",.7,0,.49)
		if d.get("side","")!="desk":
			troupe.act("Host",Vector3(5.21,0,-2.68),.54,"chat",.35)
		troupe.act("Tech",Vector3(-1.69,0,-3.38),PI,"chat",.2,0,.49)
		if n==6 and d.met=="yes":
			troupe.act("Pa",Vector3(-6.23,0,-2.91),0,"chat",.31)
	elif level==5:
		troupe.act("Pa",Vector3(-1.62,.357,-2.23),.33,"chat",.37)
		troupe.act("Dao",Vector3(1.66,.357,-2.25),-.49,"chat",2.77)
		troupe.act("Tech",Vector3(-1,0,4.63),PI,"chat",1.1,0,.49)
		troupe.act("Man",Vector3(5.18,0,3.39),PI,"chat",1.93,0,.49)
		troupe.act("Girl",Vector3(6.34,0,2.24),PI,"chat",.67,0,.49)
	elif level==0 and n in [2,3] and (d.side in ["lamp","desk","stall"] or d.lamp):
		troupe.act("Man",Vector3(-4.96,0,3.41),1.07,"chat",.61)
		if d.borrowed:
			troupe.act("Girl",Vector3(-3.94,0,3.01),.05,"chat",.24)
	elif locked or (level==0 and n==7):
		var at:Vector3=lane.position if level==3 else booth.position
		troupe.act("Dao",at+Vector3(-1.91,0,-.27),0,"chat",.5)
		troupe.act("Pa",at+Vector3(.68,0,.89),PI,"chat",.6)
	elif level==3 and gear.visible:
		troupe.act("Pa",Vector3(-4.29,0,10.56),-1.31,"chat",1.2)
	elif level==1 and debt.visible:
		for j in 3:
			troupe.act(["Man","Dao","Tech"][j],Vector3(-2.4+j*1.19,0,-1.18),PI,"chat",j*1.73)
	puppet.visible=n==7 and d.step in ["puppet","dial","free"] and level==(0 if locked else 4)
	if puppet.visible:
		puppet.position=troupe.rig.Dao.HandL.global_position+Vector3.UP*.21
		puppet.rotation.x=.38+.42*sin(time*2.2)
