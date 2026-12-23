extends "res://tests/jingzhou_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("works-ui-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await create_timer(0.35).timeout
	await key(KEY_3)
	# The flag and nearby houses must not move when a town changes.
	var town=board.view.towns[7]
	var flag=town.model.get_child(0)
	var original=town.model.mesh
	var detail=town.detail.mesh
	board.war.s.cities[7].levels=[2,2,2,2]
	board.paint_flags()
	check(town.levels==[2,2,2,2] and town.model.mesh!=original and town.model.get_child(0)==flag,"refresh town without replacing banner")
	check(town.detail.mesh!=detail and town.detail.mesh.get_faces().size()>detail.get_faces().size(),"upgraded towers gain matching details")
	detail=town.detail.mesh
	var finished=town.model.mesh
	board.paint_flags()
	check(town.model.mesh==finished and town.detail.mesh==detail,"unchanged town reuses mesh")
	await key(KEY_I)
	await snap("prosperity")
	await key(KEY_ESCAPE)
	board.begin(2)
	check(town.levels==[0,0,0,0],"clear upgrades for new game")
	await process_frame
	await tap(7)
	await action(104,242)
	await action(70,360)
	check(board.panel=="city" and board.council.at==7,"detailed construction")
	await snap("council")
	await click(905,470)
	check(board.council.selected==2,"select barracks")
	await click(1106,773)
	check(board.war.s.cities[7].kind==2 and board.war.s.money[7]==80,"order and cost")
	await click(855,280)
	check(board.council.selected==2 and board.war.s.money[7]==80,"cannot queue")
	await click(1048,106)
	check(board.council.at==8,"switch cities")
	await key(KEY_I)
	check(board.panel=="" and board.chosen_site==8 and board.view.distance==286.0,"restore camera")
	board.war.advance(90.5*board.war.TICK)
	board.paused=false
	await key(KEY_I)
	var tick=board.war.s.tick
	await click(946,107)
	await snap("building")
	check(board.war.s.tick==tick and board.council.at==7,"paused during construction review")
	await key(KEY_ESCAPE)
	board.paused=true
	board.save_game()
	board.restore_game()
	check(board.war.s.cities[7].kind==2,"restore construction")
	DirAccess.remove_absolute(board.save_path)
	board.war.advance(150*board.war.TICK,true)
	check(board.war.levy(7)[0]==70 and board.war.s.tick==278,"complete and warn")
	await key(KEY_J)
	await click(1126,215)
	check(board.panel=="city" and board.council.at==8 and board.council.selected==3,"open defenses from intel")
	await click(492,767)
	check(board.war.s.men[8]==280 and board.war.defense(8)==329,"recruit from council")
	await snap("fortify")
	await click(1144,767)
	check(board.war.s.cities[8].due==378 and board.war.s.money[8]==10,"pay wall once")
	await key(KEY_ESCAPE)
	check(board.panel=="intel" and board.intel_site==8,"return to alert")
	await key(KEY_ESCAPE)
	board.war.advance(85*board.war.TICK)
	await snap("progress")
	await key(KEY_I)
	await click(1042,111)
	await snap("wall")
	await key(KEY_ESCAPE)
	board.set_rate(1)
	for k in 15: board.update_world(board.war.TICK)
	board.paused=true
	check(board.view.towns[8].levels[3]==1,"visible towers on completion")
	check(board.war.defense(8)==378,"stronger defense")
	await key(KEY_I)
	await snap("built")
	await key(KEY_ESCAPE)
	board.set_rate(4)
	for k in 16:
		if board.combat!=null: break
		board.update_world(0.25)
	check(board.panel=="battle" and board.combat.sim.clash.power==[354,378],"wall affects real deployment")
	await snap("fortress")
	print("Works UI ",count," failed ",errors)
	quit(errors)
