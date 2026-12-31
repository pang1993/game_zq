extends "res://tests/suite.gd"
const Network=preload("res://jingzhou/routes.gd")
const D=War.Diplomacy
const T=D.Terms
const C=War.Commerce
var net

func run():
	net=Network.new(Network.offline())
	for n in range(3,War.LORD.size()+1):
		for a in n:
			var w=War.new(net,a,true,true,true,n)
			check(w.valid_save(w.s) and w.s.owners[w.scenario.home[a]]==a,"roster %d/%d"%[a,n])
			check(w.s.diplomacy.pairs.size()==n*(n-1)/2,"pair count")
			for b in n:
				if b!=a:
					var p=D.pair(w.s,a,b)
					check(p==D.pair(w.s,b,a) and p.a==mini(a,b) and p.b==maxi(a,b),"symmetric endpoints")
			if n>3:check(not w.Operations.start(w,0),"chapters require historical line-up")
	contracts()
	freight()
	inheritance()
	goal()
	print("Treaties ",checks," failed ",errors)
	quit(errors)

func contracts():
	var w=War.new(net,0,true,true,false,6)
	var s=w.s
	D.sign_pact(w,0,3,D.ALLY)
	D.sign_pact(w,0,1,D.ALLY)
	check(w.valid_save(s) and D.status(s,3,1)==D.WAR,"independent allies")
	check(not w.march_path(12,10),"no implied transit")
	check(T.act(w,0,3,T.ACCESS) and w.march_path(12,10)==[12,11,10],"allied transit")
	check(w.dispatch(0,12,10,0,180),"march beyond a treaty border")
	var o=s.armies[0]
	o.elapsed=w.routes.leg_duration(o)
	w.resolve()
	check(o.leg==1 and s.owners[11]==3 and w.valid_save(s),"through allied garrison")
	w=War.new(net,0,true,true,false,6)
	s=w.s
	D.sign_pact(w,0,3,D.ALLY)
	check(T.act(w,0,3,T.DEFEND),"joint defense")
	check(w.dispatch(2,13,12,8,170),"attack ally")
	var men=s.men[12]+s.men[11]
	T.maintain(w)
	T.maintain(w)
	check(s.men[12]==440 and s.men[12]+s.men[11]==men,"defend once, conserve troops")
	check(D.act(w,0,3,D.BREAK) and not D.pair(s,0,3).defend,"end protection")
	check(w.valid_save(s),"defense save")
	w=War.new(net,0,true,true,false,6)
	s=w.s
	s.men[12]=8000
	s.grain[12]=0
	s.unfed[12]=9
	check(not T.act(w,0,3,T.GRAIN),"retain frontier grain")
	s.grain[8]=300
	check(T.act(w,0,3,T.GRAIN) and s.grain[12]==31 and not s.unfed[12] and w.valid_save(s),"requested grain pays debt")
	w=War.new(net,0,true,true,false,4)
	s=w.s
	for i in [4,5,6,7,20,10,13,14,15,16,19,21]:T.transfer(w,i,0,false)
	check(T.act(w,0,3,T.VASSAL) and s.outcome==1 and w.valid_save(s),"unite with a vassal")
	w=War.new(net,0,true,true,true,6)
	check(T.act(w,0,3,T.CEDE,12),"cede city")
	check(w.s.owners[12]==3 and w.s.station[0]!=12 and not w.hostile(0,3) and w.valid_save(w.s),"garrison stays and governor withdraws")
	check(not T.act(w,0,3,T.CEDE,12),"no double cession")

func freight():
	var w=War.new(net,0,true,true)
	var s=w.s
	check(not C.send(w,3,7),"closed border")
	D.sign_pact(w,0,1,D.TRUCE)
	check(T.act(w,0,1,T.TRADE),"open border")
	var q=C.quote(w,3,7)
	var cash=s.money[3]+s.money[7]
	var troops=s.men[3]
	check(q.path.size()>2 and q.port and C.send(w,3,7,true),"multi-leg river")
	check(not C.send(w,3,4) and not w.Province.send(w,3,2,0,0),"one team")
	check(s.men[3]==troops-30 and s.money[3]+s.money[7]==cash-q.cost-q.price,"escort and deposit")
	var file=OS.get_temp_dir().path_join("trade-%d.dat"%Time.get_ticks_usec())
	var copy=War.new(net)
	check(w.save(file) and copy.restore(file) and copy.s==s,"saved contract")
	DirAccess.remove_absolute(file)
	var bad=s.duplicate(true)
	bad.foreign[0].path[1]=999
	check(not w.valid_save(bad),"invalid route")
	bad=s.duplicate(true)
	bad.realms[0].lord=1
	bad.realms[1].lord=0
	check(not w.valid_save(bad),"circular allegiance")
	T.act(copy,0,1,T.TRADE)
	C.advance(copy)
	C.advance(copy)
	check(not copy.s.foreign and copy.s.money[7]==165 and copy.s.men[3]==troops,"embargo refunds once")
	while s.foreign:
		s.tick=s.foreign[0].due
		C.advance(w)
	check(s.money[3]+s.money[7]==cash-q.cost and s.men[3]==troops and s.province[7].bins[0]==3,"single settlement and tariff")
	w=War.new(net,1,true,true,false,6)
	s=w.s
	D.sign_pact(w,3,5,D.TRUCE)
	T.act(w,3,5,T.TRADE)
	check(C.send(w,11,10),"merchant at ford")
	check(C.intercept(w,s.foreign[0],1) and not s.foreign and s.diplomacy.honor[1]==-8,"raid adjacent trade")
	check(w.valid_save(s),"raid save")

func inheritance():
	var w=War.new(net,0,true,true,true,6)
	var s=w.s
	check(not T.act(w,0,3,T.YIELD),"strong opponent declines")
	s.men[12]=5000
	var money=s.money[8]+s.money[12]
	check(T.act(w,0,3,T.MONEY) and not T.act(w,0,3,T.GRAIN),"one demand")
	check(money==s.money[8]+s.money[12],"money conserved")
	check(T.act(w,0,3,T.VASSAL) and s.realms[3].lord==0,"vassal")
	check(not D.act(w,0,3,D.BREAK) and w.valid_save(s),"cannot bypass release")
	s.tick=w.DAY
	var before=s.money[12]
	T.maintain(w)
	check(s.money[12]==before+12,"tribute")
	check(T.act(w,0,3,T.FREE) and s.realms[3].lord<0 and w.valid_save(s),"independence")
	T.transfer(w,9,0,false)
	check(T.act(w,0,3,T.YIELD),"accept capitulation")
	check(3 not in s.owners and s.realms[3].fallen and s.factions[59]==0 and w.valid_save(s),"inheritance and officer allegiance")

func goal():
	var w=War.new(net,0,true,true,false,4)
	var s=w.s
	s.ambition=true
	for i in [4,5,6,7,8,9]:T.transfer(w,i,0,false)
	w.Operations.update(w)
	check(s.realms[0].since==s.tick and not s.outcome,"start hegemony")
	s.tick+=w.DAY-1
	w.Operations.update(w)
	check(not s.outcome,"must hold for a day")
	T.transfer(w,7,1,false)
	w.Operations.update(w)
	check(s.realms[0].since<0,"lost seat resets clock")
	T.transfer(w,7,0,false)
	w.Operations.update(w)
	s.tick+=w.DAY
	w.Operations.update(w)
	check(s.outcome==1 and w.valid_save(s),"hegemony victory")
