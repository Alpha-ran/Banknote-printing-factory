extends RefCounted
# A versioned data-only snapshot. Never deserialize objects or executable resources.
const VERSION := 5
const MAX_SIZE := 2097152
var path := "user://soi17.sav"

func digest(data: PackedByteArray) -> PackedByteArray:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(data)
	return h.finish()

func write(sim, level: int, camera: Dictionary, light: int, cut: bool) -> bool:
	var snapshot := {"schema_version":VERSION,"state":sim.s.duplicate(true),
		"remainder":sim.remainder,"level":level,"camera":camera,"light":light,"cut":cut}
	var bytes := var_to_bytes(snapshot)
	var tmp := path+".tmp"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(digest(bytes))
	f.store_buffer(bytes)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if not ok or read_checked(tmp,sim).is_empty():
		return false
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	var name := path.get_file()
	var bak := name+".bak"
	if dir.file_exists(name):
		if read_checked(path,sim).is_empty():
			if dir.remove(name) != OK:
				return false
		else:
			if dir.file_exists(bak) and dir.remove(bak) != OK:
				return false
			if dir.rename(name,bak) != OK:
				return false
	if dir.rename(name+".tmp",name) != OK:
		if dir.file_exists(bak):
			dir.rename(bak,name)
		return false
	return true

func read_checked(file: String, sim) -> Dictionary:
	var f := FileAccess.open(file,FileAccess.READ)
	if f == null:
		return {}
	var length := f.get_length()
	if length < 33 or length > MAX_SIZE:
		f.close()
		return {}
	var expected := f.get_buffer(32)
	var bytes := f.get_buffer(length-32)
	f.close()
	if expected != digest(bytes):
		return {}
	var root = bytes_to_var(bytes)
	if not root is Dictionary or not root.has_all(["schema_version","state","remainder","level","camera","light","cut"]):
		return {}
	if root.schema_version == 1 and root.state is Dictionary and not root.state.has("order"):
		root.state.order = {}
		root.schema_version = 2
	if root.schema_version == 2 and root.state is Dictionary:
		var old = root.state
		if old.get("state") == "work" and old.get("z") is float and absf(old.z+0.02)<0.001:
			old.z=-2.57
		root.schema_version = 3
	if root.schema_version==3 and root.state is Dictionary:
		if not migrate_story(root.state,sim):
			return {}
		root.schema_version=4
	if root.schema_version==4 and root.state is Dictionary:
		if not migrate_prices(root.state):
			return {}
		root.schema_version=VERSION
	if root.schema_version != VERSION or not root.state is Dictionary:
		return {}
	if not root.level is int or not root.light is int or not root.cut is bool:
		return {}
	if root.level not in [0,1,2,3,4,5] or root.light not in [-1,0,1]:
		return {}
	if not root.remainder is float or not is_finite(root.remainder) or root.remainder < 0.0:
		return {}
	if not root.camera is Dictionary:
		return {}
	for axis in ["x","y","z","yaw","pitch","r"]:
		var v = root.camera.get(axis)
		if not v is float or not is_finite(v):
			return {}
	if root.level==3:
		if root.camera.get("map")==1:
			if root.camera.x < -16.5 or root.camera.x > 15 or root.camera.z < -12.4 or root.camera.z > -3.1:
				return {}
		elif root.camera.x < -20.42 or root.camera.x > -7.2 or absf(root.camera.z)>8.42:
			return {}
	elif root.level==2 and root.camera.get("map")==1:
		if absf(root.camera.x)>12 or absf(root.camera.z)>7.2:
			return {}
	elif absf(root.camera.x)>7.0 or absf(root.camera.z)>5.0:
		return {}
	if root.camera.y < 0.0 or root.camera.y > 4.0:
		return {}
	if root.camera.pitch < 0.19 or root.camera.pitch > 1.35 or root.camera.r < 2.0 or root.camera.r > 19.0:
		return {}
	var s: Dictionary = root.state
	if not s.has("chapter"):
		s.chapter={}
	for key in sim.s:
		if not s.has(key) or typeof(s[key]) != typeof(sim.s[key]):
			return {}
	if s.ids != sim.s.ids or s.worker != sim.cfg.worker_id or s.building != sim.cfg.building_id:
		return {}
	if s.speed not in [1,2,4] or s.task not in [-1,0,1] or s.state not in ["idle","rest","work","walk"]:
		return {}
	if s.tick < 0 or int(s.tick/sim.DAY) != s.last_day or s.fatigue < 0 or s.fatigue > 1000:
		return {}
	if not is_finite(s.x) or not is_finite(s.z) or absf(s.x) > 3.6 or s.z < -2.6 or s.z > 2.2:
		return {}
	for field in ["progress","batches","paid","fault"]:
		if s[field].size() != 2:
			return {}
	for i in 2:
		if not s.progress[i] is int or s.progress[i] < 0 or s.progress[i] >= sim.cfg.machines[i].ticks:
			return {}
		if not s.fault[i] is bool or not s.batches[i] is int or s.batches[i] < 0 or not s.paid[i] is int or s.paid[i] != s.batches[i]:
			return {}
		if s.fault[i] and (s.batches[i] == 0 or int(s.batches[i])%5 != 0 or s.progress[i] != 0):
			return {}
	if s.chapter.has("act2") and s.chapter.get("ending")=="shut" and root.level not in [0,3]:
		return {}
	if not valid_worker(s,sim) or not valid_events(s,sim) or not valid_accounts(s,sim):
		return {}
	if not valid_order(s,sim):
		return {}
	return root

