extends RefCounted
# One tick is three game seconds. No wall clock or scene references enter the rules.
const DAY := 28800
const HOUR := 1200
const REST := Vector2(-3.48,2.16)
const REPAIR := 350
const TEA := 15
var cfg: Dictionary
var s: Dictionary
var remainder := 0.0
var campaign := preload("res://scripts/core/seven.gd").new()
var message := ""

func _init() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/opening.json"))
	if not parsed is Dictionary or not valid_config(parsed):
		push_error("固定开局配置无效")
		return
	cfg = parsed
	s = {
		"chapter":{}, "seed":17, "building":cfg.building_id, "worker":cfg.worker_id,
		"ids":[cfg.machines[0].id,cfg.machines[1].id],
		"tick":int(cfg.start_hour)*HOUR, "speed":1, "cash":int(cfg.balance),
		"progress":[0,0], "batches":[0,0], "paid":[0,0], "fault":[false,false],
		"task":-1, "state":"idle", "x":0.0, "z":-1.30, "fatigue":0,
		"tour":true, "visit":0, "hold":45, "pending":{}, "history":[],
		"next_event":int(cfg.start_hour)*HOUR+500, "event_count":0,
		"story":fresh_story(),"order":{}, "ledger":[], "income":0, "expense":0, "days":[], "last_day":0
	}

func valid_config(c: Dictionary) -> bool:
	if not c.has_all(["building_id","worker_id","worker_name","start_hour","balance","machines","wage","rent"]):
		return false
	if not c.machines is Array or c.machines.size() != 2:
		return false
	if not c.get("offers") is Array or c.offers.size()!=2:
		return false
	for offer in c.offers:
		if not offer is Dictionary or not offer.has_all(["goal","minutes","bonus","name"]):
			return false
		if not offer.goal is Array or offer.goal.size()!=2 or not offer.name is String:
			return false
		for value in [offer.goal[0],offer.goal[1],offer.minutes,offer.bonus]:
			if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or value<0 or value!=int(value):
				return false
		if offer.minutes<1 or offer.minutes>=1440 or offer.bonus<1 or offer.goal[0]+offer.goal[1]==0:
			return false
	for m in c.machines:
		if not m is Dictionary or not m.has_all(["name","ticks","revenue","id","maintenance","x"]):
			return false
		if not m.ticks is float and not m.ticks is int:
			return false
		if m.ticks <= 0 or m.revenue <= 0 or absf(m.x) > 3.5:
			return false
	return c.machines[0].id != c.machines[1].id and c.start_hour >= 0 and c.start_hour < 24

func advance(seconds: float) -> void:
	remainder += seconds*int(s.speed)*10.0
	# Accept a 60-second interval even at 4x. Carry any larger backlog forward.
	var count := mini(2400,int(floor(remainder+0.0000001)))
	remainder = maxf(0.0,remainder-count)
	for i in count:
		step()

func step() -> void:
	if campaign.held(s):
		return
	s.tick += 1
	if int(s.tick)%DAY == 0:
		close_day()
	# A batch exactly on the deadline earns base pay only.
	if not s.order.is_empty() and s.order.status=="active" and s.tick>=s.order.due:
		s.order.status = "expired"
		message = "加单到期，普通订单照常结算"
	settle_deal()
	check_heat()
	if s.tick < s.story.pause_until:
		s.fatigue=maxi(0,int(s.fatigue)-1)
	elif s.tour:
		preview_step()
	elif s.state == "walk":
		move_worker()
	elif s.state == "work":
		produce(int(s.task))
	elif s.state == "rest":
		s.fatigue = maxi(0,int(s.fatigue)-(6 if s.chapter.get("tool")=="fan" else 3))
	if not s.chapter.is_empty():
		campaign.pulse(self)
		return
	if not s.pending.is_empty() and s.tick >= s.pending.due:
		finish_event(false,true)
	if s.tick >= s.next_event and s.pending.is_empty():
		start_event()

func preview_step() -> void:
	if s.state == "walk":
		move_worker()
	else:
		s.hold -= 1
		if s.hold <= 0:
			s.task = [0,-1,1,-1][int(s.visit)%4]
			s.visit += 1
			s.state = "walk"

