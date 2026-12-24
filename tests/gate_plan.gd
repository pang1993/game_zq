extends "res://tests/jingzhou.gd"

var routes

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	estimates()
	muster()
	scheduled()
	rescue()
	raid()
	view.queue_free()
	await process_frame
	print("Gate planning ",checks," failed ",errors)
	quit(errors)

func estimates():
	for men in [180,200,290]:
		var w=War.new(routes,0)
		var before=w.s.duplicate(true)
		var eta=routes.duration(3,4)
		var estimate=w.gate_plan.forecast(w,0,men,eta)
		check(w.attack(0,men)>w.defense(4) and estimate.win==(men>=200),"frontage affects odds")
		check(w.gate_plan.forecast(w,0,men,eta)==estimate and w.gate_plan.cache.size()==1,"reuse estimate")
		check(w.s==before and not w.pending,"forecast does not advance campaign")
		w.interactive=true
		w.dispatch(0,3,4,0,men)
		w.advance(eta*w.TICK)
		var actual=w.fast_result()
		check(estimate.win==(actual.winner==0) and estimate.left==actual.left[0] and estimate.enemy_left==actual.left[1],"same as quick resolution")
		print("Zigui ",men," -> ",actual.left)
	var w=War.new(routes,0)
	w.dispatch(1,5,4,4,100)
	var due=w.remaining(w.s.armies[0])
	check(w.gate_plan.forecast(w,0,290,due-1).win,"late defenders excluded")
	check(not w.gate_plan.forecast(w,0,290,due).win,"earlier order on same tick included")
	check(w.gate_plan.forecast(w,0,290,due,0,-1,0).win,"later order on same tick excluded")
	w.s.unfed[4]=1
	check(w.gate_plan.forecast(w,0,290,due).power[1]<w.gate_plan.forecast(w,0,290,due).defenders*1.29,"hunger changes estimate")

func west():
	var w=War.new(routes,2)
	w.s.men[3]=260
	w.s.money[3]=0
	return w

func muster():
	var w=west()
	w.computer(0)
	check(w.s.armies.size()==1 and w.s.armies[0].path==[2,3] and w.s.armies[0].men==70,"muster 70 instead of sending 180")
	w.computer(0)
	check(w.s.serial==1,"do not duplicate muster")
	var file=OS.get_temp_dir().path_join("gate-plan-%d.dat"%Time.get_ticks_usec())
	var copy=War.new(routes)
	check(w.save(file) and copy.restore(file) and copy.s==w.s and not copy.gate_plan.cache,"restore without forecasts")
	DirAccess.remove_absolute(file)
	for game in [w,copy]:
		game.advance(routes.duration(2,3)*War.TICK)
		game.computer(0)
		check(game.s.armies.size()==1 and game.s.armies[0].men==230 and game.s.armies[0].path==[3,4],"attack after combining")
		game.advance(routes.duration(3,4)*War.TICK)
		check(game.s.owners[4]==0 and game.valid_save(game.s),"take gate")
	check(copy.s==w.s,"deterministic after restore")
	print("Muster survivors ",w.s.men[4])
	w=west()
	w.s.grain[2]=0
	for i in 3:
		w.computer(0)
	check(w.s.serial==0 and w.s.men[3]==260,"no repeated losing attack or unfunded support")
	w=west()
	w.s.men[3]=506
	w.s.men[4]=280
	w.s.grain[2]=0
	var costly=w.gate_plan.forecast(w,0,354,112)
	check(costly.win and costly.left==35 and not w.GatePlan.viable(w,costly),"costly win")
	w.computer(0)
	check(w.s.serial==0,"no hollow victory")
	w=west()
	w.s.men[3]=420
	w.dispatch(1,5,4,4,200)
	w.computer(0)
	check(not w.s.armies.any(func(o):return o.side==0),"incoming relief deters attack")

func scheduled():
	var w=west()
	w.s.tick=245
	w.step()
	check(w.s.armies.any(func(o):return o.path==[2,3] and o.men==70),"muster on real council tick")
	w.advance(War.GatePlan.CADENCE*War.TICK)
	check(w.s.armies.any(func(o):return o.path==[3,4] and o.men==230),"issue the attack next council")
	w=War.new(routes,0)
	w.s.men[8]=500
	w.s.tick=195
	w.dispatch(0,3,4,0,290)
	w.advance(83*War.TICK)
	check(w.s.armies.any(func(o):return o.path==[5,4] and o.urgent),"rescue on real council tick")
	w.advance(29*War.TICK)
	check(w.s.owners[4]==1 and w.s.men[4]==60,"relief holds under normal schedule")

func rescue():
	for eta in [33,32,25,24]:
		var w=War.new(routes,0)
		w.s.men[8]=500
		w.s.money[5]=0 # isolate march cost from construction
		w.dispatch(0,3,4,0,290)
		w.s.armies[0].elapsed=routes.duration(3,4)-eta
		var grain=w.s.grain[5]
		w.computer(1)
		var timely=eta>routes.duration(5,4,true)
		check((w.s.serial==2)==timely,"strictly before arrival")
		if timely:
			var o=w.s.armies[1]
			check(o.men==100 and o.path==[5,4] and o.urgent==(eta<=32),"march only as fast as needed")
			check(grain-w.s.grain[5]==w.supply(o.path,o.men,o.urgent),"charge grain once")
			w.computer(1)
			check(w.s.serial==2,"do not send a second relief column")
		w.advance(eta*w.TICK)
		print("Arrival ",eta," -> ",w.s.owners[4]," ",w.s.men[4])
		check(w.s.owners[4]==int(timely),"relief changes result")

	# When Yiling has no other front the generic reinforcement heuristic
	# must still respect the deadline of the incoming attack.
	var late=War.new(routes,0)
	late.s.owners[8]=1
	late.dispatch(0,3,4,0,290)
	late.s.armies[0].elapsed=routes.duration(3,4)-24
	late.computer(1)
	check(not late.s.armies.any(func(o):return o.side==1 and o.path[-1]==4),"late rear reserve stays home")

func raid():
	var w=War.new(routes,0)
	w.s.owners[4]=0
	w.s.station[6]=5
	w.s.station[1]=4
	w.s.men[4]=350
	w.s.men[8]=500
	w.s.grain[5]=280
	check(War.Logistics.send(w,2,7,8,40),"road convoy")
	check(w.computer(1) and w.s.serial==2 and w.s.armies[1].task=="raid","choose an attainable raid")
	check(w.s.armies[1].target==1 and w.s.men[5]==400 and w.valid_save(w.s),"pay riders and persist")
	w.advance(174*w.TICK)
	check(w.s.armies.any(func(o):return o.get("task")=="raid" and o.cargo==40),"actual capture")
