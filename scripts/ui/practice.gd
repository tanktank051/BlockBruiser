extends RefCounted

const M = preload("res://scripts/abilities/ability_manager.gd")
const A = M.A
const SHAPES := ["three0","three0","five1","big0"]
const GOALS := [Rect2i(3,3,1,3),Rect2i(3,5,2,1),Rect2i(5,2,1,5),Rect2i(2,2,3,3)]
const TIPS := ["Turn the bar to fill the column.","Trim the bar to fit two spaces.","Clear a column for the long bar.","Make room for the big square."]
var saved: GameManager
var lesson := 0
var offer := false
var clock := 0.0
var delay := 0.0
var invite: Rect2
var leave: Rect2
var replay: Rect2

func layout(ui):
	var width := 560 if ui.mobile else 486
	var top: Vector2 = ui.panel+Vector2(0,84 if ui.mobile else 96)
	invite = Rect2(top+Vector2(width/2+7,0),Vector2(width/2-7,92 if ui.mobile else 94))
	leave = Rect2(top+Vector2(width-110,9),Vector2(100,70))
	replay = Rect2(ui.area/2+Vector2(-242,176),Vector2(231,76))

func start(ui):
	if saved: return
	if ui.game.paused: ui.pause_toggle()
	saved = ui.game
	offer = false
	if not ui.save.practice_seen:
		ui.save.practice_seen = true
		ui.save.persist()
	lesson = 0
	load_lesson(ui)

func load_lesson(ui):
	var g := GameManager.new()
	g.restart()
	for piece in g.generator.pool:
		if piece.id==SHAPES[lesson]:
			g.hand.assign([piece.copy(),null,null])
			break
	var goal: Rect2i = GOALS[lesson]
	for y in 8:
		for x in 8:
			var p := Vector2i(x,y)
			var full := x==3 if lesson==0 else y==5
			if lesson>=2: full = y==3
			if goal.has_point(p): full = false
			elif not full: full = (x+y)%3==0
			if full: g.board.occupied[p] = Balance.COLORS[(x+2*y)%4]
	if lesson==0:
		for y in range(3,6):
			for x in [2,4]: g.board.occupied[Vector2i(x,y)] = Balance.COLORS[1]
	if lesson>=2: g.board.occupied.erase(Vector2i(1,3))
	if lesson==2:
		for y in [2,3,5,6]: g.board.occupied[Vector2i(5,y)] = Balance.COLORS[1]
	if lesson==3:
		for p in [Vector2i(2,2),Vector2i(3,3),Vector2i(4,4)]: g.board.occupied[p] = Balance.COLORS[1]
	g.energy.value = A.COST[lesson]
	switch_game(ui,g)

func switch_game(ui,g: GameManager):
	ui.game = g
	ui.clear_feedback()
	ui.meter.shown = g.energy.value
	ui.meter.sparks.clear()
	ui.powers.prior = g.energy.value
	ui.powers.flash.fill(0.0)
	ui.update_actions()
	ui.update_danger()
	ui.watcher.arrange(ui.origin,ui.unit*8,ui.mobile,ui.area)
	ui.queue_redraw()
	delay = 0

func exit_lesson(ui):
	var original := saved
	saved = null
	switch_game(ui,original)
	ui.watcher.mood.joy = 1.0

func advance(ui,dt: float):
	clock += dt
	if delay>0:
		delay -= dt
		if delay<=0:
			lesson += 1
			if lesson==4: exit_lesson(ui)
			else: load_lesson(ui)
	ui.queue_redraw()

func target_ok(bar) -> bool:
	if lesson==0: return true
	if lesson==1: return bar.removed.size()==1 and bar.removed[0].x!=1
	var area := M.area(lesson,bar.cursor,bar.vertical)
	return area.encloses(GOALS[lesson])

func pointer(ui,pos: Vector2) -> bool:
	if saved:
		if ui.game.paused: return false
		if leave.has_point(pos):
			exit_lesson(ui)
			return true
		if ui.buttons[0].has_point(pos) and ui.powers.mode>=0: ui.powers.cancel(ui)
		return delay>0
	if ui.game.over: return false
	if (ui.game.paused and replay.has_point(pos)) or (offer and not ui.game.paused and ui.powers.mode<0 and invite.has_point(pos)):
		start(ui)
		return true
	return false

func draw(ui):
	if not saved:
		if offer and not ui.game.paused and not ui.game.over and ui.powers.mode<0:
			ui.box(invite,Color("10334a"),ui.C,2,15)
			ui.label_at("LEARN POWERS",invite.get_center()-Vector2(0,14),23,ui.C,ui.title,invite.size.x-20)
			ui.label_at("Try 4 puzzles",invite.get_center()+Vector2(0,18),24)
		return
	var bar = ui.powers
	var tint: Color = A.TINT[lesson]
	var top: Vector2 = ui.panel+Vector2(0,84 if ui.mobile else 96)
	var width := 560 if ui.mobile else 486
	var goal: Rect2i = GOALS[lesson]
	var rect := Rect2(ui.origin+Vector2(goal.position)*ui.unit,Vector2(goal.size)*ui.unit)
	var tip: String = TIPS[lesson]
	var focus: Rect2 = bar.buttons[lesson]
	var message: String = "Choose "+A.NAMES[lesson]
	if delay>0:
		message = "Great! Back to your game." if lesson==3 else "Great! Next puzzle..."
		focus = Rect2()
	elif ui.game.stats.used>0:
		message = "Place the piece in the outline."
		focus = ui.slots[0]
	elif bar.mode>=0:
		if lesson<2 and bar.slot<0:
			message = "Select the bar in slot 1."
			focus = ui.slots[0]
		elif target_ok(bar):
			message = "Confirm to use "+A.NAMES[lesson]+"."
			focus = bar.ok
		elif lesson==1:
			message = "Mark either end of the bar."
			var pos: Vector2 = bar.edit_pos(ui.game.hand[0],Vector2i.ZERO)
			focus = Rect2(pos-Vector2.ONE*34,Vector2.ONE*68)
		elif lesson==2 and not bar.vertical:
			message = "Switch ROW to COLUMN."
			focus = bar.flip
		else:
			message = "Aim at the outlined area."
			focus = rect
	ui.box(Rect2(top,Vector2(width,176)),Color("101a35"),tint,2,16)
	var center := top+Vector2((width-108)/2+38,45)
	ui.label_at("%d / 4   %s" % [lesson+1,A.NAMES[lesson]],center-Vector2(0,15),26,tint,ui.title,width-204)
	ui.label_at("Practice energy  •  %d" % A.COST[lesson],center+Vector2(0,19),22,ui.MUTED)
	ui.box(leave,Color("273759"))
	ui.label_at("EXIT",leave.get_center(),24)
	ui.label_at(tip,top+Vector2(width/2,104),25,ui.WHITE,ui.BODY,width-20)
	ui.label_at(message,top+Vector2(width/2,143),30,tint,ui.BODY,width-22)
	if delay>0: return
	if bar.slot<0:
		ui.draw_rect(rect.grow(-3),Color(tint,0.12))
		ui.draw_rect(rect.grow(-4),Color.WHITE,false,4)
	if ui.drag.slot<0:
		ui.box(focus.grow(3),Color.TRANSPARENT,Color.WHITE,3+sin(clock*6),12)
