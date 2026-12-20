extends MeshInstance3D
# Moving-frame Verlet cloth with a sewn top row and elliptical body colliders.
const H:=1.0/60.0
var rest:=PackedVector3Array()
var points:=PackedVector3Array()
var previous:=PackedVector3Array()
var edges:=PackedVector3Array()
var triangles:=PackedInt32Array()
var cols:=0
var rows:=0
var radius:=Vector2.ZERO
var surface:=ArrayMesh.new()
var last:=Transform3D.IDENTITY
var accumulator:=0.0
var active:=false
var peak:=0.0
var steps:=0
var hem:=false

func stitch(a:int,b:int) -> void:
	edges.append(Vector3(a,b,rest[a].distance_to(rest[b])))

func configure(part:String,tint:String) -> void:
	hem=part=="hem"
	var apron:=part=="apron"
	var cuff:=part=="sleeve"
	cols=16 if apron else (20 if cuff else 32)
	rows=8 if apron else (4 if cuff else 6)
	radius=Vector2(.081,.085) if cuff else (Vector2(.203,.148) if hem else Vector2(.215,.163))
	var length:=.34 if apron else (.068 if cuff else .12)
	var seam:float=-.19 if cuff else (.146 if hem else .055)
	for r in rows:
		var t:=float(r)/(rows-1)
		for c in cols:
			var a:float=lerpf(-1.03,1.03,float(c)/(cols-1)) if apron else TAU*c/cols
			var flare:=1.0+t*(.043 if cuff else .15)+(.023+.036*t)*sin(7*a+.84*t)+.018*cos(11*a-1.22*t)
			if hem:
				flare=.665+.358*smoothstep(0,.74,t)+.014*sin(7*a+.9*t)+.014*cos(11*a-1.3*t)
			elif cuff and r==0:
				flare=.89
			rest.append(Vector3(radius.x*sin(a)*flare,seam-length*t+.005*t*sin(a*3),radius.y*cos(a)*flare))
	points=rest.duplicate()
	previous=rest.duplicate()
	for r in rows:
		for c in cols:
			var i:=r*cols+c
			var j:=r*cols+(c+1)%cols
			var across:=not apron or c<cols-1
			if across:
				stitch(i,j)
			if r==0:
				continue
			stitch(i,i-cols)
			if r>=2:
				stitch(i,i-2*cols)
			if across:
				stitch(i,j-cols)
				stitch(j,i-cols)
				triangles.append_array(PackedInt32Array([i-cols,j-cols,i,i,j-cols,j]))
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.albedo_color=Color(tint)
	mat.roughness=.88
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	material_override=mat
	mesh=surface
	redraw()

func solve(frame:Transform3D,inertia:Transform3D) -> void:
	var gravity:=frame.basis.inverse()*Vector3.DOWN*(9.81*H*H)
	for i in range(cols,points.size()):
		var p:=points[i]
		var shift:Vector3=(inertia*p-p).limit_length(.031)
		var v:Vector3=(p-previous[i])*.864
		previous[i]=p
		points[i]=p+v+shift*.15+gravity+(rest[i]-p)*.062
	for pass_id in 3:
		for e in edges:
			var a:=int(e.x)
			var b:=int(e.y)
			var diff:=points[b]-points[a]
			var delta:=diff*(1.0-e.z/maxf(.00001,diff.length()))*.433
			if a>=cols:
				points[a]+=delta
			if b>=cols:
				points[b]-=delta
		for i in range(cols,points.size()):
			var q:=points[i]
			var radial:=Vector2(q.x/radius.x,q.z/radius.y)
			var bound:=.98 if rows==4 else 1.025
			if hem:
				bound=.67+.326*smoothstep(.0,.079,.146-q.y)
			if radial.length()<bound:
				radial=radial.normalized()*bound
				q.x=radial.x*radius.x
				q.z=radial.y*radius.y
			points[i]=rest[i]+(q-rest[i]).limit_length(.012 if hem else .023)
			peak=maxf(peak,points[i].distance_to(rest[i]))
	steps+=1

func advance(dt:float) -> void:
	var frame:=global_transform
	if not is_visible_in_tree():
		active=false
		return
	if not active or last.origin.distance_to(frame.origin)>.53:
		last=frame
		points=rest.duplicate()
		previous=rest.duplicate()
		active=true
		accumulator=0
		redraw()
	accumulator+=clampf(dt,0,.1)
	var count:=int(accumulator/H)
	if count==0:
		return
	var origin:=last
	for i in count:
		var target:=origin.interpolate_with(frame,float(i+1)/count)
		solve(target,target.affine_inverse()*last)
		last=target
	accumulator-=H*count
	redraw()

func redraw() -> void:
	var normals:=PackedVector3Array()
	normals.resize(points.size())
	for i in range(0,triangles.size(),3):
		var a:=triangles[i]
		var b:=triangles[i+1]
		var c:=triangles[i+2]
		var n:Vector3=(points[c]-points[a]).cross(points[b]-points[a])
		normals[a]+=n
		normals[b]+=n
		normals[c]+=n
	for i in normals.size():
		normals[i]=normals[i].normalized()
	var arrays:Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var colors:=PackedColorArray()
	for i in points.size():
		var row:=int(i/cols)
		var v:=.8 if row==rows-1 else .96+.04*sin(i*3.1)
		colors.append(Color(v,v,v))
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_INDEX]=triangles
	surface.clear_surfaces()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
