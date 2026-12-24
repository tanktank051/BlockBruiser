extends SceneTree
const M = preload("res://scripts/abilities/ability_manager.gd")
func _init():
	var g := GameManager.new()
	g.restart()
	var square := g.hand[2]
	var line := g.hand[0]
	for x in 8:
		for y in 8:
			if x!=y: g.board.occupied[Vector2i(x,y)] = Color.RED
	g.hand = [square,null,null]
	g.energy.value=20
	g.evaluate()
	assert(g.over and g.rescues.is_empty())
	g.energy.value=50
	g.evaluate()
	assert(g.over)
	g.energy.value=100
	g.evaluate()
	assert(not g.over and 3 in g.rescues)
	assert(not M.strike(g,3,Vector2i.ONE,false).is_empty())
	assert(g.rescues.is_empty() and g.can_continue())
	g.board.occupied.clear()
	for x in 8:
		for y in 8:
			if x!=y and x!=0: g.board.occupied[Vector2i(x,y)] = Color.RED
	g.hand = [line,null,null]
	g.energy.value=20
	g.evaluate()
	assert(g.rescues==[0])
	M.use(g,0,0,[])
	assert(g.can_continue() and g.rescues.is_empty())
	g.hand = [line,null,null]
	g.energy.value=75
	g.evaluate()
	assert(1 in g.rescues and 2 in g.rescues)
	g.surrender()
	assert(g.over)
	g.revive()
	assert(g.energy.value==75 and not g.over)
	print("Last stand OK")
	quit()