func position() -> Vector3:
	return Vector3(s.x,0.0,s.z)

func destination(job: int) -> Vector2:
	if job == -1:
		return REST
	return Vector2(cfg.machines[job].x,-2.57)

func assign(job: int) -> bool:
	if job < -1 or job > 1:
		return false
	if job>=0 and not s.chapter.is_empty() and campaign.count_batch(s,job)>=3:
		message="这台设备今晚的三批已交齐"
		return false
	if job >= 0 and s.fault[job]:
		message = "请先修好设备"
		return false
	if job >= 0 and s.fatigue >= 1000:
		message = "阿猜需要先去休息"
		return false
	if not s.tour and job == s.task:
		return false
	s.tour = false
	s.task = job
	s.state = "walk"
	message = "去休息区" if job == -1 else "已改派至"+cfg.machines[job].name
	return true

func move_worker() -> void:
	# All waypoints lie in one convex, obstacle-free aisle. No route crosses the equipment.
	var goal := destination(int(s.task))
	var next := Vector2(s.x,s.z).move_toward(goal,0.135)
	s.x = next.x
	s.z = next.y
	if next.is_equal_approx(goal):
		if s.tour:
			s.state = "idle"
			s.hold = 38
		else:
			s.state = "rest" if s.task == -1 else "work"

func produce(index: int) -> void:
	if s.fault[index]:
		assign(-1)
		return
	var m: Dictionary = cfg.machines[index]
	s.progress[index] += 1
	s.fatigue += 1
	if s.progress[index] >= m.ticks:
		s.progress[index] = 0
		s.batches[index] += 1
		collect_order(index)
		if int(s.batches[index])%5 == 0:
			s.fault[index] = true
			assign(-1)
			message = m.name + "卡住了，检修后可重新分派"
		if not s.chapter.is_empty():
			if s.fault[index] and s.chapter.tool=="bench" and not s.chapter.repair:
				s.fault[index]=false
				s.chapter.repair=true
				message="维修台已排除故障，可重新派工"
			if campaign.count_batch(s,index)>=3:
				assign(-1)
				message=m.name+" 今夜交齐"
	if s.fatigue >= 1000 and s.state == "work":
		assign(-1)
		message = "阿猜已自动去休息，恢复后可再派工"

func collect_order(index: int) -> bool:
	if index < 0 or index > 1 or s.paid[index] >= s.batches[index]:
		return false
	var m: Dictionary = cfg.machines[index]
	s.paid[index] += 1
	var source := str(m.id)+"-"+str(int(s.paid[index]))
	book(source,"订单 · "+m.name,int(m.revenue))
	message = m.name+" 已收款 ฿"+str(int(m.revenue))
	check_bonus()
	settle_deal()
	return true

func order_block(kind: int) -> String:
	if kind not in [0,1] or not s.order.is_empty():
		return "今日已接单"
	if not s.chapter.is_empty():
		if not campaign.available(s):
			return "今晚的委托机会已用"
		if not s.chapter.done and s.chapter.night in [1,3,5]:
			return "先处理今晚的约定"
		for i in 2:
			if campaign.count_batch(s,i)+cfg.offers[kind].goal[i]>3:
				return "剩余批数不足"
	if int(s.tick)%DAY + int(cfg.offers[kind].minutes)*20 >= DAY:
		return "距午夜不足，明天再来"
	return ""

func can_take(kind: int) -> bool:
	return order_block(kind)==""

func take_order(kind: int) -> bool:
	if not can_take(kind):
		message = order_block(kind)
		return false
	var offer: Dictionary = cfg.offers[kind]
	s.order = {"kind":kind,"base":s.paid.duplicate(),"start":s.tick,
		"due":s.tick+int(offer.minutes)*20,"status":"active"}
	message = offer.name+" · 已接单，请安排阿猜"
	return true

func order_count(index: int) -> int:
	if s.order.is_empty():
		return 0
	var limit: int = int(cfg.offers[s.order.kind].goal[index])
	return mini(limit,int(s.paid[index])-int(s.order.base[index]))

