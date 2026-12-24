extends RefCounted

var active := false
var age := 0.0
var note := ""
var remaining := 0.0
var goal := Vector2i.ZERO
var slot := -1

func begin(ui):
	active = not ui.save.introduced
	age = 0
	remaining = 0
	note = ""
	find_target(ui.game)

# Both opening bars can go first. Only suggest a finish if it actually fits.
func find_target(game: GameManager):
	slot = -1
	if not active or game.tray_index!=0: return
	if game.hand[0] and game.hand[1]:
		for y in [5,4,3,6,2,7,1,0]:
			if game.board.fits(game.hand[0],Vector2i(0,y)) and game.board.fits(game.hand[1],Vector2i(3,y)):
				slot = 0
				goal = Vector2i(0,y)
				return
	for i in 2:
		var piece := game.hand[i]
		if not piece: continue
		for p in game.board.occupied:
			for x in [0,Balance.SIZE-piece.count]:
				var at := Vector2i(x,p.y)
				if not game.board.fits(piece,at): continue
				var extra := {}
				for offset in piece.cells: extra[at+offset] = true
				if game.board.lines(extra).count:
					slot = i
					goal = at
					return

func placed(ui,result: Dictionary):
	if ui.save.introduced: return
	if result.count>0:
		ui.save.introduced = true
		ui.save.persist()
		if not active: return
		active = false
		note = "+%d energy! Clear again to build a combo." % result.energy
		remaining = 5.0
	elif active and ui.game.tray_index>0:
		active = false
		note = "Fill a row or column to earn energy."
		remaining = 5.0
	find_target(ui.game)

func advance(ui,dt: float):
	if not active and remaining<=0: return
	age += dt
	remaining = maxf(0,remaining-dt)
	if active and (age>=25 or ui.game.stats.used>0):
		active = false
	ui.queue_redraw()

func draw(ui):
	if ui.game.over or ui.game.paused or ui.powers.mode>=0 or not ui.game.rescues.is_empty(): return
	var footer: Vector2 = ui.tray+Vector2(280 if ui.mobile else 243,343)
	if remaining>0 and ui.drag.slot<0:
		ui.label_at(note,footer,24,ui.C,ui.BODY,480)
	if not active: return
	var pulse := 0.5+0.5*sin(age*4)
	var both: bool = ui.game.hand[0]!=null and ui.game.hand[1]!=null
	var index := slot
	var start := goal
	if both and ui.drag.slot==1:
		index = 1
		start.x = 3
	if index>=0 and ui.drag.slot in [-1,index]:
		var piece: Piece = ui.game.hand[index]
		if ui.drag.slot<0:
			ui.box(ui.slots[index],Color.TRANSPARENT,Color(piece.color,0.5+0.5*pulse),3,16)
		for offset in piece.cells:
			var size: Vector2 = Vector2.ONE*(ui.unit-10)
			var r := Rect2(ui.cell(start+offset)-size/2,size)
			ui.box(r,Color(piece.color,0.08+0.09*pulse),Color(piece.color,0.45+0.4*pulse),3,9)
	if ui.drag.slot>=0: return
	if age<4.5 and ui.game.board.occupied.is_empty():
		var right: Vector2 = ui.watcher.position-Vector2(ui.watcher.radius*0.68,0)
		var bubble := Rect2(right-Vector2(328,50),Vector2(310,100))
		ui.box(bubble,Color("101e39"),ui.C,2,20)
		ui.draw_colored_polygon(PackedVector2Array([right,right+Vector2(-19,-12),right+Vector2(-19,12)]),ui.C)
		ui.label_at("Hi, I'm Bru!",bubble.get_center()-Vector2(0,19),29,ui.C,ui.title)
		ui.label_at("Let's fill a row together.",bubble.get_center()+Vector2(0,20),26)
	var text := "Fill a row or column to earn energy."
	if slot>=0:
		text = "Drag the two bars into one row." if both else "Fit the other bar into the gap."
	ui.label_at(text,footer,25,ui.WHITE)
