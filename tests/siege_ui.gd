extends "res://tests/suite_ui.gd"

func run():
	board=load("res://main.tscn").instantiate()
	board.save_path=OS.get_temp_dir().path_join("dangyang-%d.dat"%Time.get_ticks_usec())
	root.add_child(board)
	await process_frame
	await click(1183,211)
	await click(1110,383)
	var c=board.combat
	var shared_sky=c.stage.lens.environment.sky
	check(board.drilling and c.sim.siege and c.sim.player==0,"exercise starts as attacker")
	await snap("siege-direct")
	await click(210,157)
	check(c.sim.siege.ram and c.instant.breached==18,"wait for ram")
	await click(439,159)
	check(c.sim.siege.repair and c.instant.breached==20,"both sides rehearse")
	await snap("siege-orders")
	check(c.stage.legion.groups[1][1].mesh is QuadMesh,"siege uses pixel infantry")
	await key(KEY_SPACE)
	c.phase="paused"
	c.sim.advance(14.2-c.sim.clock)
	c.dirty=true
	await snap("siege-ram")
	check(c.sim.siege.repaired and c.stage.barrier.ram.visible,"impact and repairs")
	await click(210,157)
	check(c.sim.siege.ram and c.sim.siege.hp==120,"orders locked")
	c.sim.advance(62)
	c.finish()
	await snap("siege-manual")
	check(c.sim.result.breached==20 and c.sim.result.siege_loss==c.instant.siege_loss,"same attrition")
	await key(KEY_B)
	c=board.combat
	check(c.stage.lens.environment.sky==shared_sky,"same sky on restart")
	shared_sky=null
	check(c.sim.player==1 and not c.sim.siege.ram and not c.sim.siege.repair,"reverse sides")
	await click(449,155)
	await snap("siege-defense")
	await click(1335,794)
	await snap("siege-report")
	check(c.phase=="report" and c.sim.result.repaired and c.sim.result.winner==1,"repair reverses outcome")
	await click(450,646)
	check(board.combat.sim.siege and board.combat.sim.player==1,"repeat as defender")
	await key(KEY_ESCAPE)
	check(board.panel=="lords" and not FileAccess.file_exists(board.save_path),"return without save")
	board.begin(1,false)
	var w=board.war
	w.drill_at(8)
	board.choose(5)
	board.prepare(8)
	await snap("siege-march")
	await key(KEY_ESCAPE)
	w.build(8,w.Works.WALL,2)
	w.dispatch(1,5,8,4,290,20)
	w.advance(113*w.TICK)
	board.resume_map(8)
	c=board.combat
	await snap("siege-real")
	await click(449,155)
	check(c.sim.siege.repair,"cannot override opponent")
	await click(213,153)
	var stock=w.s.grain[8]
	await click(1335,794)
	check(w.s.grain[8]==stock-20 and w.s.men[8]==c.instant.left[0],"quick report settles grain and men")
	await key(KEY_SPACE)
	check(board.panel=="" and board.paused,"campaign resumes after siege")
	board.queue_free()
	await process_frame
	await process_frame
	var art=preload("res://skirmish/armour.gd")
	check(art.finish==null and art.Patterns.textures.is_empty(),"release shared textures on exit")
	print("Siege UI ",count," failed ",errors)
	quit(errors)
