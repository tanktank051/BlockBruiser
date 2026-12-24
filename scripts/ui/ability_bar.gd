extends RefCounted

const Manager = preload("res://scripts/abilities/ability_manager.gd")
const A = Manager.A
const COUNT := 4
var fx := preload("res://scripts/ui/ability_fx.gd").new()
var vertical := false
var aiming := false
var flip: Rect2
var give_up: Rect2
var mode := -1
var slot := -1
var removed := []
var cursor := Vector2i.ZERO
var flash := [0.0,0.0,0.0,0.0]
var prior := 0
var buttons: Array[Rect2]
var center: Vector2
var ok: Rect2
var back: Rect2

func layout(ui):
	fx.stop()
	buttons.clear()
	var w := 560.0 if ui.mobile else 486.0
	for i in COUNT:
		buttons.append(Rect2(ui.tray+Vector2(i*(w+10)/COUNT,213),Vector2((w+10)/COUNT-10,108)))
	center = ui.origin+Vector2.ONE*ui.unit*Balance.SIZE/2
	ok = Rect2(center+Vector2(12,173),Vector2(212,66))
	back = Rect2(center+Vector2(-224,173),Vector2(212,66))
	give_up = Rect2(center+Vector2(-114,22),Vector2(228,56))
	cancel(ui)

func cancel(ui):
	mode = -1
	slot = -1
	vertical = false
	aiming = false
	removed.clear()
	ui.watcher.visible = not ui.game.paused and ui.game.rescues.is_empty()
	ui.queue_redraw()

func advance(ui,dt: float):
	for i in COUNT:
		if prior<A.COST[i] and ui.game.energy.value>=A.COST[i]: flash[i]=0.58
		if flash[i]>0:
			flash[i] = maxf(0,flash[i]-dt)
			ui.queue_redraw()
	prior = ui.game.energy.value

func select(ui,id: int):
	if mode==id:
		cancel(ui)
		return
	if (ui.practice.saved and id!=ui.practice.lesson) or not Manager.available(ui.game,id):
		ui.sound(2)
		return
	cancel(ui)
	mode = id
	cursor = Vector2i.ONE*(Balance.SIZE/2)
	if mode>=A.LIGHTNING:
		ok = Rect2(ui.tray+Vector2(252,76),Vector2(224,70))
		back = Rect2(ui.tray+Vector2(10,76),Vector2(224,70))
		flip = Rect2(ui.tray+Vector2(252,6),Vector2(224,60))
	else:
		ok = Rect2(center+Vector2(12,173),Vector2(212,66))
		back = Rect2(center+Vector2(-224,173),Vector2(212,66))
	fx.stop()
	ui.watcher.visible = false
	ui.sound(0)

func choose(ui,i: int):
	if not Manager.selectable(ui.game.hand[i],mode):
		ui.sound(2)
		return
	slot = i
	cursor = ui.game.hand[i].cells[0]
	if mode==A.ROTATE: confirm(ui)
	ui.queue_redraw()

func confirm(ui):
	if ui.practice.saved and not ui.practice.target_ok(self):
		ui.sound(2)
		return
	var result := Manager.strike(ui.game,mode,cursor,vertical) if mode>=A.LIGHTNING else Manager.use(ui.game,mode,slot,removed)
	if result.is_empty():
		ui.sound(2)
		return
	fx.begin(ui,result,removed)
	cancel(ui)
	ui.update_danger()
	ui.update_actions()
	if ui.game.over: ui.end_run()

func toggle(ui,p: Vector2i):
	if not p in ui.game.hand[slot].cells: return
	if p in removed: removed.erase(p)
	else: removed.assign([p])
	cursor = p
	ui.queue_redraw()

func edit_pos(piece: Piece,p: Vector2i) -> Vector2:
	return center+Vector2(0,-17)+(Vector2(p)-Vector2(piece.bounds-Vector2i.ONE)*0.5)*64

