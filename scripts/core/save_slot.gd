extends RefCounted
# A versioned data-only snapshot. Never deserialize objects or executable resources.
const VERSION := 3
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
		root.schema_version = VERSION
	if root.schema_version != VERSION or not root.state is Dictionary:
		return {}
	if not root.level is int or not root.light is int or not root.cut is bool:
		return {}
	if root.level not in [0,1,2,3] or root.light not in [-1,0,1]:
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
		if root.camera.x < -20.42 or root.camera.x > -7.2 or absf(root.camera.z)>8.42:
			return {}
	elif absf(root.camera.x)>7.0 or absf(root.camera.z)>5.0:
		return {}
	if root.camera.y < 0.0 or root.camera.y > 4.0:
		return {}
	if root.camera.pitch < 0.19 or root.camera.pitch > 1.35 or root.camera.r < 2.0 or root.camera.r > 19.0:
		return {}
	var s: Dictionary = root.state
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

func valid_events(s: Dictionary, sim) -> bool:
	var first: int = int(sim.cfg.start_hour)*sim.HOUR + 500
	if s.event_count < 0 or s.next_event != first + s.event_count*7200 or s.next_event <= s.tick:
		return false
	var settled: int = s.event_count
	if not s.pending.is_empty():
		var e: Dictionary = s.pending
		if not e.has_all(["due","id","start"]) or not e.due is int or not e.start is int:
			return false
		if e.start != s.next_event-7200 or e.start > s.tick or e.due != e.start+600 or e.due <= s.tick:
			return false
		if e.id != "tea-"+str(s.event_count) or settled == 0:
			return false
		settled -= 1
	if s.history.size() != mini(settled,40):
		return false
	var number: int = settled - s.history.size()
	for item in s.history:
		number += 1
		if not item is Dictionary or not item.has_all(["id","tick","result"]) or not item.tick is int:
			return false
		if item.id != "tea-"+str(number) or item.result not in ["请客","婉拒","到期婉拒"]:
			return false
		var start: int = first + (number-1)*7200
		if item.tick < start or item.tick > s.tick or item.tick > start+600:
			return false
		if (item.tick == start+600) != (item.result == "到期婉拒"):
			return false
	return true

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
