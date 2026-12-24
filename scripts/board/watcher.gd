extends Node2D

var target := Vector2.ZERO
var cheer := 0.0
var gaze := Vector2.ZERO
var bounds := Vector2.ZERO
var clock := 0.0
var elapsed := 0.0
var travel := 0.0
var rest := 0.0
var start := Vector2.ZERO
var finish := Vector2.ZERO
var bend := Vector2.ZERO
var peek := 0.0
var turn := 0.0
var rng := RandomNumberGenerator.new()
var face := ShaderMaterial.new()
var radius := 0.0
var blocked: Array[Rect2] = []
var last_stop := -1

func _ready():
	face.shader = preload("res://assets/watcher.gdshader")
	material = face

func arrange(origin: Vector2, width: float, portrait: bool, area: Vector2):
	bounds = area
	radius = 78.0 if portrait else 92.0
	target = origin+Vector2.ONE*width/2
	position = origin+Vector2(width*0.76,width*0.24)
	start = position
	finish = position
	bend = position
	elapsed = 0
	travel = 0.1
	rest = 1.2
	peek = 0
	queue_redraw()

func _draw():
	draw_rect(Rect2(-Vector2.ONE*radius,Vector2.ONE*radius*2),Color.WHITE)

func obstructs(p: Vector2) -> bool:
	for rect in blocked:
		if rect.grow(radius*0.52).has_point(p): return true
	return false

func choose_flight(avoid: bool):
	start = position
	var mode := rng.randi_range(0,4)
	if mode==last_stop: mode = (mode+1)%5
	if avoid: mode = 4
	last_stop = mode
	peek = 0
	var margin := Vector2.ONE*radius*0.71
	for attempt in 14:
		finish = Vector2(rng.randf(),rng.randf())*(bounds-2*margin)+margin
		if mode==0:
			# Lean into view from either side of the screen.
			peek = 1.0 if rng.randf()<0.5 else -1.0
			finish.x = radius*0.22 if peek>0 else bounds.x-radius*0.22
		elif mode<=2:
			finish = (target+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(122,215)).clamp(margin,bounds-margin)
		if not obstructs(finish) and finish.distance_to(start)>145 and finish.distance_to(target)>105: break
	var delta := finish-start
	bend = ((start+finish)*0.5+delta.orthogonal().normalized()*rng.randf_range(-220,220)).clamp(margin,bounds-margin)
	elapsed = 0.0
	travel = clampf(delta.length()/620,0.65,1.85)
	rest = rng.randf_range(0.65,1.65)

func advance(dt: float, dragging: bool):
	clock += dt
	cheer = maxf(0,cheer-dt)
	elapsed += dt
	if elapsed>travel+rest or (elapsed>travel and dragging and finish.distance_to(target)<220):
		choose_flight(dragging)
	var t := smoothstep(0.0,travel,elapsed)
	var next := start.lerp(bend,t).lerp(bend.lerp(finish,t),t)
	next.y += sin(clock*3.3)*8-cheer*22
	var velocity := (next-position)/maxf(dt,0.001)
	position = next
	var lean := clampf(velocity.x/2800,-0.26,0.26)+peek*t*0.38+sin(clock*2.7)*0.1
	turn = lerpf(turn,lean,1-exp(-8*dt))
	var aim := ((target-position).rotated(-turn)/180.0).limit_length(1)
	gaze = gaze.lerp(aim,1-exp(-11*dt))
	var distance := position.distance_to(target)
	var opacity := 0.22 if obstructs(position) else 1.0
	if dragging: opacity = minf(opacity,smoothstep(165,310,distance))
	elif distance<95: opacity = minf(opacity,0.38)
	modulate.a = lerpf(modulate.a,opacity,1-exp(-20*dt))
	scale = Vector2.ONE*(1.0+sin(t*PI)*0.17+cheer*0.18)
	face.set_shader_parameter("bank",turn)
	face.set_shader_parameter("gaze",gaze)
	face.set_shader_parameter("happy",smoothstep(0.06,0.18,cheer))
	face.set_shader_parameter("blink",1-smoothstep(0.0,0.11,absf(fposmod(clock,3.98)-2.9)))
