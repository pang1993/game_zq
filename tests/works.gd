extends "res://tests/jingzhou.gd"

const Works=preload("res://jingzhou/works.gd")

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	var routes=preload("res://jingzhou/routes.gd").new(view.region)
	economy(routes)
	dangyang(routes)
	capture(routes)
	persistence(routes)
	print("City works ",checks," failed ",errors)
	quit(errors)

func economy(routes):
	var w=War.new(routes,2)
	var clock=War.new(routes)
	clock.advance(85*War.TICK)
	check(clock.s.tick==165 and is_zero_approx(clock.carry),"whole clock ticks in a single frame")
	var before=w.s.duplicate(true)
	check(not w.build(5,0,2) and not w.build(6,0,2) and not w.build(4,0,2),"no enemy cities, ports or passes")
	check(not w.build(7,-1,2) and not w.build(7,4,2) and before==w.s,"invalid projects are atomic")
	check(w.build(7,Works.FARM,2) and w.build(8,Works.MARKET,2),"independent construction")
	check(w.s.money[7]==100 and w.s.grain[7]==163 and w.s.cities[7].due==200,"one up-front payment")
	before=w.s.duplicate(true)
	check(not w.build(7,Works.WALL,2) and w.s==before,"one worksite per city")
	for i in 119: w.step()
	check(w.income(7)==[47,40],"no early production")
	w.step()
	check(w.income(7)==[69,40] and w.s.cities[7].kind==-1,"farm completed")
	for i in 20: w.step()
	check(w.income(8)==[36,48],"market completed")
	for i in 20: w.step()
	check(w.s.grain[7]==163+69-49 and w.s.money[8]==88,"midnight income")
	check(w.build(7,Works.FARM,2) and w.s.cities[7].due==480,"second level costs time")
	for i in 239: w.step()
	before=w.s.grain[7]
	w.step()
	check(w.s.grain[7]==before+91-49,"midnight completion before income")
	check(w.s.cities[7].levels[0]==2 and not w.build(7,0,2),"level limit")
	check(w.s.cities[5].levels[Works.WALL]>0,"computer builds using campaign clock")
	w=War.new(routes,2)
	w.s.money[7]=49
	check(not w.build(7,0,2),"not enough money")
	w.s.money[7]=150
	w.s.grain[7]=11
	check(not w.build(7,0,2),"not enough food")
	w=War.new(routes,2)
	check(w.build(7,Works.BARRACKS,2),"begin training grounds")
	check(w.recruit(7,2) and w.s.men[7]==540,"normal levy while constructing")
	for i in 160: w.step()
	check(w.levy(7)==[70,40,16] and w.recruit(7,2) and w.s.men[7]==610,"extra recruits")
	check(not w.recruit(7,2) and w.s.people[7]==7103,"population and daily limit")

func dangyang(routes):
	for delay in [-1,0,13,14]:
		var w=War.new(routes,2)
		w.interactive=true
		check(w.advance(220*War.TICK,true) and w.s.tick==278,"real AI warning")
		check(w.recruit(8,2) and w.defense(8)==329,"levy alone")
		if delay>=0:
			for i in delay: w.step()
			check(w.build(8,Works.WALL,2) and w.defense(8,1)==378,"fortification preview")
		while not w.pending and w.s.tick<392: w.step()
		var on_time=delay in [0,13]
		check(w.pending.men==[300,280] and w.pending.power==[354,378 if on_time else 329],"power on exact tick")
		check(w.fast_result().winner==int(on_time),"timely repair flips first battle")
		check(not w.build(7,Works.FARM,2),"no building during combat")
		print("Dangyang delay ",delay,"  ",w.pending.power,"  winner ",w.fast_result().winner)

func capture(routes):
	var w=War.new(routes,2)
	w.s.cities[8].levels[Works.FARM]=1
	w.build(8,Works.BARRACKS,2)
	w.dispatch(1,5,8,4,300)
	for i in 113: w.step()
	check(w.s.owners[8]==1 and w.s.cities[8].kind==-1 and w.s.cities[8].due==0,"capture cancels work")
	check(w.income(8)[0]==58 and w.s.cities[8].levels[Works.FARM]==1,"completed work stays")
	check(w.s.money[8]==30 and not w.build(8,0,2),"no refund or former owner access")

func persistence(routes):
	var w=War.new(routes,2)
	var file=OS.get_temp_dir().path_join("works-%d.dat"%Time.get_ticks_usec())
	w.build(7,Works.FARM,2)
	for i in 80: w.step()
	var copy=War.new(routes)
	check(w.save(file) and copy.restore(file) and copy.s==w.s,"save in-progress works")
	for i in 41:
		w.step()
		copy.step()
	check(w.s==copy.s and copy.income(7)[0]==69,"resume construction once")
	for broken in [{"kind":9},{"levels":[3,0,0,0]},{"kind":0,"due":w.s.tick},{"kind":0,"due":99999},{"levels":false}]:
		var data=w.s.duplicate(true)
		data.cities[7].merge(broken,true)
		check(not w.valid_save(data),"reject malformed worksite")
	var old=War.new(routes)
	old.dispatch(2,7,8,8,100,10,true)
	var legacy=old.s.duplicate(true)
	legacy.version=1
	legacy.erase("careers")
	old.s.careers=War.Careers.initial()
	legacy.station.resize(12)
	legacy.erase("factions")
	legacy.erase("cities")
	var out=FileAccess.open(file,FileAccess.WRITE)
	out.store_var(legacy)
	out.close()
	check(copy.restore(file) and copy.s==old.s,"V0.5.6 migration with urgent order")
	DirAccess.remove_absolute(file)