func check_bonus() -> void:
	if s.order.is_empty() or s.order.status!="active" or s.tick>=s.order.due:
		return
	var offer: Dictionary = cfg.offers[s.order.kind]
	if order_count(0)<offer.goal[0] or order_count(1)<offer.goal[1]:
		return
	s.order.status = "won"
	book("bonus-"+str(int(s.tick/DAY)+1),"奖金 · "+offer.name,int(offer.bonus))
	message = offer.name+" 完成，另获 ฿"+str(int(offer.bonus))

func order_text() -> String:
	if s.order.is_empty():
		return "今日加单"
	var offer: Dictionary = cfg.offers[s.order.kind]
	if s.order.status=="won":
		return "已获奖 ฿%d" % int(offer.bonus)
	if s.order.status=="expired":
		return "加单已到期"
	return "%s %d/%d · %d分" % [offer.name,order_count(0)+order_count(1),int(offer.goal[0]+offer.goal[1]),ceili((s.order.due-s.tick)/20.0)]

func repair(index: int) -> bool:
	if index < 0 or index > 1 or not s.fault[index]:
		return false
	if s.cash < REPAIR and s.chapter.is_empty():
		message = "维修还差 ฿"+str(REPAIR-int(s.cash))
		return false
	book("fix-"+str(index)+"-"+str(int(s.batches[index])),"检修",-REPAIR)
	s.fault[index] = false
	message = "已修复，请重新派工"
	return true

