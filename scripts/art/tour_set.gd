extends Node3D

var cast:=preload("res://scripts/art/bar_cast.gd").new()
var sets:Array=[]
var actors:={}
var a
var props:=Node3D.new()
var hands:Node3D
var marker:Node3D
var vapour:Array=[]
var sea:MeshInstance3D

func build(art)->void:
	a=art
	var scene:=load("res://models/Penang.glb") as PackedScene
	var hall:=scene.instantiate()
	add_child(hall)
	for id in ["KakiLima","TempleStage","Wings","Jetty","Mending"]:
		var unit:=hall.find_child(id,true,false) as Node3D
		assert(unit!=null,id)
		sets.append(unit)
	for j in 4:
		a.sign_text(sets[0],Vector3((j-1.5)*5.39,3.165,-1.215),["KOPI   南洋茶室","春 榮 布 莊","同 安 戲 箱","KEDAI   LIM"][j],.303,"ffe7ae")
	a.sign_text(sets[1],Vector3(0,3.94,-2.717),"金   聲   布   袋   戲",.384,"ffe6a1")
	for x in [-6,0,6]:
		a.lamp(sets[0],Vector3(x,2.2,-1.36),"ffba71",1.74,4.9)
		a.lamp(sets[1],Vector3(x,2.84,-.91),"ffbd6b",2.4,6.3)
		a.lamp(sets[1],Vector3(x,2.62,3.75),"ff994f",1.23,4.8)
		for k in [2,4]:
			a.lamp(sets[k],Vector3(x,2.65,-3.33),"ffd8a2" if k==2 else "fff0d4",1.43,5.15)
			a.lamp(sets[k],Vector3(x,2.64,2.66),"d8eff6" if k==4 else "ffab66",1.31,5.1)
	for x in [-8.61,-4.29,0,4.29,8.61]:
		a.lamp(sets[3],Vector3(x-.68,2.06,-1.805),"ffb15c",1.8,4.75)
	water()
	add_child(cast)
	for who in {"Lead":"Ton","Dao":"Dara","Aunt":"Nok","Da":"Guest","Mei":"May","Fu":"Som","Sew":"Fon","Mus":"Lek","Seller":"Server"}:
		var model:String={"Lead":"Ton","Dao":"Dara","Aunt":"Nok","Da":"Guest","Mei":"May","Fu":"Som","Sew":"Fon","Mus":"Lek","Seller":"Server"}[who]
		cast.spawn(who,model,Vector3.ONE*(.957 if who in ["Mei","Aunt","Sew"] else 1.0))
	cast.dress("Lead","326d72")
	cast.dress("Da","ac8762")
	cast.dress("Seller","896139")
	cast.dress("Fu","d4ab67")
	hands=a.group(cast.people.Lead,Vector3(0,1.1,.43),"Carrying")
	marker=a.ring(cast.people.Lead,Vector3(0,.064,0),.363,.019,"ffe59c")
	marker.material_override=a.finish("ffdc8e","neon")
	add_child(props)

