extends "res://jingzhou/board.gd"

func _ready():
	super()
	get_tree().auto_accept_quit=false
	var args=OS.get_cmdline_user_args()
	if "--atlas" in args:
		open_tour()
		for arg in args:
			if arg.begins_with("--site="):
				focus_name(arg.trim_prefix("--site="))

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if panel in ["lords","tour","end"]:
			get_tree().quit()
		else:
			confirm_leave(true)
