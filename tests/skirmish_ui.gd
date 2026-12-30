extends "res://tests/suite_ui.gd"

func enter():
	for i in 200:
		if board.panel=="battle":
			break
		board.update_world(0.15)
	check(board.panel=="battle","field opens")
	await process_frame
	await process_frame

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-screen-"+str(Time.get_ticks_usec())+".dat")
	root.add_child(board)
	await process_frame
	board.begin(2,false)
	var w=board.war
	w.drill_at(8)
	w.dispatch(1,5,8,4,300,10)
	w.dispatch(2,8,5,10,210)
	board.paused=false
	await enter()
	await snap("road-battle")
	check(board.combat.sim.player==1 and w.pending.kind==3,"defender on left")
	await key(KEY_SPACE)
	await key(KEY_W)
	await key(KEY_R)
	await key(KEY_SPACE)
	board.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await snap("battle-close")
	check(board.panel=="confirm" and not board.combat.visible,"prevent accidental exit")
	await key(KEY_ESCAPE)
	check(board.panel=="battle" and board.combat.visible and board.combat.phase=="paused","resume tactics after dismissing close")
	await click(1320,794)
	check(board.combat.phase=="retreat","confirm retreat")
	await key(KEY_ESCAPE)
	check(board.combat.phase=="paused","cancel retreat")
	await click(1320,794)
	await click(849,521)
	check(board.combat.phase=="report" and w.s.station[10]==8,"retreat report")
	await key(KEY_SPACE)
	check(board.paused and w.s.armies.size()==1 and w.s.armies[0].side==1,"winner still on road")
	board.paused=false
	await enter()
	check(w.pending.at==8 and board.combat.sim.player==1,"defense of Dangyang")
	await snap("city-battle")
	await click(1340,795)
	check(board.combat.phase=="report" and w.s.owners[8]==1,"fast-result defense")
	await key(KEY_ENTER)
	check(board.panel=="" and board.combat==null,"return after quick result")
	board.begin(2,false)
	board.war.s.men[10]=350
	board.war.dispatch(2,10,20,11,300)
	board.paused=false
	await enter()
	await snap("port-battle")
	check(board.war.pending.kind==2,"port scene")
	for forest in board.combat.stage.terrain.forest.boughs:
		var bank=0
		var dry=true
		for i in forest.multimesh.instance_count:
			var trunk=forest.multimesh.get_instance_transform(i).origin
			if trunk.z< -18:
				bank+=1
				dry=dry and trunk.z<=-42 and trunk.y>0.0
		check(bank>0 and dry,"far bank trunks are above the waterline")
	await key(KEY_ENTER)
	await key(KEY_E)
	await key(KEY_TAB)
	await create_timer(1.6).timeout
	await key(KEY_SPACE)
	await snap("port-engage")
	var saved=board.war.pending.duplicate(true)
	check(board.war.save(board.save_path),"save current contact")
	var path=board.save_path
	board.queue_free()
	await process_frame
	board=load("res://main.tscn").instantiate()
	board.save_path=path
	root.add_child(board)
	await process_frame
	await process_frame
	await click(1042,41)
	check(board.panel=="battle" and board.combat.phase=="deploy" and board.war.pending==saved,"reload battle from start")
	await click(1342,793)
	await key(KEY_SPACE)
	check(board.war.s.owners[20]==2 and board.war.s.station[11]==20,"return from port")
	DirAccess.remove_absolute(board.save_path)
	print("Combat UI ",count," failed ",errors)
	quit(errors)