func valid_order(s: Dictionary, sim) -> bool:
	var o: Dictionary = s.order
	var receipt_id := "bonus-"+str(int(s.tick/sim.DAY)+1)
	var reward := 0
	for row in s.ledger:
		if row.id==receipt_id:
			reward = row.amount
	if o.is_empty():
		return reward==0
	if not o.has_all(["kind","base","start","due","status"]):
		return false
	if not o.kind is int or o.kind not in [0,1] or not o.start is int or not o.due is int:
		return false
	if not o.base is Array or o.base.size()!=2 or o.status not in ["won","active","expired"]:
		return false
	var offer: Dictionary = sim.cfg.offers[o.kind]
	if o.start>s.tick or o.start<s.last_day*sim.DAY or o.due!=o.start+int(offer.minutes)*20 or o.due>=(s.last_day+1)*sim.DAY:
		return false
	var complete := true
	for i in 2:
		if not o.base[i] is int or o.base[i]<0 or o.base[i]>s.paid[i]:
			return false
		if s.paid[i]-o.base[i]<offer.goal[i]:
			complete = false
	if o.status=="won":
		return complete and (reward==int(offer.bonus) or (reward==0 and s.ledger.size()==150 and s.ledger[0].tick>=o.start))
	if reward!=0:
		return false
	return (o.status=="expired" and s.tick>=o.due) or (o.status=="active" and s.tick<o.due and not complete)

func valid_worker(s: Dictionary, sim) -> bool:
	if s.tour:
		return s.state in ["idle","walk"] and s.visit >= 0 and s.hold >= 0
	if s.state == "idle" or (s.task >= 0 and s.fault[s.task]):
		return false
	if s.state == "walk":
		return true
	if (s.state == "rest") != (s.task == -1):
		return false
	return Vector2(s.x,s.z).distance_to(sim.destination(int(s.task))) < 0.001

func migrate_story(s: Dictionary, sim) -> bool:
	if not s.get("event_count") is int or not s.get("history") is Array or not s.get("pending") is Dictionary:
		return false
	var epoch:int=int(sim.cfg.start_hour)*sim.HOUR
	if s.get("next_event")!=epoch+500+s.event_count*7200:
		return false
	s.story=sim.fresh_story()
	s.story.legacy=s.event_count
	s.story.epoch=epoch+s.event_count*7200
	if not s.pending.is_empty():
		s.pending.kind="tea"
	var n:int=s.event_count-s.history.size()-(0 if s.pending.is_empty() else 1)
	for item in s.history:
		if not item is Dictionary:
			return false
		item.kind="tea"
		item.start=epoch+500+n*7200
		item.expired=item.get("result")=="到期婉拒"
		n+=1
	return true

