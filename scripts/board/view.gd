class_name BoardView
extends Node2D

var unit: float
var styles := {}

func box(rect: Rect2, fill: Color, edge := Color.TRANSPARENT, width := 0, radius := 8):
	var key := [fill,edge,width,radius]
	if not styles.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = fill
		style.border_color = edge
		style.set_border_width_all(width)
		style.set_corner_radius_all(radius)
		styles[key] = style
	draw_style_box(styles[key],rect)

func configure(origin: Vector2, cell_size: float):
	position = origin
	unit = cell_size
	queue_redraw()

func _draw():
	var size := unit*Balance.SIZE
	var frame := Rect2(Vector2.ZERO,Vector2.ONE*size)
	for i in range(10,0,-1):
		box(frame.grow(13+i*2),Color("0304ff09"),Color.TRANSPARENT,0,20+i)
	box(frame.grow(14),Color("0a1026"),Color("4165a4"),2,19)
	box(frame.grow(9),Color("11182d"),Color("273a61"),1,12)
	for y in Balance.SIZE:
		for x in Balance.SIZE:
			box(Rect2(Vector2(x,y)*unit,Vector2.ONE*unit).grow(-2),Color("1a2440"),Color("253355"),1,7)
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var sign_v: Vector2 = Vector2.ONE-2*corner
		var point: Vector2 = corner*size-sign_v*13
		var tint := Color("00e5ff") if corner.x == corner.y else Color("af6aff")
		var path := PackedVector2Array()
		for offset in [Vector2(0,49),Vector2(0,13),Vector2(13,0),Vector2(49,0)]:
			path.append(point+offset*sign_v)
		draw_polyline(path,Color(tint,0.15),10,true)
		draw_polyline(path,tint,3,true)

func block(center: Vector2, size: float, tint: Color, opacity := 1.0):
	if size < 3: return
	draw_set_transform(center,0,Vector2.ONE*size/76)
	var body := Rect2(-35,-35,70,70)
	for i in [3,2,1]:
		box(body.grow(i*4),Color(tint,0.055*opacity),Color.TRANSPARENT,0,8+i*3)
	box(body,tint.darkened(0.52)*Color(1,1,1,opacity),Color(tint,opacity),4,8)
	box(body.grow(-6),Color(tint,0.22*opacity),Color(tint,0.55*opacity),2,5)
	draw_line(Vector2(-27,-32),Vector2(27,-32),Color(tint.lightened(0.7),opacity),2,true)
	draw_line(Vector2(-26,30),Vector2(26,30),Color(0,0,0,0.22*opacity),3,true)
	draw_set_transform(Vector2.ZERO)


