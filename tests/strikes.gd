extends SceneTree
const M = preload("res://scripts/abilities/ability_manager.gd")
func _init():
	var g := GameManager.new()
	g.restart()
	g.energy.value=100
	g.combo.advance(1)
	for x in 5:
		for y in 4: g.board.occupied[Vector2i(x,y)] = Color.RED
	assert(M.strike(g,2,Vector2i(7,7),false).is_empty())
	assert(M.strike(g,3,Vector2i(-1,0),false).is_empty())
	assert(M.strike(g,2,Vector2i.ZERO,true).cells.size()==4)
	assert(M.strike(g,3,Vector2i.ZERO,false).is_empty())
	assert(g.energy.value==25 and M.strike(g,2,Vector2i.ZERO,false).is_empty())
	g.energy.value=75
	assert(M.strike(g,2,Vector2i.ZERO,false).cells.size()==4)
	g.energy.value=100
	assert(M.strike(g,3,Vector2i(2,2),false).cells.size()==9)
	assert(g.energy.value==0 and g.stats.destroyed==17 and g.stats.used==3)
	assert(g.combo.level==1 and g.combo.safe==2 and g.score.value==0 and g.stats.earned==0)
	assert(M.Hammer.area(Vector2i(7,7))==Rect2i(5,5,3,3))
	print("Strikes OK")
	quit()
