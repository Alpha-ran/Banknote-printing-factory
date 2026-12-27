extends SceneTree
const Sim = preload("res://scripts/core/simulation.gd")
const Slot = preload("res://scripts/core/save_slot.gd")
var errors := 0
var checked := 0

func check(condition: bool, title: String) -> void:
	checked += 1
	if not condition:
		errors += 1
		push_error("FAIL "+title)
	else:
		print("PASS ",title)

func run_ticks(game, ticks: int) -> void:
	for t in ticks:
		game.step()

func _initialize() -> void:
	for rate in [1,2,4]:
		var clock := Sim.new()
		var start: int = clock.s.tick
		clock.s.speed = rate
		for i in 3600:
			clock.advance(1.0/60.0)
		check(clock.s.tick-start == 600*rate,"M2-01 %dx" % rate)
		var burst := Sim.new()
		burst.s.speed = rate
		burst.advance(60.0)
		check(burst.s==clock.s,"M2-01 one 60s interval %dx" % rate)
	var backlog := Sim.new()
	backlog.s.speed = 4
	var initial: int = backlog.s.tick
	backlog.advance(125.0)
	check(backlog.s.tick-initial==2400 and backlog.remainder==2600.0,"M2-01 retain backlog")
	backlog.advance(0.0)
	backlog.advance(0.0)
	check(backlog.s.tick-initial==5000 and backlog.remainder==0.0,"M2-01 drain backlog")
	var game := Sim.new()
	check(game.assign(0),"M2-03 assign")
	game.step()
	check(game.s.progress == [0,0],"M2-03 no work en route")
	run_ticks(game,80)
	var first: int = game.s.progress[0]
	game.assign(1)
	run_ticks(game,120)
	check(first > 0 and game.s.progress[0] == first and game.s.progress[1] > 0,"M2-03 exclusive")
	game.assign(-1)
	var held: Array = game.s.progress.duplicate()
	run_ticks(game,60)
	check(held == game.s.progress and game.s.state == "rest","M2-03 rest")
	game.assign(1)
	run_ticks(game,175)
	check(game.s.batches[1] == 1 and game.s.cash == game.cfg.balance + game.cfg.machines[1].revenue,"M2-04 order")
	check(not game.collect_order(1),"M2-04 duplicate collection")
	game.assign(-1)
	run_ticks(game,100)
	check(not game.s.pending.is_empty(),"M2-05 notification")
	if not game.s.pending.is_empty():
		var id: String = game.s.pending.id
		var before: int = game.s.cash
		check(game.respond(id,true) and not game.respond(id,true) and game.s.cash == before-Sim.TEA,"M2-05 once")
	var expire := Sim.new()
	run_ticks(expire,1100)
	check(expire.s.history.size() == 1 and expire.s.history[0].result=="到期婉拒" and not expire.respond("tea-1",true),"M2-05 timeout")
	var fault := Sim.new()
	fault.assign(1)
	run_ticks(fault,990)
	check(fault.s.fault[1] and fault.s.batches[1]==5 and not fault.assign(1),"M2-03 fault")
	check(fault.repair(1) and not fault.repair(1),"M2-04 repair once")
	test_save()
	test_contracts()
	test_stories()
	var baseline := Sim.new()
	baseline.assign(0)
	run_ticks(baseline,2400)
	for fps in [30,60,144]:
		for rate in [1,2,4]:
			var other := Sim.new()
			other.s.speed = rate
			other.assign(0)
			for f in int(240*fps/rate):
				other.advance(1.0/fps)
			other.s.speed = 1
			check(other.s == baseline.s,"M2-08 %d fps %dx" % [fps,rate])
	var long_run := Sim.new()
	var started := Time.get_ticks_msec()
	run_ticks(long_run,Sim.DAY)
	var bill: int = long_run.cfg.wage + long_run.cfg.rent + long_run.cfg.machines[0].maintenance + long_run.cfg.machines[1].maintenance
	check(long_run.s.cash == long_run.cfg.balance-bill and long_run.s.last_day == 1 and long_run.s.days.size()==1,"M2-04 one daily close")
	long_run.close_day()
	check(long_run.s.ledger.size()==4,"M2-04 daily idempotence")
	run_ticks(long_run,Sim.DAY*40)
	print("M2-09 41 days elapsed ms=",Time.get_ticks_msec()-started," retained entries=",long_run.s.ledger.size())
	check(long_run.s.days.size()==30 and long_run.s.history.size()<=40 and long_run.s.ledger.size()<=150 and long_run.s.last_day==41,"M2-09 retention")
	price_rules()
	seven_rules()
	print("Checks ",checked," failures ",errors)
	quit(1 if errors else 0)

