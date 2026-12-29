extends SceneTree

const Tour=preload("res://scripts/core/tour.gd")
const Journey=preload("res://scripts/art/journey.gd")
var checks:=0
var errors:=0

func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		errors+=1
		print("FAIL III ",msg)

func disk(t)->void:
	var original:Dictionary=t.s.duplicate(true)
	check(t.save() and t.resume() and t.s==original,"reload "+str(original.night))

func test(old:Dictionary)->void:
	var t:=Tour.new()
	t.path="user://tour-test.sav"
	t.begin(old)
	var s:=t.s
	t.use("dao")
	var start:int=s.cash
	t.use("cup0")
	disk(t)
	t.use("cup0",true)
	check(t.s.cash==start,"no loss on return")
	disk(t)
	t.use("may")
	for k in ["red","truck","blue","truck","yellow","truck","red","truck","may"]:t.use(k)
	check(t.s.night==3,"reverse load")
	t.use("work")
	t.use("unload",true)
	t.use("box")
	check(t.total()>=2400,"funds")
	t.use("bus")
	check(t.s.night==4 and t.s.reserve==1600 and t.s.cash>=0 and t.s.debt==0,"bus")
	disk(t)
	t.use("contact")
	t.use("haul")
	t.use("stage")
	check(t.s.ringgit==90,"arrival")
	disk(t)
	for k in ["haul","stage","coffee","net","photo","witness","witness","robe","doll","drum","stage","pier","paper","front","back","elder","needle","father","public","extra","rent","rent"]:t.use(k)
	check(t.s.father and t.s.handover and t.s.ringgit==90,"ending and unique rewards "+str(t.s.ringgit))
	disk(t)
	t.use("home")
	check(t.s.done and t.s.letter=="Lisboa","return")
	disk(t)

func _initialize()->void:
	if "--transfer" in OS.get_cmdline_user_args():
		for ending in ["solo","crew","lian","khun","shut"]:
			var f:=FileAccess.open("user://end2-"+ending+".sav",FileAccess.READ)
			if not f:
				check(false,"missing "+ending)
				continue
			var old:Dictionary=f.get_var(false)
			check(old.chapter.ending==ending and old.chapter.phase=="ii_end",ending)
			test(old)
	else:
		for ending in ["solo","crew","lian","khun","shut"]:
			for cash in [-7200,0,18500]:
				test({"cash":cash,"chapter":{"ending":ending,"act2":{"transfer":{"debts":1320,"route":"badge"}}}})
		var t:=Tour.new()
		t.begin({"cash":16600})
		for k in ["dao","may","banquet","serve","may","box","charter"]:t.use(k)
		check(t.s.pass_type=="charter" and t.s.jobs==0,"own arrangements")
		for k in ["contact","stage","robe","doll"]:t.use(k)
		t.use("stage",true)
		check(t.s.actor=="替班" and t.s.ringgit==190,"substitute")
		t.begin({"cash":9000})
		for k in ["dao","may","banquet"]:t.use(k)
		t.advance(422)
		check(t.s.choice=="late" and t.s.picked==0,"deadline")
	print("THIRD_RULES ",checks," failures ",errors)
	quit(1 if errors else 0)
