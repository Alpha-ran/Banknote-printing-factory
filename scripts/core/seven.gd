extends RefCounted
# Every deadline is measured in simulation ticks. Only decisions freeze the clock.
const TITLES := ["","融化的蛋糕","空着的座位","两个人请客","停电的十七巷","谁替谁签了字","今晚谁坐主位","最后一首歌","再开一晚"]
const END := {"solo":"独立续租","crew":"员工合伙","lian":"旧街商会入股","khun":"河岸夜场入股","shut":"暂时关门"}
const TOOLS := {"bench":"维修台","fan":"宿舍风扇","stage":"舞台灯"}
const CLUES := ["盖章收据","歌手证词","联名收条"]
const MAIN := ["","call","table","host","power","dorm","audit","song","rescue"]
var second:=preload("res://scripts/core/second.gd").new()
var dirty := false
var checkpoint := ""

func fresh() -> Dictionary:
	return {"night":1,"phase":"lease","base":[0,0],"clues":0,"rent":30000,"may":false,
		"table":"","host":"","power":"","public":false,"help":0,"streak":0,
		"extra":"","mark":0,"due":0,"tool":"","swapped":false,"window":0,
		"done":false,"beat":0,"signal_at":0,"ending":"","account":"","repair":false,
		"ready":false,"contribution":0,"partner":"","resigned":false,"told":false}

func start(g) -> void:
	g.s.chapter=fresh()
	g.s.next_event=g.s.tick+500
	checkpoint="1"
	dirty=true

func count_batch(s:Dictionary,i:int) -> int:
	return s.paid[i]-s.chapter.base[i]

func held(s:Dictionary) -> bool:
	return not s.chapter.is_empty() and s.chapter.phase!=""

func change_phase(c:Dictionary,key:String) -> void:
	c.phase=key
	dirty=true

func title(c:Dictionary) -> String:
	return "第 %d 夜    /    %s"%[c.night,TITLES[c.night]]

func slip(s:Dictionary) -> String:
	if s.chapter.has("act2"):
		return second.slip(s)
	var c:Dictionary=s.chapter
	return "租单   ·   第 %d 夜   ·   %s   /   %s"%[c.night,TITLES[c.night],"可续租" if s.cash>=c.rent else "还差 ฿%d"%(c.rent-s.cash)]

func promise(g,kept:bool) -> void:
	var c:Dictionary=g.s.chapter
	c.streak=c.streak+1 if kept else 0
	g.change(1,5 if kept else -8)
	if c.streak==2:
		c.help+=1
		c.streak=0
		g.message="连续两次守约 · 街坊愿代班一次"

func finish(g) -> void:
	var c:Dictionary=g.s.chapter
	c.done=true
	c.beat=g.s.tick
	g.s.next_event=g.s.tick+1650
	change_phase(c,"")

func extra_due(g) -> void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	if c.extra not in ["rush","show","late"]:
		return
	var i:int=0 if c.extra=="show" else 1
	var need:int=2 if c.extra=="rush" else 1
	if s.tick>=c.due:
		c.extra="miss"
		g.change(5,-6)
		g.message="加单超时 · 坤哥信任 −6"
	elif s.paid[i]-c.mark>=need:
		var bonus:int={"rush":640,"show":1350,"late":850}[c.extra]
		g.book("extra-%d"%c.night,"夜班加单",bonus)
		g.change(5,10)
		c.extra="won"
		g.message="已交加单 · 另收 ฿%d"%bonus
	else:
		return
	dirty=true

func take(s:Dictionary,key:String,i:int,minutes:int) -> void:
	var c:Dictionary=s.chapter
	c.extra=key
	c.due=s.tick+minutes*20
	c.mark=s.paid[i]