func test_save() -> void:
	var slot := Slot.new()
	slot.path = "user://test-soi17-"+str(Time.get_ticks_usec())+".sav"
	var pose := {"x":1.5,"y":0.6,"z":0.7,"yaw":0.4,"pitch":0.6,"r":7.0}
	var game := Sim.new()
	var lane:=pose.duplicate()
	lane.x=-12.96
	lane.z=-3.2
	check(slot.write(game,3,lane,0,true),"save rear lane")
	var lane_state:=slot.restore(game)
	check(lane_state.get("level",-1)==3 and lane_state.get("camera",{})==lane,"restore rear lane")
	game.assign(0)
	for extra in [2,80,440]:
		run_ticks(game,extra)
		var original: Dictionary = game.s.duplicate(true)
		check(slot.write(game,2,pose,1,true),"M2-06 save "+game.s.state)
		run_ticks(game,900)
		var a := slot.restore(game)
		check(not a.is_empty() and a.camera==pose and game.s==original,"M2-06 restore")
		check(not slot.restore(game).is_empty() and game.s==original,"M2-07 repeat")
	# The last snapshot contains a pending order and a staffed machine.
	if game.s.pending.is_empty():
		check(false,"M2-06 missing pending order")
	else:
		var id: String = game.s.pending.id
		var before: int = game.s.cash
		var unsettled: Dictionary = game.s.duplicate(true)
		for attempt in 2:
			check(not slot.restore(game).is_empty() and game.s==unsettled,"M2-07 exact pre-choice snapshot")
			check(game.respond(id,true) and not game.respond(id,true),"M2-07 one response per timeline")
			check(game.s.cash==before-Sim.TEA and game.s.history.size()==1,"M2-07 one charge after reload")
		check(not slot.restore(game).is_empty(),"M2-07 restore before deadline")
		if not game.s.pending.is_empty():
			run_ticks(game,int(game.s.pending.due-game.s.tick))
			check(not game.respond(id,true) and game.s.history.size()==1 and game.s.history[0].result=="到期婉拒","M2-07 deadline wins")
		check(not slot.restore(game).is_empty(),"M2-07 reset for corrupt input")
		var root_data: Dictionary = slot.read_checked(slot.path,game)
		if not root_data.is_empty():
			var invalid: Dictionary = root_data.duplicate(true)
			invalid.state.x += 0.5
			reject_bad_state(slot,game,invalid,"worker off station")
			invalid = root_data.duplicate(true)
			invalid.state.pending.due += 1
			reject_bad_state(slot,game,invalid,"deadline changed")
			invalid = root_data.duplicate(true)
			invalid.state.ledger[0].balance += 1
			reject_bad_state(slot,game,invalid,"inconsistent ledger")
			invalid = root_data.duplicate(true)
			invalid.state.ledger.append(invalid.state.ledger[0].duplicate(true))
			reject_bad_state(slot,game,invalid,"duplicate ledger id")
			invalid = root_data.duplicate(true)
			invalid.schema_version += 1
			reject_bad_state(slot,game,invalid,"unknown schema")
	var f := FileAccess.open(slot.path,FileAccess.WRITE)
	if f != null:
		f.store_string("broken")
		f.close()
	var previous: Dictionary = game.s.duplicate(true)
	check(slot.restore(game).is_empty() and previous == game.s,"M2-07 damaged slot")
	check(not slot.restore(game,true).is_empty() and game.s.state == "work","M2-07 backup")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot.path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot.path+suffix))

