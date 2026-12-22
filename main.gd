extends "res://jingzhou/board.gd"

func _ready():
	super()
	get_tree().auto_accept_quit=false
	var args=OS.get_cmdline_user_args()
	if "--hd2d" in args:
		practice()
		combat.follow_hero()
		combat.stage.update(1)
		combat.hud=false
	elif "--dangyang" in args:
		practice(0,true)
	elif "--zhijiang" in args:
		open_port_trial()
	elif "--jiangling" in args:
		open_tour()
		waterfront()
		pins=false
	elif "--atlas" in args:
		open_tour()
		for arg in args:
			if arg.begins_with("--site="):
				focus_name(arg.trim_prefix("--site="))

# Advance a fresh campaign to the first attack on Zhijiang. The player
# can continue the real war, including the earlier battle at Nanjin.
func open_port_trial():
	begin(1)
	while war.s.tick<2*War.DAY and not war.pending and not war.s.outcome:
		war.step()
		if war.threats().any(func(a):return a.at==War.Harbour.SITE):
			break
	resume_map(War.Harbour.SITE)
	if panel=="" and War.Harbour.options(war,war.s.player):
		open_intel()
		select_front(War.Harbour.SITE)
		port_plans=true

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if panel in ["lords","tour","end"]:
			get_tree().quit()
		else:
			confirm_leave(true)
