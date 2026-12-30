extends "res://tests/suite_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("corps-ui-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await create_timer(0.38).timeout
	await key(KEY_U)
	check(board.panel=="formation" and board.formation.draft.size()==3 and board.war.s.money[12]==11,"preset uses local recruitment")
	board.choose_lord()
	await process_frame
	await key(KEY_1)
	var w=board.war
	board.choose(2)
	await key(KEY_I)
	check(board.council.at==2,"direct port management")
	await snap("v07-port")
	await click(866,580)
	await click(1145,767)
	check(w.facility(2).kind==4,"start dock")
	await click(715,107)
	check(board.council.at==0,"switch to pass")
	await snap("v07-pass")
	await key(KEY_ESCAPE)
	board.choose_lord()
	await process_frame
	await key(KEY_U)
	w=board.war
	check(board.panel=="formation" and board.destination==13,"three officers on the Han crossing")
	await snap("formation-jingxiang")
	await click(1107,770)
	check(board.formation.units.size()==3,"three officers")
	await snap("v07-order")
	await click(618,720)
	check(board.paused and w.s.armies.size()==1 and w.s.tick==80,"paused order")
	await key(KEY_U)
	check(board.panel=="armies","army list")
	await click(1211,443)
	check(w.s.armies.size()==2,"split")
	await snap("v07-armies")
	await click(731,724)
	check(w.s.armies.size()==1 and w.s.armies[0].units.size()==3,"recombine")
	await click(1210,540)
	check(w.s.armies.size()==2,"detach strategist")
	await key(KEY_ESCAPE)

	check(w.valid_save(w.s),"split force can be saved")
	board.choose_lord()
	await process_frame
	await key(KEY_Y)
	check(board.panel=="ledger" and board.ledger.h==0,"Guan Yu at Xiangyang")
	board.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("Corps UI ",count," failed ",errors)
	quit(errors)
