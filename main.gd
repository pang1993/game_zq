extends "res://jingzhou/map_orders.gd"

func _ready():
	super()
	get_tree().auto_accept_quit=false
	var args=OS.get_cmdline_user_args()
	if "--operations" in args:
		operations.open(self)
	elif "--front" in args:
		front_trial()
	elif "--story" in args:
		story_trial()
	elif "--naval" in args:
		river_trial()
	elif "--hd2d" in args:
		practice()
		combat.follow_hero()
		combat.stage.update(1)
		combat.hud=false
	elif "--tactics" in args:
		tactics_start()
	elif "--economy" in args:
		economy_start()
	elif "--officers" in args:
		careers_start()
	elif "--corps" in args:
		corps_start()
	elif "--dangyang" in args:
		practice(0,true)
	elif "--jiangling" in args:
		open_tour()
		waterfront()
		pins=false
	elif "--atlas" in args:
		open_tour()
		for arg in args:
			if arg.begins_with("--site="):
				focus_name(arg.trim_prefix("--site="))

func _exit_tree():
	# Shared across battles, released before the rendering server shuts down.
	var art=preload("res://skirmish/armour.gd")
	art.finish=null
	art.Patterns.textures.clear()

var fingers={}

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed:fingers[event.index]=event.position
		else:fingers.erase(event.index)
	elif event is InputEventScreenDrag and event.index in fingers:
		if fingers.size()==2 and panel in ["","target","tour","battle"]:
			var other=fingers.values()[1 if fingers.keys()[0]==event.index else 0]
			var old_span=other.distance_to(fingers[event.index])
			var span=other.distance_to(event.position)
			if minf(old_span,span)>12.0:
				var factor=clampf(old_span/span,.7,1.4)
				if panel!="battle":
					dragging=0
					following=-1
					view.zoom(factor,(other+event.position)*.5)
				elif combat and combat.phase in ["deploy","running","paused"]:
					if combat.stage.has_method("zoom"):
						if not combat.desk.visible and not combat.planning:
							combat.stage.zoom(factor)
							combat.dirty=true
					elif absf(span-old_span)>2:
						combat.stage.near=span>old_span
		fingers[event.index]=event.position
	super(event)

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()
		dragging=0
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		var key=InputEventKey.new()
		key.keycode=KEY_ESCAPE
		key.pressed=true
		get_viewport().push_input(key,true)
		key.pressed=false
		get_viewport().push_input(key,true)
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if panel in ["lords","chapters","sandbox","tour","end"]:
			shutdown()
		else:
			confirm_leave(true)
