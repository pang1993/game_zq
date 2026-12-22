extends "res://tests/jingzhou_ui.gd"

const War=preload("res://jingzhou/war.gd")

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("zhijiang-ui-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await key(KEY_2)
	board.open_port_trial()
	var w=board.war
	await process_frame
	check(board.panel=="intel" and board.port_plans and board.paused and w.s.tick==310,"port start paused")
	await click(1228,211)
	check(not board.port_plans and board.intel_site==6,"back to custom orders")
	await snap("port-intel")
	await click(1212,297)
	await snap("port-choices")
	check(board.panel=="intel" and board.port_plans,"open port response")
	await click(1226,523)
	check(board.panel=="" and not board.paused and board.following==4,"launch fleet")
	await key(KEY_SPACE)
	var fleet=w.s.armies.back()
	check(fleet.get("relay",false) and fleet.men==300 and w.travel_time(fleet)==95,"fast boats")
	board.begin(1)
	w=board.war
	await key(KEY_L)
	await click(173,316)
	var g=board.grain_board
	check(g.origin==5 and g.at==6,"select port from Yiling")
	await click(1177,442)
	await snap("port-shipping")
	check(g.escort,"escort enabled")
	await click(995,748)
	await key(KEY_SPACE)
	check(w.s.armies.size()==1 and w.s.armies.front().get("escort",false),"escort order")
	w.advance(15*War.TICK)
	board.update_world(0)
	await key(KEY_L)
	await click(964,120)
	await snap("port-tracking")
	check(g.selected==1 and g.watching,"escort tracked")
	await key(KEY_L)
	board.begin(1)
	w=board.war
	w.s.owners[8]=1
	w.s.station[10]=7
	w.s.station[11]=7
	w.s.station[5]=8
	w.dispatch(2,7,6,8,340)
	board.update_world(0)
	await key(KEY_J)
	await click(1212,297)
	await snap("port-joint")
	await click(1225,658)
	check(w.s.armies.size()==3 and board.following==2,"two columns from a single decision")
	board.begin(1)
	w=board.war
	w.dispatch(2,8,6,10,150)
	board.update_world(0)
	await key(KEY_J)
	await click(1132,211)
	check(board.panel=="order" and board.chosen_site==6 and board.destination==8,"road counterattack still available")
	check(not FileAccess.file_exists(board.save_path),"no save overwritten")
	board.queue_free()
	await process_frame
	print("Harbour UI ",count," failed ",errors)
	quit(errors)
