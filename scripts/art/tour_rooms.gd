extends RefCounted

const COLORS:={"red":"eb4938","yellow":"ffcc41","blue":"3984dd"}
var dots:={}
var stage
var a
var foot
var s:Dictionary

func mark(key:String,x:float,z:float,title:String,y:=1.22,dest:=-1,side:=false)->void:
	var p:=Vector2(x,z)
	var at:Vector3=stage.v(p,y)
	var sign:Label3D=a.sign_text(stage.props,at,title if dest>=0 else ("◇" if side else "◆"),.506 if dest>=0 else .173,"9eeadc" if side or dest>=0 else "ffdc82",true)
	sign.no_depth_test=true
	dots[key]={"p":p,"label":title,"at":at,"dest":dest,"sign":sign}

func gate(x:float,z:float,arrow:String,dest:int)->void:
	mark("to"+str(dest),x,z,arrow,1.27,dest)

func setup(model,walker,save:Dictionary)->void:
	s=save
	stage=model
	foot=walker
	a=stage.a
	dots.clear()
	stage.clear_set(s.room)
	match s.room:
		0:hall()
		1:lane()
		2:factory()
		3:street()
		4:theatre()
		5:wings()
		6:jetty()
		7:tailor()
	stage.bring(s.picked,COLORS.get(s.load_order.back() if not s.load_order.is_empty() and s.night==2 else "","f5d6ad"))
	if not foot.legal(s.hero):s.hero=Vector2(foot.snap(s.hero))*.25

func hall()->void:
	var shut:bool=s.ending=="shut"
	var z:=2.81 if shut else -1.63
	var blocks:=[Rect2(-3.75,z-1.75,7.5,2.34),Rect2(4.86,z-1.3,2.27,2.04),Rect2(-7.22,z-1.3,2.44,2.04)]
	if shut:
		for x in [-6,0,6]:
			a.box(stage.props,Vector3(x,.79,z),Vector3(2.1 if x else 5.4,.093,.89),"865841")
			for d in [-.89,.89]:a.box(stage.props,Vector3(x+d,.37,z),Vector3(.074,.74,.074),"b59a72")
	else:
		for x in [-6,0,6]:blocks.append(Rect2(x-2.35,2.03,4.7,3.64))
	foot.setup(Rect2(-8.78,z-1.15,17.56,4.09 if shut else 6.97),blocks)
	gate(-8.48,z+2.21,"←",1)
	if not shut:gate(8.48,.63,"→",2)
	stage.actor("Dao",4.1,z+1.26,-1.38)
	stage.actor("Mei",-3.69,z+1.91,1.44)
	mark("dao",4.1,z+1.26,"阿道 · 接电话",2.01)
	mark("may",-3.69,z+1.91,"小梅 · 收班" if s.night<3 else "小梅 · 多开一晚",2.02)
	for i in 4:
		var x:float=(i-1.5)*.975
		var h:=.86
		a.round_part(stage.props,Vector3(x,h+.093,z),.097,.183,"8b9ca0")
		a.ring(stage.props,Vector3(x,h+.175,z),.098,.014,"f7ebc0")
		if s.cups[i]>0:a.box(stage.props,Vector3(x,h+.22,z),Vector3(.121,.124,.021),"9eae74")
		mark("cup"+str(i),x,z,["去","住","台","回"][i]+"  ฿%d / %d   +100  ·  Q 取回"%[s.cups[i],[1200,1400,1800,1600][i]],1.37)
	a.box(stage.props,Vector3(2.42,.95,z),Vector3(.517,.204,.303),"b74e32")
	a.box(stage.props,Vector3(2.42,1.07,z),Vector3(.53,.04,.322),"ceb476")
	mark("box",2.42,z,"饼干盒 · 存全部余款  /  Q 取回",1.51)
	mark("project",6,z,"放映加场  +฿440 / 350" if s.service<2 else "今日已放完",1.47,-1,true)
	if s.night==2:
		stage.actor("Mus",-5.32,z+1.11,.8)
		if s.choice=="":mark("banquet",-5.32,z+1.11,"接包桌  −฿300   21:30 前送达",2.01)
		if s.choice=="cook":mark("serve",-6,z,"开席  +฿1,500")
		if not shut:
			for i in 3:stage.actor(["Sew","Aunt","Fu"][i],-6.9+i*.93,3.79,PI,true)

