extends "res://tests/suite.gd"

const N=preload("res://jingzhou/routes.gd")
const P=War.Province
var net
var slot=OS.get_temp_dir().path_join("province-%d.dat"%Time.get_ticks_usec())

func run():
	net=N.new(N.offline())
	seasons()
	governance()
	inventory()
	shipping()
	saves()
	DirAccess.remove_absolute(slot)
	var w=War.new(net,1,true,true,true)
	for i in w.count_sites:
		check(not P.SPECIAL[i].is_empty() and w.s.province[i].bins[0]==2,"specialty")
	for d in 12:
		while w.s.tick<(d+1)*w.DAY and not w.s.outcome:w.step()
		check(w.valid_save(w.s),"full year")
	check(w.s.province.any(func(p):return p.shop>0),"AI industry")
	print("Province ",checks," failed ",errors)
	quit(errors)

func seasons():
	var w=War.new(net,1)
	var s=w.s
	var p=s.province[7]
	check(P.cycle(w)==0 and not P.set_duty(w,12,1,1),"ownership")
	var a=P.estimate(w,7,0)
	P.set_duty(w,7,1,1)
	var b=P.estimate(w,7,0)
	P.set_duty(w,7,1,2)
	var c=P.estimate(w,7,0)
	check(a.food>b.food and b.cash>a.cash and b.goods>a.goods and c.order>a.order and c.trust>a.trust,"policy trade-offs")
	var skies=[]
	for q in 12:
		for i in w.count_sites:
			var r=P.estimate(w,i,q)
			if not skies.has(r.sky):skies.append(r.sky)
	check(skies.size()==5,"weather cycle")
	check(P.estimate(w,7,2).food>P.estimate(w,7,3).food,"autumn vs winter")
	check(P.estimate(w,7,0,2).food>c.food,"farm")
	s.cities[7].levels[1]=2
	check(P.estimate(w,7,0).cash>c.cash,"market")
	s.tick=719
	s.grain[7]=0
	s.men[7]=510
	var forecast=w.outlook(7,s.economy[7])
	check(not w.Rations.urgent(w,7),"season before wages")
	w.step()
	check(s.money[7]==forecast.money and s.grain[7]==forecast.grain and p.order==c.order and p.bins[0]==4,"midnight projection")
	check(s.economy[7].trust==forecast.trust and p.records.size()==1,"quarter ledger")
	var total=s.people[7]+s.people[8]
	p.order=30
	s.province[8].order=100
	var before=s.people[7]
	P.migrate(w)
	check(s.people[7]<before and total==s.people[7]+s.people[8] and s.province[8].records.front().contains("迁入"),"migration conserves residents")
	s.people[7]=240
	P.migrate(w)
	check(s.people[7]==240,"migration floor")
	s.grain[7]=10
	check(P.work(w,7,1,0) and not P.work(w,7,1,0) and p.order==50,"patrol once")

func governance():
	var w=War.new(net,1)
	var s=w.s
	var e=s.economy[7]
	var p=s.province[7]
	w.appoint(7,4,1)
	s.money[7]=150
	s.grain[7]=160
	s.cities[7].levels[1]=1
	e.sector=2
	w.Economy.configure(w,7,1,2,40,160,120)
	check(w.Economy.delegate(w,7)!="售往当阳" and not p.trip,"cash reserve")
	w.Economy.configure(w,7,1,2,40,40,200)
	check(w.Economy.delegate(w,7)!="售往当阳" and not p.trip,"grain reserve")
	w.Economy.configure(w,7,1,2,40,40,120)
	var old=s.duplicate(true)
	var view=w.outlook(7,e)
	check(old==s and view.action.begins_with("售往") and view.cost in [3,4] and view.food==2,"preview trade")
	w.advance(160*w.TICK)
	check(p.trip and view.grain==s.grain[7] and view.money==s.money[7],"forecast exact")
	w.Economy.configure(w,7,1,0,40,40,120)
	check(p.trip and w.outlook(7,e).action=="亲理","takeover keeps orders")
	p.order=32
	e.mode=1
	check(w.Economy.delegate(w,7)=="巡防","security first")

