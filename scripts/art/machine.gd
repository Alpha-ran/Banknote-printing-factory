extends Node3D
var wheel: Node3D
var drum: Node3D
var shuttle: Node3D
var lamp: MeshInstance3D
var label: Label3D
var id: int
var phase := 0.0
var hitbox: Area3D
func build(a, which: int, config: Dictionary, room: Node3D) -> void:
	id=which
	name=config.id
	position=Vector3(config.x,0,-1.47)
	if which==0:
		wheel=room.find_child("Flywheel",true,false) as Node3D
		drum=room.find_child("MainDrum",true,false) as Node3D
		if wheel==null or drum==null:
			push_error("Blender drive group missing")
	else:
		shuttle=room.find_child("Platen",true,false) as Node3D
		if shuttle==null:
			push_error("Blender platen missing")
	var h := 1.91 if which==0 else 2.24
	var w := 2.69 if which==0 else 1.78
	lamp=a.round_part(self,Vector3(w/2-0.16,h+0.04,0.3),0.076,0.16,a.GOLD)
	label=a.sign_text(self,Vector3(0,h+0.39,-0.74),config.name,0.21,a.CREAM,true)
	hitbox=a.pick(self,"m"+str(id),Vector3(0,h*0.5,0.05),Vector3(w,h,1.62),2)
func animate(a,status: String,dt: float) -> void:
	if status=="运转":
		phase+=dt*3.1
		if wheel!=null:
			wheel.rotation.z=phase
			drum.rotation.x=-phase*1.6
		elif shuttle!=null:
			shuttle.position.y=1.49-0.27*pow(sin(phase),4.0)
	var color := "69f3a5" if status=="运转" else "ffc054"
	if status=="故障":
		color="ff405e"
	lamp.material_override=a.finish(color,"neon")
	label.text=("青轮 01" if id==0 else "红匣 02")+" · "+status
