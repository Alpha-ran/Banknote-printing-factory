extends RefCounted

# Standalone chapter saves never mutate the Bangkok source save.
const FILE:="user://penang.sav"
const CAPS:=[1200,1400,1800,1600]
const PLACES:=["十七巷 · 东厅","后巷车站","工厂","五脚基","庙前戏棚","后台","木栈桥","修补间"]
const TITLES:=["","买几张回程票","九点半的包桌","最后一班车","箱子到了，人没到","两只手，三个人","谁领了大顺的钱","台下那双手"]
const ITEMS:=["","戏箱","戏服","票根","热咖啡","戏偶","提灯","车票","茶盘"]
var s:Dictionary
var line:=""
var path:=FILE
var stamp:=0

func begin(old:Dictionary)->void:
	var c:Dictionary=old.get("chapter",{})
	var t:Dictionary=c.get("act2",{}).get("transfer",{})
	s={"v":1,"night":1,"room":0,"hero":Vector2(0,.65),"ending":c.get("ending","solo"),"link":t.duplicate(true),
		"cash":int(old.get("cash",1500)),"debt":int(t.get("debts",0)),"cups":[0,0,0,0],"reserve":0,
		"picked":0,"load_order":[],"fund":0,"talk":false,"service":0,"batch":[0,0],"fee":false,"clock":1080,
		"choice":"","shows":0,"pass_type":"","letter":"","ringgit":0,"jobs":0,"side":0,"checked":false,"delivered":false,
		"debut":"","entrance":0,"costume":false,"beat":2,"actor":"","met":false,"ledger":0,"mirror":false,
		"father":false,"finish":"","lease":false,"done":false,"work":0,"opening":int(old.get("cash",1500)),
		"minute":0.0,"press":[0,0],"handover":false,"evidence":false,"disclose":false,"shifts":0}
	s.link.resigned=c.get("resigned",false)
	if s.ending=="shut":s.hero=Vector2(0,4.25)
	line="小梅  ·  先告诉我，要留几张回来的。去找阿道，看看桌上的四只杯子。"

func valid(x:Dictionary)->bool:
	if x.get("v")!=1:
		return false
	for key in s:
		if typeof(x.get(key))!=typeof(s[key]):
			return false
	if x.night<1 or x.night>7 or x.room<0 or x.room>7 or (x.room>=3)!=(x.night>=4):
		return false
	if x.picked<0 or x.picked>=ITEMS.size() or x.ringgit<0 or x.debt<0 or x.cups.size()!=4 or x.press.size()!=2 or x.batch.size()!=2:
		return false
	for i in 4:
		if not x.cups[i] is int or x.cups[i]<0 or x.cups[i]>CAPS[i]:
			return false
	return x.hero.is_finite() and absf(x.hero.x)<14 and absf(x.hero.y)<16

func save()->bool:
	if not valid(s):
		return false
	var f:=FileAccess.open(path+".new",FileAccess.WRITE)
	if not f:
		return false
	f.store_var(s)
	f.close()
	var dir:=DirAccess.open("user://")
	var name:=path.get_file()
	if FileAccess.file_exists(path):
		if dir.rename(name,name+".bak")!=OK:
			return false
	return dir.rename(name+".new",name)==OK

func resume()->bool:
	begin({})
	for p in [path,path+".bak"]:
		if FileAccess.file_exists(p):
			var f:=FileAccess.open(p,FileAccess.READ)
			if f:
				var data=f.get_var(false)
				if data is Dictionary and valid(data):
					s=data
					line="接着上次的班。"
					return true
	return false

func total()->int:
	return s.cups[0]+s.cups[1]+s.cups[2]+s.cups[3]

func pending_cost()->int:
	if s.fee or s.night>=4 or s.ending=="shut":
		return 0
	var fee:int=850 if s.link.get("resigned",false) else 1290
	return fee+(int(maxi(0,s.cash+total()-s.opening-fee)/5) if s.ending=="crew" else 0)

func spare()->int:
	return maxi(0,s.cash-s.debt-pending_cost())

func settle()->void:
	if s.fee:
		return
	s.cash-=pending_cost()
	s.fee=true
	s.press=[0,0]

func reset_night(n:int)->void:
	s.night=n
	s.clock=1080
	s.minute=0.0
	s.picked=0
	s.opening=s.cash+total()
	s.batch=[0,0]
	s.service=0
	s.fee=false

