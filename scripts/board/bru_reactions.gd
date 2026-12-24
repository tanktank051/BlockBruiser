extends Node2D

const SLEEP_AFTER := 20.0
const COLORS := [Color("00e5ff"),Color("ffe600"),Color("ff408f"),Color("00ffa3")]
var idle := 0.0
var asleep := false
var danger := false
var critical := false
var sad := 0.0
var joy := 0.0
var spin := 0.0
var stars := 0.0
var confetti := 0.0
var love := 0.0
var revive := 0.0
var pokes := 0
var poke_time := 0.0
var stroke := 0.0
var last_point := Vector2.INF
var age := 0.0
var defeated := false
var charged := false

func wake():
	idle = 0.0
	asleep = false

func reset():
	wake()
	sad = 0
	joy = 0
	spin = 0
	stars = 0
	confetti = 0
	love = 0
	revive = 0
	pokes = 0
	poke_time = 0
	stroke = 0
	last_point = Vector2.INF
	defeated = false
	danger = false
	critical = false
	queue_redraw()

func react(lines: int, lost: bool, record: bool):
	wake()
	if lost: sad = 1.1
	if lines>0:
		joy = 0.68
		sad = 0
	if lines>=2: spin = 0.76
	if lines>=3: stars = 1.7
	if record:
		confetti = 1.25
		joy = 0.95
		stars = 1.1 if lines<3 else 1.7

func pet(point: Vector2, pressed: bool):
	wake()
	if pressed:
		pokes = pokes+1 if poke_time>0 else 1
		poke_time = 1.35
		if pokes>=3:
			sad = 1.25
			love = 0
			joy = 0
			pokes = 0
		else:
			joy = 0.55
			sad = 0
	elif last_point.is_finite():
		stroke += minf(30,point.distance_to(last_point))
		if stroke>=62:
			love = 1.0
			joy = 0.8
			sad = 0
			stroke = 0
	last_point = point

func advance(dt: float, dragging: bool):
	age += dt
	if dragging: wake()
	elif not defeated: idle += dt
	asleep = idle>=SLEEP_AFTER and not defeated
	sad = maxf(0,sad-dt)
	joy = maxf(0,joy-dt)
	spin = maxf(0,spin-dt)
	stars = maxf(0,stars-dt)
	confetti = maxf(0,confetti-dt)
	love = maxf(0,love-dt)
	revive = maxf(0,revive-dt)
	poke_time = maxf(0,poke_time-dt)
	stroke = maxf(0,stroke-dt*34)
	queue_redraw()

func _draw():
	if defeated: return
	if asleep:
		for i in 3:
			var u := fposmod(age*0.52+i/3.0,1.0)
			draw_string(ThemeDB.fallback_font,Vector2(32+18*sin(u*3),-46-u*56),"Z",HORIZONTAL_ALIGNMENT_LEFT,-1,int(15+u*16),Color(0.7,1,1,sin(u*PI)))
		return
	if charged:
		for i in 3:
			var arc := PackedVector2Array()
			for j in 10:
				arc.append(Vector2.from_angle(age*2.7+i*TAU/3+j*0.13)*(76+sin(j*3.4+age*55)*6))
			draw_polyline(arc,Color("65ffbd"),2,true)
	if love>0:
		var mid := Vector2(0,-62-(1-love)*40)
		var pink := Color(1,0.2,0.55,minf(1,love*3))
		for s in [-1,1]: draw_circle(mid+Vector2(6*s,0),7,pink)
		draw_colored_polygon(PackedVector2Array([mid+Vector2(-13,0),mid+Vector2(13,0),mid+Vector2(0,16)]),pink)
	if danger and joy<=0:
		var p := Vector2(44,-39+sin(age*4)*6)
		draw_circle(p,7,Color("44efff"))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-7,0),p+Vector2(0,-15),p+Vector2(7,0)]),Color("44efff"))
		draw_circle(p+Vector2(2,-1),2,Color.WHITE)
	if revive>0:
		var k := 1-revive
		draw_arc(Vector2.ZERO,45+115*k,0,TAU,48,Color(0.1,1,0.7,revive),4,true)
		for i in 10:
			var p := Vector2.from_angle(i*TAU/10+k)*(50+94*k)
			draw_line(p-Vector2(5,0),p+Vector2(5,0),Color(0.1,1,0.7,revive),3)
			draw_line(p-Vector2(0,5),p+Vector2(0,5),Color(0.1,1,0.7,revive),3)
	if confetti>0:
		var t := 1.25-confetti
		for i in 24:
			var p := Vector2.from_angle(i*2.4)*(48+t*(68+i*4))+Vector2.DOWN*(136*t*t-114*t)
			draw_line(p,p+Vector2.from_angle(t*9+i)*10,Color(COLORS[i%4],minf(1,confetti*2)),4,true)
