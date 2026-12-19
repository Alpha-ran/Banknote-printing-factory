extends Node3D
var rotor: Node3D
var hour_hand: Node3D
var minute_hand: Node3D
var cooler: Node3D
var shift_title: Label3D
var log_entry: Label3D
func build(a) -> void:
	var packed := load("res://models/Workshop.glb") as PackedScene
	if packed==null:
		push_error("Run tools/workshop.py in Blender before starting Godot")
		return
	var assembly := packed.instantiate()
	add_child(assembly)
	for part in ["Masonry","JadeHull","CoralHull","Stair","SupplyRack","FanRotor","BreakArea","Cart","Sides","Maintenance","TimeClock","Supper","Pedestal","CoolRotor","ShiftBook","HourNeedle","MinuteNeedle","Dormitory","LoadingLane","SoiVan","Expansion","Bunk1","Bunk2","Bunk3","Bunk4","Washroom","BenchEast"]:
		if assembly.find_child(part,true,false)==null:
			push_error("Missing Blender group "+part)
	hour_hand=assembly.find_child("HourNeedle",true,false) as Node3D
	minute_hand=assembly.find_child("MinuteNeedle",true,false) as Node3D
	cooler=assembly.find_child("CoolRotor",true,false) as Node3D
	shift_title=a.sign_text(self,Vector3(7.81,2.996,5.624),"",.17,"ffe1a5")
	log_entry=a.sign_text(self,Vector3(7.995,1.758,5.697),"",.112,"fff4c7")
	for j in 4:
		var doc: Label3D=a.sign_text(self,Vector3(6.874+j*.42,2.404,5.701),["กะเช้า","กะบ่าย","กะดึก","รายรับ"][j],.058,"3a2a21")
		doc.outline_size=0
		var copy_label: Label3D=a.sign_text(self,Vector3(6.874+j*.42,2.162,5.706),["06:00\n14:00\nลงชื่อ","14:00\n22:00\nชัย","22:00\n06:00\nลงชื่อ","A  /  01\nB  /  02\nรวม"][j],.046,"31434a")
		copy_label.outline_size=0
	a.sign_text(self,Vector3(7.83,3.37,5.62),"交班记录  ·  账本",.216,a.CREAM,true)
	a.sign_text(self,Vector3(-2.81,1.58,3.52),"พักกินข้าว  ·  用餐",.185,a.CREAM,true)
	a.sign_text(self,Vector3(10.69,.929,4.406),"น้ำดื่ม",.105,"b1eaff")
	a.lamp(self,Vector3(-2.81,2.12,3.87),"ffd094",1.02,2.93)
	a.lamp(self,Vector3(8.01,3.14,6.47),"ffc590",.91,3.26)
	rotor=assembly.find_child("FanRotor",true,false) as Node3D
	a.sign_text(self,Vector3(-0.327,2.52,-4.82),"十七號印務",0.285,"ff89ab")
	a.sign_text(self,Vector3(4.44,2.75,-5.52),"BAR   ↑",0.38,a.PINK)
	a.sign_text(self,Vector3(-4.91,1.54,2.52),"休息区",0.22,a.CREAM,true)
	a.sign_text(self,Vector3(4.73,1.96,2.55),"仓储",0.21,a.CREAM,true)
	a.lamp(self,Vector3(-0.3,2.5,-4.4),"ff4475",1.10,2.48)
	a.lamp(self,Vector3(-4.14,2.3,1.14),"58d7c7",1.26,3.25)
	a.lamp(self,Vector3(4.43,2.67,-1.35),a.PINK,1.7,3.12)
	for side in [-1,1]:
		a.lamp(self,Vector3(side*7.78,2.18,-4.75),"d1ffea",1.21,2.97)
		a.sign_text(self,Vector3(side*7.78,2.52,-4.35),"A  /  ซ่อมบำรุง" if side<0 else "B  /  เครื่องมือ",.22,"ffda8e",true)
		a.lamp(self,Vector3(side*8.5,3,-3),"79d6de" if side<0 else "ffb270",1.4,5.6)
		a.lamp(self,Vector3(side*6.5,3,6.1),"ffd7a3",1.0,5.8)
	a.sign_text(self,Vector3(-8.83,2.39,2.82),"员工宿舍  /  ห้องพัก",.22,"ffe1ac",true)
	for i in 3:
		var mark: Label3D=a.sign_text(self,Vector3(-3.52+3.79*i,.047,6.17),"＋  0%d   /   预留"%(i+3),.32,"f9d980")
		mark.rotation.x=-PI/2
	a.sign_text(self,Vector3(-10.71,2.29,-.59),"洗手间 · ห้องน้ำ",.207,"bbfafa",true)
	a.lamp(self,Vector3(-10.64,2.36,.65),"c5eeff",1.11,2.74)
	a.lamp(self,Vector3(-8.83,2.92,4.96),"ffb472",1.51,3.83)
	a.lamp(self,Vector3(-8.83,1.98,7.64),"9bfff2",1.04,2.53)
	a.lamp(self,Vector3(-6.1,3.65,9.4),"ffb050",1.56,5.1)
	print("SOI17_BLENDER_LOADED ",assembly.get_child_count())
func spin(dt: float) -> void:
	if cooler!=null:
		cooler.rotation.z-=dt*8.15
	if rotor!=null:
		rotor.rotation.z-=dt*1.42

func shift(sim) -> void:
	if hour_hand==null or minute_hand==null:
		return
	var minutes:=float(sim.s.tick)/20.0
	minute_hand.rotation.z=-TAU*fmod(minutes,60.0)/60.0
	hour_hand.rotation.z=-TAU*fmod(minutes,720.0)/720.0
	shift_title.text="สมุดส่งกะ   /   %s"%sim.time_text()
	log_entry.text="青轮 %d   红匣 %d   •   ฿ %d"%[sim.s.paid[0],sim.s.paid[1],sim.s.cash]
