extends BoardView

const C := Color("00e5ff")
const WHITE := Color("f2f7ff")
const GOLD := Color("ffe600")
const MUTED := Color("9baed4")
const P = preload("res://scripts/input/controller.gd")
const BODY := preload("res://assets/fonts/rajdhani.ttf")
const ComboConfig = preload("res://resources/balance/combo.gd")
var combo_view := preload("res://scripts/board/combo_view.gd").new()
var aura := preload("res://scripts/board/combo_effects.gd").new()
var watcher := preload("res://scripts/board/watcher.gd").new()
var rescue_cells := {}
var rescue_time := 0.0
var powers := preload("res://scripts/ui/ability_bar.gd").new()
var meter := preload("res://scripts/ui/energy_bar.gd").new()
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
var revive_button: Rect2
var record := false
var practice := preload("res://scripts/ui/practice.gd").new()
var guide := preload("res://scripts/ui/first_meeting.gd").new()
var focused := true
var grab := 0.0
var deal := 0.0
var bounce := 0.0
var returning := 0.0
var back_slot := -1
var back_pos: Vector2
var effects := []
var unlocked := false
var shake := Vector2.ZERO
const INVALID := Color("ff355e")

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for tint in Balance.COLORS + [INVALID]: texture_for(tint)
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
	aura.background = canvas.material
	add_child(aura)
	aura.z_index = -1
	add_child(synth)
	add_child(watcher)
	get_viewport().size_changed.connect(layout)
	platform.initialize()
	layout()
	restart()

func layout():
	var size := get_viewport_rect().size
	mobile = size.x/size.y < 1.28
	var base := Vector2(640,1320) if mobile else Vector2(1280,720)
	scale = Vector2.ONE*minf(size.x/base.x,size.y/base.y)
	area = size/scale
	canvas.size = area
	var pad := (area-base)*0.5
	unit = (560.0 if mobile else 608.0)/Balance.SIZE
	origin = pad+(Vector2(40,322) if mobile else Vector2(70,56))
	field.configure(origin,unit)
	watcher.arrange(origin,unit*Balance.SIZE,mobile,area)
	aura.position = origin
	aura.size = unit*Balance.SIZE
	panel = pad+(Vector2(40,34) if mobile else Vector2(736,22))
	tray = panel+(Vector2(0,892) if mobile else Vector2(0,288))
	var controls := panel+(Vector2(394,0) if mobile else Vector2(324,10))
	buttons = [Rect2(controls,Vector2(72,66)),Rect2(controls+Vector2(90,0),Vector2(72,66))]
	update_actions()
	watcher.blocked = [Rect2(panel+Vector2(0,84 if mobile else 96),Vector2(560 if mobile else 486,178 if mobile else 184)),Rect2(tray,Vector2(560 if mobile else 486,325)),buttons[0],buttons[1]]
	slots.clear()
	var spacing := 190 if mobile else 166
	for i in 3:
		slots.append(Rect2(tray+Vector2(i*spacing,0),Vector2(spacing-12,156)))
	powers.layout(self)
	practice.layout(self)
	cancel(false)
	returning = 0
	queue_redraw()

func can_revive() -> bool:
	return game.over and not game.revived

func update_actions():
	action = Rect2(area/2+Vector2(-166,132 if can_revive() else 176),Vector2(332,76))
	if game.paused and not practice.saved: action = Rect2(area/2+Vector2(11,176),Vector2(231,76))
	revive_button = Rect2(area/2+Vector2(-166,222),Vector2(332,74))
	watcher.visible = not game.paused and game.rescues.is_empty()
	watcher.mood.defeated = game.over
	watcher.loss_offset = -272 if can_revive() else -228

func revive():
	var cells := game.revive()
	if cells.is_empty(): return
	clear_feedback()
	rescue_cells = cells
	rescue_time = 0.38
	var center := Vector2.ZERO
	for p in cells: center += cell(p)
	watcher.revive_at(center/cells.size())
	update_actions()
	platform.gameplay_start()
	sound(6)
	queue_redraw()

func sound(id: int):
	if unlocked and save.sound and focused:
		synth.cue(id)

func restart():
	game.restart()
	practice.offer = false
	guide.begin(self)
	powers.prior = 0
	powers.flash.fill(0.0)
	meter.shown = 0
	meter.sparks.clear()
	platform.gameplay_start()
	record = false
	watcher.reset()
	watcher.arrange(origin,unit*Balance.SIZE,mobile,area)
	clear_feedback()
	if guide.active: watcher.mood.joy = 1.15
	update_actions()
	deal = 0.18
	sound(4)
	queue_redraw()

