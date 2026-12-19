extends RefCounted
# Shared shape and finish library. All positions in metres, +Z is the shop front.
const INK := "292537"
const CREAM := "fff1d2"
const RED := "c94535"
const GOLD := "f6b62f"
const TEAL := "287f79"
const PINK := "ff459c"
const BRASS := "d49850"
const WOOD := "865045"
const LIGHT := "ffbc66"
var finishes := {}
var font: Font

func _init() -> void:
	if ResourceLoader.exists("res://fonts/Chinese.otf"):
		var bundled := load("res://fonts/Chinese.otf") as FontFile
		bundled.allow_system_fallback = false
		var extras: Array[Font] = []
		for path in ["res://fonts/Thai.ttf","res://fonts/Symbols.ttf"]:
			var extra := load(path) as FontFile
			extra.allow_system_fallback = false
			extras.append(extra)
		bundled.fallbacks = extras
		font = bundled
		return
	var local := SystemFont.new()
	local.font_names = PackedStringArray(["PingFang SC", "Microsoft YaHei", "Noto Sans CJK SC", "WenQuanYi Zen Hei", "Arial"])
	local.font_weight = 650
	font = local

func group(parent: Node, at: Vector3, id := "") -> Node3D:
	var n := Node3D.new()
	if not id.is_empty():
		n.name = id
	parent.add_child(n)
	n.position = at
	return n

func finish(color: String, style := "") -> StandardMaterial3D:
	var key := color + style
	if finishes.has(key):
		return finishes[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.76
	if style == "gloss":
		mat.roughness = 0.38
		mat.metallic = 0.23
	if style == "toon":
		mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if style == "neon":
		mat.emission_enabled = true
		mat.emission = Color(color)
		mat.emission_energy_multiplier = 1.25
	finishes[key] = mat
	return mat

func mesh(p: Node, at: Vector3, shape: Mesh, color: String, style := "") -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = shape
	obj.material_override = finish(color, style)
	p.add_child(obj)
	obj.position = at
	return obj

func box(p: Node, at: Vector3, size: Vector3, color: String, style := "") -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(p, at, shape, color, style)

func round_part(p: Node, at: Vector3, r: float, h: float, color: String, style := "") -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = r
	shape.top_radius = r
	shape.height = h
	shape.radial_segments = 18
	return mesh(p, at, shape, color, style)

func ball(p: Node, at: Vector3, size: Vector3, color: String, style := "") -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 16
	shape.rings = 8
	var obj := mesh(p, at, shape, color, style)
	obj.scale = size
	return obj

func ring(p: Node, at: Vector3, r: float, band: float, color: String) -> MeshInstance3D:
	var shape := TorusMesh.new()
	shape.inner_radius = r - band
	shape.outer_radius = r + band
	shape.rings = 32
	shape.ring_segments = 8
	return mesh(p, at, shape, color, "gloss")

func sign_text(p: Node, at: Vector3, caption: String, size: float, color := CREAM, floating := false) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font = font
	label.font_size = 52
	label.pixel_size = size / 52.0
	label.modulate = Color(color)
	label.outline_size = 10 if floating else 4
	label.outline_modulate = Color(INK)
	label.double_sided = true
	if floating:
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	p.add_child(label)
	label.position = at
	return label

func lamp(p: Node, at: Vector3, color: String, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = reach
	p.add_child(l)
	l.position = at
	return l

func plant(p: Node, at: Vector3, size := 1.0) -> void:
	var pot := group(p, at)
	pot.scale = Vector3.ONE * size
	round_part(pot, Vector3(0,0.23,0), 0.28, 0.46, "af5843")
	round_part(pot, Vector3(0,0.45,0), 0.32, 0.09, "e38858")
	round_part(pot, Vector3(0,0.5,0), 0.265, 0.02, "493336")
	for i in 9:
		var stem := group(pot, Vector3(0,0.48,0))
		stem.rotation.y = i * 2.4
		var leaf := ball(stem, Vector3(0,0.4,0.22), Vector3(0.23,1.18,0.11), ["498355","78a343","2b6550"][i%3])
		leaf.rotation.x = 0.25 + (i % 4)*0.24

func tiles(p: Node, width: int, depth: int, street := false) -> void:
	var palette := ["b9694b","bd714e","b8674e","c97b55","bb6d49"]
	if street:
		palette = ["a88f79","b49880","ad9076","b19780","b3987f"]
	box(p, Vector3(0,-0.24,0), Vector3(width+0.16,0.38,depth+0.16), "654b45")
	for x in width:
		for z in depth:
			var color: String = palette[(x*7+z*11+x*z)%5]
			box(p, Vector3(x-width*0.5+0.5,-0.05,z-depth*0.5+0.5), Vector3(0.986,0.1,0.986),color)

func pick(p: Node3D, id: String, offset: Vector3, size: Vector3, floor_index: int) -> Area3D:
	var area := Area3D.new()
	area.collision_layer = 1 << floor_index
	area.collision_mask = 0
	area.input_ray_pickable = false
	area.set_meta("key", id)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	p.add_child(area)
	area.position = offset
	area.add_child(collider)
	return area

# Batch only immutable geometry. Moving pieces and pick areas keep their nodes.
func batch_boxes(root: Node3D) -> void:
	var groups := {}
	for child in root.find_children("*","MeshInstance3D",true,false):
		var node := child as MeshInstance3D
		if not node.mesh is BoxMesh:
			continue
		var key := node.material_override
		if not groups.has(key):
			groups[key]=[]
		groups[key].append(node)
	for key in groups:
		var nodes: Array = groups[key]
		if nodes.size()<4:
			continue
		var batch := MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		var cube := BoxMesh.new()
		cube.size=Vector3.ONE
		batch.mesh=cube
		batch.instance_count=nodes.size()
		var inv := root.global_transform.affine_inverse()
		for i in nodes.size():
			var source := nodes[i] as MeshInstance3D
			var tr := inv*source.global_transform
			tr.basis=tr.basis * Basis.from_scale((source.mesh as BoxMesh).size)
			batch.set_instance_transform(i,tr)
			source.visible=false
			source.queue_free()
		var instance := MultiMeshInstance3D.new()
		instance.multimesh=batch
		instance.material_override=key
		root.add_child(instance)
