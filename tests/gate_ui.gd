extends "res://tests/skirmish_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("jz-gate-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await key(KEY_B)
	var f=board.combat
	var g=f.sim.gate
	var door=f.stage.barrier
	check(g.hp==100 and door.leaves.size()==2,"closed gate")
	await snap("gate-deploy")
	await key(KEY_SPACE)
	await key(KEY_SPACE)
	f.sim.advance(5.0-f.sim.clock)
	f.stage.update(1)
	await key(KEY_2)
	check(g.hp<100 and g.hp>0 and f.sim.replacements(1)>0,"ram and casualties")
	await snap("gate-hit")
	await key(KEY_C)
	f.stage.update(1)
	await key(KEY_H)
	await snap("gate-close")
	await key(KEY_H)
	await key(KEY_F)
	var reserves=f.sim.reserve_count(0)
	await key(KEY_V)
	check(f.sim.reserve_count(0)<reserves and f.sim.replacements(1)==0,"V rotates one line")
	f.sim.advance(6.1-f.sim.clock)
	await key(KEY_T)
	while g.hp and not f.sim.result:
		f.sim.step()
	f.sim.advance(0.38)
	f.stage.update(1)
	check(not g.hp and absf(door.leaves[0].rotation.y)>0.5,"hinges open")
	check(door.debris.any(func(bit):return bit.visible),"gate splinters")
	await snap("gate-breach")
	f.sim.advance(80)
	await key(KEY_SPACE)
	check(f.phase=="report" and g.committed[0]>0,"record reserves")
	await snap("gate-report")
	await key(KEY_B)
	f=board.combat
	await snap("gate-defense")
	await click(1342,793)
	check(f.phase=="report" and f.sim.player==1,"defender quick result")
	check(f.sim.gate.hp==f.instant.gate_hp and f.sim.clock>0,"quick report reflects gate")
	await snap("gate-fast")
	await key(KEY_SPACE)
	check(not FileAccess.file_exists(board.save_path),"no campaign changes")
	print("Gate UI ",count," failed ",errors)
	board.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit(errors)
