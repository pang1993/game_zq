extends "res://tests/jingzhou_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("style-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await create_timer(.95).timeout
	await snap("v19-home")
	await click(602,42)
	await snap("v19-set")
	check(board.opening.controls,"settings opened")
	await key(KEY_F9)
	check(board.Mix.reduced,"simplified motion")
	var prefs=board.Mix.preferences_path
	board.Mix.reduced=false
	board.Mix.load_options(prefs)
	check(board.Mix.reduced and not FileAccess.file_exists(board.save_path),"separate display preferences")
	await key(KEY_F9)
	await key(KEY_F10)
	check(not board.Mix.cinema,"effects off")
	await key(KEY_F10)
	await key(KEY_F7)
	check(not board.Mix.ambience and not board.field_sound.air_player.playing,"mute ambient")
	await key(KEY_F7)
	await key(KEY_F8)
	await key(KEY_F8)
	check(not board.Mix.enabled,"mute all")
	await key(KEY_F8)
	check(board.Mix.enabled and not board.Mix.soft,"restore sound")
	await key(KEY_ESCAPE)
	await key(KEY_TAB)
	await create_timer(1.65).timeout
	await snap("v19-north")
	await click(199,794)
	await snap("v19-map")
	check(board.panel=="" and board.war.s.player==0,"choose Liu")
	await tap(12)
	await snap("v19-city")
	await key(KEY_ESCAPE)
	await key(KEY_Y)
	await snap("v19-ledger")
	await key(KEY_ESCAPE)
	board.switch_story(board.Scenarios.CLASSIC)
	board.begin(1)
	var w=board.war
	w.Logistics.send(w,1,4,6,40)
	w.advance(18*w.TICK)
	board.update_world(0)
	var node=board.life.units[1].ships[0]
	board.view.eye=Vector2(node.position.x,node.position.z)
	board.view.distance=12.
	board.view.pitch=deg_to_rad(28.)
	board.view.update_lens()
	board.pins=false
	await create_timer(.55).timeout
	await snap("v19-boat")
	board.pins=true
	board.choose_lord()
	await key(KEY_W)
	var fight=board.combat
	check(not board.field_sound.air_player.playing and not board.veil.visible,"no map audio or overlay in combat")
	while fight.clock_ui<.45:await process_frame
	RenderingServer.force_draw()
	await process_frame
	await snap("v19-water")
	var enemy=1-fight.sim.player
	var point=fight.project(fight.stage.point(enemy,0,0))
	await click(point.x,point.y-25)
	check(fight.sim.focus[fight.sim.player]==0,"click ship to focus")
	await key(KEY_SPACE)
	await key(KEY_F)
	while fight.sim.tick<24:await process_frame
	await key(KEY_SPACE)
	check(fight.sounds.frozen and fight.phase=="paused","battle audio paused")
	await key(KEY_SPACE)
	check(not fight.sounds.frozen and fight.sounds.air_player.playing,"battle audio resumed")
	await snap("v19-fire")
	check(board.combat.sounds.fired.fire==1,"fire sound")
	DirAccess.remove_absolute(prefs)
	board.queue_free()
	await process_frame
	await create_timer(.15).timeout
	print("Art UI ",count," failed ",errors)
	quit(errors)