func lane()->void:
	foot.setup(Rect2(-13.33,8.55,11.45,4.89),[Rect2(-10.86,8.48,4.69,2.94)])
	gate(-2.49,8.93,"↑",0)
	stage.actor("Aunt",-5.67,9.15,.36)
	if s.night==2 and s.choice in ["","cargo","late"]:
		var i:=0
		for col in COLORS:
			var x:float=-5.18+i*1.36
			if col not in s.load_order:
				stage.crate(stage.props,Vector3(x,0,10.7),COLORS[col])
				if not s.picked:mark(col,x,10.7,["红箱","黄箱","蓝箱"][i]+" · 先卸红，再黄，最后蓝",.82)
			i+=1
		if s.picked:mark("truck",-6.48,10.89,"装车 · 最后卸的先装")
	if s.night==3:
		stage.actor("Mus",-11.56,10.88,1.4)
		stage.actor("Fu",-12.12,9.28,1.25)
		if not s.picked:
			stage.crate(stage.props,Vector3(-3,0,10.77),"f6d47b")
			mark("work",-3,10.77,"搬运  +฿800",.87,-1,true)
			mark("bus",-11.56,10.88,"随班  ฿2,400  ·  搭台两次",1.97)
			mark("charter",-12.12,9.28,"包车  ฿6,000  ·  Q 加 ฿2,000 请帮手",1.92)
		else:mark("unload",-6.48,10.89,"交货 +฿800  ·  Q 连做至够随班")

func factory()->void:
	foot.setup(Rect2(-4.8,-2.821,9.63,4.26),[])
	gate(4.41,.02,"→",0)
	for i in 2:
		var x:float=[-2.35,1.8][i]
		mark("press"+str(i),x,-3.72,["青轮 +฿960","红匣 +฿480"][i]+" · 派工   Q 等到完工",1.54)
	stage.actor("Mus",3.2,-2.11,-.77)

func street()->void:
	foot.setup(Rect2(-8.88,-1.09,17.76,6.76),[Rect2(-8.34,-1.31,4.96,2.49),Rect2(5.77,-1.3,2.36,2.47),Rect2(-8.11,2.8,3.19,2.16),Rect2(5.19,3.52,3.48,2.27),Rect2(-4.58,3.369,3.78,2.058),Rect2(2.272,3.206,3.01,1.98),Rect2(4.34,-1.28,1.504,2.19),Rect2(1.51,-1.32,2.91,2.13),Rect2(-1.13,.58,.98,.93),Rect2(4.1,.63,.96,.86)],false)
	gate(8.64,2.19,"→",4)
	gate(-8.56,2.36,"←",7)
	gate(.03,5.32,"↓",6)
	stage.actor("Aunt",-2.11,.12,.55)
	stage.actor("Sew",5.14,1.93,-1.2)
	stage.actor("Mus",-2.956,3.346,-.21)
	stage.actor("Fu",-8.197,-.06,1.57,true)
	stage.actor("Dao",-6.323,-.06,-1.57,true)
	stage.actor("Mei",7.799,-.06,-1.57,true)
	stage.actor("Seller",4.046,3.024,2.92)
	stage.kiosk()
	if not s.picked and s.night<=5:mark("roti",-2.959,3.36,"听煎饼摊主说戏",1.926,-1,true)
	if not s.checked and s.link.get("route","") not in ["silent","badge"]:mark("contact",-2.11,.12,"秀姨 · 接台",1.97)
	if s.checked and s.jobs and not s.picked:mark("haul",2.47,.089,"搬戏箱",1.015)
	if not s.side and not s.picked and s.night in [4,5]:mark("coffee",-4.431,.165,"支线 · 给补网人送咖啡",1.46,-1,true)
	if s.finish!="" and not s.done:mark("home",-2.11,.12,"回曼谷  ·  结算本章",2.01)

func theatre()->void:
	foot.setup(Rect2(-8.8,-.73,17.6,6.49),[Rect2(-4.93,1.12,3.49,4.55),Rect2(1.44,1.12,3.49,4.55),Rect2(-8.82,.76,2.86,.93),Rect2(5.96,.76,2.86,.93)])
	gate(-8.47,2.57,"←",3)
	gate(8.47,2.57,"→",5)
	stage.actor("Dao",-2.78,-.287,.76)
	stage.actor("Aunt",3.17,.125,-.94)
	for i in 4:stage.actor(["Mus","Fu","Sew","Mei"][i],[-3.21,2.19,-2.19,4.23][i],[1.76,3.86,4.91,1.76][i],PI,true)
	if s.night==4 or (s.night==5 and s.actor==""):mark("stage",0,-.95,"交接戏箱" if s.night==4 or s.jobs else "试演 · Q 请替班 RM60",1.19)
	if s.father and s.finish=="":mark("public",0,-1,"报幕  ·  公开获准的名字")
	if s.finish!="" and s.shows==1 and s.pass_type=="bus":mark("extra",3.17,.125,"补做一场  +RM90",2.01,-1,true)