func advance(seconds:float)->void:
	if s.night>3 or s.done:
		return
	s.minute+=seconds
	while s.minute>=2.0:
		s.minute-=2.0
		s.clock=mini(1439,s.clock+1)
		for i in 2:
			if s.press[i]>0:
				s.press[i]-=1
				if s.press[i]==0:
					s.batch[i]+=1
					s.cash+=[960,480][i]
					line="楼下交班  ·  收到 ฿%d"%[960,480][i]
					stamp+=1
		if s.choice=="cook" and s.clock>1290:
			s.choice="late"
			s.picked=0
			line="阿荣没等到开席，菜留给夜班了。还能去车站装车。"
			stamp+=1

func place()->String:
	return "十七巷 · 街摊" if s.ending=="shut" and s.room==0 else PLACES[s.room]

func goal()->String:
	if s.picked==4:return "把热咖啡送给栈桥上的补网人"
	if s.picked==1 and s.night<4:return "搬到车尾  ·  放下箱子"
	match s.night:
		1:
			if not s.talk:return "跟阿道谈谈"
			if s.fund==0 and spare()>=100:return "靠近杯子存路费，再找小梅"
			return "找小梅交班  ·  可先赚一笔"
		2:
			if s.choice=="cook":return "21:30 前把茶盘送到客人桌"
			if s.choice=="paid":return "找小梅收班，装好路费"
			return "去车站装箱，或接阿荣的包桌"
		3:
			return "在车站买票  ·  随班还差 ฿%d"%maxi(0,2400-total())
		4:
			if not s.checked:return "找到接头人  ·  "+("码头" if s.link.get("route")=="silent" else ("修补间" if s.link.get("route")=="badge" else "五脚基"))
			if s.jobs:return "随班搭台  ·  五脚基拿箱，送到戏台"
			return "戏棚交接器材，领取接台钱"
		5:
			if s.jobs:return "五脚基再运一箱到戏棚"
			if not s.costume:return "后台取官服，给抢亲的戏偶换装"
			if s.actor=="":return "敲鼓选过场，到台口试演"
			return "赶到栈桥接福伯"
		6:
			if s.ledger==0:return "后台取工单，去修补间核账"
			if not s.mirror:return "修补间  ·  对照票根，翻看背面"
			return "把两面的账交给栈桥上的福伯"
		7:
			if not s.father:return "去修补间，替阿道父亲穿针"
			if s.finish=="":return "到戏台报幕，或在后台另开一桌"
			if not s.done:return "五脚基收班  ·  可在修补间合租"
	return "本章已结  ·  里斯本来信"

