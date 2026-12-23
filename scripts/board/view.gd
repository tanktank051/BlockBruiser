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

# Bake the rim, bevel, face and aura once per palette entry.
var tiles := {}
func texture_for(tint: Color) -> Texture2D:
	if tiles.has(tint): return tiles[tint]
	var img := Image.create(104,104,false,Image.FORMAT_RGBA8)
	for y in 104:
		for x in 104:
			var p := Vector2(x-51.5,y-51.5)
			var q := p.abs()-Vector2(26,26)
			var d := q.max(Vector2.ZERO).length()+minf(maxf(q.x,q.y),0.0)-9.0
			var glow := Color(tint,0.39*exp(-maxf(0,d)*0.20))
			var shine := clampf(0.5-p.y/72.0-p.x/180.0,0,1)
			var face := tint.darkened(0.62-0.22*shine-0.31*exp(minf(0,d+6.0)*0.22))
			if d > -7.0: face = tint.darkened(0.65-0.53*shine)
			if d > -4.0: face = tint.lightened(0.18*shine)
			if d > -2.6 and d < -0.9 and p.y < -26:
				face = tint.lightened(0.78)
			if d < -7.0 and p.y < -5.0-0.32*p.x:
				face = face.lightened(0.075)
			img.set_pixel(x,y,face.lerp(glow,smoothstep(-0.65,0.65,d)))
	img.generate_mipmaps()
	tiles[tint] = ImageTexture.create_from_image(img)
	return tiles[tint]

func block(center: Vector2, size: float, tint: Color, opacity := 1.0, angle := 0.0):
	if size < 3: return
	draw_set_transform(center,angle,Vector2.ONE*size/76)
	draw_texture(texture_for(tint),Vector2(-52,-52),Color(1,1,1,opacity))
	draw_set_transform(Vector2.ZERO)