func reject_bad_state(slot, game, data: Dictionary, reason: String) -> void:
	# Recompute the digest so validation must reject the inconsistent data itself.
	var before: Dictionary = game.s.duplicate(true)
	var destination: String = slot.path
	slot.path = destination+".invalid"
	var f := FileAccess.open(slot.path,FileAccess.WRITE)
	if f == null:
		check(false,"M2-07 fixture write failed")
	else:
		var raw := var_to_bytes(data)
		f.store_buffer(slot.digest(raw))
		f.store_buffer(raw)
		f.close()
		check(slot.restore(game).is_empty() and game.s==before,"M2-07 reject "+reason)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(slot.path))
	slot.path = destination

func test_contracts() -> void:
	var fast := Sim.new()
	check(fast.take_order(0) and not fast.take_order(1),"Orders one commitment")
	fast.assign(1)
	run_ticks(fast,400)
	check(fast.s.order.status=="won" and fast.s.cash==13340,"Orders rush paid")
	fast.check_bonus()
	check(fast.s.ledger.size()==3 and fast.s.cash==13340,"Orders only one bonus")
	run_ticks(fast,Sim.DAY-int(fast.s.tick)%Sim.DAY)
	# The worker keeps producing after the bonus until the fifth batch trips a fault.
	check(fast.s.paid[1]==5 and fast.s.days.back().income==2780 and fast.s.cash==13490,"Orders ordinary work continues")
	check(fast.take_order(1),"Orders day reset")

	var swap := Sim.new()
	swap.take_order(1)
	swap.assign(0)
	run_ticks(swap,400)
	check(swap.order_count(0)==1 and swap.s.order.status=="active","Orders one of two")
	var slot := Slot.new()
	slot.path = "user://order-test-"+str(Time.get_ticks_usec())+".sav"
	var pose := {"x":0.0,"y":1.0,"z":0.0,"yaw":0.0,"pitch":0.6,"r":7.0}
	check(slot.write(swap,2,pose,-1,true),"Orders save progress")
	for replay in 2:
		check(not slot.restore(swap).is_empty() and swap.s.order.status=="active","Orders restore")
		swap.assign(1)
		run_ticks(swap,220)
		check(swap.s.order.status=="won" and swap.s.cash==14140,"Orders two sites")
	check(slot.write(swap,2,pose,1,true) and not slot.restore(swap).is_empty(),"Orders restore bonus")
	swap.check_bonus()
	check(swap.s.cash==14140 and swap.s.ledger.size()==3,"Orders paid state survives reload")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot.path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot.path+suffix))

	var late := Sim.new()
	late.take_order(0)
	run_ticks(late,519)
	late.s.tour = false
	late.s.task = 1
	late.s.state = "work"
	late.s.x = float(late.cfg.machines[1].x)
	late.s.z = -2.57
	late.s.progress[1] = 179
	late.s.batches[1] = 1
	late.collect_order(1)
	late.step()
	check(late.s.cash==12960 and late.s.order.status=="expired","Orders deadline excludes same-tick batch")
	check(not late.take_order(1),"Orders no retry on expiry")

	var prior := Sim.new()
	prior.assign(1)
	run_ticks(prior,205)
	prior.take_order(0)
	check(prior.order_count(1)==0,"Orders past receipts excluded")
	run_ticks(prior,180)
	check(prior.order_count(1)==1 and prior.s.order.status=="active","Orders partial delivery")
	var closing := Sim.new()
	run_ticks(closing,Sim.DAY-int(closing.s.tick)-520)
	check(not closing.take_order(0),"Orders reject offer crossing midnight")

