extends "res://tests/suite_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("realm-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await snap("26-home")
	await click(448,632)
	await snap("26-start")
	check(board.world_board.wide and board.panel=="sandbox","default wide campaign")
	await click(988,762)
	await click(263,375)
	await snap("26-map")
	var w=board.war
	check(w.wide and w.s.ambition and w.s.player==0 and board.SITES.size()==64,"start in Chengdu")
	if not w.wide:
		quit(1)
		return
	check(board.marker_rects.size()==64,"visible labels "+str(board.marker_rects.size()))
	for i in board.marker_rects:
		for j in i:
			if j in board.marker_rects:check(not board.marker_rects[i].intersects(board.marker_rects[j]),"label collision %d %d"%[i,j])
	await tap(45)
	check(board.opened and board.chosen_site==45,"Chengdu commands")
	await snap("26-chengdu")
	await key(KEY_ESCAPE)
	await key(KEY_G)
	board.overview.lookup.text="长沙"
	await process_frame
	check(board.overview.results(board)[0].site==22,"find Changsha")
	await click(410,333)
	check(board.panel=="" and board.chosen_site==22,"jump to southern city")
	await snap("26-south")
	await key(KEY_ESCAPE)
	await key(KEY_O)
	check(board.panel=="world" and board.overview.cells.size()==64,"all regions accounted for")
	await snap("26-world")
	await key(KEY_ESCAPE)
	for i in [45,37,51,47,31,27]:
		board.zoom_to(i)
		await board.view.fly.finished
		check(board.view.eye.distance_to(board.view.region.centers[i])<.1,"camera arrival")
		await snap("26-site"+str(i))
	board.save_game(true)
	await process_frame
	check(board.panel=="lords" and board.SITES.size()==22,"back to chapter map")
	board.command.refresh(board)
	check(board.command.slots[0].ok and not board.view.region.wide,"preview without replacing scene")
	board.restore_game()
	await process_frame
	check(board.war.wide and board.war.routes==board.life.routes and board.war.s==w.s,"restore wide world")
	board.choose_lord()
	board.begin(0)
	await process_frame
	check(board.war.count_heroes==60 and board.SITES.size()==22,"regional game after restore")
	DirAccess.remove_absolute(board.save_path)
	print("Realm UI ",count," failed ",errors)
	quit(errors)
