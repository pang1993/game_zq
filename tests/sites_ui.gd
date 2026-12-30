extends "res://tests/suite_ui.gd"

# Capture exactly what the player sees after C, with labels hidden.
func run():
	board=load("res://main.tscn").instantiate()
	root.add_child(board)
	await process_frame
	await key(KEY_P)
	await key(KEY_H)
	board.light_preset=2
	var v=board.view
	var sheet=Image.create(1440,300*ceili(board.SITES.size()/3.),false,Image.FORMAT_RGB8)
	for i in board.SITES.size():
		board.zoom_to(i)
		v.fly.custom_step(1.)
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		check(v.screen(i).distance_to(Vector2(720,450))<55,"centre "+board.SITES[i][0])
		var locals=board.life.walkers[i]
		check(locals.node.visible and locals.guards.all(func(m):return m.mesh is QuadMesh and m.is_visible_in_tree()),"pixel sentries "+str(i))
		check(board.life.quay.cinema.visible and board.life.quay.blend>.95,"close grading "+str(i))
		var frame=root.get_texture().get_image()
		frame.convert(Image.FORMAT_RGB8)
		var base=OS.get_temp_dir().path_join("jingzhou-site-")
		check(frame.save_png(base+str(i)+".png")==OK,"capture "+str(i))
		frame.resize(480,300,Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(frame,Rect2i(0,0,480,300),Vector2i(i%3*480,i/3*300))
	var path=OS.get_temp_dir().path_join("jingzhou-sites.png")
	check(sheet.save_png(path)==OK,"save site overview")
	board.begin(2)
	board.war.dispatch(2,13,14,8,150)
	board.war.advance(45*board.War.TICK)
	board.update_world(0)
	check(board.life.units[1].men.all(func(m):return m.mesh is QuadMesh and m.visible),"marching army")
	check(board.life.farmers.all(func(m):return m.mesh is QuadMesh),"farmers")
	board.follow(1)
	board.pins=false
	await snap("road-pixels")
	print("Sites ",path," ",count," failed ",errors)
	board.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(errors)
