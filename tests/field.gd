extends "res://tests/jingzhou.gd"
const Net=preload("res://jingzhou/routes.gd")
const House=War.House
const B=War.Battle
const O=War.Operations
var net
var slot=OS.get_temp_dir().path_join("field-%d.dat"%Time.get_ticks_usec())

func run():
	net=Net.new(Net.offline("jingxiang"))
	recruit()
	tactics()
	contact()
	comeback()
	files()
	DirAccess.remove_absolute(slot)
	print("Field and household ",checks," failed ",errors)
	quit(errors)

func fresh():
	var w=War.new(net,0,true,true,true)
	w.interactive=true
	O.start(w,0)
	return w

func recruit():
	var w=fresh()
	var s=w.s
	check(w.HERO.size()==60 and w.candidates(12)==[13],"initial pool")
	for h in range(20,60):
		check(w.birthplace(h) in s.cities and s.station[h]==w.People.FREE and w.Story.LIVES[h] and h in B.SKILLS,"placement "+str(h))
		var d=B.exercise(0,0)
		d.lines=[[],[]]
		d.heroes=[h,8]
		var b=B.new(d)
		b.ranks[1].morale=42
		check(b.cast(0,1) and b.ranks[1].morale>42,"skill "+str(h))
		b.advance(76)
		check(not b.result.is_empty(),"resolve "+str(h))
	check(House.search(w,15,0)==-1 and House.search(w,12,0)==20,"district")
	check(House.search(w,12,0)<0 and w.hire(12,20,0) and s.station[20]==12,"one search per day")
	check(not House.intrigue(w,20,8) and O.issue(w,0,O.SCOUT,13),"scouting needed")
	s.money[12]=680
	var loyal=s.careers[8].loyalty
	check(House.intrigue(w,20,8) and s.careers[8].loyalty<loyal and not House.intrigue(w,0,8),"shared target cooldown")
	for item in 6:
		check(House.equip(w,20,item) and House.equipped(s,20,item) and w.valid_save(s),"gear "+str(item))
	check(not House.equipped(s,20,0) and w.Careers.stat(w,20,"force")==48,"one weapon")
	var stock=s.money[12]
	check(House.equip(w,20,0) and s.money[12]==stock and w.Careers.stat(w,20,"force")==44,"swap free")
	check(w.dispatch(0,12,11,20,120,0,false,[w.Corps.unit(20,120,3)]) and s.campaign.fatigue[20]==2,"mount and sword")
	check(not House.equip(w,20,1),"no shopping in transit")
	var hero=War.new(net,2)
	check(w.save(slot) and hero.restore(slot) and hero.s==s,"new officer save")
	var bad=s.duplicate(true)
	bad.house.gear[20]=3
	check(not w.valid_save(bad),"duplicate slots")
	w=fresh()
	w.s.careers[8].loyalty=36
	O.issue(w,0,O.SCOUT,13)
	check(House.intrigue(w,0,8) and w.s.factions[8]==0 and w.s.station[8]==12 and w.valid_save(w.s),"defection")

