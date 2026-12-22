extends "res://tests/jingzhou_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("corps-ui-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await create_timer(0.38).timeout
	await key(KEY_U)
	check(board.panel=="formation" and board.formation.draft.size()==3 and board.war.s.money[7]==80,"preset uses local recruitment")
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
	board.begin(2)
	w=board.war
	check(w.hire(7,16,2),"recruit third officer")
	await process_frame
	await process_frame
	await click(1231,790)
	await click(board.choice_rects[6].get_center().x,840)
	check(board.panel=="order","choose port")
	await click(610,150)
	check(board.panel=="formation","formation screen")
	await click(411,589)
	await click(600,587)
	await click(862,418)
	await snap("v07-formation")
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
	board.set_rate(4)
	for i in 64:
		if board.panel=="battle":break
		board.update_world(0.25)
	check(board.panel=="battle","real campaign combat")
	if board.combat:
		var sim=board.combat.sim
		check(sim.waves.size()==1 and board.combat.stage.legion.deputies.size()==1,"deputy rider and reinforcement")
		await snap("v07-battle")
		await key(KEY_SPACE)
		sim.advance(3.1)
		await process_frame
		await snap("v07-joined")
		check(sim.joined==1,"reserve entered")
		sim.advance(76)
		await process_frame
		await process_frame
		check(w.valid_save(w.s) and not w.pending,"settled all units")
		await key(KEY_SPACE)
	board.begin(1)
	await process_frame
	await process_frame
	await click(1200,790)
	await click(board.choice_rects[4].get_center().x,840)
	await click(614,720)
	check(board.panel=="target" and board.paused and board.chosen_site==5,"continuous targeting")
	await click(board.choice_rects[6].get_center().x,840)
	await click(614,720)
	check(board.war.s.tick==80 and board.war.s.armies.size()==2,"two independent commands")
	await key(KEY_U)
	await click(952,725)
	check(board.formation.changing,"choose new route")
	await click(740,401)
	check(board.war.s.armies[0].path[-1]!=4 and board.war.valid_save(board.war.s),"redirect first march")
	print("Corps UI ",count," failed ",errors)
	quit(errors)
