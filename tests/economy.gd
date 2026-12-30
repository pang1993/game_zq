extends "res://tests/suite.gd"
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
	var w=War.new(routes,1)
	var d=w.s.economy[7]
	check(w.recruit(7,1) and d.trust==69,"levy affects trust")
	var cash=w.s.money[7]
	check(E.aid(w,7,1) and not E.aid(w,7,1) and d.trust==81 and w.s.money[7]==cash-20,"aid once")
	w=War.new(routes,1)
	d=w.s.economy[7]
	d.trust=34
	check(w.recruit_reason(7)=="民心不足 35" and w.income(7)==[47,24],"low support")
	check(E.aid(w,7,1) and w.income(7)==[47,32],"recover tax bracket")
	check(E.population(7200,46,39,false)==0 and E.population(7200,46,59,false)==11 and E.population(7200,46,90,false)==34,"population brackets")
	d.trust=90
	check(w.income(7)==[47,44],"prosperity bonus")
	w.s.grain[7]=0
	w.s.men[7]=500
	check(w.Rations.urgent(w,7),"predict hunger")
	w.advance(160*w.TICK)
	check(w.s.people[7]==7128 and d.trust==78 and w.s.unfed[7]==3,"famine")
	check(w.Rations.receive(w,7,1)==0 and w.s.unfed[7]==2 and w.s.grain[7]==0,"partial delivery")
	check(w.Rations.receive(w,7,4)==2 and w.s.grain[7]==2 and not w.s.unfed[7],"settle debt")
	check(E.population(240,10,0,true)==0 and E.recovery(2,true)==0,"floors")

func industry():
	for i in routes.links.size():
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


func orders():
	var w=War.new(routes,1)
	var s=w.s
	var original=s.duplicate(true)
	check(not E.configure(w,12,1,2,80,40,20) and not E.configure(w,7,1,1,70,40,20) and original==s,"reject foreign or invalid settings")
	for i in [7,5]:
		check(E.configure(w,i,1,1,80,40,40),"delegate two cities")
		check(E.pause_reason(w,i)=="缺太守","requires governor")
		w.appoint(i,w.officers(i)[0],1)
	check(E.configure(w,20,1,3,80,20,40) and E.manager(w,20)==7,"port manager")
	check(w.build(7,0,1),"farm")
	var before=s.duplicate(true)
	var plan=w.outlook(7,s.economy[7])
	check(s==before and plan.action=="开办官田" and plan.cost==20,"preview without spending")
	w.advance(160*w.TICK)
	check(s.money[7]==plan.money and s.grain[7]==plan.grain and s.people[7]==plan.people,"midnight")
	check(s.economy[7].sector==1 and w.facility(5).kind==0 and w.facility(20).kind==4,"independent orders")
	check(s.economy[7].report.size()==1 and "开办官田" in s.economy[7].report[0],"spending statement")
	check(w.dispatch(1,7,20,4,0) and w.outlook(7,s.economy[7]).action=="缺太守","departure pauses")

func saves():
	var w=War.new(routes,1)
	w.build(20,4,1)
	E.configure(w,20,1,3,80,20,40)
	w.advance(110*w.TICK)
	var copy=War.new(routes)
	check(w.save(file) and copy.restore(file) and copy.s==w.s,"preserve policy and works")
	var mismatch=w.s.duplicate(true)
	mismatch.version=War.SAVE_VERSION-1
	check(not copy.valid_save(mismatch),"only the current save format is accepted")
	for key in ["mode","sector","trust","budget","cash","stock","changed","aided","report"]:
		var invalid=w.s.duplicate(true)
		invalid.economy[20][key]=999
		check(not copy.valid_save(invalid),"invalid "+key)
	for key in ["version","scenario","house","operations","province"]:
		var data=w.s.duplicate(true)
		data.erase(key)
		var out=FileAccess.open(file,FileAccess.WRITE)
		out.store_var(data)
		out.close()
		check(not copy.restore(file) and copy.s==w.s,"reject incomplete "+key)