# Six windows per shift starting at 16:00. No draws from the render loop.
const WINDOWS := [500,2080,4470,7110,15700,22200]
const PARTNERS := ["阿莲 · 旧街商会","坤哥 · 河岸夜场"]
# Each option contains its label, cash delta, exposure, Chai, bar, vendors, Lian, Khun, lost minutes.
const STORIES := {
	"tea":["奶茶加冰","阿猜举了举空杯。「这杯算你的？」\n请客能恢复 18% 体力。",["请客  ฿15",-TEA,0,3,0,0,0,0,0],["婉拒",0,0,0,0,0,0,0,0]],
	"may":["楼梯口的生日蛋糕","小梅抱着蛋糕盒来找阿猜，纸盒已经洇湿。\n「又说不加班！」她敲了敲吧台。",["让阿猜上楼",0,-8,14,-3,0,0,0,12],["让他继续赶工",0,19,-13,-5,0,0,0,0]],
	"fight":["吧台那声碎响","客人抡起高脚凳，邻居已经报警。\n警员扶伤者坐下，问起楼梯下的机器声。",["停工配合问询",0,-9,2,12,5,0,-4,18],["交给店长处理",0,22,0,-12,-4,0,0,0]],
	"shift":["写错的排班表","阿猜拿着两张排班表，今晚本该轮休。\n他要上楼找店长理论，客人都听见了。",["兑现轮休",0,-6,11,-3,0,0,0,16],["按新表上工",0,12,-9,-5,0,0,0,0]],
	"rent":["宿舍里的行李","房东又涨租了。阿猜想让弟弟借住一晚，\n人已经带着箱子站在后门。",["补贴旅馆 ฿350",-350,-4,10,0,4,0,0,0],["请他另找住处",0,6,-8,0,-3,0,0,0]],
	"live":["镜头转向员工门","乐队临时开了直播，主唱要带观众看后台。\n阿猜正抱着工服从楼梯上来。",["中场休息",0,-6,4,-6,0,0,-3,10],["继续演出",0,15,-5,7,0,0,4,0]],
	"power":["全巷停电","夜市的灯一盏接一盏熄灭。只有酒吧地板\n还在震，隔壁老板过来问能不能借电。",["暂停营业帮忙",0,-8,0,-6,12,4,0,14],["关门等来电",0,13,0,-4,-6,0,0,0]],
	"rain":["雨棚漏了","面摊老板娘把湿透的作业本摊在吧台。\n「孩子写了一晚。能借块地方晾干吗？」",["腾出两张桌",0,0,0,-4,11,3,0,0],["照常接客",0,2,0,4,-5,0,0,0]],
	"lease":["一张清退通知","摊主们要开会商量搬迁。阿莲想借酒吧，\n坤哥却早就订了今晚的场地。",["借给街坊",0,-3,0,-4,13,8,-6,0],["保留包场",0,4,0,7,-6,-4,7,0]],
	"tip":["零钱罐","酒保说阿猜修好了风扇，想分他一份小费。\n阿猜低着头，手里的螺丝刀还没放下。",["老板补贴 ฿100",-100,0,9,5,0,0,0,0],["留给酒保",0,0,-3,6,0,0,0,0]],
	"dues":["旧街换了话事人","阿莲把旧账本推过桌面。坤哥也来了。\n两边都要你在今晚的席上坐到自己身旁。",["坐阿莲这边",0,1,0,0,3,10,-7,0],["坐坤哥这边",0,5,0,3,0,-7,10,0]],
	"cake":["最后一块蛋糕","小梅把蛋糕留给了夜班。阿猜问你，\n明晚能不能让他按时下班。",["提前交班",0,-5,12,3,0,0,0,8],["只收下蛋糕",0,0,-4,0,0,0,0,0]],
	"call":["没有接通的电话","小梅没再来。吧台收到她发的语音，\n「你们楼下究竟在做什么？」",["给阿猜时间谈谈",0,-7,9,2,0,0,0,10],["晚点再谈",0,9,-6,-3,0,0,0,0]],
	"glass":["谁来赔这块玻璃","酒吧换了新玻璃，店长夹着收据来找你。\n「街坊都看着呢，别让小伙计背这笔账。」",["付修理费 ฿350",-350,-6,3,10,4,0,0,0],["酒吧承担",0,5,0,-7,-2,0,0,0]],
	"song":["点唱机里的旧歌","驻唱歌手说有人拍下了那晚的争吵，\n现在连唱歌的客人都在议论地下室。",["请她休场",0,-8,0,4,0,0,-3,9],["照常演出",0,8,0,-4,0,0,4,0]],
	"noodle":["后巷的两碗面","阿猜和酒保都错过了晚饭。面摊要收了，\n老板娘指了指锅里最后两份面。",["请夜班吃面 ฿70",-70,0,7,6,5,0,0,0],["下次再说",0,0,0,0,-2,0,0,0]],
	"quiet":["街坊的请愿书","街坊联名希望酒吧提前收音。\n店长担心夜场客人会改去隔壁。",["提早收音",0,-12,0,-4,10,0,-4,0],["保留夜场",0,7,0,4,-7,0,5,0]]
}
const FACES := ["暴露","阿猜","酒吧","街坊","阿莲","坤哥"]

func fresh_story() -> Dictionary:
	return {"rep":[10,50,50,50,45,35],"follow":"","pause_until":0,"deal":{},"legacy":0,"epoch":int(cfg.start_hour)*HOUR}

func event_time(state: Dictionary, n: int) -> int:
	n-=int(state.story.legacy)
	var base: int=state.story.epoch+int((n-1)/6)*DAY+WINDOWS[(n-1)%6]
	if n==1:
		return base
	var dice:=RandomNumberGenerator.new()
	dice.seed=int(state.seed)+n*104729
	return base+dice.randi_range(0,420)