func clear_feedback():
	powers.fx.stop()
	powers.cancel(self)
	rescue_time = 0.0
	rescue_cells.clear()
	watcher.cheer = 0.0
	aura.reset()
	combo_view.pop = 0
	combo_view.warning = 0
	effects.clear()
	shake = Vector2.ZERO
	field.position = origin
	aura.position = origin
	drag.reset()
	returning = 0
	bounce = 0
	deal = 0
	grab = 0

func pause_toggle():
	cancel(false)
	game.paused = not game.paused
	update_actions()
	if game.paused: platform.gameplay_stop()
	else: platform.gameplay_start()
	queue_redraw()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		focused = false
		powers.cancel(self)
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
		back_pos = drag.target(origin,unit)+drag.lag*unit
		returning = 0.15
	drag.reset()
	queue_redraw()

func drop():
	if practice.saved and (game.stats.used==0 or drag.at!=practice.GOALS[practice.lesson].position):
		cancel()
		return
	var result := game.play(drag.slot,drag.at)
	if result.is_empty():
		watcher.mood.sad = 0.65
		sound(2)
		cancel()
		return
	if practice.saved:
		practice.delay = 1.15
		game.hand.fill(null)
		game.rescues.clear()
		game.over = false
	else:
		practice.offer = result.count>0 and not save.practice_seen and game.rescues.is_empty() and not game.over
		if practice.offer:
			save.practice_seen = true
			save.persist()
		guide.placed(self,result)
	meter.add(result.cells,result.energy)
	watcher.mood.react(result.count,result.combo.lost,not practice.saved and not record and game.score.value>save.best)
	update_danger()
	if drag.owner != P.MOUSE: watcher.target = drag.grid_center(origin,unit)
	if result.count: watcher.cheer = 0.52
	update_actions()
	if result.combo.up: combo_view.pop = 1.0
	combo_view.warning = 1.0 if result.combo.warning or result.combo.lost else 0.0
	bounce = 0.16
	effects.append({"time":0.0,"cells":result.cells,"shape":drag.piece,"at":drag.at,
		"combo":result.combo,"count":result.count,"tilt":drag.tilt,"offset":drag.lag+(drag.target(origin,unit)-drag.grid_center(origin,unit))/unit})
	if effects.size() > 8: effects.pop_front()
	drag.reset()
	if result.refill:
		deal = 0.18
		returning = 0
	if not practice.saved and game.score.value > save.best:
		record = true
		save.best = game.score.value
		save.persist()
	if game.over:
		platform.gameplay_stop()
		sound(6 if record else 5)
	elif result.count:
		platform.happy_time()
		sound(11 if result.combo.level==ComboConfig.MAX_LEVEL and not result.combo.up else ComboConfig.SOUNDS[result.combo.level])
		if result.count > 1: sound(1)
	elif result.combo.lost: sound(13)
	elif result.combo.warning: sound(12)
	else:
		sound(4 if result.refill else 1)
	queue_redraw()

func update_danger():
	var free := Balance.SIZE*Balance.SIZE-game.board.occupied.size()
	watcher.mood.danger = free<=16
	watcher.mood.critical = free<=9

func end_run():
	game.surrender()
	if game.over:
		platform.gameplay_stop()
		update_actions()
		sound(6 if record else 5)
		queue_redraw()

func pick(index: int, source: int):
	if practice.saved and (game.stats.used==0 or practice.delay>0): return
	if not game.rescues.is_empty(): return
	if drag.begin(index,source,game):
		powers.fx.stop()
		grab = 0.14
		if index == back_slot: returning = 0
		sound(0)
		queue_redraw()

func pointer(pos: Vector2, source: int, pressed: bool, released: bool):
	if source == P.MOUSE and drag.owner < 0: watcher.target = pos
	if pressed and drag.owner==P.NONE and practice.pointer(self,pos): return
	if not game.paused and not game.over:
		watcher.mood.wake()
		if drag.owner==P.NONE and powers.pointer(self,pos,pressed,released): return
		if drag.owner==P.NONE and not released:
			watcher.touch(pos,pressed)
	if pressed and drag.owner == P.NONE:
		if game.over or game.paused:
			if can_revive() and revive_button.has_point(pos):
				revive()
			elif action.has_point(pos):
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
				if slots[i].grow(5).has_point(pos):
					pick(i,source)
					drag.pressed_at = pos
	if drag.owner == source:
		drag.point(pos,origin,unit,game.board)
		if source >= 0: watcher.target = drag.target(origin,unit)
		if released: drop()
		queue_redraw()

