extends "res://tests/skirmish_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-hero-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await key(KEY_B)
	var f=board.combat
	var stage=f.stage
	var general=stage.legion.riders[0]
	await key(KEY_H)
	await key(KEY_Z)
	stage.update(1.0)
	check(stage.detail and stage.tracking,"inspect commander")
	await snap("guan-detail")
	stage.turn=2.34
	stage.update(1.0)
	await snap("guan-front")
	await key(KEY_Z)
	stage.update(1)
	check(stage.portrait and not stage.detail,"return to full rider")
	await snap("guan-stand")
	var mat=general.sprite.material_override
	for moment in [0.55,1.15,2.5,3.64,4.6]:
		f.sim.advance(moment-f.sim.clock)
		stage.update(1)
		var pose=mat.get_shader_parameter("rider_pose")
		check(general.sprite.mesh is QuadMesh and general.sprite.visible,"single mounted sprite")
		check(is_equal_approx(pose.w,general.stride),"gallop follows model travel")
		check(mat.get_shader_parameter("kit")==5,"correct hero sheet")
		if moment>3.5:
			check(stage.lens.position.x< -1.35,"tower cannot sit between camera and rider")
			check(absf(general.position.z)<2.65,"mounted file aligns with door opening")
		await snap("guan-%d"%roundi(moment*100))
	await key(KEY_Z)
	stage.update(1)
	await snap("guan-gate")
	await key(KEY_F)
	check(not stage.tracking and not stage.detail,"clear detail")
	f.sim.advance(1.5)
	f.sim.cast(0,1)
	f.sim.advance(0.47)
	await key(KEY_G)
	await key(KEY_G)
	stage.update(1)
	await snap("guan-cast")
	f.sim.advance(5)
	stage.update(1)
	check(f.sim.gate.hp==0,"door opens")
	check(absf(general.position.z)<2.65 and stage.lens.position.x<general.position.x,"follow through arch")
	await snap("guan-open")
	f.sim.advance(4.3)
	stage.update(1)
	await snap("guan-past")
	await key(KEY_Z)
	stage.update(1)
	check(stage.lens.position.x>general.position.x,"detail returns to face")
	await snap("guan-after")
	var defender=stage.legion.riders[1]
	check(general.visible and not defender.visible and not defender.staff.visible,"clear sightline in the arch")
	await key(KEY_F)
	stage.update(1)
	check(defender.visible and defender.staff.visible,"restore rider and standard for wide shot")
	await key(KEY_H)
	await key(KEY_B)
	var defense=board.combat.stage
	await key(KEY_Z)
	defense.update(1)
	check(defense.detail and defense.legion.riders[1].officer==6,"inspect defending commander")
	await key(KEY_G)
	check(defense.tracking and not defense.detail,"follow defender")
	await key(KEY_ESCAPE)
	check(not FileAccess.file_exists(board.save_path),"inspection does not save a campaign")
	board.queue_free()
	await process_frame
	await process_frame
	print("Rider ",count," checks, ",errors," errors")
	quit(errors)