func wings()->void:
	foot.setup(Rect2(-8.43,-2.17,16.86,4.86),[Rect2(-8.04,-2.29,1.14,.47),Rect2(-5.04,-2.29,1.14,.47),Rect2(-2.04,-2.29,1.14,.47),Rect2(.96,-2.29,1.14,.47),Rect2(3.96,-2.29,1.14,.47),Rect2(6.96,-2.29,1.14,.47)])
	gate(-8.19,.25,"←",4)
	gate(8.19,.25,"→",7)
	stage.actor("Mus",4.36,1.65,-1.26)
	stage.actor("Dao",-3.55,-1.2,.37)
	stage.actor("Sew",5.243,-1.978,PI)
	stage.actor("Fu",-5.184,2.153,.86)
	if s.night==5 and not s.jobs and s.actor=="":
		if not s.costume:
			if not s.picked:mark("robe",-5.98,-3.26,"取官服",1.59)
			if s.picked==2:mark("doll",0,3.44,"给戏偶换官服",1.91)
		else:mark("drum",6,3.49,"过场 %d 拍 · 改用 %d 拍"%[s.beat,8-s.beat],1.81)
	if s.night==6 and not s.ledger:mark("paper",0,-3.24,"取五月十七的工单")
	if s.evidence and not s.delivered:mark("witness",4.36,1.65,"支线 · 听鼓手作证",2,-1,true)
	if s.father and s.finish=="":mark("private",-3.55,-1.2,"另开一桌 · 商业加场 +RM90",2)

func jetty()->void:
	foot.setup(Rect2(-8.8,-1.11,17.6,2.94),[],true)
	gate(0,-.91,"↑",3)
	stage.actor("Mus",5.71,.07,-.44)
	stage.actor("Fu",.59,4.126,-2.48)
	stage.actor("Dao",-4.31,-.67,1.17)
	if not s.checked and s.link.get("route")=="silent":mark("contact",-4.31,-.67,"问领工钱的人",1.98)
	if s.side==1:mark("net",5.71,.07,"支线 · 交热咖啡",2,-1,true)
	if s.actor!="" and not s.met:mark("pier",.59,4.126,"接福伯",2)
	if s.mirror and not s.father and s.night==6:mark("elder",.59,4.126,"交副本   /  Q 留存并收介绍费",2)

func tailor()->void:
	foot.setup(Rect2(-8.43,-2.17,16.86,4.86),[Rect2(-8.04,-2.29,1.14,.47),Rect2(-5.04,-2.29,1.14,.47),Rect2(-2.04,-2.29,1.14,.47),Rect2(.96,-2.29,1.14,.47),Rect2(3.96,-2.29,1.14,.47),Rect2(6.96,-2.29,1.14,.47)])
	gate(-8.19,.25,"←",5)
	gate(8.19,.25,"→",3)
	stage.actor("Da",3.71,-1.28,-.46)
	stage.actor("Dao",2.98,.61,2.66)
	stage.actor("Aunt",-4.26,1.67,-2.91)
	stage.actor("Sew",4.84,2.302,.32)
	stage.actor("Mus",.054,2.367,-.11)
	if not s.checked and s.link.get("route")=="badge":mark("contact",3.71,-1.28,"出示工牌",2)
	if not s.evidence and (s.side==2 or s.link.get("photo")=="picture"):mark("photo",-6,-3.19,"支线 · 对照老照片",1.47,-1,true)
	if s.ledger==1:
		mark("front",-.39,3.39,"正面 · 核账",1.84)
		mark("back",.81,3.39,"翻到工单背面",1.84)
	if s.night==7 and not s.father:
		if s.picked==0:mark("needle",-6,3.39,"拿起官帽",1.72)
		else:mark("father",3.71,-1.28,"替父亲穿针",2)
	if s.finish!="" and not s.handover:mark("rent",-4.26,1.67,"支线 · 合租后台  −RM300",2,-1,true)
