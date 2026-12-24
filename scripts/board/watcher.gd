extends Node2D

const Config = preload("res://resources/balance/combo.gd")
var mood := preload("res://scripts/board/bru_reactions.gd").new()
var color := Color("09d6ff")
var loss_offset := -272
var behind := false
var target := Vector2.ZERO
var cheer := 0.0
var gaze := Vector2.ZERO
var bounds := Vector2.ZERO
var clock := 0.0
var dance := 0.0
var beat := 0.0
var elapsed := 0.0
var travel := 0.0
var flight_interval := 0.0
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
	add_child(mood)
	reset()

func reset():
	mood.reset()
	cheer = 0
	behind = false
	modulate.a = 1.0
	scale = Vector2.ONE
	turn = 0
	dance = 0
	color = Color("09d6ff")
	face.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
	face.set_shader_parameter("mask_rect",Vector4.ZERO)

func revive_at(at: Vector2):
	reset()
	mood.revive = 1.0
	mood.joy = 0.9
	start = position
	finish = at
	bend = (start+finish)*0.5-Vector2(0,95)
	elapsed = 0.0
	travel = 0.45
	flight_interval = rng.randf_range(5.0,8.0)
	peek = 0

func touch(point: Vector2, pressed: bool):
	if point.distance_to(position)<radius*0.57 and not obstructs(point):
		mood.pet(point,pressed)
	else:
		mood.last_point = Vector2.INF

func arrange(origin: Vector2, width: float, portrait: bool, area: Vector2):
	behind = false
	bounds = area
	radius = 78.0 if portrait else 92.0
	target = origin+Vector2.ONE*width/2
	position = origin+Vector2(width*0.76,width*0.24)
	start = position
	finish = position
	bend = position
	elapsed = 0
	travel = 0.1
	flight_interval = rng.randf_range(5.0,8.0)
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
	var mode := rng.randi_range(0,5)
	if mode==last_stop: mode = (mode+1)%6
	if avoid: mode = 4
	if mood.danger and not avoid: mode = 0
	last_stop = mode
	behind = mode==5 and not blocked.is_empty()
	peek = 0
	var margin := Vector2.ONE*radius*0.71
	for attempt in 14:
		finish = Vector2(rng.randf(),rng.randf())*(bounds-2*margin)+margin
		if behind:
			var panel := blocked[0]
			finish = panel.position+Vector2(panel.size.x*rng.randf_range(0.18,0.82),-radius*0.29)
			peek = -0.65
			break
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
	flight_interval = rng.randf_range(5.0,8.0)

func advance(dt: float, dragging: bool, level := 0, invalid := false):
	mood.advance(dt,dragging)
	var asleep := mood.asleep
	if mood.defeated:
		position = bounds/2+Vector2(-204,loss_offset)
		scale = Vector2.ONE*0.68
		modulate.a = 1
		gaze = Vector2(0,0.55)
		turn = -0.16
		face.set_shader_parameter("mask_rect",Vector4.ZERO)
		expression(dt,0,false,false)
		return
	clock += dt
	cheer = maxf(0,cheer-dt)
	if not asleep: elapsed += dt
	if elapsed >= flight_interval:
		choose_flight(dragging)
	var t := smoothstep(0.0,travel,elapsed)
	# Ease into a side-to-side step at BRUTAL, then double the bounce at BRUISER.
	var intensity := 1.0 if level>=5 else (0.63 if level==4 else 0.0)
	if asleep or mood.critical: intensity = 0
	dance = move_toward(dance,intensity,dt*3.5)
	beat = fposmod(beat+dt*TAU*(0.94+0.18*dance),TAU)
	var groove := dance*smoothstep(0.65,1.0,t)
	var sway := sin(beat)*groove
	var hop := maxf(0.0,sin(2.0*beat))*groove
	hop += maxf(0.0,-sin(2.0*beat))*smoothstep(0.65,1.0,groove)*0.46
	if mood.critical and not asleep: sway += sin(clock*27)*0.18
	var next := start.lerp(bend,t).lerp(bend.lerp(finish,t),t)
	next.x += 16*sway
	next.y += sin(clock*(1.55 if asleep else 3.3))*8-cheer*22-20*hop
	if mood.joy>0: next.y -= 18*absf(sin(mood.joy*PI*2))
	if mood.sad>0:
		next.x += 6*sin(clock*24)
		next.y += 14*sin(minf(1,mood.sad)*PI)
	var velocity := (next-position)/maxf(dt,0.001)
	position = next
	var lean := clampf(velocity.x/2800,-0.26,0.26)+peek*t*0.38+sin(clock*2.7)*0.1+0.28*sway
	if asleep: lean = 0.32
	elif dragging: lean += 0.19
	elif mood.sad>0: lean -= 0.2
	turn = lerpf(turn,lean,1-exp(-8*dt))
	var aim := ((target-position).rotated(-turn)/180.0).limit_length(1)
	if asleep or mood.sad>0: aim = Vector2.DOWN*0.5
	gaze = gaze.lerp(aim,1-exp(-11*dt))
	var distance := position.distance_to(target)
	var opacity := 0.22 if obstructs(position) else 1.0
	var mask := Vector4.ZERO
	if behind and not blocked.is_empty():
		var panel := blocked[0]
		mask = Vector4(panel.position.x/bounds.x,panel.position.y/bounds.y,panel.end.x/bounds.x,panel.end.y/bounds.y)
		if t>0.85: opacity = 1
	face.set_shader_parameter("mask_rect",mask)
	if dragging: opacity = minf(opacity,smoothstep(165,310,distance))
	elif distance<95 and mood.joy<=0 and mood.sad<=0: opacity = minf(opacity,0.54)
	modulate.a = lerpf(modulate.a,opacity,1-exp(-20*dt))
	var stretch := 0.085*hop-0.05*groove*cos(beat*4.0)
	scale = Vector2(1.0-stretch,1.0+stretch)*(1.0+sin(t*PI)*0.17+cheer*0.18)
	expression(dt,level,dragging,invalid)

func expression(dt: float, level: int, dragging: bool, invalid: bool):
	var desired: Color = Config.COLORS[level] if level else Color("09d6ff")
	if mood.revive>0: desired = Color("00ffa3")
	color = color.lerp(desired,1-exp(-8*dt))
	var sad := mood.defeated or mood.sad>0 or invalid or (mood.danger and mood.joy<=0)
	var shining := not sad and not mood.asleep and mood.love<=0 and (mood.stars>0 or (level==5 and not dragging))
	var happy := not sad and not shining and not mood.asleep and mood.joy>0
	face.set_shader_parameter("bank",turn)
	face.set_shader_parameter("gaze",gaze)
	face.set_shader_parameter("age",mood.age)
	face.set_shader_parameter("happy",float(happy))
	face.set_shader_parameter("angry",0.0)
	face.set_shader_parameter("worried",float(sad))
	face.set_shader_parameter("sleepy",float(mood.asleep))
	face.set_shader_parameter("stars",float(shining))
	face.set_shader_parameter("tears",float(mood.defeated))
	face.set_shader_parameter("flip",-TAU*smoothstep(0,0.76,mood.spin) if not mood.defeated else 0.0)
	face.set_shader_parameter("tint",Vector3(color.r,color.g,color.b))
	face.set_shader_parameter("blink",1-smoothstep(0.0,0.11,absf(fposmod(clock,3.98)-2.9)))