func ambient(g) -> void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	var rng:=RandomNumberGenerator.new()
	rng.seed=s.seed+c.night*701+c.window*1951
	var pool:=["tea","rain","tip","noodle","quiet"]
	if c.done and c.night in [2,3,6]:
		pool.append_array(["fight","live"])
	for e in s.history.slice(maxi(0,s.history.size()-3)):
		pool.erase(e.kind)
	var k:String="tea" if c.night==1 and not c.done else pool[rng.randi_range(0,pool.size()-1)]
	s.event_count+=1
	c.window+=1
	s.pending={"kind":k,"id":k+"-"+str(s.event_count),"start":s.tick,"due":s.tick+600}
	s.next_event=c.night*g.DAY
	dirty=true

func pulse(g) -> void:
	if g.s.chapter.has("act2"):
		second.pulse(g)
		return
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	extra_due(g)
	if not s.pending.is_empty():
		if s.tick>=s.pending.due:
			g.finish_event(false,true)
		return
	var t:int=s.tick%g.DAY-19200
	if not c.done:
		if c.night==1:
			if t==1500 and s.paid[0]+s.paid[1]==0:
				g.message="点红匣二号，再点派阿猜值守，第一批就能到账。"
			if c.signal_at==0 and (s.paid[0]+s.paid[1]>0 or t>=8800):
				c.signal_at=s.tick+200
				change_phase(c,"call")
				return
			if c.signal_at>0 and s.tick>=c.signal_at:
				change_phase(c,"cake")
				return
		elif t>=1550 and s.tick>=c.signal_at:
			match c.night:
				3:
					change_phase(c,"copy" if not (c.clues&1) and not c.told else "host")
				5:
					change_phase(c,"repair_trust" if not c.may and not c.told else "dorm")
				_:
					change_phase(c,MAIN[c.night])
			return
	if s.tick%g.DAY>=g.DAY-1:
		if c.night==1 and s.paid[0]+s.paid[1]==0:
			change_phase(c,"retry")
		else:
			change_phase(c,"close")
	elif s.tick>=s.next_event and c.window<2 and (c.done or c.night!=1):
		ambient(g)

func begin_next(g) -> void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	c.night+=1
	s.tick+=19200
	c.base=s.paid.duplicate()
	c.done=false
	c.swapped=false
	c.window=0
	c.signal_at=0
	c.beat=0
	c.extra=""
	c.told=false
	c.repair=false
	c.ready=false
	s.next_event=s.tick+450
	change_phase(c,"")
	checkpoint=str(c.night)
	if c.tool=="stage":
		g.book("stage-%d"%c.night,"暖场演出",350)

func shut(g) -> void:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	# A player-initiated close takes the default choice now. Only the clock
	# can record an expiry at the exact due tick.
	if not s.pending.is_empty():
		g.finish_event(false,s.tick>=s.pending.due)
	s.tick=c.night*g.DAY
	g.settle_deal()
	extra_due(g)
	g.assign(-1)
	s.fatigue=0
	s.story.pause_until=0
	g.close_day()
	c.ready=true
	if c.night>=7:
		checkpoint="final"
		change_phase(c,"sign")
	else:
		change_phase(c,"upgrade" if c.night in [2,4] else "recap")

func clue_list(c:Dictionary) -> String:
	var names:=PackedStringArray()
	for i in 3:
		if c.clues & (1<<i):
			names.append(CLUES[i])
	return "尚未取证" if names.is_empty() else " · ".join(names)

func contract(s:Dictionary) -> String:
	var c:Dictionary=s.chapter
	if c.extra=="pledge":
		return "今晚答应不加班"
	if c.extra in ["rush","show","late"]:
		return "%s 还需 %d 批  ·  剩 %d 分钟"%["青轮" if c.extra=="show" else "红匣",(2 if c.extra=="rush" else 1)+c.mark-s.paid[0 if c.extra=="show" else 1],ceili((c.due-s.tick)/20.0)]
	return {"won":"加单已交付","miss":"加单已过期","cancel":"已改约","lookup":"加单换补查"}.get(c.extra,"")

