extends SceneTree

var checks := 0
var failures := 0
func check(ok: bool, msg: String):
	checks += 1
	if not ok:
		failures += 1
		printerr(msg)

func _init():
	var g := GameManager.new()
	g.restart()
	var dot := g.generator.pool[0]
	var square := g.hand[2]
	var b := BoardModel.new()
	for pos in [Vector2i.ZERO,Vector2i(6,0),Vector2i(0,6),Vector2i(6,6)]:
		check(not b.place(square,pos).is_empty(),"corner")
	check(b.place(square,Vector2i(7,3)).is_empty(),"bounds")
	check(b.place(dot,Vector2i.ZERO).is_empty() and b.occupied.size()==16,"overlap")
	for mask in [1,2,3]:
		b.occupied.clear()
		for i in range(1,8):
			if mask & 1: b.occupied[Vector2i(i,0)] = Color.RED
			if mask & 2: b.occupied[Vector2i(0,i)] = Color.RED
		var r := b.place(dot,Vector2i.ZERO)
		check(r.count == (2 if mask==3 else 1) and b.occupied.is_empty(),"lines")
		if mask==3: check(r.cells.size()==15,"union")
	for i in range(2,8):
		for axis in [Vector2i.RIGHT,Vector2i.DOWN]:
			g.board.occupied[axis*i] = Color.RED
	var preview := PieceController.new()
	preview.begin(2,-2,g)
	preview.at = Vector2i.ZERO
	preview.update(g.board)
	check(preview.clear.size()==15 and g.board.occupied.size()==12,"preview")
	preview.reset()
	check(preview.slot == -1,"cancel")
	g.play(2,Vector2i.ZERO)
	check(g.score.value==204,"score")
	g.play(0,Vector2i(3,3))
	check(g.hand.count(null)==2,"order")
	check(g.play(1,Vector2i(0,4)).refill and not g.hand.has(null),"deal")
	b.occupied.clear()
	for i in 12: b.occupied[Vector2i(i%6,i/6)] = Color.WHITE
	check(b.place(square,Vector2i(6,0)).count==2 and b.occupied.is_empty(),"double")
	for x in 8:
		for y in 8:
			if x != y: b.occupied[Vector2i(x,y)] = Color.WHITE
	b.occupied.erase(Vector2i(0,1))
	var corner := g.generator.pool.filter(func(piece): return piece.id=="corner0")[0] as Piece
	check(b.has_move([corner]),"unique corner")
	b.occupied[Vector2i(0,1)] = Color.WHITE
	check(not b.has_move([square,null]) and b.has_move([square,dot]),"blocked")
	g.restart()
	g.board = b
	g.hand = [dot,square,square]
	g.board.occupied.erase(Vector2i(0,1))
	g.play(0,Vector2i(0,1))
	check(g.over,"loss")
	for i in 20:
		g.restart()
		check(g.score.value==0 and not g.over and g.board.occupied.is_empty(),"restart")
	var a := PieceGenerator.new(13)
	var c := PieceGenerator.new(13)
	for i in 500:
		var hand := a.deal()
		var twin := c.deal()
		for j in 3: check(hand[j].id==twin[j].id,"seed")
		check(hand[0].id!=hand[1].id or hand[1].id!=hand[2].id,"triple")
	print(checks," checks, ",failures," failures, ",a.pool.size()," shapes")
	quit(int(failures>0))