func start_event() -> void:
	s.event_count+=1
	var n:int=s.event_count
	var local:int=n-s.story.legacy
	var slot:int=(local-1)%6
	var dice:=RandomNumberGenerator.new()
	dice.seed=int(s.seed)+int((n-1)/6)*379+73
	var first_may:=dice.randi_range(0,99)<clampi(50+int(s.story.rep[2])-int(s.story.rep[1]),15,85)
	var key: String
	if local==1 and n==1:
		key="tea"
	elif local>6 and (slot==1 or slot==3):
		var risks:Array=["shift","rent"] if first_may else ["live","power","fight"]
		if slot==3:
			risks=["live","power","fight"] if s.history[-2].kind in ["shift","rent"] else ["shift","rent"]
		for row in s.history.slice(maxi(0,s.history.size()-5)):
			if risks.size()>1:
				risks.erase(row.kind)
		dice.seed=int(s.seed)+n*3917
		key="noodle" if slot==3 and dice.randi_range(0,99)<35 and s.history.back().kind!="noodle" else risks[dice.randi_range(0,risks.size()-1)]
	elif slot==1 or slot==3:
		key="may" if (slot==1)==first_may else "fight"
		if slot==3:
			var previous:String=s.history[-2].kind
			key="fight" if previous=="may" else "may"
	elif slot==4 and s.story.follow!="":
		key=s.story.follow
		s.story.follow=""
	else:
		var pool:=["rain","lease","tip","dues","noodle","quiet"]
		if s.story.rep[0]>=40 or s.story.rep[3]<35:
			pool.append_array(["quiet","lease"])
		if not s.story.deal.is_empty():
			pool.append("dues")
		for row in s.history.slice(maxi(0,s.history.size()-3)):
			while row.kind in pool:
				pool.erase(row.kind)
		dice.seed=int(s.seed)+n*3571
		key=pool[dice.randi_range(0,pool.size()-1)]
	s.pending={"kind":key,"id":key+"-"+str(n),"start":s.tick,"due":s.tick+600}
	s.next_event=event_time(s,n+1)

func effects(option: Array) -> String:
	var out:=PackedStringArray()
	if option[1]!=0:
		out.append("฿%+d"%option[1])
	for i in 6:
		if option[i+2]!=0:
			out.append(FACES[i]+("%+d"%option[i+2]))
	if option[8]>0:
		out.append("停工%d分"%option[8])
	return "  ".join(out) if out.size()>0 else "无变化"

func change(index: int, amount: int) -> void:
	s.story.rep[index]=clampi(int(s.story.rep[index])+amount,0,100)

func respond(expected_id: String, pay: bool) -> bool:
	if s.pending.is_empty() or s.pending.id!=expected_id or s.tick>=s.pending.due:
		return false
	var cost:int=-STORIES[s.pending.kind][2 if pay else 3][1]
	if s.cash<cost and cost>0:
		message="还差 ฿"+str(cost-int(s.cash))
		return false
	finish_event(pay,false)
	return true

func finish_event(pay: bool, expired: bool) -> void:
	var key:String=s.pending.kind
	var data:Array=STORIES[key]
	var pick:Array=data[2 if pay else 3]
	var result:String=pick[0]
	if expired:
		result="到期婉拒" if key=="tea" else "超时 · "+result
	if pick[1]!=0:
		book(s.pending.id,data[0],pick[1])
	for i in 6:
		change(i,pick[i+2])
	if key=="tea" and pay:
		s.fatigue=maxi(0,int(s.fatigue)-180)
		result="请客"
	if key=="may" or key=="fight":
		var next:String=("cake" if pay else "call") if key=="may" else ("glass" if pay else "song")
		if s.story.follow=="" or not pay:
			s.story.follow=next
	if pick[8]>0:
		s.story.pause_until=maxi(s.story.pause_until,s.tick+pick[8]*20)
	s.history.append({"id":s.pending.id,"tick":s.tick,"result":result,"kind":key,"start":s.pending.start,"expired":expired})
	if s.history.size()>40:
		s.history.pop_front()
	s.pending={}
	message=data[0]+" · "+result
	check_heat()

func quote(who: int) -> int:
	return [440,740][who]+int(s.story.rep[4+who]/5)*20

func market_block(who: int) -> String:
	if s.chapter.has("act2") and s.chapter.ending==["khun","lian"][who]:
		return "独家供货，另一方已退出"
	if not s.chapter.is_empty():
		if not campaign.available(s) or not s.chapter.done and s.chapter.night in [1,3,5]:
			return "本夜另有安排"
		if campaign.count_batch(s,who)+2+who>3:
			return "剩余批数不足"
	if not s.story.deal.is_empty():
		return "今天已有约"
	if s.story.rep[0]>=60:
		return "风声太紧"
	if s.story.rep[4+who]<20:
		return "关系冷淡"
	if int(s.tick)%DAY+[45,55][who]*20>=DAY:
		return "临近午夜"
	return ""