func pointer(ui,pos: Vector2,pressed: bool,released := false) -> bool:
	if mode>=A.LIGHTNING:
		if released: aiming = false
		if pressed and ok.has_point(pos):
			confirm(ui)
			return true
		if pressed and back.has_point(pos):
			cancel(ui)
			return true
		if pressed and mode==A.LIGHTNING and flip.has_point(pos):
			vertical = not vertical
			ui.queue_redraw()
			return true
		var cell := Vector2i(((pos-ui.origin)/ui.unit).floor())
		if (pressed or aiming) and Rect2i(0,0,Balance.SIZE,Balance.SIZE).has_point(cell):
			aiming = true
			cursor = cell
			ui.queue_redraw()
			return true
	if not pressed: return mode>=0
	if slot>=0:
		if ok.has_point(pos): confirm(ui)
		elif back.has_point(pos): cancel(ui)
		else:
			var piece: Piece = ui.game.hand[slot]
			for p in piece.cells:
				if Rect2(edit_pos(piece,p)-Vector2.ONE*32,Vector2.ONE*64).has_point(pos): toggle(ui,p)
		return true
	for i in COUNT:
		if buttons[i].has_point(pos):
			select(ui,i)
			return true
	if mode<0:
		if not ui.game.rescues.is_empty() and give_up.has_point(pos):
			ui.end_run()
			return true
		return false
	for i in 3:
		if ui.slots[i].has_point(pos):
			choose(ui,i)
			return true
	cancel(ui)
	return true

func key(ui,k: int,echo: bool) -> bool:
	if k==KEY_ESCAPE and mode>=0:
		cancel(ui)
		return true
	if mode>=A.LIGHTNING:
		var dirs := {KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}
		if k in dirs:
			var margin := A.HAMMER_SIZE/2 if mode==A.HAMMER else 0
			cursor = (cursor+Vector2i(dirs[k])).clamp(Vector2i.ONE*margin,Vector2i.ONE*(Balance.SIZE-1-margin))
		elif k==KEY_TAB and not echo: vertical = not vertical
		elif k==KEY_ENTER and not echo: confirm(ui)
		ui.queue_redraw()
		return true
	if slot>=0:
		var piece: Piece = ui.game.hand[slot]
		if k==KEY_SPACE and not echo: toggle(ui,cursor)
		elif k==KEY_ENTER and not echo: confirm(ui)
		elif k in [KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN]:
			var dirs := {KEY_LEFT:Vector2i.LEFT,KEY_RIGHT:Vector2i.RIGHT,KEY_UP:Vector2i.UP,KEY_DOWN:Vector2i.DOWN}
			var next: Vector2i = cursor+dirs[k]
			if next in piece.cells: cursor = next
			ui.queue_redraw()
		return true
	if k==KEY_X and not ui.game.rescues.is_empty() and mode<0:
		ui.end_run()
		return true
	var i := A.KEYS.find(k)
	if i>=0 and i<COUNT:
		if not echo: select(ui,i)
		return true
	if mode<0: return false
	if k in [KEY_1,KEY_2,KEY_3] and not echo: choose(ui,k-KEY_1)
	return true

func icon(ui,i: int,c: Vector2,tint: Color):
	if i==A.ROTATE:
		ui.draw_arc(c,14,-1.2,3.8,27,tint,4,true)
		ui.draw_colored_polygon(PackedVector2Array([c+Vector2(-13,-16),c+Vector2(-16,0),c+Vector2(-2,-9)]),tint)
	elif i==A.CUT:
		for s in [-1,1]:
			ui.draw_arc(c+Vector2(s*10,10),5,0,TAU,18,tint,3,true)
			ui.draw_line(c+Vector2(s*7,6),c+Vector2(-s*15,-14),tint,3,true)

	elif i==A.LIGHTNING:
		var points := PackedVector2Array()
		for p in [Vector2(2,-17),Vector2(-13,3),Vector2(-2,3),Vector2(-6,18),Vector2(14,-4),Vector2(3,-4),Vector2(10,-17)]: points.append(c+p)
		ui.draw_colored_polygon(points,tint)
	else:
		ui.draw_line(c+Vector2(-12,15),c+Vector2(5,-6),tint,6,true)
		ui.draw_line(c+Vector2(-7,-15),c+Vector2(16,3),tint,14,true)

