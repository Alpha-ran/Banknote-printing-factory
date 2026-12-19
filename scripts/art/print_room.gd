extends Node3D
var rotor: Node3D
func build(a) -> void:
	var packed := load("res://models/Workshop.glb") as PackedScene
	if packed==null:
		push_error("Run tools/workshop.py in Blender before starting Godot")
		return
	var assembly := packed.instantiate()
	add_child(assembly)
	for part in ["Masonry","JadeHull","CoralHull","Stair","SupplyRack","FanRotor","BreakArea","Cart","Sides","Maintenance","TimeClock"]:
		if assembly.find_child(part,true,false)==null:
			push_error("Missing Blender group "+part)
	rotor=assembly.find_child("FanRotor",true,false) as Node3D
	a.sign_text(self,Vector3(-0.327,2.52,-4.82),"十七號印務",0.285,"ff89ab")
	a.sign_text(self,Vector3(4.44,2.75,-5.52),"BAR   ↑",0.38,a.PINK)
	a.sign_text(self,Vector3(-4.91,1.54,2.52),"休息区",0.22,a.CREAM,true)
	a.sign_text(self,Vector3(4.73,1.96,2.55),"仓储",0.21,a.CREAM,true)
	a.lamp(self,Vector3(-0.3,2.5,-4.4),"ff4475",1.10,2.48)
	a.lamp(self,Vector3(-4.14,2.3,1.14),"58d7c7",1.26,3.25)
	a.lamp(self,Vector3(4.43,2.67,-1.35),a.PINK,1.7,3.12)
	for side in [-1,1]:
		a.lamp(self,Vector3(side*7.78,2.18,-1.71),"d1ffea",1.21,2.97)
		a.sign_text(self,Vector3(side*7.78,2.72,-2.06),"A  /  ซ่อมบำรุง" if side<0 else "B  /  เครื่องมือ",.22,"ffda8e",true)
		a.lamp(self,Vector3(side*8.5,3,-3),"79d6de" if side<0 else "ffb270",1.4,5.6)
		a.lamp(self,Vector3(side*6.5,3,6.1),"ffd7a3",1.0,5.8)
	print("SOI17_BLENDER_LOADED ",assembly.get_child_count())
func spin(dt: float) -> void:
	if rotor!=null:
		rotor.rotation.z-=dt*1.42
