extends "res://tests/skirmish_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-sound-"+str(Time.get_ticks_usec())+".dat")
	root.add_child(board)
	await process_frame
	board.begin(0,false)
	board.war.drill_at(4)
	board.war.dispatch(0,3,4,0,410)
	board.paused=false
	await enter()
	var f=board.combat
	for line in f.stage.legion.groups:
		check(line.all(func(batch):return batch.mesh is QuadMesh),"entire formation uses sprite sheets")
	var field=f.stage
	var legion=field.legion
	var fx=legion.effects
	var mix=f.sounds
	var models=0
	for n in legion.counts:
		models+=n
	check(models>252 and models<=432,"increased visible ranks")
	check(legion.riders[0].officer==0 and legion.riders[1].officer==6,"mounted commanders")
	check(legion.riders[0].flag.text=="关" and legion.riders[1].flag.text=="程","personal banners")
	check(legion.riders[0].sprite.mesh is QuadMesh and fx.fires.size()==2,"animated horses and braziers")
	check(f.hud and f.hits.size()>10,"battle HUD defaults on")
	var scenery=field.terrain.forest
	check(scenery.boughs.size()==2 and scenery.population>500,"mixed forest")
	check(scenery.patches==scenery.weeds.multimesh.instance_count and scenery.patches>1000,"instanced grass")
	for id in ["alluvium","leaf","needle"]:
		var pattern=field.Patterns.texture(id)
		check(pattern.get_width()>=512 and pattern.get_image().has_mipmaps(),"mipmaps "+id)
	for group in scenery.boughs:
		var aligned=true
		var clear=true
		for j in group.multimesh.instance_count:
			var p=group.multimesh.get_instance_transform(j).origin
			var below=field.terrain.floor_at(p.x,p.z)-p.y
			aligned=aligned and below>0 and below<1.0
			clear=clear and (absf(p.x)>23.0 or p.z< -26)
		check(aligned,"trees meet the mountain mesh")
		check(clear,"troops and gate stay clear of trees")
	await snap("review")
	await key(KEY_G)
	field.update(1.0)
	await snap("general")
	check(field.tracking and field.distance<14,"track commander")
	check(field.lens.unproject_position(legion.riders[0].global_position+Vector3.UP*2).distance_to(Vector2(720,450))<160,"camera framing")
	await key(KEY_H)
	check(not f.hud and f.hits.is_empty(),"cinematic mode")
	var initial=legion.riders[0].stride
	var before=legion.riders[0].position
	await key(KEY_SPACE)
	await key(KEY_R)
	var peak=-120.0
	while f.sim.clock<2.1:
		await process_frame
		peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(0,0))
	await key(KEY_SPACE)
	check(f.phase=="paused" and mix.frozen,"pause sound and motion")
	check(legion.riders[0].stride!=initial and legion.riders[0].position.x>before.x,"ride with advancing center")
	check(legion.riders[0].sprite.material_override.get_shader_parameter("rider_pose").x>0.8,"mounted animation")
	check(fx.cloud.visible_instance_count>14,"dust on march")
	await snap("ride")
	var frozen_position=legion.riders[0].position
	await key(KEY_G)
	field.update(1.0)
	check(field.portrait and field.tracking and field.distance<7 and field.angle<9,"low angle close-up")
	check(legion.riders[0].position.is_equal_approx(frozen_position) and mix.frozen,"switch paused lens without changing the simulation")
	await snap("portrait")
	field.zoom(0.2)
	check(is_equal_approx(field.distance,5.6),"clamp close zoom")
	await key(KEY_G)
	field.update(1.0)
	check(field.tracking and not field.portrait and field.distance>10,"restore tracking shot")
	await key(KEY_H)
	await click(960,858)
	check(not mix.enabled and not mix.players.any(func(v):return v.playing),"stop and mute")
	await key(KEY_M)
	check(mix.enabled,"restore audio")
	await key(KEY_F)
	check(not field.near and not field.tracking and f.hud,"return to overview")
	await key(KEY_SPACE)
	var saw_arrow=false
	var saw_spark=false
	while f.sim.clock<5.8:
		await process_frame
		saw_arrow=saw_arrow or legion.arrows.visible_instance_count>=21
		saw_spark=saw_spark or fx.sparks.visible_instance_count>0
		peak=maxf(peak,AudioServer.get_bus_peak_volume_left_db(0,0))
	await key(KEY_SPACE)
	check(saw_arrow and saw_spark,"arrow volleys and metal sparks")
	check(legion.fallen[0].visible_instance_count+legion.fallen[1].visible_instance_count>0,"casualty animation")
	print("Mix peak ",peak," dB   Sounds ",mix.fired)
	for effect in mix.KEYS:
		check(mix.samples[effect]!=null and mix.samples[effect].get_length()>0.25 and mix.fired[effect]>0,"cue "+effect)
	check(peak> -80 and peak<0.0,"game mixer output")
	await key(KEY_G)
	await key(KEY_H)
	field.update(1)
	await snap("generals")
	await key(KEY_ESCAPE)
	check(f.hud and f.phase=="paused","escape restores controls")
	await key(KEY_SPACE)
	f.sim.advance(80)
	await process_frame
	await process_frame
	check(f.phase=="report" and board.war.s.owners[4]==0,"result committed")
	await key(KEY_SPACE)
	check(board.panel=="" and board.combat==null,"leave battle")
	# No officer is available after the defending general has left the pass.
	board.begin(0,false)
	board.war.drill_at(4)
	board.war.dispatch(1,4,5,6,0)
	board.war.dispatch(0,3,4,1,240)
	board.paused=false
	await enter()
	f=board.combat
	check(f.stage.legion.riders[1]==null,"unled garrison")
	check(f.stage.legion.riders[0].officer==1,"different equipment and commander")
	f.fast()
	await key(KEY_SPACE)
	check(board.panel=="" and board.war.s.station[1]==4,"resolve without defensive leader")
	for h in board.War.HERO.size():
		var officer=preload("res://skirmish/rider.gd").new()
		board.view.world.add_child(officer)
		officer.setup(h,h/4 if h<board.War.People.RETAINERS else h%3,true,board.life.pixels)
		check(officer.sprite.mesh is QuadMesh and officer.get_child_count()==1 and officer.flag.text.begins_with(board.War.HERO[h].name.left(1)),"officer "+str(h))
		officer.staff.queue_free()
		officer.queue_free()
	print("Legion UI ",models," models, ",errors," failed, checks ",self.count)
	quit(errors)
