extends RefCounted

const Config = preload("res://resources/balance/combo.gd")
var pop := 0.0
var warning := 0.0

func draw(ui, rect: Rect2):
	var state = ui.game.combo
	var preview: bool = ui.drag.valid and ui.drag.line_count>0
	var level: int = state.level
	var safe: int = state.safe
	var extra := ""
	if preview:
		var future: Dictionary = state.preview(ui.drag.line_count)
		level = future.level
		safe = future.safe
		extra = "+%d" % future.bonus
	var color: Color = Config.COLORS[level]
	var urgent: bool = level>0 and safe==0
	var edge: Color = ui.INVALID if urgent else color
	var base := rect.position
	var w := rect.size.x
	var mid := base+Vector2(0,rect.size.y/2-4)
	var pulse := 0.0
	if level == Config.MAX_LEVEL:
		pulse = 2.5*sin(ui.aura.phase*5)
	ui.box(rect,Color("101931"),edge.darkened(0.38) if level else Color("30416a"),2,14)
	if pop>0 or warning>0:
		ui.draw_rect(rect.grow(-5),Color(edge,0.16*maxf(pop,warning)))
	var text := "×%d" % Config.MULTIPLIERS[level] if level else "—"
	ui.label_at(text,mid+Vector2(50,0),int(33+pulse+pop*6),color,ui.title,78)
	ui.draw_line(mid+Vector2(97,-14),mid+Vector2(97,14),Color("354366"),2)
	var name: String = Config.NAMES[level]
	ui.label_at(name,mid+Vector2(188,0),25,color,ui.title,158)
	var status := "LAST CHANCE" if urgent else "SAFE MOVES"
	if preview: status = extra
	ui.label_at(status,mid+Vector2(w-140,0),26 if preview else 20,edge if urgent or preview else ui.MUTED,ui.BODY,108)
	for i in Config.SAFE_MOVES:
		var pos := mid+Vector2(w-26-i*30,0)
		var points := PackedVector2Array([pos+Vector2.UP*10,pos+Vector2.RIGHT*9,pos+Vector2.DOWN*10,pos+Vector2.LEFT*9,pos+Vector2.UP*10])
		if Config.SAFE_MOVES-1-i<safe: ui.draw_colored_polygon(points.slice(0,4),color)
		ui.draw_polyline(points,edge if Config.SAFE_MOVES-1-i<safe or urgent else Color("485778"),2,true)
	var part := (w-34)/Config.MAX_LEVEL
	for i in Config.MAX_LEVEL:
		var pos := base+Vector2(18+part*i,rect.size.y-12)
		ui.draw_line(pos,pos+Vector2(part-5,0),color if i<level else Color("293659"),5,true)
