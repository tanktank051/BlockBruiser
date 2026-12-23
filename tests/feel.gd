extends SceneTree

var failures := 0
var checks := 0
func check(ok: bool, label: String):
	checks += 1
	if not ok:
		printerr(label)
		failures += 1

func _init():
	run.call_deferred()

func run():
	var ui = preload("res://scenes/main/main.tscn").instantiate()
	ui.save.best = 9999999
	ui.save.sound = false
	root.add_child(ui)
	ui.set_process(false)
	var d: PieceController = ui.drag
	var slot: Vector2 = ui.slots[2].get_center()
	ui.pointer(slot,0,true,false)
	ui.pointer(slot+Vector2(3,0),0,false,true)
	check(ui.game.board.occupied.is_empty(),"tap")
	ui.pointer(slot,1,true,false)
	ui.pointer(ui.slots[0].get_center(),2,true,false)
	check(d.slot == 2 and d.owner == 1,"touch owner")
	var pos: Vector2 = ui.origin+Vector2(1,2+Balance.TOUCH_LIFT)*ui.unit
	ui.pointer(pos,1,false,false)
	check(d.valid and d.at == Vector2i.ZERO,"touch lift")
	ui.pointer(pos+Vector2.RIGHT*ui.unit*0.56,1,false,false)
	check(d.at.x == 0,"dead band")
	ui.pointer(pos+Vector2.RIGHT*ui.unit*0.61,1,false,false)
	check(d.at.x == 1 and d.target(ui.origin,ui.unit).distance_to(d.grid_center(ui.origin,ui.unit)) < ui.unit*0.25,"magnet")
	ui.pointer(pos,1,false,true)
	check(ui.game.score.value==4,"touch placed")
	for fps in [30,60,120,170]:
		d.reset()
		d.begin(0,PieceController.MOUSE,ui.game)
		d.animate(Vector2.ZERO,76,1.0/fps)
		d.animate(Vector2(160,0),76,1.0/fps)
		check(d.tilt>0 and d.lag.x<0,"rightward impulse")
		for i in fps*2: d.animate(Vector2(160,0),76,1.0/fps)
		check(absf(d.tilt)<0.001 and d.lag.length()<0.001,"spring settles")
		d.animate(Vector2.ZERO,76,1.0/fps)
		check(d.tilt<0,"leftward impulse")
	for lines in [1,2,3]:
		ui.restart()
		for y in range(3,3+lines):
			for x in 7: ui.game.board.occupied[Vector2i(x,y)] = Balance.COLORS[(x+y)%6]
		for piece in ui.game.generator.pool:
			if piece.id == "three1": ui.game.hand[0] = piece.copy()
		ui.pick(0,PieceController.KEYBOARD)
		d.at = Vector2i(7,3)
		d.update(ui.game.board)
		check(d.clear.size()==8*lines,"preview")
		ui.drop()
		ui._process(0.04)
		check(ui.game.score.value==100*lines+3 and ui.effects[0].count==lines,"bonus")
		check((ui.shake.length()>0)==(lines>1) and ui.shake.length()<=6,"shake")
		await process_frame
		ui._process(0.31)
		check(ui.shake==Vector2.ZERO and ui.effects.size()==1,"popup")
		ui._process(0.5)
		check(ui.effects.is_empty(),"cleanup")
	print(checks," motion checks, ",failures," failures")
	quit(int(failures>0))
