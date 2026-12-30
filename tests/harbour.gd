extends "res://tests/suite.gd"

const H=War.Harbour
const L=War.Logistics
var routes

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	assaults()
	timing()
	freight()
	coordination()
	defender()
	var seasonal=pressure()
	seasonal.s.tick=3*War.DAY-100
	seasonal.s.men[6]=420
	check(seasonal.build(6,War.Works.FARM,1),"harbour warehouse before season")
	seasonal.s.grain[6]=0
	var result=H.options(seasonal,1).base
	seasonal.interactive=true
	seasonal.advance(107*War.TICK)
	check(result.balance>0 and seasonal.s.grain[6]==result.balance and seasonal.pending.power[1]==result.power,"warehouse and harvest before battle")
	view.queue_free()
	await process_frame
	print("Harbour ",checks," failed ",errors)
	quit(errors)

func pressure(side=1,joint=false):
	var w=War.new(routes,side)
	w.s.owners[7]=2
	w.s.station[4]=5
	w.s.station[8]=7
	w.s.station[7]=6
	w.s.men[6]=160
	w.s.men[5]=430
	w.s.men[8]=230
	if joint:
		w.s.owners[8]=1
		w.s.station[10]=7
		w.s.station[11]=7
		w.s.station[5]=8
	check(w.dispatch(2,7,6,8,340),"Cao Ren sails")
	return w

func resume(w):
	var path=OS.get_temp_dir().path_join("harbour-%d.dat"%Time.get_ticks_usec())
	var copy=War.new(routes)
	check(w.save(path) and copy.restore(path) and w.s==copy.s,"orders persist")
	DirAccess.remove_absolute(path)
	return copy

func assaults():
	for k in [-1,H.FREIGHT,H.FLEET,H.JOINT]:
		var w=pressure(1,k==H.JOINT)
		var before=w.s.duplicate(true)
		var quote=H.options(w,1)
		check(w.s==before and quote.first.eta==107 and quote.base.power==172,"quote is read-only")
		var estimate=quote.base
		if k>=0:
			estimate=quote.plans[k].result
			check(H.send(w,1,k),"issue port order")
			var o=w.s.armies[1]
			check(w.remaining(o)==95 and o.path==[5,6],"reception ETA")
			check(w.s.grain[5]==before.grain[5]-quote.plans[k].columns[0].cost-o.cargo,"load and pay once")
			check(H.options(w,1).base==estimate,"inbound order counted once")
		w.interactive=true
		w.advance(107*w.TICK)
		check(w.pending.men[1]==estimate.men and w.pending.power==[412,estimate.power],"first contact matches preview")
		var result=w.fast_result()
		print("Option ",k," defenders ",w.pending.men[1]," power ",w.pending.power," survivors ",result.left)
		check((result.winner==1)==estimate.holds and estimate.holds==(k in [H.FLEET,H.JOINT]),"battle outcome")
		check(w.complete_battle(result) and w.valid_save(w.s),"valid after battle")

func timing():
	var w=pressure()
	w.s.armies[0].elapsed=12
	check(H.options(w,1).plans[H.FLEET].has("reason") and not H.send(w,1,H.FREIGHT),"same tick is too late")
	w.s.armies[0].elapsed=11
	check(H.send(w,1,H.FLEET),"six minutes early")
	check(w.s.armies[1].relay and w.remaining(w.s.armies[1])==95,"marked fast fleet")
	check(routes.travel([4,5,6],true)==131 and routes.travel([8,6],true)==72,"no bonus for through or land travel")
	w=pressure()
	w.s.tick=141
	w.s.grain[6]=0
	var offer=H.options(w,1)
	check(offer.plans[H.FLEET].result.balance<0 and not offer.plans[H.FLEET].result.holds,"midnight shortfall")
	H.send(w,1,H.FLEET)
	w.interactive=true
	w.advance(107*w.TICK)
	check(w.pending.hungry and w.pending.power[1]==offer.plans[H.FLEET].result.power,"midnight before attack")

func freight():
	var w=War.new(routes,1)
	var before=w.s.duplicate(true)
	check(not L.send(w,1,4,6,40,true) and not L.send(w,1,6,5,40,true) and not L.send(w,2,7,8,40,true),"water only, direct to port")
	check(w.s==before,"rejected escort changes nothing")
	w.s.men[5]=49
	check(not L.send(w,1,5,6,40,true),"must leave 10 behind")
	w.s.men[5]=50
	w.s.grain[5]=47
	check(not L.send(w,1,5,6,40,true),"require cargo and supply")
	w.s.grain[5]=48
	w.s.grain[6]=0
	w.s.unfed[6]=6
	check(L.send(w,1,5,6,40,true) and w.s.money[5]==140 and w.s.men[5]==10 and w.s.grain[5]==0,"escorts and fee paid")
	check(not L.send(w,1,5,6,10,true) and L.incoming(w,6)==40 and not w.threats(2),"not an attacking army")
	w.advance(30*War.TICK)
	var copy=resume(w)
	for edit in [{"men":30},{"escort":1},{"path":[5,8]},{"relay":true},{"path":[5,6,7]}]:
		var bad=copy.s.duplicate(true)
		bad.armies[0].merge(edit,true)
		check(not copy.valid_save(bad),"invalid escort "+str(edit))
	copy.advance(65*War.TICK)
	check(copy.s.armies.is_empty() and copy.s.grain[6]==34 and copy.s.unfed[6]==0 and copy.s.men[6]==185,"escort replenishes garrison and pays debt")
	w.s.owners[6]=2
	w.s.station[7]=20
	w.advance(65*War.TICK)
	var boat=w.s.armies.front()
	check(boat.leg==1 and w.remaining(boat)==187 and w.travel_time(boat)==282,"upriver return time")
	check(not w.s.grain[6] and not L.incoming(w,6) and L.incoming(w,5)==40,"no capture, new destination")
	copy=resume(w)
	for game in [w,copy]:
		game.advance(186*War.TICK)
		var g=game.s.grain[5]
		var n=game.s.men[5]
		game.step()
		check(game.s.grain[5]==g+40 and game.s.men[5]==n+40,"return restores people and cargo once")
	check(w.s==copy.s and w.valid_save(w.s),"identical after return")

func coordination():
	var w=pressure(1,true)
	w.s.grain[8]=0
	var before=w.s.duplicate(true)
	check(not H.send(w,1,H.JOINT) and w.s==before,"no partial orders")
	w.s.grain[8]=140
	check(H.send(w,1,H.JOINT),"joint relief")
	var copy=resume(w)
	check(w.remaining(w.s.armies[2])==72,"road ETA")
	copy.advance(72*War.TICK)
	check(copy.s.men[6]==250 and copy.s.station[5]==6,"land arrives first")
	copy.advance(23*War.TICK)
	check(copy.s.men[6]==420 and copy.s.station[4]==6,"river joins")
	copy.advance(12*War.TICK)
	check(copy.s.owners[6]==1 and copy.valid_save(copy.s),"joint victory")

func defender():
	var w=pressure(2)
	check(H.computer(w,1) and w.s.armies.back().men==300,"AI saves a port")
	check(not H.computer(w,1) and w.s.serial==2,"no duplicate response")
	w=pressure(2)
	w.s.armies[0].elapsed=12
	check(not H.computer(w,1) and w.s.serial==1,"abandon late rescue")
	w=pressure(2)
	w.s.men[6]=350
	check(H.computer(w,1) and w.s.armies.back().get("escort",false),"prefer sufficient escort")
