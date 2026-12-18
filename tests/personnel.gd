extends "res://tests/jingzhou.gd"

const People=War.People
const Works=War.Works

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	var routes=preload("res://jingzhou/routes.gd").new(view.region)
	hiring(routes)
	government(routes)
	defend(routes)
	succession(routes)
	persistence(routes)
	print("Personnel ",checks," failed ",errors)
	quit(errors)

func hiring(routes):
	var w=War.new(routes,2)
	var before=w.s.duplicate(true)
	check(w.candidates(7)==[16,17] and w.candidates(8)==[18,19],"two local candidates")
	check(not w.hire(7,18,2) and not w.hire(7,16,1) and not w.hire(6,17,1),"only local in owned city")
	check(not w.hire(7,9,2) and not w.hire(7,99,2) and w.s==before,"invalid recruitment has no cost")
	w.s.money[7]=69
	check(not w.hire(7,16,2) and w.s.money[7]==69,"cannot overdraw")
	w.s.money[7]=70
	check(w.hire(7,16,2) and w.s.money[7]==0 and w.s.factions[16]==2,"hire once")
	check(not w.hire(7,16,2) and w.officers(7)==[8,9,16] and w.candidates(7)==[17],"candidate joins garrison")
	check(w.governor(7)==-1 and w.income(7)==[47,40],"no automatic post")
	check(w.appoint(7,16,2) and w.income(7)==[56,54],"fiscal bonus")
	check(not w.appoint(7,9,2) and not w.appoint(8,16,2),"appointment limit and locality")
	for i in 160: w.step()
	check(w.s.money[7]==54 and w.s.grain[7]==175+56-49,"governor income paid once")
	check(w.appoint(7,9,2) and w.income(7)==[64,46],"new governor replaces rather than stacks")
	check(w.appoint(7,-1,2) and not w.appoint(7,8,2),"dismissal cannot reset daily limit")
	check(w.appoint(8,11,2) and w.levy(8)[0]==60 and w.recruit(8,2) and w.s.men[8]==290,"training bonus")
	check(not w.appoint(8,10,0) and not w.appoint(6,7,1),"no foreign posts or port appointments")
	w=War.new(routes,0)
	w.s.tick=480
	w.computer_staff(1)
	check(w.s.money[5]==60 and w.s.factions[14]==1 and w.governor(5)==14,"AI pays and appoints local talent")

func government(routes):
	var w=War.new(routes,2)
	check(w.build(7,Works.WALL,2),"begin works without a governor")
	for i in 20: w.step()
	check(w.appoint(7,8,2) and w.s.cities[7].due==161,"recalculate unfinished work only")
	var city=w.s.cities[7]
	check(is_equal_approx(Works.progress(city),0.2),"appointment does not add instant progress")
	for i in 10: w.step()
	check(city.work==6670,"preserve fractional work")
	check(not w.dispatch(2,7,8,8,990) and city.governor==8 and city.due==161,"failed order preserves appointment")
	check(w.dispatch(2,7,8,8,0) and w.governor(7)==-1 and city.due==177,"transfer withdraws bonus")
	check(w.income(7)==[47,40] and not w.appoint(7,8,2),"no absentee governor")
	for i in 66: w.step()
	check(city.work==70 and city.kind==Works.WALL,"not a tick early")
	w.step()
	check(city.work==0 and city.levels[Works.WALL]==1,"finish on revised tick")

func defend(routes):
	for appoint in [false,true]:
		var w=War.new(routes,2)
		w.interactive=true
		check(w.advance(230*War.TICK,true) and w.s.tick==278,"real attack")
		for i in 30: w.step()
		check(w.recruit(8,2) and w.build(8,Works.WALL,2),"late defense")
		if appoint:
			check(w.appoint(8,10,2),"Xiahou Dun supervises")
		var due=w.s.cities[8].due
		check(due==(383 if appoint else 408),"7.5 vs 10 hours")
		for i in 83: w.step()
		check(w.pending.power==[354,378 if appoint else 329],"wall active only if complete")
		check(w.fast_result().winner==int(appoint),"appointment changes result")
		check(not w.hire(7,16,2) and not w.appoint(7,8,2),"battle locks personnel orders")
		print("Dangyang governor ",appoint," due ",due," power ",w.pending.power)

func succession(routes):
	var w=War.new(routes,2)
	w.hire(8,18,2)
	w.appoint(8,18,2)
	w.dispatch(1,5,8,4,300)
	for i in 113: w.step()
	check(w.s.owners[8]==1 and w.governor(8)==-1 and not w.s.cities[8].appointed,"capture clears appointment")
	check(w.s.station[18]==7 and w.s.factions[18]==2 and not w.hire(8,18,1),"retreat preserves loyalty")
	check(not w.hire(8,19,1) and w.s.money[8]==30,"conqueror must fund new hire")
	w.s.money[8]=75
	check(w.hire(8,19,1) and w.s.factions[19]==1 and w.appoint(8,19,1),"untapped talent available to conqueror")
	check(w.valid_save(w.s),"dynamic factions valid after conquest")
	w=War.new(routes,2)
	w.hire(7,16,2)
	w.dispatch(2,7,6,16,300)
	w.s.owners[7]=1
	w.s.owners[8]=1
	for h in [8,9,10,11]: w.s.station[h]=-2
	for i in 107: w.step()
	check(w.s.owners[6]==2 and w.s.station[8]==6 and w.s.station[16]==6 and w.valid_save(w.s),"hired general restores last faction")

func persistence(routes):
	var w=War.new(routes,2)
	w.hire(7,16,2)
	w.appoint(7,16,2)
	w.build(7,Works.WALL,2)
	w.hire(8,19,2)
	w.dispatch(2,8,7,19,100,0,true)
	for i in 20: w.step()
	var path=OS.get_temp_dir().path_join("people-%d.dat"%Time.get_ticks_usec())
	var restored=War.new(routes)
	check(w.save(path) and restored.restore(path) and restored.s==w.s,"save fractional work and hired army")
	for i in 100:
		w.step()
		restored.step()
	check(w.s==restored.s and w.s.station[19]==7,"restore exact completion")
	for key in ["station","factions","work","governor","appointed","due"]:
		var bad=w.s.duplicate(true)
		match key:
			"station": bad.station[18]=8
			"factions": bad.factions[16]=1
			"work": bad.cities[7].work=99
			"governor": bad.cities[7].governor=18
			"appointed": bad.cities[7].appointed=3
			"due": bad.cities[7].due=500
		check(not w.valid_save(bad),"reject broken "+key)
	w=War.new(routes,2)
	w.build(7,Works.FARM,2)
	for i in 37: w.step()
	var legacy=w.s.duplicate(true)
	legacy.version=2
	legacy.station.resize(12)
	legacy.erase("factions")
	for city in legacy.cities.values():
		for key in ["work","governor","appointed"]: city.erase(key)
	var out=FileAccess.open(path,FileAccess.WRITE)
	out.store_var(legacy)
	out.close()
	check(restored.restore(path) and restored.s==w.s,"V0.5.7 saves preserve exact work")
	DirAccess.remove_absolute(path)
