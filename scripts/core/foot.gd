extends RefCounted

const CELL:=.25
var grid:=AStarGrid2D.new()
var route:=PackedVector2Array()
var walls:Array
var bounds:Rect2
var dock:=false

func setup(area:Rect2,blocks:Array,jetty:=false)->void:
	route.clear()
	bounds=area
	walls=blocks
	dock=jetty
	grid.region=Rect2i(-58,-30,116,90)
	grid.cell_size=Vector2.ONE*CELL
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-58,58):
		for z in range(-30,60):
			grid.set_point_solid(Vector2i(x,z),not legal(Vector2(x,z)*CELL))

func legal(p:Vector2)->bool:
	if not bounds.has_point(p) and not (dock and Rect2(-1.24,1,2.48,5.25).has_point(p)):
		return false
	for wall in walls:
		if wall.has_point(p):return false
	return true

func snap(p:Vector2)->Vector2i:
	var best:=INF
	var cell:=Vector2i((p/CELL).round())
	if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell):return cell
	for x in range(-58,58):
		for z in range(-30,60):
			var d:=p.distance_squared_to(Vector2(x,z)*CELL)
			if d<best and not grid.is_point_solid(Vector2i(x,z)):
				cell=Vector2i(x,z)
				best=d
	return cell

func walk(p:Vector2,to:Vector2)->bool:
	route=grid.get_point_path(snap(p),snap(to))
	return not route.is_empty()

func step(p:Vector2,stick:Vector2,travel:float)->Vector2:
	if stick!=Vector2.ZERO:
		route.clear()
		var d:=stick.normalized()*travel
		if legal(p+Vector2(d.x,0)):p.x+=d.x
		if legal(p+Vector2(0,d.y)):p.y+=d.y
	elif not route.is_empty():
		p=p.move_toward(route[0],travel)
		if p.is_equal_approx(route[0]):route.remove_at(0)
	return p

func axes()->Vector2:
	return Vector2(int(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),int(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))-int(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
