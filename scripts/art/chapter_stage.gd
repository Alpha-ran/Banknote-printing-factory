extends RefCounted
# Blocking uses the existing cast. The measured pause playhead animates the actors
# while production, promises and contract clocks are stopped.
var props:Dictionary={}
var age:=0.0
var last:=""
var dimmed:Dictionary={}
var blades:Node3D
var slip:Node3D
var caption:Label3D
var led:Label3D

func build(t) -> void:
	var a=t.a
	var hall=t.levels[1]
	for name in ["lease","receipt","key","stage","lantern","fan","bench","petition","show","lamp","street","club","ledger"]:
		var room:int=2 if name in ["fan","bench","petition"] else 1
		props[name]=a.group(t.levels[room],Vector3.ZERO,"Chapter_"+name)
		props[name].visible=false
	var table:=Vector3(3.29,1.025,3.59)
	props.lease.position=table+Vector3(-.12,0,.24)
	a.box(props.lease,Vector3.ZERO,Vector3(.55,.019,.36),"f4deb3")
	t.cast.disc(props.lease,Vector3(.13,.126,-.04),.09,.235,"c68353")
	t.cast.disc(props.lease,Vector3(.13,.249,-.04),.073,.014,"ffe2ac")
	a.pick(props.lease,"lease",Vector3.ZERO,Vector3(.95,.86,.87),1)
	props.receipt.position=table+Vector3(-.05,.01,-.25)
	props.ledger.position=table+Vector3(-.14,.025,.18)
	for slip in [props.receipt,props.ledger,props.lease]:
		if slip!=props.lease:
			a.box(slip,Vector3.ZERO,Vector3(.47,.036,.37),"efdfb5")
		for j in 5:
			a.box(slip,Vector3(-.086,.022,-.095+.044*j),Vector3(.19,.004,.011),"5c3e37")
		a.box(slip,Vector3(.132,.024,.075),Vector3(.087,.007,.076),"d7393f")
	props.key.position=table+Vector3(.2,.066,.06)
	a.box(props.key,Vector3.ZERO,Vector3(.081,.026,.29),"ffc863","neon")
	t.cast.disc(props.key,Vector3(0,0,.14),.093,.03,"d49242")
	for i in 2:
		a.box(props.key,Vector3(.051,0,-.12+i*.065),Vector3(.1,.03,.03),"ffc863")
	caption=a.sign_text(hall,Vector3(3.31,1.89,3.72),"",.18,"ffe09c",true)
	caption.visible=false
	led=a.sign_text(hall,Vector3(-7.28,2.55,-3.51),"",.19,"ffaebc",true)
	led.visible=false
	for i in 4:
		var x:float=-8.47+i*.76
		a.box(props.stage,Vector3(x,.42,-1.21),Vector3(.59,.076,.12),"ff6597","neon")
	for side in [-1,1]:
		a.lamp(props.stage,Vector3(-7.15+side,2.77,-1.91),"ffa64c",2.55,3.6)
	a.lamp(props.show,Vector3(-7.07,2.01,-1.51),"85d6ff",2.16,3.28)
	a.lamp(props.lamp,Vector3(3.2,2.03,3.12),"ffc277",1.31,2.66)
	a.lamp(props.lantern,Vector3(-6.42,1.3,-.88),"fa643e",1.33,2.1)
	for j in 3:
		t.cast.disc(props.street,table+Vector3(-.1+j*.158,.13,.21),.072,.21,"d3753c")
		a.box(props.club,table+Vector3(-.14+j*.14,.15,.22),Vector3(.1,.305,.109),"414e48")
		a.box(props.club,table+Vector3(-.14+j*.14,.155,.22),Vector3(.11,.12,.11),"ecc47a")
	props.petition.position=Vector3(-8.74,1.37,3.06)
	a.box(props.petition,Vector3.ZERO,Vector3(1.13,.74,.049),"693428")
	for i in 3:
		a.box(props.petition,Vector3(-.32+i*.32,.01,.04),Vector3(.28,.48,.024),"fcdfa3")
	a.sign_text(props.petition,Vector3(0,.59,.06),"夜班  /  017",.18,"ffe59e",true)
	a.lamp(props.petition,Vector3(.14,.41,.79),"ffb463",1.8,2.75)
	props.fan.position=Vector3(-9.62,1.72,3.34)
	blades=a.group(props.fan,Vector3.ZERO,"Rotor")
	for i in 4:
		var holder=a.group(blades,Vector3.ZERO,"Wing")
		holder.rotation.z=i*PI/2
		a.box(holder,Vector3(0,.21,0),Vector3(.128,.38,.066),"58b4a4")
	a.box(props.fan,Vector3.ZERO,Vector3(.15,.15,.18),"f3ca83")
	props.bench.position=Vector3(4.83,0,-3.69)
	a.box(props.bench,Vector3(0,.48,0),Vector3(1.33,.96,.84),"883732")
	for j in 4:
		a.box(props.bench,Vector3(0,.19+.211*j,.435),Vector3(1.13,.046,.07),"c8bc94")
	a.box(props.bench,Vector3(0,1.02,0),Vector3(1.4,.12,.94),"ac824e")
	a.sign_text(props.bench,Vector3(0,1.37,.15),"检修",.19,"ffd27b",true)
	slip=a.group(t.levels[2],Vector3(-8.94,1.15,5.02),"DormReceipt")
	a.box(slip,Vector3.ZERO,Vector3(.29,.015,.35),"f2e3bc")
	for j in 4:
		a.box(slip,Vector3(0,.013,-.1+j*.056),Vector3(.19,.005,.01),"855235")
	slip.visible=false
	for child in hall.get_children():
		if child is OmniLight3D:
			dimmed[child]=child.light_energy

