extends SceneTree
const Manager = preload("res://scripts/abilities/ability_manager.gd")
func _init():
	var g := GameManager.new()
	g.restart()
	assert(Manager.use(g,0,0,[]).is_empty())
	g.energy.value = 100
	assert(Manager.use(g,0,2,[]).is_empty())
	assert(Manager.use(g,1,1,[Vector2i(1,0)]).is_empty())
	assert(g.energy.value==100)
	assert(Manager.use(g,0,0,[]).size()>0)
	assert(g.hand[0].bounds==Vector2i(1,3))
	assert(Manager.use(g,1,1,[Vector2i.ZERO,Vector2i(1,0)]).is_empty())
	assert(Manager.use(g,1,1,[Vector2i.ZERO]).size()>0)
	assert(g.hand[1].bounds==Vector2i(4,1) and g.hand[1].cells.has(Vector2i.ZERO))
	assert(g.energy.value==35 and g.stats.used==2)
	print("Shapes OK")
	quit()
