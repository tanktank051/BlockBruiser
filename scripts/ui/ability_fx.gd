extends RefCounted

const A = preload("res://resources/balance/abilities.gd")
var cast := {}
var age := 0.0
var origin := Vector2.ZERO
var goal := Vector2.ZERO
var impact := 0.0
var impact_played := false

func begin(ui,result: Dictionary,removed: Array):
	cast = result
	age = 0.0
	impact_played = false
	origin = ui.watcher.position
	if result.id<A.LIGHTNING:
		goal = ui.slots[result.slot].get_center()
		impact = 0.27
		cast.cut = removed.duplicate()
	else:
		goal = ui.origin+Rect2(result.area).get_center()*ui.unit
		impact = 0.32 if result.id==A.HAMMER else 0.21
	ui.sound(0)

func stop():
	cast = {}

func active() -> bool:
	return not cast.is_empty()

func update(ui,dt: float):
	if not active(): return
	age += dt
	var w = ui.watcher
	var id: int = cast.id
	var tint: Color = A.TINT[id]
	var t := smoothstep(0,impact,age)
	var out := smoothstep(impact+0.12,impact+0.46,age)
	var pos := goal
	var size := 0.75
	if id==A.HAMMER:
		var lift := sin(PI*t)
		pos.y -= minf(170,goal.y-85)*lift
		size = 1.0+1.05*t
		w.face.set_shader_parameter("worried",1.0 if age<impact else 0.0)
		w.face.set_shader_parameter("angry",1.0 if age<impact else 0.0)
	elif id==A.LIGHTNING:
		pos = goal-(Vector2.DOWN if cast.vertical else Vector2.RIGHT)*(ui.unit*3.1)
	else:
		pos += Vector2.UP.rotated(TAU*smoothstep(0.0,0.64,age) if id==A.ROTATE else 0.0)*90
		if id==A.ROTATE: w.face.set_shader_parameter("bank",age*TAU*1.6)
	w.position = origin.lerp(pos,t).lerp(w.position,out)
	w.scale = Vector2.ONE*lerpf(lerpf(1,size,t),1,out)
	w.modulate.a = 1.0
	w.face.set_shader_parameter("mask_rect",Vector4.ZERO)
	w.face.set_shader_parameter("tint",Vector3(tint.r,tint.g,tint.b))
	w.face.set_shader_parameter("gaze",((goal-w.position)/70).limit_length(1))
	if age>=impact and not impact_played:
		impact_played = true
		ui.sound([4,2,7,1][id])
		if id==A.HAMMER: ui.sound(10)
		w.mood.joy = 0.45
	if age>=impact+0.46: stop()
	ui.queue_redraw()

func draw(ui):
	if not active(): return
	var id: int = cast.id
	var tint: Color = A.TINT[id]
	var t := clampf((age-impact)/0.42,0,1)
	var alpha := 1-t
	if id<A.LIGHTNING:
		var old: Piece = cast.old
		var size := minf(39,125.0/maxi(old.bounds.x,old.bounds.y))
		if id==A.ROTATE:
			var a := PI/2*smoothstep(0,0.5,age)
			ui.shape(old,goal,size,old.color,1.0,a)
			ui.draw_arc(goal,87,a*4-1.6,a*4,24,Color(tint,alpha*0.25),14,true)
			ui.draw_arc(goal,87,a*4-1.6,a*4,24,Color(tint,alpha),5,true)
		else:
			if age<impact: ui.shape(old,goal,size,old.color)
			for p in cast.cut:
				var pos := goal+(Vector2(p)-Vector2(old.bounds-Vector2i.ONE)*0.5)*size
				ui.draw_line(ui.watcher.position,pos,Color(tint,alpha*0.36),10,true)
				ui.draw_line(ui.watcher.position,pos,Color(tint,alpha),3,true)
				ui.draw_circle(pos,9*alpha,Color(1,1,1,alpha))
		return
	for p in cast.cells:
		var pos: Vector2 = ui.cell(p)
		ui.block(pos,ui.unit*alpha,cast.cells[p],alpha,t)
		if age<impact: continue
		for j in 5:
			var d := Vector2.from_angle(1.256*j+p.x+p.y)
			var q: Vector2 = pos+ui.unit*(d*t*1.65+Vector2.DOWN*t*t)
			ui.draw_line(q,q+d*16*alpha,Color(cast.cells[p],alpha),7*alpha,true)
	if id==A.LIGHTNING:
		var dir := Vector2.DOWN if cast.vertical else Vector2.RIGHT
		var line := PackedVector2Array()
		for i in 41:
			var pos: Vector2 = goal+dir*ui.unit*(i/5.0-4)+dir.orthogonal()*sin(i*14+age*90)*14
			line.append(pos)
			if i%6==2: ui.draw_line(pos,pos+dir.orthogonal()*sin(i)*52+dir*23,Color(tint,alpha),3,true)
		ui.draw_polyline(line,Color(tint,0.38*alpha),16,true)
		ui.draw_polyline(line,Color(1,1,0.84,alpha),4,true)
	elif age>=impact:
		ui.draw_arc(goal,ui.unit*(1.1+t*1.7),0,TAU,48,Color(tint,alpha),10*alpha,true)
		ui.draw_circle(goal,ui.unit*1.55,Color(tint,0.42*alpha))
