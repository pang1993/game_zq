extends "res://tests/jingzhou_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("refine-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await key(KEY_P)
	await key(KEY_H)
	await key(KEY_Z)
	await board.view.fly.finished
	var fair=board.life.quay.fair
	check(fair.festoons.size()==12,"market lamps")
	var phase=fair.festoons[0].rotation.z
	await key(KEY_F6)
	await key(KEY_F6)
	await key(KEY_F6)
	await create_timer(1.6).timeout
	await snap("rain19")
	check(board.climate.rain>.8 and board.field_sound.air_key=="rain","weather and ambience")
	check(phase!=fair.festoons[0].rotation.z,"lantern movement")
	await key(KEY_F7)
	check(not board.field_sound.air_player.playing,"mute storm")
	await key(KEY_F7)
	await key(KEY_F6)
	await key(KEY_ESCAPE)
	board.switch_story(board.Scenarios.NORTH)
	board.begin(2)
	var w=board.war
	var snapshot=w.s.duplicate(true)
	board.pins=false
	var v=board.view
	var sheet=Image.create(1440,1350,false,Image.FORMAT_RGB8)
	# Use the same destination, heading and lens as pressing C. Skip travel
	# time between sites, and capture the two extra states in the final row.
	for i in 24:
		var site=i if i<22 else (7 if i==22 else 8)
		var model=v.sites[site]
		check(model.mesh.get_surface_count()>0 and model.get_aabb().size.y>.4,"model "+str(site))
		v.focus(site,i==22)
		v.fly.custom_step(1.)
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		if i in [12,6,4,8,22]:await snap("spot19-"+str(i))
		check(board.life.walkers[site].node.visible,"close detail "+str(site))
		var frame=root.get_texture().get_image()
		frame.convert(Image.FORMAT_RGB8)
		frame.resize(360,225,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(frame,Rect2i(0,0,360,225),Vector2i(i%4*360,i/4*225))
	check(w.s==snapshot,"visuals do not advance paused campaign")
	w.s.campaign.damage=52
	board.update_world(0)
	check(board.life.damage_root.visible and not board.life.scaffolding.visible,"damaged gate")
	w.s.campaign.due=w.s.tick+40
	board.update_world(0)
	check(board.life.scaffolding.visible,"scaffold")
	await snap("repair19")
	var repair=root.get_texture().get_image()
	repair.convert(Image.FORMAT_RGB8)
	repair.resize(360,225,Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(repair,Rect2i(0,0,360,225),Vector2i(1080,1125))
	check(sheet.save_png("/private/tmp/jz-atlas19.png")==OK,"restoration contact sheet")
	w.s.campaign.damage=0
	w.s.campaign.due=0
	board.update_world(0)
	check(not board.life.damage_root.visible,"gate repaired")
	board.choose_lord()
	await key(KEY_X)
	await click(1187,786)
	check(board.clock_ui-board.issued_at<1.,"orders stamped")
	await key(KEY_X)
	board.war.advance(300*board.war.TICK)
	board.begin_combat()
	var fight=board.combat
	var actor=fight.stage.legion.riders[fight.sim.player]
	var material=actor.sprite.material_override
	check(material.get_shader_parameter("captain")==actor.officer,"identity")
	var atlas=material.get_shader_parameter("sheet").get_image()
	for h in 20:
		if h in [0,6]:continue
		for f in 14:
			check(atlas.get_pixel(f*128+49,h*104+45).a>.5,"mounted frame %d/%d"%[h,f])
	await key(KEY_Z)
	await key(KEY_H)
	fight.stage.update(1.)
	await create_timer(.6).timeout
	await snap("captain19")
	await key(KEY_H)
	fight.fast()
	await create_timer(.5).timeout
	await snap("report19")
	await key(KEY_ENTER)
	board.choose_lord()
	await key(KEY_W)
	fight=board.combat
	var ship=fight.stage.vessels[0][0]
	var hull=fight.sim.hulls[0][0]
	var clean=ship.get_child(0).texture
	hull.hp=10
	fight.stage.update(.1)
	check(ship.get_meta("damage")==2 and ship.get_child(0).texture!=clean,"torn canvas")
	hull.hp=hull.maxhp
	fight.stage.update(.1)
	check(ship.get_child(0).texture==clean,"restored hull")
	check(not FileAccess.file_exists(board.save_path),"no changes to manual slot")
	DirAccess.remove_absolute(board.Mix.preferences_path)
	board.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("Refinement UI ",count," failed ",errors)
	quit(errors)