func menu(g) -> Array:
	if g.s.chapter.has("act2"):
		return second.menu(g)
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	var r:Array=s.story.rep
	var line:=""
	var a:Array=[]
	var nameplate:String=TITLES[c.night]
	match c.phase:
		"retry":
			nameplate="第一夜   /   未开工"
			line="第一批没有交付。从开门重来，点红匣派工。"
			a=[["回到第一夜开门","jump1"]]
		"lease":
			nameplate="杯底下的租单"
			line="房东  「七晚之后，下月租金三万铢。少一铢也不续。」\n阿猜  「那三千铢订金，我亲手交给老板了。」\n前老板失踪了。窗边第七桌，谁还在订？"
			a=[["揭开租单   ·   安排第一批","open"]]
		"call":
			nameplate="酒保递来一张餐巾"
			line="「第七桌，留给昨晚没来的人。」\n小梅发来消息  「我到巷口了。」\n坤哥要红匣两批，26 分钟内另付 ฿640。\n每批 9 分钟 · 阿猜疲劳 %d%%"%int(s.fatigue/10)
			a=[["接下急单   ·   继续派工","rush"],["不接，先等小梅","wait"]]
		"cake":
			line="小梅  「奶油都快化了。他们又扣了宿舍押金。\n我想和阿猜把那张收据找出来。」\n"+contract(s)
			a=[["让他上楼   ·   停工 12 分钟","meet"],["继续赶工   ·   阿猜会失望","work"]]
			if c.extra=="rush":
				a.append(["改约再上楼   ·   免失信，放弃奖金","cancel"])
		"table":
			line=("小梅  「我找到了，收据编号是 017。」" if c.may else "酒保  「订位簿背面有个编号，017。」")+"\n包场客已经到门口，Som 还没出现。\n「空一桌，也要照付乐队钱。」"
			a=[["留座等 Som   ·   核对盖章收据","keep"],["卖给包场客   ·   收 ฿1,200","sell"]]
		"copy":
			line="酒保从点歌本里抽出了一份复印件。\n用掉开场时间，还是照常收演出费？"
			a=[["核对副本   ·   取得盖章收据","copy"],["让乐队开唱   ·   收 ฿450","skipcopy"]]
		"host":
			line="阿莲  「把今晚留给摊贩吧，大家轮着唱。」\n坤哥  「整晚归我，青轮再交一批。」"
			a=[["街坊义演   ·   代班一次","street"]]
			if count_batch(s,0)<3:
				a.append(["夜场包场   ·   青轮 35 分钟内另奖 ฿1,350","club"])
			if s.cash>=900:
				a.append(["自费加演   ·   ฿900，两边都留","both"])
		"power":
			line="整条巷子黑了。备用电只够一边用。\n歌手  「那天交订金的时候，我就在旁边。」"
			a=[["保舞台   ·   听证词，停工 18 分钟","light"],["保生产   ·   打烊时可补听录音","press"]]
		"tape":
			line="录音机和检修工具还在台上，只够留一个人。"
			a=[["回放录音   ·   取证","tape"],["让师傅保养   ·   节省 ฿250","discount"]]
		"repair_trust":
			line="小梅  「上次说好不加班，你还记得吗？」\n宿舍里没人肯先拿出联名收条。"
			a=[["答应准点收工   ·   今夜不加单","pledge"],["请酒保出面解释   ·   酒吧信任 −6","mediate"]]
		"dorm":
			line="小梅摊开了宿舍联名收条。\n「同一笔钱，他又跟工人收了一次。\n临走还撕掉了租约里写订金的那页。」"
			a=[["贴到交班板上   ·   公开收条","post"],["只告诉阿猜   ·   保守秘密","hide"]]
		"audit":
			line="房东  「把三份证据摆在桌上。」\n"+clue_list(c)+"\n核实后，续租款从 ฿30,000 降至 ฿27,000。"
			if c.clues==7:
				a.append(["出示全套证据   ·   抵 ฿3,000","prove"])
			elif c.clues in [3,5,6] and available(s):
				a.append(["放弃今夜加单补查   ·   抵 ฿3,000","lookup"])
			a.append(["保留原价   ·   ฿30,000","full"])
		"song":
			line=("Som 来赴约。" if c.table=="keep" else "窗边又空了一把椅子。")+"\n"+("歌手唱起收据上的日期。" if c.clues&2 else "麦克风前，没人提那一夜。")+"\n"+("工人把钥匙放在你面前。" if c.public else "阿猜把钥匙揣回口袋。")
			a=[["跟随歌手的视线   ·   望向第七桌","look"]]
		"key":
			line=("阿猜  「这次，钥匙留给大家。」" if c.public else "阿猜收起钥匙，一直看着窗外。")+"\n房东  「落锁以前，决定租约上写谁的名字。」"
			a=[["继续营业   ·   收班后签约","listen"]]
		"rescue":
			line="街坊在后巷摆了一排小桌，老客带来了赊账。\n收回 ฿1,600。这是最后一次开门。"
			a=[["收下旧账   ·   守到打烊","rescue"]]
		"book","close":
			nameplate="夜班租单" if c.phase=="book" else "确认收班"
			line="已到账 ฿%d   /   续租 ฿%d   /   今晚扣 ฿1,290\n青轮 %d/3   ·   红匣 %d/3   ·   代班 %d 次\n%s\n%s"%[s.cash,c.rent,count_batch(s,0),count_batch(s,1),c.help,clue_list(c),contract(s)]
			if c.phase=="close":
				if active(s):
					line+="\n未交的合同将到期，黑市失约会扣信任。"
				if not s.pending.is_empty():
					line+="\n未回应的来客按第二项结算。"
				a.append(["落锁结账   ·   跳过白天","close"])
			else:
				if c.help>0:
					a.append(["请人代班   ·   立即恢复体力","sub"])
				if c.done and (c.night!=1 or s.paid[0]+s.paid[1]>0):
					if available(s) and count_batch(s,1)<3 and s.tick%g.DAY<28100:
						a.append(["红匣 1 批 / 35 分钟  +฿850，错过末班车","late"])
					a.append(["准备收班","review"])
				else:
					line+="\n"+("点设备派工，等小梅的消息。" if c.night==1 else "17:17 左右赴约，先安排生产。")
				a.append(["保存并回街道   ·   自由经营","leave"])
			if s.tick%g.DAY<g.DAY-1:
				a.append(["回到现场","back"])
		"upgrade":
			nameplate="改造唯一的空位"
			line="只能留一件。下一次开门前可换一次。"
			a=[["维修台   ·   每夜首个故障自动修好","bench"],["宿舍风扇   ·   休息恢复加快一倍","fan"],["舞台灯   ·   每晚多收 ฿350","stage"]]
		"recap":
			var d:Dictionary=s.days.back()
			nameplate="落锁   /   已结账"
			line="收入 ฿%d   支出 ฿%d   净额 %s\n阿猜 %d   街坊 %d   阿莲 %d   坤哥 %d\n%s\n明晚   /   %s"%[d.income,d.expense,"%+d"%(d.income-d.expense),r[1],r[3],r[4],r[5],c.account,TITLES[c.night+1]]
			a=[["开下一夜   ·   16:00","next"]]
			if c.night in [2,4] and not c.swapped:
				a.append(["换一次改造   ·   当前"+TOOLS[c.tool],"swap"])
		"sign":
			nameplate="谁来签新租约"
			line="已扣夜费   ·   现金 ฿%d   /   应付 ฿%d\n阿猜 %d   街坊 %d   阿莲 %d   坤哥 %d\n员工需公开收条，阿猜、街坊均达 60。\n商家需信任 60，最多补 ฿6,400，独家供货。"%[s.cash,c.rent,r[1],r[3],r[4],r[5]]
			if s.cash>=c.rent:
				a.append(["独立续租"+("   ·   阿猜将辞职" if r[1]<50 else ""),"solo"])
			if c.public and mini(r[1],r[3])>=60 and s.cash+4000>=c.rent:
				a.append(["员工入股 ฿4,000   ·   后续利润分两成","crew"])
			for i in 2:
				if r[4+i]>=60 and s.cash+6400>=c.rent:
					a.append(["%s入股 ฿%d   ·   %s退出"%[g.FACES[4+i],clampi(c.rent-s.cash,2000,6400),g.FACES[5-i]],["lian","khun"][i]])
			if s.cash<c.rent:
				if c.night==7:
					a.append(["带着线索再开一夜","next"])
				a.append(["交还钥匙   ·   暂时关门","shut"])
		"end":
			nameplate=END[c.ending]
			line=c.account+"\n余款 ฿%d   ·   %s\n%s"%[s.cash,clue_list(c),"天亮时，阿猜留下了辞呈。" if c.resigned else "第七桌的故事，到这里告一段落。"]
			a=[["第二章   /   会说话的收条","second"],["回到签约前","jumpfinal"],["从分歧夜重玩","replay"],["保存并回街道","leave"]]
		"replay":
			nameplate="从哪一夜重新开始"
			line="恢复当晚开门时的状态，重走的夜晚会更新存档。"
			for i in 7:
				a.append(["%d    /    %s"%[i+1,TITLES[i+1]],"jump"+str(i+1)])
			a.append(["返回结局","return"])
	return [nameplate,line,a]

