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
	assert(ui.game.energy.value==85)
	tap(bar.back.get_center())
	assert(bar.mode==-1)
	bar.key(ui,KEY_W,false)
	bar.key(ui,KEY_1,false)
	bar.key(ui,KEY_SPACE,false)
	bar.key(ui,KEY_ENTER,false)
	assert(ui.game.energy.value==55 and ui.game.hand[0].count==2)
	print("Ability UI OK")
	quit()