func sign_deal(who: int) -> bool:
	if who not in [0,1] or market_block(who)!="":
		return false
	s.story.deal={"who":who,"start":s.tick,"due":s.tick+[45,55][who]*20,"base":s.paid[who],"bonus":quote(who),"status":"active"}
	return true

func settle_deal() -> void:
	var deal:Dictionary=s.story.deal
	if deal.is_empty() or deal.status!="active":
		return
	var who:int=deal.who
	if s.tick>=deal.due:
		deal.status="expired"
		change(4+who,-12)
		change(0,6)
		message="黑市失约 · 信任 −12，暴露 +6"
	elif s.paid[who]-deal.base>=2+who:
		deal.status="won"
		book("market-"+str(s.last_day),"黑市 · "+PARTNERS[who],deal.bonus)
		change(4+who,9)
		change(5-who,-4)
		change(0,[5,14][who])
		message="黑市履约 · 奖金 ฿"+str(deal.bonus)

func check_heat() -> void:
	if s.story.rep[0]>=80:
		s.story.pause_until=maxi(s.story.pause_until,s.tick+1200)
		s.story.rep[0]=48
		change(2,-10)
		message="地下室险些曝光 · 停工一小时，酒吧信任 −10"

func book(id: String, reason: String, amount: int) -> void:
	# Each caller has a durable guard: batch ordinal, last day, fault or live event id.
	s.cash += amount
	s.income += maxi(0,amount)
	s.expense += maxi(0,-amount)
	s.ledger.append({"id":id,"tick":s.tick,"reason":reason,"amount":amount,"balance":s.cash})
	if s.ledger.size() > 150:
		s.ledger.pop_front()

func close_day() -> void:
	var day := int(s.tick / DAY)
	if day <= s.last_day:
		return
	var suffix := str(day)
	var second:bool=s.chapter.has("act2")
	if second and s.chapter.ending=="shut":
		book("film-"+suffix,"巡回放映场务",440)
	else:
		if not second or not s.chapter.resigned:
			book("wage-"+suffix,"阿猜的工资",-int(cfg.wage))
		book("rent-"+suffix,"酒吧当夜营运分摊",-int(cfg.rent))
		for i in 2:
			var m: Dictionary = cfg.machines[i]
			book("service-"+str(i)+"-"+suffix,"设备维护 · "+m.name,-int(m.maintenance))
		if second and s.chapter.ending=="crew":
			var share:=int(maxi(0,s.cash-s.chapter.act2.opening)/5)
			if share>0:
				book("crew-"+suffix,"员工分红",-share)
	s.days.append({"day":day,"income":s.income,"expense":s.expense,"cash":s.cash})
	if s.days.size() > 30:
		s.days.pop_front()
	s.last_day = day
	s.story.deal={}
	change(0,-(8+int(s.story.rep[3]/10)))
	for i in [4,5]:
		if s.story.rep[i]<25:
			change(i,5)
	s.order = {}
	s.income = 0
	s.expense = 0

func status(index: int) -> String:
	if s.tick<s.story.pause_until and s.task==index:
		return "暂停"
	if s.fault[index]:
		return "故障"
	if not s.tour and s.task == index:
		return "运转" if s.state == "work" else "待到岗"
	return "待分配"

func task_text() -> String:
	if s.tick<s.story.pause_until:
		return "停工中 · 还剩 %d 分钟"%ceili((s.story.pause_until-s.tick)/20.0)
	if s.tour:
		return "巡视 · 等你安排"
	if s.task == -1:
		return "休息中" if s.state == "rest" else "去休息区"
	return ("值守 · " if s.state == "work" else "前往 · ") + cfg.machines[int(s.task)].name

func time_text() -> String:
	return "第 %d 天  %02d:%02d" % [int(s.tick/DAY)+1,int(s.tick/HOUR)%24,int(s.tick/20)%60]

func night() -> float:
	var hour := float(int(s.tick)%DAY)/HOUR
	return 1.0 - smoothstep(5.0,7.0,hour) + smoothstep(17.0,19.0,hour)