func _input(event: InputEvent):
	if not focused: return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch:
		unlocked = true
	if event is InputEventKey and event.pressed:
		watcher.mood.wake()
		var key: int = event.keycode
		if key==KEY_T and not game.over and not practice.saved and drag.owner==P.NONE and powers.mode<0:
			practice.start(self)
			return
		if practice.saved and not game.paused:
			if key==KEY_ESCAPE and powers.mode<0 and drag.owner==P.NONE:
				practice.exit_lesson(self)
				return
			if practice.delay>0: return
		if not game.paused and not game.over and drag.owner==P.NONE and powers.key(self,key,event.echo): return
		if key == KEY_ESCAPE:
			if drag.slot >= 0: cancel()
			elif not game.over and not event.echo: pause_toggle()
		elif game.over or game.paused:
			if key == KEY_R and can_revive() and not event.echo:
				revive()
			elif key == KEY_ENTER and not event.echo:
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
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if powers.mode>=0: powers.cancel(self)
			else: cancel()
		elif event.button_index == MOUSE_BUTTON_LEFT: pointer(event.position/scale,P.MOUSE,event.pressed,not event.pressed)
	elif event is InputEventMouseMotion:
		pointer(event.position/scale,P.MOUSE,false,false)
	elif event is InputEventScreenTouch:
		if event.canceled:
			if powers.mode>=0: powers.cancel(self)
			if drag.owner == event.index: cancel()
		else: pointer(event.position/scale,event.index,event.pressed,not event.pressed)
	elif event is InputEventScreenDrag:
		pointer(event.position/scale,event.index,false,false)