func visitors(s:Dictionary) -> int:
	var c:Dictionary=s.chapter
	if c.has("act2") and c.act2.step=="rain" and c.act2.met=="":
		return 2 if c.ending=="khun" else 1
	if c.get("ready",false):
		return 0
	if c.get("night",0)==6 and not c.done:
		return 3
	var agreement:Dictionary=s.story.deal
	if agreement.get("status","") in ["active","won"]:
		return 1<<int(agreement.who)
	if c.get("night",0) in [3,4] and c.host!="":
		return {"street":1,"club":2,"both":3}.get(c.host,0)
	if c.get("night",0)==1 and c.extra=="rush":
		return 2
	return 0

func sync(t,s:Dictionary,dt:float) -> bool:
	var b=t.cast
	var c:Dictionary=s.chapter
	var phase:String=c.get("phase","")
	if phase!=last:
		last=phase
		age=0
	age+=dt
	var dorm:bool=phase in ["repair_trust","dorm"]
	slip.visible=dorm
	var guests:int=visitors(s) if t.active==2 and not dorm else 0
	for who in ["May","Chai","Seat0","Seat5","Witness"]:
		var body:Node3D=b.people[who]
		var parent:Node3D=t.levels[2] if (dorm and who in ["May","Chai"]) or (phase=="rescue" and who in ["Seat5","Witness"]) else b
		if (who=="Seat0" and guests&1) or (who=="Seat5" and guests&2):
			parent=t.levels[2]
		if body.get_parent()!=parent:
			body.reparent(parent,false)
	for prop in props.values():
		prop.visible=false
	caption.visible=false
	led.visible=false
	b.cake.visible=true
	for light in dimmed:
		light.visible=true
	# These are the same cast members as the upstairs negotiation.
	if guests&1:
		b.act("Seat0",Vector3(5.54,0,1.85),PI*.5,"chat",.61,0,.535)
	if guests&2:
		b.act("Seat5",Vector3(8.56,0,1.85),-PI*.5,"chat",3.04,0,.535)
	if c.is_empty() or c.has("act2"):
		return false
	blades.rotation.z+=dt*5.8
	if props.has(c.tool):
		props[c.tool].visible=true
	props.petition.visible=dorm or c.public
	var final_scene:bool=phase in ["end","replay","sign"]
	var unplugged:bool=c.night==4 and c.power=="light" and not c.ready and s.tick<c.beat+360
	var showtime:bool=unplugged or phase in ["song","power","tape"] or c.night==7 and c.done and c.ending!="shut"
	var blackout:bool=phase=="power" or c.night==4 and c.power=="press" and not c.ready
	if blackout:
		for light in dimmed:
			light.visible=false
		props.stage.visible=false
		props.lantern.visible=true
		if t.active==1:
			t.environment.ambient_light_energy=.145
			t.sun.light_energy=.047
	if phase=="rescue":
		b.clock+=age
		b.act("Seat5",Vector3(-2.97,.0,10.23),1.48,"chat",.15,0,.46)
		b.move("Witness",Vector3(.93,0,10.32),Vector3(-1.77,0,10.22),age/3,-1.41,"paper",2.4)
		b.note.visible=true
		return false
	if dorm:
		slip.rotation.z=.1*sin(age*1.11)
		b.cake.visible=false
		b.clock+=age
		b.act("May",Vector3(-9.31,.08,4.99),1.44,"paper",.56)
		b.act("Chai",Vector3(-8.15,.08,5.14),-1.78,"chat",2.3)
		return true
	if t.active!=1:
		return c.night==1 and c.done and c.may and s.tick<c.beat+240
	b.people.Seat2.hide()
	b.people.Seat3.hide()
	if phase!="":
		b.clock+=age
	var first:bool=c.night==1 and c.done and s.tick-c.beat<240
	if phase=="cake" or first:
		var at:=Vector3(3.61,0,.45)
		if phase=="cake":
			b.move("May",Vector3(.2,0,1.17),at,age/2.6,1.99,"cake",.5)
			b.act("Witness",Vector3(4.7,0,-.1),-1.08,"stop",2.15)
		elif c.may:
			b.meeting_now=true
			b.exchange=(s.tick-c.beat)*.1
			b.act("May",at,1.99,"cake",.5)
			b.move("Chai",Vector3(4.44,.07,-.46),Vector3(4.57,0,-.05),b.exchange/1.1,-1.09,"chat",.14)
		else:
			b.move("May",at,Vector3(.24,0,1.07),(s.tick-c.beat)/33.0,0,"cake",.5)
			b.people.May.visible=s.tick-c.beat<37
		return first and c.may
	props.lease.visible=phase=="lease"
	props.receipt.visible=c.clues>0 or phase in ["copy","audit","table"]
	props.ledger.visible=phase in ["call","audit","sign","end","replay"]
	props.key.visible=(c.public and c.night>=7) or final_scene
	props.lamp.visible=not blackout
	caption.visible=not showtime or final_scene
	caption.text="07   /   留座"
	if phase=="lease":
		caption.text="07   /   揭开租单"
	if c.night==4:
		props.street.visible=c.host in ["street","both"]
		props.club.visible=c.host in ["club","both"]
	if blackout:
		b.act("Seat4",Vector3(-6.61,.36,-1.86),.48,"stop",1.7)
		b.move("Seat3",Vector3(-4.33,0,.41),Vector3(-5.75,0,-.77),age/2.15,-2.54,"chat",.84)
	if showtime and not blackout:
		props.show.visible=true
		led.text="สายลม    /    最后一首" if c.night>=7 else "17   /   不插电"
		led.visible=true
		b.act("Seat4",Vector3(-6.61,.36,-1.86),.48,"chat",1.7)
	if not s.pending.is_empty():
		return false
	var partner:String=""
	if phase=="call":
		b.move("Bartender",Vector3(.36,0,1.11),Vector3(2.77,0,2.37),age/2.5,.41,"paper",1.08)
	elif phase in ["lease","copy","table"]:
		b.move("Witness",Vector3(.36,0,1.11),Vector3(2.77,0,2.37),age/2.5,.41,"paper",1.08)
		b.note.visible=true
		if phase=="table" and c.may:
			b.cake.visible=false
			b.act("May",Vector3(3.91,0,2.21),-.81,"chat",.22)
	if c.table=="keep" and c.night in [2,3,7]:
		partner="Seat1"
	if c.table=="sell" and c.night==2:
		partner="Seat2"
	if phase=="key":
		b.act("Chai",Vector3(3.49,0,2.48),-.08,"chat",.34)
		caption.text="07   /   钥匙" if c.public else "07   /   散场"
	if phase in ["host","audit"]:
		partner="Seat0"
		b.act("Seat5",Vector3(4.303,0,3.38),-PI*.5,"argue",.23,0,.735)
		b.move("Witness",Vector3(.37,0,.81),Vector3(3.02,0,2.17),age/2.8,.3,"paper",2.7)
		b.note.visible=true
		if phase=="audit":
			b.act("Chai",Vector3(4.02,0,2.09),-.72,"chat",.41)
		caption.text="阿莲    /    坤哥"
	if phase=="tape":
		led.visible=true
		led.text="REC    /    017"
		b.act("Seat4",Vector3(-6.61,.36,-1.86),.48,"paper",1.7)
	if c.night==4:
		partner="Seat5" if c.host=="club" else "Seat0"
	if final_scene:
		partner={"":"Witness","solo":"Bartender","crew":"Chai","lian":"Seat0","khun":"Seat5","shut":""}[c.ending]
		caption.text={"":"续租   /   017","solo":"店主","crew":"员工合伙","lian":"阿莲","khun":"坤哥","shut":"暂时关门"}[c.ending]
		b.act("Witness",Vector3(3.27,0,2.18),.06,"paper",.62)
		b.note.visible=true
		if c.ending=="":
			partner=""
		if c.ending=="shut":
			for actor in b.people.values():
				actor.hide()
			caption.text="07   /   暂时关门"
			for light in dimmed:
				light.visible=false
			t.environment.ambient_light_energy=.18
			t.sun.light_energy=.08
			props.stage.visible=false
	if partner!="":
		b.act(partner,Vector3(2.277,0,3.6),PI*.5,"chat",2.3,0,.735)
		if phase not in ["host","audit"] and not final_scene:
			caption.text={"Seat1":"Som   /   017","Seat2":"已包场","Seat0":"街坊义演","Seat5":"夜场包席"}.get(partner,"07")
	return phase in ["key","audit"] or partner=="Chai"
