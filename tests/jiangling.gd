extends "res://tests/jingzhou_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-quay-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	var v=board.view
	var q=board.life.quay
	check(not q.visible and not q.cinema.visible,"overview skips waterfront")
	var original_range=v.light.directional_shadow_max_distance
	await key(KEY_P)
	await key(KEY_H)
	await key(KEY_Z)
	await v.fly.finished
	await snap("town-quay")
	check(board.chosen_site==7 and q.visible and q.cinema.visible,"quay focus")
	check(v.light.directional_shadow_max_distance<original_range and v.light.directional_shadow_max_distance>v.distance,"near shadow range contains quay")
	check(q.footing.multimesh==q.people and q.footing.is_visible_in_tree(),"shadows follow the exact sprite instances")
	check(not q.mist.visible and not q.halos.visible,"day clears mist and halos")
	check(q.count==16 and q.produce.visible,"market and farmers visible")
	var grass=q.reeds.multimesh
	var clear=grass.instance_count>0
	for i in grass.instance_count:
		var root_pos=grass.get_instance_transform(i).origin
		var world=q.transform*root_pos
		clear=clear and (root_pos.x<=-.55 or root_pos.x>=5.99)
		clear=clear and absf(root_pos.y+.026-q.ground(root_pos.x,root_pos.z))<.001
		clear=clear and q.region.water_distance(Vector2(world.x,world.z))>=2.05
	check(clear,"reeds follow dry bank outside moorings")
	check(v.region.masonry.get_shader_parameter("night")<.01,"daytime windows")
	var dry=true
	for i in q.count:
		var p=q.people.get_instance_transform(i).origin
		dry=dry and p.y+.01>=q.ground(p.x,p.z) and p.y>.05
	check(dry,"pedestrians and cart above bank or deck")
	var moored=true
	for vertex in q.hull.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var p=q.hull.transform*vertex
		moored=moored and q.ground(p.x,p.z)<.05
	check(moored,"sailboat clears the shore")
	var position=q.people.get_instance_transform(1).origin
	await create_timer(.32).timeout
	check(q.people.get_instance_transform(1).origin!=position,"porter walks")
	await key(KEY_C)
	await v.fly.finished
	await snap("town-city")
	check(v.screen(7).distance_to(Vector2(720,450))<35,"city remains centred")
	await key(KEY_H)
	await snap("town-label")
	await click(659,42)
	check(board.light_preset==1 and q.mist.visible,"tour lighting button selects dawn")
	var old_clock=board.life.clock
	await key(KEY_T)
	check(board.light_preset==2 and not q.mist.visible and board.life.clock>old_clock,"fixed daylight keeps animation running")
	await key(KEY_T)
	check(board.light_preset==3 and q.produce.visible,"sunset market")
	await key(KEY_T)
	check(board.light_preset==4 and q.halos.visible and not q.produce.visible,"night in tour")
	await key(KEY_T)
	check(board.light_preset==0 and q.produce.visible,"resume automatic daylight")
	await key(KEY_H)
	await key(KEY_Z)
	await v.fly.finished
	board.set_process(false)
	board.life.update(0,6.75,[])
	board.queue_redraw()
	await snap("town-dawn")
	check(q.mist.visible and q.mist.material_override.get_shader_parameter("density")>.9,"dawn mist")
	check((q.mist.layers & v.reflection.camera.cull_mask)==0 and (q.footing.layers & v.reflection.camera.cull_mask)==0,"no screen effects in reflected view")
	board.life.update(0,17.65,[])
	board.queue_redraw()
	await snap("town-sunset")
	board.life.update(0,19.,[])
	board.queue_redraw()
	await snap("town-dusk")
	board.life.update(0,22.,[])
	board.queue_redraw()
	await snap("town-night")
	check(not q.mist.visible and q.halos.visible and q.halos.multimesh.instance_count==10,"night halos at ten lanterns")
	check(q.footing.multimesh.visible_instance_count==0,"no floating shadows after closing time")
	var angle=v.yaw
	v.yaw+=PI
	v.update_lens()
	board.life.update(0,22.,[])
	await snap("town-reverse")
	v.yaw=angle
	v.update_lens()
	check(q.count==0 and not q.produce.visible,"market closed at night")
	check(v.region.masonry.get_shader_parameter("night")>.99,"lit paper windows")
	board.set_process(true)
	await key(KEY_F)
	check(not q.visible and not q.cinema.visible,"overview restored")
	check(not q.mist.visible and not q.halos.visible and v.light.directional_shadow_max_distance==original_range,"restore overview lighting")
	check(v.region.earth.get_shader_parameter("quay_focus")==0.,"restore river material")
	await key(KEY_ESCAPE)
	await key(KEY_1)
	await key(KEY_Z)
	await v.fly.finished
	await snap("town-campaign")
	check(board.paused and board.chosen_site==7,"campaign paused")
	await key(KEY_T)
	check(board.light_preset==0 and board.paused,"tour lighting unavailable in campaign")
	var at=q.people.get_instance_transform(1).origin
	await create_timer(.26).timeout
	check(at==q.people.get_instance_transform(1).origin,"pause holds street movement")
	check(not FileAccess.file_exists(board.save_path),"no save changes")
	board.queue_free()
	await process_frame
	await process_frame
	print("Jiangling ",count," checks, ",errors," errors")
	quit(errors)
