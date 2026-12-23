class_name PlatformBridge
extends RefCounted

var active := false
func initialize(): pass
func is_platform_available() -> bool: return false
func gameplay_start():
	if not active:
		active = true
func gameplay_stop():
	if active:
		active = false
func happy_time(): pass
