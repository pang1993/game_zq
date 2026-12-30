extends SceneTree

const War=preload("res://jingzhou/war.gd")
const Battle=preload("res://skirmish/battle.gd")
var routes
var total=0
var failed=0

func _initialize():
	run.call_deferred()

func check(ok,name):
	total+=1
	if not ok:
		failed+=1
		push_error(name)

func start(side):
	var w=War.new(routes,side)
	w.interactive=true
	return w

func contact(w):
	for i in 300:
		if w.pending:
			break
		w.step()
	check(not w.pending.is_empty(),"arrival triggers battle")

func reload_contact(w):
	var path=OS.get_temp_dir().path_join("jingzhou-contact-%d.dat"%Time.get_ticks_usec())
	var copy=start(0)
	check(w.save(path) and copy.restore(path),"save at contact")
	check(copy.pending==w.pending and copy.s==w.s,"restore exact pre-battle state")
	DirAccess.remove_absolute(path)
	return copy

func road():
	var w=start(2)
	w.drill_at(8)
	check(w.dispatch(1,5,8,4,310,10) and w.dispatch(2,8,5,10,200,10),"opposite road orders")
	contact(w)
	check(w.pending.kind==3 and w.pending.player==1,"meeting engagement as second army")
	check(w.s.tick==80+ceili(routes.duration(8,5)*0.5),"crossing time")
	var copy=reload_contact(w)
	var before=copy.s.duplicate(true)
	copy.advance(500)
	check(copy.s==before and not copy.recruit(7,2),"world frozen")
	check(not copy.complete_battle({"winner":1,"left":[20,300]}),"no invented survivors")
	check(copy.complete_battle({"winner":1,"left":[71,130]}),"finish road battle")
	check(copy.s.armies.size()==1 and copy.s.armies[0].men==130 and copy.s.armies[0].cargo==20,"winner keeps marching and takes supplies")
	check(copy.s.owners==before.owners and copy.s.station[4]==5 and copy.s.men[5]==191,"defeat on road does not capture a town")
	check(copy.s.tick==before.tick and copy.s.armies[0].elapsed==before.armies[1].elapsed,"no second movement")
	contact(copy)
	check(copy.pending.kind==0 and copy.pending.at==5,"follow-up assault")
	copy.complete_battle(copy.fast_result())
	check(copy.s.owners[5]==1 and copy.s.armies.is_empty() and copy.valid_save(copy.s),"return to campaign")
	w.complete_battle(w.fast_result())
	check(w.s.station[10]==8 and w.s.armies[0].side==1,"opponent can win")
	var bypass=start(0)
	bypass.drill_at(8)
	bypass.dispatch(1,5,8,4,310)
	bypass.dispatch(2,8,5,10,200)
	for i in ceili(routes.duration(8,5)*0.5):
		bypass.step()
	check(not bypass.pending and bypass.s.armies.size()==1,"computer-only battle resolved automatically")

func siege():
	for side in [0,1]:
		var w=start(side)
		w.drill_at(4)
		w.dispatch(0,3,4,0,310,10)
		contact(w)
		check(w.pending.player==side and w.pending.kind==1 and w.pending.heroes==[0,6],"fort attack or defense")
		w=reload_contact(w)
		var b=Battle.new(w.pending)
		b.order(0,b.VOLLEY)
		b.order(2,b.BRACE)
		b.advance(1.1)
		check(not b.shots.is_empty(),"airborne arrows")
		b.drum()
		var until=b.drum_until
		b.advance(0.5)
		b.drum()
		check(until==b.drum_until and b.drum_ready>20,"drum cooldown")
		b.withdraw()
		check(b.result.winner==1-side and b.result.left[side]<w.pending.men[side],"withdrawal")
		check(w.complete_battle(b.result) and w.s.owners[4]==1-side and w.valid_save(w.s),"apply withdrawal once")
		check(not w.complete_battle(b.result),"no double award")
		check(w.s.grain[4]==74,"cargo settled once")
	var w=start(2)
	w.s.men[10]=500
	w.dispatch(2,10,20,11,480)
	contact(w)
	check(w.pending.kind==2,"port battle")
	var quick=w.fast_result()
	w.complete_battle(quick)
	check(w.s.owners[20]==2 and w.s.men[20]==quick.left[0],"fast settlement")
	w=start(0)
	w.drill_at(4)
	w.dispatch(0,3,4,0,100)
	w.dispatch(0,3,4,1,280)
	contact(w)
	var tick=w.s.tick
	check(w.pending.waves.size()==1 and w.pending.waves[0].men==280 and w.s.tick==tick,"simultaneous attackers share one battle")
	w=reload_contact(w)
	w.complete_battle(w.fast_result())
	check(w.s.owners[4]==0 and w.s.station[1]==4 and w.s.armies.is_empty(),"distinct simultaneous arrivals")
	w=start(0)
	w.drill_at(4)
	w.dispatch(0,3,4,0,200)
	w.dispatch(1,4,3,6,100)
	for i in 60:
		w.step()
	check(not w.pending and w.s.armies.size()==2,"no land battle on the water")

func tactics():
	var data={"player":0,"power":[246,193],"men":[192,140]}
	var totals=[]
	for mode in 3:
		var b=Battle.new(data)
		b.order(-1,mode)
		b.advance(80)
		var final_state=b.result.duplicate(true)
		check(final_state and b.clock<=75.1,"battle duration")
		check(b.result.left[0]<=192 and b.result.left[1]<=140,"bounded casualties")
		b.advance(18)
		check(b.result==final_state,"result frozen")
		totals.append(b.result.left)
	check(totals[0]!=totals[1] and totals[1]!=totals[2],"different orders produce different casualties")
	var small=Battle.new({"player":1,"power":[13,1],"men":[10,1]})
	small.advance(80)
	check(small.result.winner==0,"last defender")

func run():
	var scene=preload("res://gorge/panorama.gd").new()
	root.add_child(scene)
	scene.setup()
	routes=preload("res://jingzhou/routes.gd").new(scene.region)
	road()
	siege()
	tactics()
	scene.queue_free()
	await process_frame
	print("Field checks ",total," failed ",failed)
	quit(failed)