func _process(dt):
	if game.paused: return
	watcher.mood.charged = game.energy.value==meter.Rules.CAP
	powers.advance(self,dt)
	if practice.saved: practice.advance(self,dt)
	else: guide.advance(self,dt)
	if meter.shown!=game.energy.value or not meter.sparks.is_empty() or game.energy.value==meter.Rules.CAP:
		meter.update(dt,game.energy.value)
		queue_redraw()
	if game.over: watcher.advance(dt,false)
	if not game.over:
		if drag.owner == P.KEYBOARD: watcher.target = drag.grid_center(origin,unit)
		var invalid := drag.slot>=0 and not drag.valid and Rect2(origin,Vector2.ONE*unit*Balance.SIZE).has_point(drag.center)
		watcher.advance(dt,drag.slot>=0,game.combo.level,invalid)
		powers.fx.update(self,dt)
		if practice.saved and not powers.fx.active():
			watcher.position = panel+Vector2(48,131 if mobile else 142)
			watcher.scale = Vector2.ONE*0.57
			watcher.modulate.a = 1
		var previous := aura.power
		aura.advance(dt,game.combo.level)
		if previous != aura.power: queue_redraw()
	if game.combo.level == ComboConfig.MAX_LEVEL and not game.over: queue_redraw()
	if rescue_time>0:
		rescue_time = maxf(0,rescue_time-dt)
		if rescue_time==0: rescue_cells.clear()
		queue_redraw()
	if not powers.fx.active() and combo_view.warning<=0 and combo_view.pop<=0 and drag.slot < 0 and maxf(maxf(grab,deal),maxf(bounce,returning)) <= 0 and effects.is_empty(): return
	if drag.slot >= 0:
		drag.animate(drag.target(origin,unit),unit,dt)
	combo_view.pop = maxf(0,combo_view.pop-dt*3.8)
	combo_view.warning = maxf(0,combo_view.warning-dt*3.0)
	grab = maxf(0,grab-dt)
	deal = maxf(0,deal-dt)
	bounce = maxf(0,bounce-dt)
	returning = maxf(0,returning-dt)
	shake = Vector2.ZERO
	for i in range(effects.size()-1,-1,-1):
		effects[i].time += dt
		var age: float = effects[i].time
		var lines: int = effects[i].count
		if lines>0 and (lines>=2 or effects[i].combo.level>=2) and age<0.22:
			shake += Vector2(sin(age*128),sin(age*97))*minf(6,lines*2.0+(effects[i].combo.level-1)*0.55)*pow(1-age/0.22,2)
		if age >= (0.77 if lines else 0.16): effects.remove_at(i)
	if powers.fx.active() and powers.fx.cast.id==3:
		var dt_hit: float = powers.fx.age-powers.fx.impact
		if dt_hit>=0 and dt_hit<0.24:
			shake += Vector2(cos(dt_hit*131),sin(dt_hit*95))*9*(1-dt_hit/0.24)
	shake = shake.limit_length(8)
	field.position = origin+shake
	aura.position = field.position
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
	if not mobile: draw_set_transform(panel*0.39,0,Vector2.ONE*0.61)
	logo()
	draw_set_transform(Vector2.ZERO)
	var width := 560 if mobile else 486
	var top := panel+Vector2(0,84 if mobile else 96)
	for i in 2:
		var tint := C if i == 0 else GOLD
		var rect := Rect2(top+Vector2((width/2+7)*i,0),Vector2(width/2-7,92 if mobile else 94))
		box(rect,Color("111932"),Color("30416a"),2,15)
		var mid := rect.get_center()
		var tag := mid+Vector2(0,-22 if mobile else -25)
		label_at("SCORE" if i == 0 else "BEST",tag+Vector2(i*13,0),23,tint)
		if i:
			var a := tag+Vector2(-27,0)
			draw_colored_polygon(PackedVector2Array([a+Vector2(-10,-6),a+Vector2(-5,-1),a+Vector2(0,-9),a+Vector2(5,-1),a+Vector2(10,-6),a+Vector2(8,6),a+Vector2(-8,6)]),GOLD)
		label_at(str(game.score.value if i == 0 else save.best),mid+Vector2(0,16),int((39 if mobile else 45)+((1-i)*6*sin(PI*bounce/0.16))),WHITE,title,210)
		box(buttons[i],Color("151e39"),Color("364975"),2,16)
	var strip := panel+Vector2(0,188 if mobile else 202)
	combo_view.draw(self,Rect2(strip,Vector2(width,70)))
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
		var casting: bool = powers.fx.active() and powers.fx.cast.get("slot",-1)==i
		if casting and (powers.fx.cast.id==0 or powers.fx.age<powers.fx.impact): continue
		if piece and i != drag.slot:
			var pos := rect.get_center()
			var size := minf(39,125.0/maxi(piece.bounds.x,piece.bounds.y))*(1-pow(deal/0.18,3))
			if i == back_slot and returning > 0:
				var t := pow(returning/0.15,2)
				pos = pos.lerp(back_pos,t)
				size = lerpf(size,unit,t)
			shape(piece,pos,size,piece.color)

func shape(piece: Piece, mid: Vector2, size: float, color: Color, alpha := 1.0, angle := 0.0):
	for p in piece.cells:
		block(mid+(Vector2(p)+Vector2.ONE*0.5-Vector2(piece.bounds)*0.5).rotated(angle)*size,size,color,alpha,angle)

func cell(p: Vector2i) -> Vector2:
	return origin+shake+(Vector2(p)+Vector2.ONE*0.5)*unit