func draw_target(ui):
	var region := Manager.area(mode,cursor,vertical)
	var tint: Color = A.TINT[mode]
	var count := Manager.victims(ui.game.board,region).size()
	var rect := Rect2(ui.origin+Vector2(region.position)*ui.unit,Vector2(region.size)*ui.unit)
	ui.draw_rect(rect,Color(tint,0.28))
	ui.draw_rect(rect,tint,false,4)
	ui.box(Rect2(ui.tray,Vector2(560 if ui.mobile else 486,156)),Color("101831"),tint,2,14)
	ui.label_at("%d BLOCKS" % count,ui.tray+Vector2(123,36),30,tint)
	if mode==A.LIGHTNING:
		ui.box(flip,Color("30395c"))
		ui.label_at("↔  ROW" if not vertical else "↕  COLUMN",flip.get_center(),26,tint)
	else: ui.label_at("HAMMER",flip.get_center(),24,tint)
	actions(ui,count>0 and (not ui.practice.saved or ui.practice.target_ok(self)))

func draw(ui):
	for i in COUNT:
		var rect := buttons[i]
		var active: bool = Manager.available(ui.game,i) and (not ui.practice.saved or ui.practice.lesson==i)
		var tint: Color = A.TINT[i] if active else Color("8291b3")
		ui.box(rect,tint.darkened(0.73) if i==mode else Color("111932"),tint if active else Color("324168"),3 if i==mode else 2,14)
		if flash[i]>0: ui.draw_rect(rect.grow(-6),Color(tint,flash[i]*0.55))
		var c := rect.get_center()
		icon(ui,i,c-Vector2(0,26),tint)
		ui.label_at(A.NAMES[i],c+Vector2(0,6),20,tint,ui.BODY,rect.size.x-8)
		ui.label_at(str(A.COST[i]),c+Vector2(0,31),23,ui.WHITE)
		if not ui.mobile: ui.label_at("QWER"[i],rect.position+Vector2(14,15),17,ui.MUTED)
	if mode<0:
		fx.draw(ui)
		if not ui.game.rescues.is_empty(): stand(ui)
		return
	if mode>=A.LIGHTNING:
		draw_target(ui)
		return
	if slot<0:
		for i in 3:
			if Manager.selectable(ui.game.hand[i],mode):
				ui.box(ui.slots[i],Color.TRANSPARENT,A.TINT[mode],3,16)
		ui.label_at("Select a piece  •  Tap again to cancel",ui.tray+Vector2(280 if ui.mobile else 243,340),21,ui.WHITE)
		return
	var piece: Piece = ui.game.hand[slot]
	var valid := Manager.Cut.apply(piece,removed)!=null
	ui.box(Rect2(center-Vector2.ONE*267,Vector2.ONE*534),Color("0c1229"),A.TINT[1],3,22)
	ui.label_at("CUT",center-Vector2(0,226),32,A.TINT[1],ui.title)
	ui.label_at("Remove one block" if valid or removed.is_empty() else "Keep the piece connected",center-Vector2(0,194),24)
	for p in piece.cells:
		var pos := edit_pos(piece,p)
		ui.block(pos,64,piece.color,0.3 if p in removed else 1.0)
		if cursor==p: ui.draw_rect(Rect2(pos-Vector2.ONE*31,Vector2.ONE*62),Color.WHITE,false,2)
		if p in removed:
			for s in [-1,1]: ui.draw_line(pos-Vector2(17,17*s),pos+Vector2(17,17*s),Color.WHITE,4,true)
	actions(ui,valid)

func stand(ui):
	ui.draw_rect(Rect2(ui.origin,Vector2.ONE*ui.unit*Balance.SIZE),Color(0,0,0.07,0.55))
	ui.box(Rect2(center-Vector2(240,110),Vector2(480,220)),Color("111932"),ui.GOLD,2,20)
	ui.label_at("LAST STAND",center-Vector2(0,64),35,ui.GOLD,ui.title)
	ui.label_at("No moves — use an ability",center-Vector2(0,13),29)
	ui.box(give_up,Color("30395c"))
	ui.label_at("END RUN  [X]" if not ui.mobile else "END RUN",give_up.get_center(),24)

func actions(ui,valid: bool):
	ui.box(back,Color("263558"))
	ui.box(ok,A.TINT[mode] if valid else Color("364262"))
	ui.label_at("CANCEL",back.get_center(),26)
	ui.label_at("CONFIRM",ok.get_center(),26,Color("090e20") if valid else ui.MUTED)
