extends RefCounted

const Rules = preload("res://resources/balance/energy.gd")
const MINT := Color("00ffa3")
var shown := 0.0
var age := 0.0
var sparks := []

func update(dt: float, value: int):
	age += dt
	shown = move_toward(shown,value,dt*140)
	for i in range(sparks.size()-1,-1,-1):
		sparks[i].time += dt
		if sparks[i].time>=0.84: sparks.remove_at(i)

func add(cells: Dictionary, amount: int):
	if amount>0: sparks.append({"points":cells.keys().slice(0,10),"amount":amount,"time":0.0})

func draw(ui, pos: Vector2, width: float):
	var value: int = ui.game.energy.value
	var fill := MINT.lerp(Color.WHITE,0.28+0.2*sin(age*6)) if value==Rules.CAP else MINT
	ui.label_at("ENERGY",pos+Vector2(41,0),23,fill)
	ui.label_at("%d / %d" % [value,Rules.CAP],pos+Vector2(width-48,0),23)
	var bar := Rect2(pos+Vector2(96,-7),Vector2(width-204,14))
	ui.box(bar,Color("1c2948"),Color("334363"),1,6)
	if shown>0:
		var len := bar.size.x*shown/Rules.CAP
		ui.draw_rect(Rect2(bar.position,Vector2(len,14)),fill)
		ui.draw_rect(Rect2(bar.position,Vector2(len,3)),Color(1,1,1,0.55))
	for fx in sparks:
		var end := bar.get_center()
		for i in fx.points.size():
			var t := clampf((fx.time-i*0.021)/0.48,0,1)
			var p: Vector2 = ui.cell(fx.points[i]).lerp(end,t)-Vector2(0,95*sin(t*PI))
			if t>0 and t<1:
				ui.draw_circle(p,12,Color(MINT,0.28))
				ui.draw_circle(p,5,MINT)
				ui.draw_circle(p,2,Color.WHITE)
		ui.label_at("+%d" % fx.amount,end-Vector2(0,18+fx.time*28),28,Color(MINT,1-smoothstep(0.55,0.84,fx.time)))