func draw_drag():
	var piece := drag.piece
	var grid := drag.grid_center(origin,unit)
	var mid := drag.target(origin,unit)+drag.lag*unit
	var over_field := drag.valid or (drag.armed and Rect2(origin,Vector2.ONE*unit*Balance.SIZE).has_point(drag.center))
	var tint := piece.color if drag.valid or not over_field else INVALID
	var t := 1-grab/0.14
	var lift := 1.0-pow(1-t,3)+0.085*sin(t*PI)
	if drag.owner >= 0:
		mid = mid.lerp(drag.pressed_at,pow(1-t,3))
	var small := minf(39,125.0/maxi(piece.bounds.x,piece.bounds.y))
	var size := lerpf(small,unit*(0.89 if over_field else 1.0),lift)
	if over_field:
		for p in drag.clear:
			box(Rect2(cell(p)-Vector2.ONE*unit*0.49,Vector2.ONE*unit*0.98),Color(1,0.89,0.40,0.36),GOLD,3)
		for p in piece.cells:
			var pos := grid+(Vector2(p)+Vector2.ONE*0.5-Vector2(piece.bounds)*0.5)*unit
			var rect := Rect2(pos-Vector2.ONE*unit*0.48,Vector2.ONE*unit*0.96)
			box(rect,Color(tint,0.25),GOLD if drag.clear.size() else (WHITE if drag.valid else INVALID),3)
	shape(piece,mid,size,tint,0.82 if over_field else 1.0,drag.tilt)
	if drag.valid and drag.line_count:
		var future := game.combo.preview(drag.line_count)
		var tag := "×%d   +%d" % [future.multiplier,future.bonus]
		if game.combo.level and future.up:
			tag = "×%d  →  %s" % [ComboConfig.MULTIPLIERS[game.combo.level],tag]
		var pos := grid-Vector2(0,unit*piece.bounds.y*0.5+30)
		if pos.y < origin.y+20: pos.y = grid.y+unit*piece.bounds.y*0.5+30
		pos.x = clampf(pos.x,origin.x+128,origin.x+unit*Balance.SIZE-128)
		var tint_next: Color = ComboConfig.COLORS[future.level]
		box(Rect2(pos-Vector2(126,22),Vector2(252,44)),Color("080b18"),tint_next,2,12)
		label_at(tag,pos,29,tint_next,BODY,232)
	if over_field and not drag.valid:
		for p in piece.cells:
			var q: Vector2i = p+drag.at
			if game.board.occupied.has(q) or not Rect2i(0,0,Balance.SIZE,Balance.SIZE).has_point(q):
				for sign_x in [-1,1]:
					var v := Vector2(sign_x,1)*unit*0.14
					draw_line(cell(q)-v,cell(q)+v,WHITE,4,true)

