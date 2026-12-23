extends BoardView

const C := Color("00e5ff")
const WHITE := Color("f2f7ff")
const GOLD := Color("ffe600")
const MUTED := Color("9baed4")
const P = preload("res://scripts/input/controller.gd")
const BODY := preload("res://assets/fonts/rajdhani.ttf")
var title := FontVariation.new()
var game := GameManager.new()
var drag := PieceController.new()
var save := SaveManager.new()
var platform := PlatformBridge.new()
var field := BoardView.new()
var synth := Synth.new()
var canvas := ColorRect.new()
var area: Vector2
var mobile: bool
var origin: Vector2
var panel: Vector2
var tray: Vector2
var buttons: Array[Rect2]
var slots: Array[Rect2]
var action: Rect2
var record := false
var hint := true
var focused := true
var grab := 0.0
var deal := 0.0
var bounce := 0.0
var returning := 0.0
var back_slot := -1
var back_pos: Vector2
var effects := []
var unlocked := false

func _ready():
	title.base_font = preload("res://assets/fonts/orbitron.ttf")
	title.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"):900}
	title.variation_transform = Transform2D(Vector2(1,-0.13),Vector2.DOWN,Vector2.ZERO)
	canvas.material = ShaderMaterial.new()
	canvas.material.shader = preload("res://assets/back.gdshader")
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	canvas.z_index = -2
	add_child(field)
	field.z_index = -1
	add_child(synth)
	get_viewport().size_changed.connect(layout)
	platform.initialize()
	layout()
	restart()

func layout():
	var size := get_viewport_rect().size
	mobile = size.x/size.y < 1.28
	var base := Vector2(640,1090) if mobile else Vector2(1280,720)
	scale = Vector2.ONE*minf(size.x/base.x,size.y/base.y)
	area = size/scale
	canvas.size = area
	var pad := (area-base)*0.5
	unit = (560.0 if mobile else 608.0)/Balance.SIZE
	origin = pad+(Vector2(40,244) if mobile else Vector2(70,56))
	field.configure(origin,unit)
	panel = pad+(Vector2(40,34) if mobile else Vector2(736,62))
	tray = panel+(Vector2(0,814) if mobile else Vector2(0,332))
	var controls := panel+(Vector2(394,0) if mobile else Vector2(164,532))
	buttons = [Rect2(controls,Vector2(72,66)),Rect2(controls+Vector2(90,0),Vector2(72,66))]
	action = Rect2(area/2+Vector2(-166,85),Vector2(332,76))
	slots.clear()
	var spacing := 190 if mobile else 166
	for i in 3:
		slots.append(Rect2(tray+Vector2(i*spacing,0),Vector2(spacing-12,156)))
	cancel(false)
	returning = 0
	queue_redraw()

func sound(id: int):
	if unlocked and save.sound and focused:
		synth.cue(id)

func restart():
	game.restart()
	platform.gameplay_start()
	record = false
	effects.clear()
	drag.reset()
	returning = 0
	bounce = 0
	deal = 0.18
	sound(4)
	queue_redraw()