func water()->void:
	sea=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(38,38)
	sea.mesh=plane
	sea.position.y=-.722
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode unshaded;
float ripple(vec2 p){
	return sin(4.8*p.x+p.y*13.0+TIME*.83)+.53*sin(2.1*p.x-p.y*27.0+TIME*1.9)+.24*sin(p.x*10.0+p.y*45.0+TIME*1.17);
}
void fragment(){
	vec2 p=(UV-.5)*38.;
	float w=ripple(p+vec2(.29*sin(p.y*3.4+TIME),sin(p.x*1.72+TIME*.62)*.19));
	float x=p.x+.23*w;
	float light=pow(max(0.,cos((x+.68)*1.465)),9.0);
	float v=clamp((p.y-2.)*.24,0.,1.);
	vec3 sea=mix(vec3(.026,.102,.125),vec3(.107,.24,.266),v);
	ALBEDO=sea+vec3(.03,.045,.052)*w+vec3(.93,.49,.15)*light*(.14+.64*smoothstep(.62,1.55,w))+.165*smoothstep(1.53,1.72,w);
}
"""
	sea.material_override=mat
	sets[3].add_child(sea)

func clear_set(room:int)->void:
	for child in props.get_children():child.free()
	for child in hands.get_children():child.free()
	actors.clear()
	vapour.clear()
	for i in sets.size():sets[i].visible=i==room-3
	for p in cast.people.values():p.hide()

func actor(who:String,x:float,z:float,angle:=0.0,seat:=false)->void:
	actors[who]=[Vector2(x,z),angle,seat]

func v(p:Vector2,h:=0.0)->Vector3:
	return Vector3(p.x,h,p.y)

func crate(p:Node3D,at:Vector3,tint:String)->void:
	a.box(p,at+Vector3.UP*.19,Vector3(.566,.36,.39),"643d2c")
	for h in [.04,.34]:
		a.box(p,at+Vector3.UP*h,Vector3(.588,.032,.401),"ad8254")
	for x in [-.193,.193]:
		a.box(p,at+Vector3(x,.19,0),Vector3(.047,.389,.416),"463730")
		a.box(p,at+Vector3(x,.195,.217),Vector3(.049,.077,.02),"be9140")
	a.box(p,at+Vector3(.04,.385,0),Vector3(.178,.013,.241),tint)
	a.box(p,at+Vector3(.04,.194,.201),Vector3(.178,.118,.017),tint)

func bring(item:int,tint:String)->void:
	match item:
		1:crate(hands,Vector3.ZERO,tint)
		4,8:
			a.round_part(hands,Vector3.ZERO,.224,.027,"a47738")
			for i in (1 if item==4 else 6):
				var at:=Vector3(.13*cos(i*PI/3),.075,.13*sin(i*PI/3)) if item==8 else Vector3.UP*.075
				a.round_part(hands,at,.053,.117,"f3dfb2")
				a.round_part(hands,at+Vector3.UP*.059,.044,.007,"54382a")
		2,5:
			for i in 6:a.ball(hands,Vector3(.0,i*.027,.009*sin(i)),Vector3(.414,.13,.283),"a11f2b" if i!=4 else "f0b142")
			if item==5:a.ball(hands,Vector3(0,.242,0),Vector3(.145,.162,.146),"dba678")
		3:a.box(hands,Vector3.ZERO,Vector3(.26,.02,.192),"fae9ba")

func kiosk()->void:
	var menu:Label3D=a.sign_text(props,Vector3(-4.08,.737,4.555),"ROTI\nCANAI",.126,"fae8c2")
	menu.rotation.x=-.24
	a.sign_text(props,Vector3(-2.751,.652,4.626),"TEH   TARIK",.105,"fae6ab")
	for i in 7:
		var puff:MeshInstance3D=a.ball(props,Vector3.ZERO,Vector3(.134,.184,.118),"eee8d8")
		var mist:=StandardMaterial3D.new()
		mist.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		mist.albedo_color=Color(.92,.94,.86,.103)
		puff.material_override=mist
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vapour.append(puff)

func pose(loc:Vector2,yaw:float,walk:float,phase:float,item:int,dt:float)->void:
	cast.clock+=dt
	for k in vapour.size():
		var t:=fposmod(cast.clock*.57+k/7.0,1.0)
		var puff:MeshInstance3D=vapour[k]
		puff.position=Vector3(-2.563+sin(k+cast.clock)*.082+t*.173,1.405+.793*t,4.23+.103*sin(k*.77+cast.clock))
		puff.scale=Vector3.ONE*(.29+t*.988)
		(puff.material_override as StandardMaterial3D).albedo_color=Color(.95,.94,.87,.129*sin(PI*t))
	cast.act("Lead",v(loc),yaw,"cake" if item else "chat",phase,walk)
	if item:
		var r:Dictionary=cast.rig.Lead
		var pos:Vector3=(r.HandL.to_global(Vector3(0,-.071,0))+r.HandR.to_global(Vector3(0,-.071,0)))*.5
		hands.global_position=pos+Vector3.UP*.018
	var i:=0
	for who in actors:
		var row:Array=actors[who]
		var p:Vector2=row[0]
		var face:float=row[1]
		if p.distance_to(loc)<2.1 and not row[2]:
			face=atan2(loc.x-p.x,loc.y-p.y)
		var body:Node3D=cast.people[who]
		cast.act(who,v(p),lerp_angle(body.rotation.y,face,1.0-exp(-7*dt)) if body.visible else face,"chat",i*2.32,0.0,.491 if row[2] else 0.0)
		i+=1
