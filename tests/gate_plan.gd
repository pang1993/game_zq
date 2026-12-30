extends "res://tests/suite.gd"

var routes

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	estimates()
	view.queue_free()
	await process_frame
	print("Gate planning ",checks," failed ",errors)
	quit(errors)

func estimates():
	for men in [180,200,290]:
		var w=War.new(routes,0)
		w.drill_at(4)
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
	w.drill_at(4)
	w.dispatch(1,5,4,5,100)
	var due=w.remaining(w.s.armies[0])
	check(w.gate_plan.forecast(w,0,290,due-1).win,"late defenders excluded")
	check(not w.gate_plan.forecast(w,0,290,due).win,"earlier order on same tick included")
	check(w.gate_plan.forecast(w,0,290,due,0,-1,0).win,"later order on same tick excluded")
	w.s.unfed[4]=1
	check(w.gate_plan.forecast(w,0,290,due).power[1]<w.gate_plan.forecast(w,0,290,due).defenders*1.29,"hunger changes estimate")
