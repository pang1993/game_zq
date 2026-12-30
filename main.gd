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
	elif "--jingxiang" in args:
		switch_story(Scenarios.NORTH)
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
	elif "--counter" in args:
		open_counter()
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

# Real campaign, preset orders only. No manual slot is touched.
func open_counter():
	begin(1,false)
	war.s.campaign.level=1
	war.build(8,War.Works.WALL,2)
	war.dispatch(1,5,8,4,290,20)
	war.advance(113*War.TICK)
	if not war.pending.has("wall"):
		resume_map(8)
		return
	var plan=War.Siege.new(war.pending)
	plan.select(true,true)
	war.complete_battle(war.strategic_result(plan))
	war.dispatch(2,7,8,8,160)
	resume_map(8)
	if panel=="":
		command.open(self,0,8)

# Advance a fresh campaign to the first attack on Zhijiang. The player
# can continue the real war, including the earlier battle at Nanjin.
func open_port_trial():
	begin(1,false)
	war.s.campaign.level=1
	while war.s.tick<2*War.DAY and not war.pending and not war.s.outcome:
		war.step()
		if war.threats().any(func(a):return a.at==War.Harbour.SITE):
			break
	resume_map(War.Harbour.SITE)
	if panel=="" and War.Harbour.options(war,war.s.player):
		open_intel()
		select_front(War.Harbour.SITE)
		port_plans=true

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
		if panel in ["lords","chapters","tour","end"]:
			shutdown()
		else:
			confirm_leave(true)