func test_stories() -> void:
	var game:=Sim.new()
	var slot:=Slot.new()
	slot.path="user://story-"+str(Time.get_ticks_usec())+".sav"
	var pose:={"x":1.5,"y":0.6,"z":0.7,"yaw":0.4,"pitch":0.6,"r":7.0}
	check(game.take_order(0) and game.sign_deal(1) and not game.sign_deal(0),"Story exclusive contract")
	game.assign(1)
	run_ticks(game,600)
	check(game.s.cash==14700 and game.s.ledger.size()==5 and game.s.story.rep==[24,50,50,50,41,44],"Story combined pay and rival loss")
	var seen:Array=[]
	for i in 5:
		if i>0:
			var delay:int=game.s.next_event-game.s.history.back().start
			check(delay>=1100,"Story breathing room")
			run_ticks(game,game.s.next_event-game.s.tick)
		var e:Dictionary=game.s.pending.duplicate()
		if e.is_empty():
			check(false,"Story scheduled decision")
			return
		seen.append(e.kind)
		check(slot.write(game,2,pose,1,true) and not slot.restore(game).is_empty() and game.s.pending==e,"Story restore choice")
		check(game.respond(e.id,e.kind=="may") and not game.respond(e.id,true),"Story single response")
	check(seen[0]=="tea" and seen[1]!=seen[3] and seen[1] in ["may","fight"] and seen[3] in ["may","fight"] and seen[4]=="song","Story first shift fallout")
	run_ticks(game,Sim.DAY)
	check(game.s.history.filter(func(row):return row.kind=="may").size()==1,"Story birthday once")
	var late:=Sim.new()
	late.sign_deal(0)
	run_ticks(late,900)
	check(late.s.story.deal.status=="expired" and late.s.story.rep[4]==33,"Story missed obligation")
	late.s.story.rep[0]=60
	late.s.story.deal={}
	check(not late.sign_deal(1),"Story market suspension")
	late.assign(0)
	late.s.story.rep[0]=80
	run_ticks(late,1200)
	check(late.s.paid[0]==0 and late.s.story.rep[0]==48,"Story shutdown")
	run_ticks(late,400)
	check(late.s.paid[0]==1,"Story restart")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(slot.path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot.path+suffix))