func valid_events(s: Dictionary, sim) -> bool:
	var t:Dictionary=s.story
	for key in sim.fresh_story():
		if typeof(t.get(key))!=typeof(sim.fresh_story()[key]):
			return false
	if t.rep.size()!=6 or t.follow not in ["","cake","call","glass","song"]:
		return false
	for x in t.rep:
		if not x is int or x<0 or x>100:
			return false
	var epoch:int=int(sim.cfg.start_hour)*sim.HOUR
	if t.legacy<0 or t.legacy>s.event_count or t.epoch!=epoch+t.legacy*7200 or t.pause_until<0 or t.pause_until>s.tick+1200:
		return false
	var custom:bool=not s.chapter.is_empty()
	if custom and not sim.campaign.valid(s):
		return false
	if not custom and (s.next_event!=sim.event_time(s,s.event_count+1) or s.next_event<=s.tick):
		return false
	var settled:int=s.event_count-(0 if s.pending.is_empty() else 1)
	if s.history.size()!=mini(settled,40):
		return false
	var n:int=settled-s.history.size()
	var all_rows:Array=s.history.duplicate()
	if not s.pending.is_empty():
		all_rows.append(s.pending)
	for e in all_rows:
		n+=1
		if not e is Dictionary or not e.get("kind") is String or not sim.STORIES.has(e.kind) or e.get("id")!=e.kind+"-"+str(n):
			return false
		var start:int=epoch+500+(n-1)*7200 if n<=t.legacy else sim.event_time(s,n)
		if custom and e.get("start") is int:
			start=e.start
		if not e.get("start") is int or e.start!=start or start>s.tick:
			return false
		if n>settled:
			if not e.get("due") is int or e.due!=start+600 or e.due<=s.tick:
				return false
		else:
			if not e.get("tick") is int or not e.get("result") is String or e.tick<start or e.tick>s.tick or e.tick>start+600 or e.get("expired")!=(e.tick==start+600):
				return false
			if e.kind=="tea" and e.result not in ["请客","婉拒","到期婉拒"]:
				return false
	var d:Dictionary=t.deal
	if d.is_empty():
		return true
	for key in ["who","base","bonus","start","due"]:
		if not d.get(key) is int:
			return false
	if d.who not in [0,1] or d.start<s.last_day*sim.DAY or d.start>s.tick or d.due!=d.start+[45,55][d.who]*20 or d.due>=(s.last_day+1)*sim.DAY:
		return false
	var premium:int=d.bonus-[440,740][d.who]
	if premium<80 or premium>400 or premium%20!=0 or d.base<0 or d.base>s.paid[d.who]:
		return false
	var done:bool=s.paid[d.who]-d.base>=2+d.who
	var receipt:="market-"+str(s.last_day)
	for row in s.ledger:
		if row is Dictionary and row.get("id")==receipt:
			return d.get("status")=="won" and done and row.get("amount")==d.bonus
	return (d.get("status")=="expired" and s.tick>=d.due) or (d.get("status")=="active" and s.tick<d.due and not done)

func valid_accounts(s: Dictionary, sim) -> bool:
	if s.ledger.size() > 150 or s.days.size() != mini(s.last_day,30) or s.income < 0 or s.expense < 0:
		return false
	var balance: int = int(sim.cfg.balance)
	var last_tick := -1
	var seen := {}
	for row in s.ledger:
		if not row is Dictionary or not row.has_all(["id","reason","amount","tick","balance"]):
			return false
		if not row.id is String or not row.reason is String or seen.has(row.id):
			return false
		if not row.tick is int or not row.amount is int or not row.balance is int:
			return false
		if row.tick < last_tick or row.tick > s.tick:
			return false
		# If the ledger is full, its earliest retained row can follow older history.
		if last_tick == -1 and s.ledger.size() == 150:
			balance = row.balance-row.amount
		balance += row.amount
		if balance != row.balance:
			return false
		seen[row.id] = true
		last_tick = row.tick
	if balance != s.cash:
		return false
	var day_index: int = s.last_day-s.days.size()
	for day in s.days:
		day_index += 1
		if not day is Dictionary or not day.has_all(["day","income","expense","cash"]):
			return false
		if day.day != day_index or not day.income is int or not day.expense is int or not day.cash is int:
			return false
	var opening: int = int(sim.cfg.balance) if s.days.is_empty() else s.days.back().cash
	return opening + s.income - s.expense == s.cash

func restore(sim, backup := false) -> Dictionary:
	var snapshot := read_checked(path+(".bak" if backup else ""),sim)
	if snapshot.is_empty():
		return {}
	sim.s = snapshot.state
	sim.remainder = snapshot.remainder
	sim.message = ""
	return snapshot

# Prior builds used a 3,000 unit float. Preserve the relative ledger, remaining
# order deadlines and earned bonuses, then use current prices for new sales.
func migrate_prices(state:Dictionary) -> bool:
	if not state.get("ledger") is Array or not state.get("days") is Array:
		return false
	for entry in [state]+state.days:
		if not entry is Dictionary:
			return false
		for key in ["cash","income","expense"]:
			if not entry.get(key) is int:
				return false
			entry[key]*=4
	for row in state.ledger:
		if not row is Dictionary or not row.get("amount") is int or not row.get("balance") is int:
			return false
		row.amount*=4
		row.balance*=4
	if not state.get("story") is Dictionary or not state.story.get("deal") is Dictionary:
		return false
	if not state.story.deal.is_empty():
		if not state.story.deal.get("bonus") is int:
			return false
		state.story.deal.bonus*=4
	var c=state.get("chapter",{})
	if not c is Dictionary:
		return false
	if not c.is_empty():
		if c.get("rent") not in [6100,7000] or not c.get("contribution") is int:
			return false
		c.rent=27000 if c.rent==6100 else 30000
		c.contribution*=4
		if c.get("account") is String and c.account.begins_with("明晚签约"):
			c.account="明晚签约 · 应付 ฿%d"%c.rent
	return true