func pause_toggle():
	cancel(false)
	game.paused = not game.paused
	if game.paused: platform.gameplay_stop()
	else: platform.gameplay_start()
	queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		cancel(false)
		synth.stop()
		platform.gameplay_stop()
		set_process(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		focused = true
		if not game.over and not game.paused: platform.gameplay_start()
		set_process(true)
	elif what == NOTIFICATION_WM_MOUSE_EXIT and drag.owner == P.MOUSE:
		cancel()

func cancel(animate := true):
	if drag.slot >= 0 and animate and drag.owner != P.KEYBOARD:
		back_slot = drag.slot
		back_pos = drag.center
		returning = 0.15
	drag.reset()
	queue_redraw()

func drop():
	var result := game.play(drag.slot,drag.at)
	if result.is_empty():
		sound(2)
		cancel()
		return
	hint = false
	bounce = 0.16
	effects.append({"time":0.0,"cells":result.cells,"shape":drag.piece,"at":drag.at})
	drag.reset()
	if result.refill:
		deal = 0.18
		returning = 0
	if game.score.value > save.best:
		record = true
		save.best = game.score.value
		save.persist()
	if game.over:
		platform.gameplay_stop()
		sound(6 if record else 5)
	elif result.count:
		platform.happy_time()
		sound(3)
	else:
		sound(4 if result.refill else 1)
	queue_redraw()

func pick(index: int, source: int):
	if drag.begin(index,source,game):
		grab = 0.10
		if index == back_slot: returning = 0
		sound(0)
		queue_redraw()

func pointer(pos: Vector2, source: int, pressed: bool, released: bool):
	if pressed and drag.owner == P.NONE:
		if game.over or game.paused:
			if action.has_point(pos):
				if game.over: restart()
				else: pause_toggle()
			return
		if buttons[0].has_point(pos):
			pause_toggle()
		elif buttons[1].has_point(pos):
			save.sound = not save.sound
			save.persist()
			synth.stop()
			sound(0)
			queue_redraw()
		else:
			for i in 3:
				if slots[i].has_point(pos): pick(i,source)
	if drag.owner == source:
		drag.point(pos,origin,unit,game.board)
		if released: drop()
		queue_redraw()

func _input(event: InputEvent):
	if not focused: return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch:
		unlocked = true
	if event is InputEventKey and event.pressed:
		var key: int = event.keycode
		if key == KEY_ESCAPE:
			if drag.slot >= 0: cancel()
			elif not game.over and not event.echo: pause_toggle()
		elif game.over or game.paused:
			if key == KEY_ENTER and not event.echo:
				if game.over: restart()
				else: pause_toggle()
		elif key in [KEY_1,KEY_2,KEY_3] and not event.echo:
			if drag.owner == P.KEYBOARD: cancel()
			pick(key-KEY_1,P.KEYBOARD)
		elif drag.owner == P.KEYBOARD:
			var dirs := {KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}
			if dirs.has(key):
				drag.step(dirs[key],game.board)
				queue_redraw()
			elif key in [KEY_SPACE,KEY_ENTER]: drop()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed: cancel()
		elif event.button_index == MOUSE_BUTTON_LEFT: pointer(event.position/scale,P.MOUSE,event.pressed,not event.pressed)
	elif event is InputEventMouseMotion:
		pointer(event.position/scale,P.MOUSE,false,false)
	elif event is InputEventScreenTouch:
		if event.canceled:
			if drag.owner == event.index: cancel()
		else: pointer(event.position/scale,event.index,event.pressed,not event.pressed)
	elif event is InputEventScreenDrag:
		pointer(event.position/scale,event.index,false,false)

func _process(dt):
	if game.paused: return
	if maxf(maxf(grab,deal),maxf(bounce,returning)) <= 0 and effects.is_empty(): return
	grab = maxf(0,grab-dt)
	deal = maxf(0,deal-dt)
	bounce = maxf(0,bounce-dt)
	returning = maxf(0,returning-dt)
	for i in range(effects.size()-1,-1,-1):
		effects[i].time += dt
		if effects[i].time >= 0.22: effects.remove_at(i)
	queue_redraw()

func label_at(s: String, center: Vector2, px: int, tint := WHITE, font: Font = BODY, limit := 600.0):
	var w := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	if w > limit:
		px = int(px*limit/w)
		w = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	draw_string(font,center+Vector2(-w/2,px*0.34),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tint)

func logo():
	if mobile:
		label_at("BLOCK",panel+Vector2(80,34),40,WHITE,title,158)
		label_at("BRUISER",panel+Vector2(272,34),40,C,title,206)
	else:
		var mid := panel+Vector2(243,32)
		for side in [-1,1]:
			for i in 3:
				var pos := mid+Vector2(side*156,i*13-13)
				draw_line(pos,pos+Vector2(side*(66-i*13),0),Color("ae60ff"),7,true)
		for depth in [6,0]:
			label_at("BLOCK",mid+Vector2(2,depth),67,WHITE if not depth else Color("4a5889"),title,277)
			label_at("BRUISER",mid+Vector2(-4,78+depth),85,C if not depth else Color("045ba0"),title,480)

func hud():
	logo()
	var width := 560 if mobile else 486
	var top := panel+Vector2(0,84 if mobile else 177)
	for i in 2:
		var tint := C if i == 0 else GOLD
		var rect := Rect2(top+Vector2((width/2+7)*i,0),Vector2(width/2-7,92 if mobile else 111))
		box(rect,Color("111932"),Color("30416a"),2,15)
		var mid := rect.get_center()
		var tag := mid+Vector2(0,-22 if mobile else -25)
		label_at("SCORE" if i == 0 else "BEST",tag+Vector2(i*13,0),23,tint)
		if i:
			var a := tag+Vector2(-27,0)
			draw_colored_polygon(PackedVector2Array([a+Vector2(-10,-6),a+Vector2(-5,-1),a+Vector2(0,-9),a+Vector2(5,-1),a+Vector2(10,-6),a+Vector2(8,6),a+Vector2(-8,6)]),GOLD)
		label_at(str(game.score.value if i == 0 else save.best),mid+Vector2(0,16),int((39 if mobile else 45)+((1-i)*6*sin(PI*bounce/0.16))),WHITE,title,210)
		box(buttons[i],Color("151e39"),Color("364975"),2,16)
	var pause_center := buttons[0].get_center()
	for x in [-9,3]:
		box(Rect2(pause_center+Vector2(x,-13),Vector2(7,26)),WHITE,Color.TRANSPARENT,0,2)
	var v := buttons[1].get_center()
	draw_colored_polygon(PackedVector2Array([v+Vector2(-16,-6),v+Vector2(-10,-6),v+Vector2(-1,-14),v+Vector2(-1,14),v+Vector2(-10,6),v+Vector2(-16,6)]),WHITE)
	if save.sound:
		for r in [9,16]: draw_arc(v,r,-0.83,0.83,18,WHITE,3,true)
	else:
		for d in [-1,1]: draw_line(v+Vector2(5,6*d),v+Vector2(17,-6*d),WHITE,3,true)
	for i in 3:
		var rect := slots[i]
		var piece := game.hand[i]
		box(rect,Color("0e162e"),Color("30416a"),2,16)
		if not mobile: label_at(str(i+1),rect.position+Vector2(17,17),18,MUTED)
		if piece and i != drag.slot:
			var pos := rect.get_center()
			var size := minf(39,125.0/maxi(piece.bounds.x,piece.bounds.y))*(1-pow(deal/0.18,3))
			if i == back_slot and returning > 0:
				var t := pow(returning/0.15,2)
				pos = pos.lerp(back_pos,t)
				size = lerpf(size,unit,t)
			shape(piece,pos,size,piece.color)
	if hint:
		label_at("Drag a piece onto the board.",tray+Vector2(width/2,184),23,MUTED)

func shape(piece: Piece, mid: Vector2, size: float, color: Color, alpha := 1.0):
	for p in piece.cells:
		block(mid+(Vector2(p)+Vector2.ONE*0.5-Vector2(piece.bounds)*0.5)*size,size,color,alpha)

func cell(p: Vector2i) -> Vector2:
	return origin+(Vector2(p)+Vector2.ONE*0.5)*unit

func _draw():
	hud()
	for p in game.board.occupied:
		block(cell(p),unit,game.board.occupied[p])
	for fx in effects:
		var t: float = fx.time/0.22
		if fx.time < 0.1:
			for p in fx.shape.cells:
				if not fx.cells.has(p+fx.at):
					block(cell(p+fx.at),unit*(1+0.12*sin(fx.time*PI*10)),fx.shape.color)
		for p in fx.cells:
			block(cell(p),unit*(1-t),fx.cells[p])
			draw_circle(cell(p),unit*0.54*(1-t),Color(1,1,1,0.85*(1-t)))
			for j in 3:
				var pos := cell(p)+Vector2.RIGHT.rotated(j*2.094+p.x+p.y)*unit*t
				draw_rect(Rect2(pos,Vector2.ONE*9*(1-t)),fx.cells[p])
	if drag.slot >= 0:
		var mid := origin+(Vector2(drag.at)+Vector2(drag.piece.bounds)*0.5)*unit
		var inside := Rect2(origin,Vector2.ONE*unit*Balance.SIZE).has_point(drag.center)
		if drag.owner != P.KEYBOARD and not inside and not drag.valid:
			shape(drag.piece,drag.center,unit*(1-0.44*grab/0.1),drag.piece.color)
		else:
			shape(drag.piece,mid,unit,drag.piece.color if drag.valid else Color("ff3048"),0.72)
			for p in drag.clear:
				box(Rect2(cell(p)-Vector2.ONE*unit*0.49,Vector2.ONE*unit*0.98),Color(1,1,1,0.3),WHITE,3)
	if game.paused or game.over:
		draw_rect(Rect2(Vector2.ZERO,area),Color(0.01,0.02,0.07,0.82))
		var m := area/2
		box(Rect2(m-Vector2(260,200),Vector2(520,400)),Color("11182d"),Color("6856ce"),3,24)
		label_at("GAME OVER" if game.over else "PAUSED",m-Vector2(0,134),52,WHITE,title,450)
		label_at("SCORE   %d      BEST   %d" % [game.score.value,save.best],m-Vector2(0,40),36,WHITE,BODY,460)
		if game.over and record: label_at("NEW RECORD",m+Vector2(0,22),30,GOLD,title)
		box(action,C,Color.WHITE,2,14)
		label_at("PLAY AGAIN" if game.over else "RESUME",action.get_center(),30,Color("08122a"),title)