func active(s:Dictionary) -> bool:
	return s.order.get("status")=="active" or s.story.deal.get("status")=="active" or s.chapter.extra in ["rush","late","show"]

func available(s:Dictionary) -> bool:
	if s.chapter.has("act2") and (s.chapter.ending=="shut" or s.chapter.act2.used or s.chapter.act2.step in ["prep","rain"]):
		return false
	return s.order.is_empty() and s.story.deal.is_empty() and s.chapter.extra=="" and not s.chapter.ready

func allowed(g,key:String) -> bool:
	for option in menu(g)[2]:
		if option[1]==key:
			return true
	return false

func choose(g,key:String) -> bool:
	var s:Dictionary=g.s
	var c:Dictionary=s.chapter
	if c.is_empty():
		return false
	if c.has("act2"):
		return second.choose(g,key)
	if key=="second" and c.phase=="end":
		second.open(g)
		return true
	if key=="book" and c.phase=="":
		change_phase(c,"book")
		return true
	if not allowed(g,key):
		return false
	dirty=true
	match key:
		"open","back","wait":
			c.phase=""
		"rush":
			take(s,"rush",1,26)
			c.phase=""
		"meet","cancel","work":
			c.may=key!="work"
			if key=="cancel":
				c.extra="cancel"
			if c.may:
				s.story.pause_until=s.tick+240
			g.change(1,9 if c.may else -5)
			promise(g,c.may)
			c.account="小梅答应明晚带来编号。" if c.may else "小梅独自走了，问问酒保。"
			finish(g)
		"keep","sell":
			c.table=key
			if key=="keep":
				c.clues|=1
				g.change(3,12)
			else:
				g.book("table7","第七桌包场",1200)
				g.change(5,12)
			c.account="Som 留下盖章收据。" if key=="keep" else "乐队手里还有副本。"
			promise(g,key=="keep")
			finish(g)
		"copy","skipcopy","pledge","mediate":
			if key=="copy":
				c.clues|=1
			if key=="skipcopy":
				g.book("warm","开场点唱",450)
			if key=="pledge":
				c.extra="pledge"
				promise(g,true)
			if key=="mediate":
				g.change(2,-6)
			c.told=true
			c.phase=""
			c.signal_at=s.tick+540
		"street","club","both":
			if key=="both" and s.cash<900:
				return false
			c.host=key
			if key=="street":
				c.help+=1
				g.change(3,14)
				g.change(4,20)
			elif key=="club":
				g.change(5,25)
				take(s,"show",0,35)
			else:
				g.book("band","加演一场",-900)
				g.change(4,8)
				g.change(5,8)
			c.account={"street":"街坊答应帮忙轮班。","club":"明晚夜场会来捧场。","both":"两边都拿到了请柬。"}[key]
			finish(g)
		"light","press":
			c.power=key
			if key=="light":
				c.clues|=2
				s.story.pause_until=maxi(s.story.pause_until,s.tick+360)
				g.change(3,8)
				c.account="歌手证实房东收过订金，工人又交了一次。"
			else:
				c.account="舞台熄了灯，录音还在。"
			finish(g)
		"post","hide":
			c.public=key=="post"
			c.clues|=4
			g.change(1,9)
			g.change(3,9 if c.public else 0)
			c.account="工人愿意讨论入股。" if c.public else "收条还在阿猜手里。"
			finish(g)
		"prove","lookup","full":
			if key=="lookup":
				c.clues=7
				c.extra="lookup"
			if key!="full":
				c.rent=27000
			c.account="明晚签约 · 应付 ฿%d"%c.rent
			finish(g)
		"look":
			c.phase="key"
		"listen","rescue":
			if key=="rescue":
				g.book("debts","老客还账",1600)
			finish(g)
		"sub":
			c.help-=1
			s.fatigue=0
			c.phase=""
		"late":
			take(s,key,1,35)
			promise(g,false)
			c.phase=""
		"review":
			c.phase="close"
		"close":
			if c.night==4 and c.power=="press":
				c.phase="tape"
			else:
				shut(g)
		"tape","discount":
			if key=="tape":
				c.clues|=2
				c.account="录音里，歌手亲眼见房东收过订金。"
			else:
				g.book("care","保养优惠",250)
				c.account="保养完成，证词待补查。"
			shut(g)
		"bench","fan","stage":
			c.tool=key
			c.phase="recap"
		"swap":
			c.swapped=true
			c.phase="upgrade"
		"next":
			begin_next(g)
		"solo","crew","lian","khun","shut":
			c.ending=key
			c.resigned=key=="solo" and s.story.rep[1]<50
			c.account={"solo":"店还是你的。","crew":"员工持有两成分红。","lian":"阿莲独家供货，坤哥退出。","khun":"坤哥独家供货，阿莲退出。","shut":"带着留下的人，去找下一间小店。"}[key]
			if key!="shut":
				c.contribution=4000 if key=="crew" else (0 if key=="solo" else clampi(c.rent-s.cash,2000,6400))
				if c.contribution>0:
					g.book("partner","入股款",c.contribution)
				g.book("renew","签约续租",-c.rent)
			c.phase="end"
		"replay":
			c.phase="replay"
		"return":
			c.phase="end"
		_:
			return false
	return true