func seven_rules() -> void:
	var g:=Sim.new()
	var story=g.campaign
	story.start(g)
	var c:Dictionary=g.s.chapter
	run_ticks(g,500)
	check(g.s.tick==19200 and story.choose(g,"open"),"Lease freezes time")
	g.assign(1)
	run_ticks(g,400)
	check(c.phase=="call" and g.s.cash==12480,"First return before May")
	story.choose(g,"rush")
	run_ticks(g,220)
	check(c.phase=="cake" and g.s.pending.is_empty() and g.s.paid[1]==2,"One contract vs one visit")
	story.choose(g,"meet")
	run_ticks(g,500)
	check(c.extra=="miss" and g.s.paid[1]==3 and not g.assign(1),"Meeting costs bonus, demand capped")
	run_ticks(g,1170)
	check(not g.s.pending.is_empty() and g.s.tick<g.s.pending.due,"Early close with live visitor")
	var snapshots:=Slot.new()
	snapshots.path="user://seven-rules.tmp.sav"
	var lens:={"map":1,"x":-4.5,"y":0.0,"z":-6.88,"yaw":0.0,"pitch":0.8,"r":7.2}
	for i in range(1,9):
		if i!=1:
			run_ticks(g,1600)
			check(g.s.pending.is_empty() and story.held(g.s),"No overlap N%d"%i)
			if i==3:
				story.choose(g,"copy")
				run_ticks(g,540)
			match i:
				2: story.choose(g,"sell")
				3: story.choose(g,"club")
				4: story.choose(g,"press")
				5: story.choose(g,"hide")
				6:
					check(c.clues==5,"Missing only testimony")
					story.choose(g,"lookup")
					check(c.rent==27000 and not g.can_take(0) and not story.choose(g,"lookup"),"Audit consumes commission only once")
				7:
					story.choose(g,"look")
					story.choose(g,"listen")
				8: story.choose(g,"rescue")
		check(c.done,"Night objective %d"%i)
		story.choose(g,"book")
		story.choose(g,"review")
		story.choose(g,"close")
		if i==4:
			story.choose(g,"discount")
		if i in [2,4]:
			story.choose(g,"stage")
			story.choose(g,"swap")
			story.choose(g,"fan")
			check(not story.choose(g,"swap"),"One refit only")
		check(g.s.last_day==i and not story.choose(g,"close"),"One closing fee %d"%i)
		if i==1:
			check(not g.s.history.back().expired and g.s.history.back().tick<g.s.history.back().start+600,"Closing declines before deadline")
		check(snapshots.write(g,3,lens,-1,true),"Write sealed shift %d"%i)
		var copy_game:=Sim.new()
		check(not snapshots.restore(copy_game).is_empty() and copy_game.s==g.s,"Restore sealed shift %d"%i)
		if i!=8:
			check(story.choose(g,"next"),"Advance %d"%i)
	check(c.phase=="sign" and not story.choose(g,"next") and not story.choose(g,"solo"),"One rescue only, no unfunded signature")
	check(story.choose(g,"shut") and not story.choose(g,"shut"),"Close once")
	check(story.choose(g,"second") and c.act2.night==1 and c.night==9,"Start II after rescue")
	g.s.seed=18
	var prev:int=g.s.cash
	for k in ["ii_back","spot_phone","hear","spot_long","names","book","close2"]:
		check(story.choose(g,k) and story.valid(g.s),"Street stand "+k)
	check(g.s.cash==prev+440,"No factory fees when closed")
	for k in ["next2","ii_back","spot_lamp","lend","spot_desk","carry","spot_stall","lightdesk","spot_show","project","spot_left","fade","spot_right","same","earlier","spot_file","archive","book","close2","next2","ii_back","spot_invite","club2","book","close2","next2","ii_back","book","fast"]:
		check(story.choose(g,k) and story.valid(g.s),"Rain path "+k)
	check(c.phase=="ii_storm" and g.s.tick%g.DAY==23400,"Storm forced on skip")
	for k in ["ii_back","spot_pay","cash0","spot_van2","fetch","spot_sign"]:
		check(story.choose(g,k),"Storm "+k)
	check(not story.choose(g,"yes") and not story.choose(g,"no"),"Cannot squeeze in a third action")
	check(story.choose(g,"ii_back") and story.choose(g,"book") and story.choose(g,"fast"),"Storm resolves")
	check(c.act2.tape and c.act2.met=="miss" and c.act2.pledge==7 and story.valid(g.s),"Rain consequences")
	check(snapshots.write(g,3,lens,-1,true),"Chapter II rain save")
	check(not snapshots.write(g,4,{"map":1,"x":0.0,"y":0.0,"z":0.92,"yaw":0.0,"pitch":0.8,"r":10.8},-1,true),"Closed stand cannot load hall")
	var clone:=Sim.new()
	check(not snapshots.restore(clone).is_empty() and clone.s==g.s,"Storm round trip")
	check(c.act2.lamp and not story.choose(g,"spot_stall"),"Favour recorded once")
	for k in ["ii_back","book","close2","next2","ii_back","spot_bowl","sup","book","close2","next2","ii_back","spot_mic","voice2","spot_curtain","light2","spot_mic","voice2","spot_mic","voice2","spot_file","audit2","independent","spot_photo","picture","spot_album","matinee","spot_album","evening","spot_return_photo","keep_copy","book","close2","next2","ii_back","spot_mail","letter","spot_long","bow","spot_dial","father"]:
		check(story.choose(g,k) and story.valid(g.s),"Final nights "+k)
	check(c.phase=="ii_end" and c.act2.transfer.get("photo")=="picture" and c.act2.transfer.get("debts")==3000,"Penang handoff")
	check(snapshots.write(g,3,lens,-1,true),"Chapter II finale save")

func price_rules() -> void:
	var g:=Sim.new()
	var slot:=Slot.new()
	check(g.cfg.wage==440 and g.TEA==15 and g.REPAIR==350,"2010 wages and service costs")
	check(g.STORIES.noodle[2][1]==-70,"Two bowls at 35")
	var old:Dictionary=g.s.duplicate(true)
	old.cash=3240
	old.income=240
	old.chapter=g.campaign.fresh()
	old.chapter.rent=7000
	old.ledger=[{"id":"jade_01-1","tick":19200,"reason":"订单","amount":240,"balance":3240}]
	old.story.deal={"bonus":220}
	check(slot.migrate_prices(old) and old.cash==12960 and old.story.deal.bonus==880 and old.chapter.rent==30000 and slot.valid_accounts(old,g),"Legacy nominal balances and commitments")
	for i in 2:
		g=Sim.new()
		check(g.sign_deal(i) and g.s.story.deal.bonus==[620,880][i],"Partner quote "+str(i))
		check(g.campaign.fresh().rent==30000,"New rent")
		check(g.can_take(0),"Free mode allows both contracts")
		g.campaign.start(g)
		check(g.order_block(0)=="今晚的委托机会已用" and not g.can_take(0),"Chapter shares contract slot")
