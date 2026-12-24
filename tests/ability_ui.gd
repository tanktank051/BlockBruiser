extends SceneTree
var ui = preload("res://scenes/main/main.tscn").instantiate()
func _init(): run.call_deferred()
func tap(p: Vector2):
	ui.pointer(p,0,true,false)
	ui.pointer(p,0,false,true)
func run():
	ui.save.best=999999
	ui.save.sound=false
	root.add_child(ui)
	ui.game.energy.value=100
	var bar = ui.powers
	tap(bar.buttons[0].get_center())
	tap(ui.slots[0].get_center())
	assert(ui.game.hand[0].bounds==Vector2i(1,3))
	tap(bar.buttons[1].get_center())
	tap(ui.slots[0].get_center())
	await process_frame
	tap(bar.edit_pos(ui.game.hand[0],Vector2i(0,1)))
	tap(bar.ok.get_center())
	assert(ui.game.energy.value==80)
	tap(bar.back.get_center())
	assert(bar.mode==-1)
	bar.key(ui,KEY_W,false)
	bar.key(ui,KEY_1,false)
	bar.key(ui,KEY_SPACE,false)
	bar.key(ui,KEY_ENTER,false)
	assert(ui.game.energy.value==35 and ui.game.hand[0].count==2)
	ui.game.board.occupied[Vector2i.ZERO]=Color.RED
	ui.game.energy.value=80
	ui.pointer(bar.buttons[2].get_center(),-1,true,false)
	ui.pointer(ui.cell(Vector2i.ZERO),-1,true,false)
	ui.pointer(ui.cell(Vector2i.ZERO),-1,false,true)
	tap(bar.flip.get_center())
	assert(bar.vertical and ui.game.energy.value==80)
	tap(bar.ok.get_center())
	assert(ui.game.energy.value==5 and ui.game.board.occupied.is_empty())
	ui.game.board.occupied[Vector2i.ZERO]=Color.RED
	ui.game.energy.value=100
	bar.key(ui,KEY_R,false)
	tap(ui.cell(Vector2i.ZERO))
	tap(bar.ok.get_center())
	assert(ui.game.energy.value==0 and ui.game.board.occupied.is_empty())
	ui.restart()
	for x in 8:
		for y in 8:
			if x!=y and x!=0: ui.game.board.occupied[Vector2i(x,y)]=Color.RED
	ui.game.hand[1]=null
	ui.game.hand[2]=null
	ui.game.energy.value=20
	ui.game.evaluate()
	ui.update_actions()
	assert(ui.game.rescues==[0])
	await process_frame
	tap(bar.buttons[0].get_center())
	tap(ui.slots[0].get_center())
	assert(ui.game.can_continue() and ui.game.rescues.is_empty())
	ui.restart()
	assert(ui.game.energy.value==0 and not bar.fx.active())
	print("Ability UI OK")
	quit()