func tactics():
	var data=B.exercise(0,0)
	data.waves=[{"id":1,"hero":20,"name":"诸葛亮","side":0,"time":2.,"men":170,"power":155,"lines":[]},
		{"id":2,"hero":42,"name":"张辽","side":1,"time":3.,"men":100,"power":125,"lines":[]}]
	data.terrain=[2,0,0]
	var b=B.new(data)
	check(not b.field.deploy(b,1,Vector2(4,3)) and b.field.deploy(b,1,Vector2(-7,4)),"deployment bounds")
	b.field.duel=2
	b.field.detached=true
	b.ranks[0].concealed=true
	check(b.field.direct(b,2,Vector2(-3,12)),"flank route")
	var forecast=b.predict()
	check(not b.clock and b.ranks.size()==6 and not b.field.duel_result,"forecast isolation")
	b.advance(3.3)
	check(b.ranks.size()==8 and b.ranks[6].hero==20 and b.ranks[7].side==1 and not b.ranks[0].concealed,"reinforcement and ambush")
	b.advance(75)
	check(b.result==forecast and b.result.joined==2 and b.result.has("duel"),"manual and quick agree")
	for i in 2:
		check(b.result.left[i]<=b.clash.men[i] and b.result.left[i]>=0,"force totals")
	var gate=B.new(B.exercise(0,1))
	check(not gate.field.direct(gate,1,Vector2(5,0)) and not gate.field.deploy(gate,1,Vector2(-6,5)),"no teleport across a gate")
	var fort=B.new(B.exercise(0,2))
	check(fort.siege.bombard(true) and not fort.siege.ram,"trebuchet")
	forecast=fort.predict()
	fort.advance(75)
	check(forecast==fort.result and forecast.stone and forecast.breached==23,"stone shot timings")
	var landing=B.exercise(0,0)
	landing.landing=true
	var results=[]
	for kind in 3:
		var beach=B.new(landing)
		beach.field.landing=kind
		results.append(beach.predict().left)
	check(results[0]!=results[1] and results[2]!=results[1],"beachhead options")

func contact():
	var w=fresh()
	check(w.dispatch(0,12,13,0,420),"first attack")
	for i in 200:
		if w.pending:break
		w.step()
	while w.pending.get("naval",false):
		check(w.complete_battle(w.fast_result()),"water")
		for i in 200:
			if w.pending:break
			w.step()
	check(w.pending.has("contest"),"actual duel")
	if w.pending.has("contest"):
		var b=B.new(w.pending)
		b.field.duel=2
		var p=b.predict()
		var ids=b.generals
		check(w.complete_battle(p),"commit")
		check(w.s.careers[ids[p.duel.winner]].history.any(func(t):return "单挑击退" in t),"award")
		check(w.valid_save(w.s),"after duel")

func advance_to(w,tick):
	while w.s.tick<tick and not w.s.operations.result and not w.s.outcome:
		w.step()
		while w.pending:
			if not w.complete_battle(w.fast_result()):
				check(false,"settle campaign")
				return

func comeback():
	var w=fresh()
	var s=w.s
	check(w.hire(12,13,0) and w.dispatch(0,12,13,13,100),"open with Wen Ping")
	advance_to(w,180)
	check(s.campaign.losses[0]>0 and not s.campaign.wins[0] and s.owners[13]==2,"real opening defeat")
	check(w.recruit(12,0) and O.issue(w,0,O.RING,13),"regroup and besiege")
	advance_to(w,255)
	check(w.dispatch(0,12,13,0,w.affordable([12,13])),"counterattack")
	advance_to(w,1000)
	check(s.operations.result==1 and s.operations.ended==556,"recover after loss")
	var final=s.operations.book.trend.duplicate(true)
	for i in 75:
		w.step()
		while w.pending:w.complete_battle(w.fast_result())
	check(s.operations.book.trend==final and w.valid_save(s),"frozen outcome")

func files():
	var w=fresh()
	var s=w.s
	O.issue(w,0,O.SCOUT,15)
	for i in 362:
		w.step()
		while w.pending:w.complete_battle(w.fast_result())
	check(not w.known(15) and 15 in s.operations.book.intel,"expired report")
	var note=O.Book.old_report(s,15)
	s.men[15]+=50
	check(note==O.Book.old_report(s,15),"no live intelligence")
	var d=s.duplicate(true)
	d.operations.book.trend[0][1]=100
	check(not w.valid_save(d),"bad graph")
	var old=fresh().s
	old.erase("house")
	old.operations.erase("book")
	old.story.ties={1:57,22:82,85:37,190:64}
	for a in [old.station,old.factions,old.careers,old.campaign.fatigue]:a.resize(20)
	var file=FileAccess.open(slot,FileAccess.WRITE)
	file.store_var(old)
	file.close()
	check(w.restore(slot) and w.Story.link(w.s,4,5)==37 and w.Story.link(w.s,9,10)==64 and w.s.careers.size()==60,"legacy relationship stride")