func inventory():
	for k in [1,2,3]:
		var w=War.new(net,1,false,true)
		var s=w.s
		s.money[7]=230
		var p=s.province[7]
		check(not P.work(w,7,1,k+1) and not P.work(w,7,0,1),"shop prerequisite")
		check(P.work(w,7,1,1) and not P.work(w,7,1,2),"one day's labor")
		s.tick=240
		check(P.work(w,7,1,1),"upgrade")
		s.tick=480
		check(P.work(w,7,1,k+1) and p.bins[k]==2 and p.bins[0]==1,"produce double")
		match k:
			1:
				check(w.levy(7)[1]==28 and w.recruit(7,1) and not w.recruit(7,1),"levy discount")
			2:
				check(w.hire(7,15,1) and w.dispatch(1,7,8,15,0) and p.bins[2]==2,"officer only")
				check(w.dispatch(1,7,8,4,100) and s.campaign.fatigue[4]==4,"march fatigue")
			3:
				check(w.Navy.quote(w,7,0).money==12 and w.Navy.build(w,1,7,0) and not w.Navy.build(w,1,7,0),"lumber")
		check(p.bins[k]==1 and w.valid_save(s),"consume only on success")

func shipping():
	var w=War.new(net,1,false,true)
	var s=w.s
	var p=s.province[5]
	s.owners[7]=2
	s.station[4]=5
	check(not P.send(w,5,7,1,0) and not P.send(w,6,7,1,0) and not P.send(w,5,4,1,2),"route, ownership and stock")
	check(P.send(w,5,6,1,0) and not P.send(w,5,4,1,0),"one per day")
	check(w.Navy.assign(w,2,7,w.Navy.BLOCK,6),"block trade")
	w.step()
	check(not p.trip and p.records.front().contains("中断") and p.bins[0]==1,"lost at blockade")
	w=War.new(net,1)
	s=w.s
	p=s.province[7]
	p.bins[2]=1
	s.province[8].bins[2]=8
	s.province[8].shop=2
	check(P.send(w,7,8,1,2),"transfer")
	check(not P.work(w,8,1,3) and w.valid_save(s),"reserve incoming slot")
	s.tick=p.trip.due
	P.advance(w)
	check(s.province[8].bins[2]==9 and not p.trip,"inventory delivered")
	s.tick=480
	P.send(w,7,8,1,0)
	P.capture(w,8)
	check(not p.trip and s.province[8].order==52,"capture cancels trade")
	p.duty=2
	p.shop=2
	P.capture(w,7)
	check(p.duty==0 and p.shop==2 and not p.records,"no inherited policy")

func saves():
	var w=War.new(net,1)
	var s=w.s
	var t=P.offer(w,7,8,0)
	var cash=s.money[7]
	check(P.send(w,7,8,1,0),"start trade")
	var copy=War.new(net,1)
	check(w.save(slot) and copy.restore(slot) and copy.s==s,"in transit")
	for key in ["order","shop","duty","made","sent","patrol","bins","trip","records"]:
		var bad=s.duplicate(true)
		bad.province[7][key]=999
		check(not copy.valid_save(bad),"invalid "+key)
	for key in ["price","due","kind","to","side"]:
		var bad=s.duplicate(true)
		bad.province[7].trip[key]=999
		check(not copy.valid_save(bad),"invalid trip "+key)
	var missing=s.duplicate(true)
	missing.erase("province")
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_var(missing)
	f.close()
	check(not copy.restore(slot) and copy.s==s,"reject incomplete save without changing game")
	var income=w.income(7)[1] if 80+t.ticks>=240 else 0
	for n in t.ticks:
		w.step()
		copy.step()
	check(copy.s==w.s and not s.province[7].trip and s.money[7]==cash+income+t.price-t.cost,"single payment")
