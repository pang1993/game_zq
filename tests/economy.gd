extends "res://tests/jingzhou.gd"
const E=War.Economy
var routes
var file=OS.get_temp_dir().path_join("jz-economy-%d.dat"%Time.get_ticks_usec())

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	trust()
	industry()
	orders()
	saves()
	DirAccess.remove_absolute(file)
	print("Local economy ",checks," failed ",errors)
	quit(errors)

func trust():
	var w=War.new(routes)
	var d=w.s.economy[7]
	check(w.recruit(7,2) and d.trust==69,"levy affects trust")
	check(E.aid(w,7,2) and not E.aid(w,7,2) and d.trust==81 and w.s.money[7]==90 and w.s.grain[7]==153,"local aid once")
	w=War.new(routes)
	d=w.s.economy[7]
	d.trust=34
	check(not w.recruit(7,2) and w.income(7)==[47,24],"refusal and reduced revenue")
	check(E.aid(w,7,2) and w.income(7)==[47,32],"recover tax bracket")
	check(E.population(7200,46,39,false)==0 and E.population(7200,46,59,false)==11 and E.population(7200,46,90,false)==34,"population brackets")
	d.trust=90
	check(w.income(7)==[47,44],"prosperity bonus")
	w.s.grain[7]=0
	w.advance(160*w.TICK)
	check(w.s.people[7]==7128 and d.trust==78 and w.s.unfed[7]==2,"famine")
	check(E.population(240,10,0,true)==0 and E.recovery(2,true)==0,"floors")

func industry():
	for i in 9:
		for sector in [1,2,3]:
			var w=War.new(routes)
			var side=w.s.owners[i]
			var k=E.base(i,sector)
			check(not E.invest(w,i,sector,side),"requires work")
			w.facility(i).levels[k]=2
			var before=w.income(i)
			var power=w.defense(i)
			var levy=w.levy(i)
			var fee=w.Logistics.fee(w,[6,7])
			check(E.invest(w,i,sector,side) and not E.invest(w,i,sector,side) and w.valid_save(w.s),"investment")
			if sector<3:check(w.income(i)[sector-1]==before[sector-1]+[16,18][sector-1],"scales by level")
			elif i in w.s.cities:check(w.levy(i)[0]==levy[0]+20,"arsenal")
			elif E.kind(i)==w.Region.PASS:check(w.defense(i)>power,"fort")
			elif i==6:check(w.Logistics.fee(w,[6,7])<fee and w.Logistics.fee(w,[6,7])>=1,"freight")
	var w=War.new(routes)
	w.facility(7).levels=[1,1,0,0]
	check(E.invest(w,7,1,2) and not E.invest(w,7,2,2) and w.income(7)[0]==77,"one switch per day")
	w.advance(160*w.TICK)
	check(E.invest(w,7,2,2) and w.income(7)[0]==69,"replacement removes previous bonus")
	w=War.new(routes)
	w.s.cities[7].levels[1]=1
	w.Economy.computer(w,7,2)
	check(w.s.money[7]==150,"shortage calls for farming, not trade")
	w.s.owners[6]=2
	w.s.cities[7].levels[0]=1
	w.Economy.computer(w,7,2)
	check(w.s.money[7]==130 and w.s.economy[7].sector==2,"AI pays same local cost")

func orders():
	var w=War.new(routes)
	var original=w.s.duplicate(true)
	check(not E.configure(w,5,2,2,80,40,20) and not E.configure(w,7,2,1,70,40,20) and original==w.s,"reject foreign or invalid settings")
	for i in [7,8]:
		check(E.configure(w,i,2,1,80,40,40),"delegate two cities")
		check(E.pause_reason(w,i)=="缺太守","requires governor")
		w.appoint(i,w.officers(i)[0],2)
	check(E.configure(w,6,1,3,80,20,40) and E.manager(w,6)==7,"port manager")
	w.build(7,0,2)
	var before=w.s.duplicate(true)
	var plan=w.outlook(7,w.s.economy[7])
	check(w.s==before and plan.action=="开办官田" and plan.cost==20,"outlook accounts for construction, no side effects")
	w.advance(160*w.TICK)
	check(w.s.money[7]==plan.money and w.s.grain[7]==plan.grain and w.s.people[7]==plan.people,"outlook matches midnight")
	check(w.s.economy[7].sector==1 and w.facility(8).kind==0 and w.facility(6).kind==4,"independent orders")
	check(w.s.economy[7].report.size()==1 and "开办官田" in w.s.economy[7].report[0],"spending statement")
	for floor_set in [[40,0,0],[80,160,0],[80,0,200]]:
		w=War.new(routes)
		w.appoint(7,8,2)
		E.configure(w,7,2,1,floor_set[0],floor_set[1],floor_set[2])
		check(w.outlook(7,w.s.economy[7]).cost==0,"budget, cash and food floors")
	w=War.new(routes)
	w.appoint(7,8,2)
	E.configure(w,7,2,1,80,40,40)
	w.dispatch(2,7,8,8,0)
	check(w.outlook(7,w.s.economy[7]).action=="缺太守","departure pauses")
	w.appoint(8,10,2)
	E.configure(w,8,2,3,80,40,40)
	check(w.outlook(8,w.s.economy[8]).action.begins_with("征兵"),"military priorities")
	w.s.economy[8].trust=50
	check(w.outlook(8,w.s.economy[8]).action=="赈济","low morale first")
	w.s.grain[8]=0
	w.s.men[8]=1000
	check(w.outlook(8,w.s.economy[8]).action=="断粮停办","suspend in famine")

func saves():
	var w=War.new(routes)
	w.build(6,4,1)
	E.configure(w,6,1,3,80,20,40)
	w.advance(110*w.TICK)
	w.dispatch(2,7,6,8,410)
	w.advance(60*w.TICK)
	var copy=War.new(routes)
	check(w.save(file) and copy.restore(file) and copy.s==w.s,"preserve policy, industry and reports")
	for key in ["mode","sector","trust","budget","cash","stock","changed","aided","report"]:
		var invalid=w.s.duplicate(true)
		invalid.economy[6][key]=999
		check(not copy.valid_save(invalid),"invalid "+key)
	w.advance(50*w.TICK)
	var d=w.s.economy[6]
	check(w.s.owners[6]==2 and not d.mode and d.sector==3 and d.trust==63 and not d.report,"capture resets orders but retains infrastructure")
	var old=copy.s.duplicate(true)
	old.erase("economy")
	old.version=9
	var f=FileAccess.open(file,FileAccess.WRITE)
	f.store_var(old)
	f.close()
	check(w.restore(file) and w.s.version==11 and w.s.economy==E.initial() and w.s.careers==old.careers and w.s.armies==old.armies,"V0.8.7 migration")