func burst(fx: Dictionary):
	var age: float = fx.time
	var center := cell(fx.at)+(Vector2(fx.shape.bounds)-Vector2.ONE)*unit*0.5
	if age < 0.16:
		var t := age/0.16
		var settle := pow(1-t,3)
		var size := unit*(1.0-0.11*settle+0.09*sin(TAU*t)*(1-t))
		for p in fx.shape.cells:
			if not fx.cells.has(p+fx.at):
				var delta := cell(p+fx.at)-center
				var pos: Vector2 = center+delta.rotated(fx.tilt*settle)*size/unit+fx.offset*settle*unit
				block(pos,size,fx.shape.color,1.0,fx.tilt*settle)
	if not fx.count: return
	if age < 0.47:
		var level: int = fx.combo.level
		var amount: float = ComboConfig.PARTICLES[level]
		var remaining := int(80*amount)
		var n := 0
		for p in fx.cells:
			var source := cell(p)
			var color: Color = fx.cells[p]
			var seed_value: int = p.x*17+p.y*31
			var t := maxf(0,age-0.008*source.distance_to(center)/unit)
			if t < 0.22:
				var k := t/0.22
				block(source,unit*(1.0-k*k),color,1-k*k,k*0.32)
				var extent := unit*(0.48+0.12*k)
				draw_rect(Rect2(source-Vector2.ONE*extent,Vector2.ONE*extent*2),Color(1,1,1,0.92*pow(1-k,3)))
			var pieces := roundi((n+1)*4*amount)-roundi(n*4*amount)
			n += 1
			for j in pieces:
				if remaining <= 0: break
				remaining -= 1
				var a := seed_value*2.42+j*TAU/pieces
				var speed := 2.4+fmod(absf(sin(a*7))*5.0,4.0)
				var velocity := Vector2.from_angle(a)*speed+Vector2.UP*1.7
				var pos := source+unit*(velocity*t+Vector2.DOWN*8.0*t*t)
				var fade := maxf(0,1.0-t/0.41)
				var r := unit*fade*(0.06+0.024*(j%4))
				if r < 0.6: continue
				draw_set_transform(pos,a+t*(j*6-10),Vector2.ONE*r)
				draw_colored_polygon(PackedVector2Array([Vector2(-1,-0.5),Vector2(1,-0.3),Vector2(-0.2,0.9)]),Color(color.lightened(0.52 if j%2 else 0.1),fade))
		draw_set_transform(Vector2.ZERO)
	var progress := age/0.77
	var pos := (center-Vector2(0,unit*(0.42+progress*1.35))).clamp(origin+Vector2(93,20),origin+Vector2.ONE*unit*Balance.SIZE-Vector2(93,20))
	var alpha := 1.0-smoothstep(0.55,1.0,progress)
	var px := int(46+9*sin(PI*minf(1,age/0.23)))
	var points := "+%d" % fx.combo.bonus
	var accent: Color = ComboConfig.COLORS[fx.combo.level]
	if fx.combo.up:
		pos.y = maxf(pos.y,origin.y+92)
		var banner := "%s!  ×%d" % [ComboConfig.NAMES[fx.combo.level],fx.combo.multiplier]
		var banner_px := int(32+9*sin(PI*minf(1,age/0.21)))
		var width := title.get_string_size(banner,HORIZONTAL_ALIGNMENT_LEFT,-1,banner_px).x
		var left := clampf(pos.x-width/2,origin.x+4,origin.x+unit*Balance.SIZE-width-4)
		var loc := Vector2(left,pos.y-40)
		draw_string_outline(title,loc,banner,HORIZONTAL_ALIGNMENT_LEFT,-1,banner_px,9,Color("080b18",alpha))
		draw_string(title,loc,banner,HORIZONTAL_ALIGNMENT_LEFT,-1,banner_px,Color(accent,alpha))
	var baseline := pos+Vector2(-title.get_string_size(points,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2,px*0.32)
	draw_string_outline(title,baseline,points,HORIZONTAL_ALIGNMENT_LEFT,-1,px,10,Color("080b18",alpha))
	draw_string(title,baseline,points,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(GOLD if fx.count>1 else WHITE,alpha))

func _draw():
	hud()
	var settling := {}
	for fx in effects:
		if fx.time < 0.16:
			for p in fx.shape.cells: settling[p+fx.at] = true
	for p in game.board.occupied:
		if not settling.has(p):
			var tint: Color = game.board.occupied[p]
			if aura.power > 0.2:
				block(cell(p),unit*1.10,tint,0.42*aura.power)
			block(cell(p),unit,tint)
	for fx in effects: burst(fx)
	if rescue_time>0:
		var t := rescue_time/0.38
		for p in rescue_cells:
			if game.board.occupied.has(p): continue
			block(cell(p),unit*t,rescue_cells[p],t,t-1.0)
			draw_arc(cell(p),unit*(0.66-0.42*t),0,TAU,22,Color("00ffa3",t),3,true)
	meter.draw(self,tray+Vector2(0,184),560 if mobile else 486)
	powers.draw(self)
	if not practice.saved: guide.draw(self)
	practice.draw(self)
	if drag.slot >= 0: draw_drag()
	if game.paused or game.over:
		draw_rect(Rect2(Vector2.ZERO,area),Color(0.01,0.02,0.07,0.82))
		var half := 326 if can_revive() else 282
		var m := area/2-Vector2(0,half-282)
		box(Rect2(area/2-Vector2(270,half),Vector2(540,half*2)),Color("11182d"),Color("6856ce"),3,24)
		label_at("GAME OVER" if game.over else "PAUSED",m+Vector2(40 if game.over else 0,-228),44,WHITE,title,384)
		label_at(str(game.score.value),m-Vector2(0,146),60,C,title,460)
		label_at("NEW RECORD" if game.over and record else "SCORE",m-Vector2(0,87),26,GOLD if game.over and record else MUTED,title)
		var labels := ["BEST","LINES CLEARED","BEST COMBO","LONGEST STREAK","ENERGY EARNED","ABILITIES USED","BLOCKS DESTROYED"]
		var values := [str(save.best),str(game.stats.lines),"×%d" % game.stats.best_combo,str(game.stats.longest_streak),str(game.stats.earned),str(game.stats.used),str(game.stats.destroyed)]
		for i in labels.size():
			var row := m+Vector2(0,-40+i*31)
			draw_line(row-Vector2(218,15),row+Vector2(218,-15),Color("2a385d"),1)
			draw_string(BODY,row+Vector2(-216,9),labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,22,MUTED)
			draw_string(title,row+Vector2(20,9),values[i],HORIZONTAL_ALIGNMENT_RIGHT,196,22,WHITE)
		if game.paused and not practice.saved:
			box(practice.replay,Color("193459"),C,2,14)
			label_at("PRACTICE",practice.replay.get_center(),24,C,title,210)
		box(action,C,Color.WHITE,2,14)
		label_at("PLAY AGAIN" if game.over else "RESUME",action.get_center(),30,Color("08122a"),title)
		if can_revive():
			var mint := Color("00ffa3")
			box(revive_button,Color("103537"),mint,2,14)
			var mid := revive_button.get_center()
			label_at("REVIVE",mid-Vector2(0,11),27,mint,title)
			label_at("Free  •  Once per game",mid+Vector2(0,18),19,WHITE)
