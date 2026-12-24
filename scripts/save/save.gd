class_name SaveManager
extends RefCounted

const PATH := "user://bruiser.json"
var best := 0
var sound := true
var introduced := false
var practice_seen := false

func _init():
	if FileAccess.file_exists(PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if data is Dictionary and data.get("version") == 1:
			if typeof(data.get("best")) in [TYPE_FLOAT,TYPE_INT]:
				best = maxi(0,int(data.best))
			if data.get("sound") is bool:
				sound = data.sound
			introduced = data.get("introduced",false)==true
			practice_seen = data.get("practice_seen",false)==true

func persist():
	var file := FileAccess.open(PATH,FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"version":1,"best":best,"sound":sound,"introduced":introduced,"practice_seen":practice_seen}))
