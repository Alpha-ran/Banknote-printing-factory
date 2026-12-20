extends RefCounted
# One tick is three game seconds. No wall clock or scene references enter the rules.
const DAY := 28800
const HOUR := 1200
const REST := Vector2(-3.48,2.16)
const REPAIR := 65
const TEA := 35
var cfg: Dictionary
var s: Dictionary
var remainder := 0.0
var message := ""

func _init() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/opening.json"))
	if not parsed is Dictionary or not valid_config(parsed):
		push_error("固定开局配置无效")
		return
	cfg = parsed
	s = {
		"seed":17, "building":cfg.building_id, "worker":cfg.worker_id,
		"ids":[cfg.machines[0].id,cfg.machines[1].id],
		"tick":int(cfg.start_hour)*HOUR, "speed":1, "cash":int(cfg.balance),
		"progress":[0,0], "batches":[0,0], "paid":[0,0], "fault":[false,false],
		"task":-1, "state":"idle", "x":0.0, "z":-1.30, "fatigue":0,
		"tour":true, "visit":0, "hold":45, "pending":{}, "history":[],
		"next_event":int(cfg.start_hour)*HOUR+500, "event_count":0,
		"order":{}, "ledger":[], "income":0, "expense":0, "days":[], "last_day":0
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
	s.tick += 1
	if int(s.tick)%DAY == 0:
		close_day()
	# A batch exactly on the deadline earns base pay only.
	if not s.order.is_empty() and s.order.status=="active" and s.tick>=s.order.due:
		s.order.status = "expired"
		message = "加单到期，普通订单照常结算"
	if s.tour:
		preview_step()
	elif s.state == "walk":
		move_worker()
	elif s.state == "work":
		produce(int(s.task))
	elif s.state == "rest":
		s.fatigue = maxi(0,int(s.fatigue)-3)
	if not s.pending.is_empty() and s.tick >= s.pending.due:
		finish_event(false,true)
	if s.tick >= s.next_event and s.pending.is_empty():
		s.event_count += 1
		s.pending = {"id":"tea-"+str(int(s.event_count)),"start":s.tick,"due":s.tick+600}
		s.next_event = s.tick + 7200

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
	return true

func can_take(kind: int) -> bool:
	if kind not in [0,1] or not s.order.is_empty():
		return false
	return int(s.tick)%DAY + int(cfg.offers[kind].minutes)*20 < DAY

func take_order(kind: int) -> bool:
	if not can_take(kind):
		message = "今日已接单或距离午夜时间不足"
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
	if s.cash < REPAIR:
		message = "维修还差 ฿"+str(REPAIR-int(s.cash))
		return false
	book("fix-"+str(index)+"-"+str(int(s.batches[index])),"检修",-REPAIR)
	s.fault[index] = false
	message = "已修复，请重新派工"
	return true

func respond(expected_id: String, pay: bool) -> bool:
	if s.pending.is_empty() or s.pending.id != expected_id or s.tick >= s.pending.due:
		return false
	if pay and s.cash < TEA:
		message = "还差 ฿"+str(TEA-int(s.cash))
		return false
	finish_event(pay,false)
	return true

func finish_event(pay: bool, expired: bool) -> void:
	if s.pending.is_empty():
		return
	var id: String = s.pending.id
	var result := "婉拒" if not expired else "到期婉拒"
	if pay:
		book(id,"加冰奶茶",-TEA)
		s.fatigue = maxi(0,int(s.fatigue)-180)
		result = "请客"
	s.history.append({"id":id,"tick":s.tick,"result":result})
	if s.history.size() > 40:
		s.history.pop_front()
	s.pending = {}
	message = "奶茶单 · "+result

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
	book("wage-"+suffix,"阿猜的工资",-int(cfg.wage))
	book("rent-"+suffix,"酒吧维护",-int(cfg.rent))
	for i in 2:
		var m: Dictionary = cfg.machines[i]
		book("service-"+str(i)+"-"+suffix,"设备维护 · "+m.name,-int(m.maintenance))
	s.days.append({"day":day,"income":s.income,"expense":s.expense,"cash":s.cash})
	if s.days.size() > 30:
		s.days.pop_front()
	s.last_day = day
	s.order = {}
	s.income = 0
	s.expense = 0

func status(index: int) -> String:
	if s.fault[index]:
		return "故障"
	if not s.tour and s.task == index:
		return "运转" if s.state == "work" else "待到岗"
	return "待分配"

func task_text() -> String:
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