func use(k:String,alt:=false)->void:
	line=""
	var old:int=s.night
	if s.done:
		line="这一班已结束。来信和余款都存好了。"
		return
	match k:
		"dao":
			s.talk=true
			line="阿道  ·  他以前挑着箱子，腾不出手。敲两下，再一下，我就知道是他。"
		"cup0","cup1","cup2","cup3":
			var i:=int(k.right(1))
			var amount:int=mini(100,s.cups[i]) if alt else mini(100,mini(spare(),CAPS[i]-s.cups[i]))
			if alt:amount=-amount
			s.cups[i]+=amount
			s.cash-=amount
			s.fund=total()
			line="路费 ฿%d / 6,000   ·   可动用 ฿%d   ·   已预留押金和夜费"%[total(),spare()]
		"box":
			for i in [3,0,1,2]:
				var amount:int=s.cups[i] if alt else mini(spare(),CAPS[i]-s.cups[i])
				if alt:amount=-amount
				s.cash-=amount
				s.cups[i]+=amount
			s.fund=total()
			line="饼干盒  ·  已存 ฿%d，回程优先。"%total()
		"press0","press1":
			var j:=int(k.right(1))
			if s.ending=="shut" or s.fee or s.batch[j]>=3 or s.press[j]>0:
				line="这台机器现在不能再派工。"
			elif (s.link.get("resigned",false) and s.press.max()>0) or s.clock+[15,9][j]>1439:
				line="当班时间不够，先完成手上的工作。"
			else:
				s.press[j]=[15,9][j]
				line="派工完成。交班以前记得等它做完。"
		"project":
			if s.service<2 and not s.fee:
				s.cash+=[440,350][s.service]
				s.service+=1
				line="场务工资 ฿440 已结。再放一次可加演。" if s.service==1 else "加演结束  +฿350"
		"may":
			if s.press.max()>0:
				line="还有工作在进行。"
			elif s.night==1 and s.talk:
				settle()
				reset_night(2)
				line="阿荣  ·  六个客人，九点半准时开席。你要不要接？"
			elif s.night==2 and s.choice in ["paid","late"]:
				settle()
				reset_night(3)
				line="阿道把两件戏服翻到里侧。一件是父亲的名字，另一件是她的。"
			elif s.night==3:
				settle()
				s.shifts+=1
				reset_night(3)
				line="多开一夜。已存的路费原封不动。"
			else:line=goal()
		"banquet":
			if s.night==2 and s.choice=="" and spare()>=300 and s.clock<=1290 and s.picked==0:
				s.cash-=300
				s.choice="cook"
				s.picked=8
				line="已垫 ฿300。把茶盘亲手送到席上。"
			else:line="需要 ฿300 可用现金和空手。也可去车站装箱。"
		"serve":
			if s.choice=="cook" and s.clock<=1290:
				s.cash+=1500
				s.choice="paid"
				s.picked=0
				line="六只茶杯全翻过来了。包桌款 +฿1,500"
		"red","yellow","blue":
			if s.choice in ["","cargo","late"] and s.picked==0 and s.night==2:
				s.choice="cargo"
				s.picked=1
				s.load_order.append(k)
				line="先卸红，再黄，最后蓝。按相反顺序装车。"
		"truck":
			if s.picked==1 and s.night==2:
				s.picked=0
				if s.load_order.back()!=["blue","yellow","red"][s.load_order.size()-1]:
					s.load_order.pop_back()
					s.clock=mini(1439,s.clock+5)
					line="这只会挡住先卸的箱子。重排用了五分钟。"
				elif s.load_order.size()==3:
					s.cash+=800
					s.choice="paid"
					line="装好了。箱底压着两只不一样大的布鞋。 +฿800"
				else:line="已装 %d / 3"%s.load_order.size()
		"work":
			if s.picked==0:
				s.picked=1
				line="跟班场务  ·  把箱子搬到车尾。不会重复收取店租。"
		"unload":
			if s.picked==1 and s.night==3 and s.press.max()==0:
				settle()
				s.picked=0
				s.work+=1
				s.cash+=800
				if alt:
					var more:int=ceili(maxi(0,2400-total()-s.cash+s.debt)/800.0)
					s.cash+=800*more
					s.work+=more
				line="场务净收入已入账。回桌边存钱，再找司机。"
		"bus","charter":
			var cost:=2400 if k=="bus" else 6000
			if s.night!=3 or total()<cost or s.press.max()>0 or s.picked!=0 or s.cash<s.debt+pending_cost():
				line="先放下手里的工作，存够 ฿%d，并留足工钱。"%cost
			else:
				settle()
				s.pass_type=k
				s.jobs=2 if k=="bus" else 0
				s.cash+=total()-cost-s.debt
				s.debt=0
				s.cups=[0,0,0,0]
				s.reserve=1600
				if alt and k=="charter" and s.cash-s.debt>=2000:
					s.cash-=2000
					s.lease=true
				reset_night(4)
				s.room=3
				s.hero=Vector2(0,2.25)
				line="乔治市。戏箱到了，司机抬下一张贴着「师傅」的空凳。"
		"contact":
			s.checked=true
			line={"silent":"三人认错了老板。你答应带回能核对的工单。","badge":"修箱人认出了工牌背面的划痕。","partner2":"首场单放在门口，看看谁签的。","father":"阿道敲起门铃的暗号。后台有人也会敲。 "}.get(s.link.get("route","father"),"秀姨在等你。")
		"haul":
			if s.picked==0 and s.checked and s.jobs>0:
				s.picked=1
				line="戏箱上写着「大顺」。送到庙前。"
		"stage":
			if s.jobs and s.picked==1 and s.checked:
				s.jobs-=1
				s.picked=0
				line="搭台完毕。"
			if s.night==4 and s.checked and s.jobs<=1 and s.picked==0:
				s.ringgit+=90
				s.debut=str(s.link.get("sponsor",""))
				reset_night(5)
				line="秀姨  ·  你们找大顺？今夜轮我。接台 +RM90  "+("首演归"+s.debut if s.debut!="" else "你来排戏。")
			elif s.night==5 and s.costume and s.actor=="" and not s.jobs:
				if s.beat>=4 or s.lease:
					s.actor="福伯"
					line="换装赶上了！阿福能去码头。"
				elif alt and s.ringgit>=60:
					s.ringgit-=60
					s.actor="替班"
					line="花 RM60 请人顶场，阿福去接船。"
				else:line="换装要四拍。回后台敲鼓选长过场，或用 Q 请人。"
				if s.actor!="":
					s.ringgit+=160
					s.shows=1
			elif line=="":line=goal()
		"robe":
			if s.picked==0:s.picked=2
			line="官服拿好了，找抢亲的戏偶。"
		"doll":
			if s.picked==2:
				s.picked=0
				s.costume=true
				line="换装要四拍。敲鼓排练，听好过场。"
			else:line="先去衣架取官服。"
		"drum":
			s.beat=8-s.beat
			line="过场 %d 拍  ·  换装需要四拍。"%s.beat
		"pier":
			if s.actor!="" and not s.met and s.picked==0:
				s.met=true
				reset_night(6)
				line="阿道  ·  他敲门用的是左手。我爸那只手，早年就握不住筷子了。"
		"paper":
			if s.picked==0:
				s.ledger=1
				s.picked=3
				line="票根  ·  五月十七，第二场。"+("会计只给了一份副本。" if s.link.get("holder")=="会计" else "阿道交出了原件。")
		"front","back":
			if s.ledger==1 and s.picked==3:
				if k=="back":
					s.mirror=true
					s.ledger=2
					line="同一个艺名，背面有三个人的笔迹。"+("录音里有阿道的声音。" if s.link.get("reel",false) else "福伯可以作证。")
				else:line="只找到大顺的名字。再翻到背面。"
		"elder":
			if s.mirror and s.picked==3:
				s.picked=0
				s.disclose=not alt
				if alt:s.ringgit+=30
				reset_night(7)
				line="福伯  ·  这四个字是你说的。  阿道  ·  「到我了，爸。」"
		"needle":
			if s.picked==0:s.picked=5
			line="拿起没缝完的小官帽，走到修箱师傅身边。"
		"father":
			if s.picked==5:
				s.father=true
				s.picked=0
				line="「你怎么不说你在这里？」父亲递过帽子，衬里缝着整叠退回的汇款收据。"
		"public","private":
			if s.father and s.finish=="":
				s.finish=k
				if k=="private":s.ringgit+=90
				line="只念同意署名的人。下次借戏棚有了担保。" if k=="public" else "单开一桌，争议款留给本人。商业加场 +RM90"
		"extra":
			if s.shows==1 and s.finish!="" and s.pass_type=="bus":
				s.shows=2
				s.ringgit+=90
				line="补完一场，净得 RM90。"
		"rent":
			if s.ringgit>=300 and not s.handover:
				s.ringgit-=300
				s.handover=true
				line="秀姨交给你一把钥匙。以后回来，给你留个晚场。"
			else:line="合租需要 RM300。"
		"roti":
			line="摊主把面团甩开，啪、啪，又一下。阿道抬头。   「你也会？」   「这一带的小孩，谁没替大顺应过门？」"
		"coffee":
			if s.side==0 and s.picked==0:
				s.picked=4
				s.side=1
				line="咖啡店老板  ·  码头的补网人还没吃早饭，替我捎过去。"
		"net":
			if s.side==1 and s.picked==4:
				s.picked=0
				s.side=2
				s.ringgit+=20
				line="补网人送你一张旧船票。跑腿 +RM20，修补间有人认得这艘船。"
		"photo":
			if s.side==2 or s.link.get("photo")=="picture":
				s.evidence=true
				line="照片背面画着那艘船。找后台鼓手核对暗号。"
		"witness":
			if s.evidence and not s.delivered:
				s.delivered=true
				s.ringgit+=30
				line="鼓手  ·  你父亲替我们记过三个人的名字。收下这张翻印件。 +RM30"
		"home":
			if s.finish=="" or s.picked!=0:return
			s.done=true
			s.reserve=0
			s.letter="Lisboa"
			line="小梅  ·  这回先说回来几个人？我好留凳子。  纸垫上的邮戳是 Lisboa。"
	if old!=s.night:stamp+=1
	if line=="":line=goal()
