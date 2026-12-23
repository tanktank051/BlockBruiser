extends Node2D

const Config = preload("res://resources/balance/combo.gd")
var level := 0
var tint := Color.WHITE
var power := 0.0
var phase := 0.0
var size := 0.0
var background: ShaderMaterial

func reset():
	level = 0
	power = 0
	phase = 0
	background.set_shader_parameter("strength",0.0)
	queue_redraw()

func advance(dt: float, next: int):
	if next == 0 and power == 0: return
	if next:
		tint = Config.COLORS[next]
	level = next
	phase += dt
	power = move_toward(power,float(level)/Config.MAX_LEVEL,dt*(5 if level else 2))
	background.set_shader_parameter("accent",Vector3(tint.r,tint.g,tint.b))
	background.set_shader_parameter("strength",power)
	background.set_shader_parameter("phase",phase)
	queue_redraw()

func _draw():
	if power <= 0.0: return
	var pulse := 0.5+0.5*sin(phase*4)
	var intensity := power*(0.78+0.22*pulse if power>0.45 else 1.0)
	var a := Vector2(-13,-13)
	var b := Vector2(size+13,-13)
	var c := Vector2(size+13,size+13)
	var d := Vector2(-13,size+13)
	var path := PackedVector2Array([a+Vector2(14,0),b-Vector2(14,0),b+Vector2(0,14),c-Vector2(0,14),c-Vector2(14,0),d+Vector2(14,0),d-Vector2(0,14),a+Vector2(0,14),a+Vector2(14,0)])
	for width in [35,21,11,4]:
		draw_polyline(path,Color(tint,intensity*(0.8 if width==4 else 0.115)),width,true)
	if power < 0.64: return
	for i in 4:
		var start := path[i*2]
		var end := path[i*2+1]
		for j in 12:
			var u := fposmod(phase*(0.52+power*0.32)-j*0.018,1.0)
			var col := tint.lerp(Color("9945ff"),j/12.0).lightened(0.82-j*0.065)
			draw_line(start.lerp(end,u),start.lerp(end,minf(1,u+0.019)),Color(col,(1-j/12.0)*intensity),5,true)
