extends "res://tests/suite_ui.gd"

const War=preload("res://jingzhou/war.gd")

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("zhijiang-ui-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	board.begin(1,false)
	var w=board.war
	w.s.owners[7]=2
	w.s.station[4]=5
	w.s.station[7]=6
	w.s.station[8]=7
	w.s.men[5]=430
	w.s.men[6]=160
	check(w.dispatch(2,7,6,8,340),"incoming fleet")
	board.resume_map(6)
	board.open_intel()
	board.select_front(6)
	board.port_plans=true
	await process_frame
	check(board.panel=="intel" and board.port_plans and board.paused,"port start paused")
	await click(1228,211)
	check(not board.port_plans and board.intel_site==6,"back to custom orders")
	await snap("port-intel")
	await click(1212,297)
	await snap("port-choices")
	check(board.panel=="intel" and board.port_plans,"open port response")
	await click(1226,523)
	check(board.panel=="" and not board.paused and board.following==2,"launch fleet")
	await key(KEY_SPACE)
	var fleet=w.s.armies.back()
	check(fleet.get("relay",false) and fleet.men==300 and w.travel_time(fleet)==95,"fast boats")
	check(w.valid_save(w.s) and w.count_sites==22,"port relief within Jingxiang")
	check(not FileAccess.file_exists(board.save_path),"no save overwritten")
	board.queue_free()
	await process_frame
	print("Harbour UI ",count," failed ",errors)
	quit(errors)
