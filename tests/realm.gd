extends "res://tests/suite.gd"

const Network=preload("res://jingzhou/routes.gd")
const D=War.Diplomacy
const Goals=preload("res://jingzhou/objectives.gd")

func run():
	var r=Network.offline(true)
	var net=Network.new(r)
	var w=War.new(net,0,true,true,true)
	check(net.links.size()==64 and net.lengths.size()==206,"64 sites, 103 links")
	for i in 64:
		check(not w.officers(i).is_empty(),"initial garrison "+str(i))
		check(w.facility(i)!=null and w.Province.SPECIAL[i]!="","local affairs")
		check(r.water_distance(r.centers[i])>=2.65,"foundation above water "+str(i))
		check(i==0 or net.find(0,i,w.s.owners,range(6)),"connected "+str(i))
		var home=w.scenario.home[w.s.owners[i]]
		check(i==home or net.find(home,i,w.s.owners),"linked to home "+str(i))
		for j in net.links[i]:
			check(net.links[i].count(j)==1 and i in net.links[j],"symmetric")
			check(net.sample(i,j,.35).distance_to(net.sample(j,i,.65))<.02,"coincident paths")
	for pair in w.scenario.water:
		var a=pair[0]
		var b=pair[1]
		check(r.stream(a)==r.stream(b) and net.duration(a,b)<net.duration(b,a),"downstream "+str(pair))
		for k in 9:
			var p=net.sample(a,b,k/8.)
			check(r.water_distance(Vector2(p.x,p.z))<2.65,"ship on water "+str(pair))
	for side in 6:
		var start=War.new(net,side,true,true,true)
		var h=start.scenario.home[side]
		check(start.officers(h) and start.march_path(h,start.scenario.first[side]),"first order "+str(side))
		check(start.valid_save(start.s) and not start.Operations.start(start,0),"standalone")
	var names=[]
	for h in w.count_heroes:
		var hero=w.HERO[h]
		check(hero.name not in names and w.Story.biography(w,h)!="","unique "+hero.name)
		names.append(hero.name)
		if h<60:continue
		check(w.birthplace(h) in w.s.cities,"home city "+hero.name)
		var data=w.Battle.exercise(0,0)
		data.lines=[[],[]]
		data.heroes=[h,8]
		var sim=w.Battle.new(data)
		sim.ranks[1].morale=42
		check(sim.cast(0,1) and sim.skill(0,1)==h,"battle skill "+hero.name)
	var candidate=w.House.search(w,45,0)
	check(candidate>=60 and w.hire(45,candidate,0) and w.appoint(45,candidate,0),"search and appoint")
	check(w.dispatch(0,50,51,65,80),"march from Jiangzhou")
	var path=OS.get_temp_dir().path_join("realm-save-%d.dat"%Time.get_ticks_usec())
	var copy=War.new(net)
	check(w.save(path) and copy.restore(path) and copy.s==w.s,"mid-voyage save")
	DirAccess.remove_absolute(path)
	check(not War.new(Network.new(Network.offline())).valid_save(w.s),"different map")
	var invalid=w.s.duplicate(true)
	invalid.realms.pop_back()
	check(not w.valid_save(invalid),"reject missing lord")
	var trade=War.new(net,1,true,true,true)
	D.sign_pact(trade,1,4,D.TRUCE)
	check(D.Terms.act(trade,1,4,D.Terms.TRADE),"foreign trade")
	check(trade.Commerce.send(trade,37,43) and trade.valid_save(trade.s),"cross-border shipment")
	var v=War.new(net,0)
	v.s.ambition=true
	for i in 32:v.s.owners[i]=0
	Goals.update(v)
	check(v.s.realms[0].since<0,"needs four capitals")
	v.s.owners[37]=0
	v.s.tick+=10
	Goals.update(v)
	v.s.tick+=239
	Goals.update(v)
	check(not v.s.outcome,"hold four seats")
	v.s.owners[37]=1
	Goals.update(v)
	check(v.s.realms[0].since<0,"broken hold")
	v.s.owners[37]=0
	Goals.update(v)
	v.s.tick+=240
	Goals.update(v)
	check(v.s.outcome==1,"one day victory")
	print("Realm ",checks," failed ",errors)
	quit(errors)
