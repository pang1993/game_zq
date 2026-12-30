extends "res://tests/jingzhou_ui.gd"

func pinch():
	var previous=board.view.distance
	for i in 2:
		var touch=InputEventScreenTouch.new()
		touch.index=i
		touch.pressed=true
		touch.position=Vector2(620+200*i,450)
		root.push_input(touch,true)
	var drag=InputEventScreenDrag.new()
	drag.index=1
	drag.position=Vector2(920,450)
	root.push_input(drag,true)
	check(board.view.distance<previous and board.dragging==0,"pinch zoom")
	for i in 2:
		var up=InputEventScreenTouch.new()
		up.index=i
		up.pressed=false
		root.push_input(up,true)
	check(board.fingers.is_empty(),"release touches")

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("operations-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await click(430,45)
	check(board.panel=="chapters","enter chapters")
	await snap("v20-chapters")
	await click(710,310)
	check(board.operations.chapter==1 and board.operations.lord==1,"recommended fleet")
	await click(1031,604)
	check(board.operations.lord==2,"override lord")
	await key(KEY_ESCAPE)
	await key(KEY_S)
	await click(1090,728)
	var w=board.war
	check(board.panel=="operations" and w.s.player==0 and not w.known(13),"fog of war")
	await snap("v20-council")
	await click(1230,602)
	check(w.known(13) and w.s.grain[12]==222,"scout")
	await click(1052,117)
	await snap("v20-reports")
	await key(KEY_S)
	check(board.panel=="" and board.paused,"back to map")
	await snap("v20-map")
	pinch()
	await click(1232,846)
	await click(1160,761)
	check(board.opened and board.chosen_site==13 and board.page=="attack","attack from council")
	await snap("v20-attack")
	await key(KEY_S)
	await click(445,368)
	await click(1270,479)
	check(board.operations.at==12 and board.operations.kind==4,"choose own ambush")
	await key(KEY_S)
	board.save_game()
	board.choose_lord()
	board.restore_game()
	check(board.war.known(13) and board.war.s.operations.chapter==0,"reopen")
	w=board.war
	await key(KEY_S)
	await click(550,727)
	check(board.panel=="intel","advice shortcut")
	await key(KEY_ESCAPE)
	await key(KEY_S)
	await click(526,343)
	await click(1182,763)
	await click(board.card.position.x+512,board.card.position.y+82)
	check(board.panel=="order" and board.destination==13 and board.chosen_site==12,"select Xiangyang")
	if board.panel=="order":
		await click(680,409)
		await click(639,719)
		check(w.s.armies.size()==1 and board.paused,"dispatch from council")
		for battle in 2:
			w.advance(110*w.TICK)
			check(not w.pending.is_empty(),"direct attack and counter")
			if w.pending:
				board.begin_combat()
				await process_frame
				await process_frame
				await click(1344,795)
				await key(KEY_ENTER)
		w.advance(201*w.TICK)
		board.paused=false
		board.update_world(.20)
		check(board.panel=="operations" and board.operations.journal and w.s.operations.result==1,"show victory")
		await create_timer(1.1).timeout
		await snap("v20-victory")
		await key(KEY_ESCAPE)
		check(board.panel=="" and board.paused and not w.s.outcome,"continue world")
	DirAccess.remove_absolute(board.save_path)
	board.queue_free()
	await process_frame
	print("Operations UI ",count," failed ",errors)
	quit(errors)