func valid(s:Dictionary) -> bool:
	var c:Dictionary=s.chapter
	var schema:=fresh()
	for k in schema:
		if typeof(c.get(k))!=typeof(schema[k]):
			return false
	if c.has("act2"):
		return second.valid(s)
	if c.night<1 or c.night>8 or c.rent not in [27000,30000] or c.clues<0 or c.clues>7:
		return false
	if c.night!=s.last_day+(0 if c.ready else 1) or c.base.size()!=2:
		return false
	for i in 2:
		if not c.base[i] is int or c.base[i]<0 or count_batch(s,i)<0 or count_batch(s,i)>3:
			return false
	if c.phase not in MAIN and c.phase not in ["key","retry","lease","cake","copy","repair_trust","tape","book","close","recap","upgrade","sign","end","replay"]:
		return false
	if c.phase in ["end","replay"] and not END.has(c.ending):
		return false
	if c.ready!=(c.phase in ["end","replay","sign","recap","upgrade"]) or c.ready and s.tick%28800!=0:
		return false
	if c.phase in ["upgrade","recap"] and c.night>=7 or c.phase=="sign" and c.night<7:
		return false
	if c.phase=="recap" and c.night in [2,4] and not TOOLS.has(c.tool):
		return false
	if c.extra not in ["","pledge","rush","late","show","cancel","miss","won","lookup"] or c.help<0:
		return false
	return true
