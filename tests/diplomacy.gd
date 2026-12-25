extends "res://tests/jingzhou.gd"
const D=War.Diplomacy
const L=War.Logistics
const Network=preload("res://jingzhou/routes.gd")
var north
var classic
var slot

func allied():
	var w=War.new(north,1,true)
	check(D.act(w,1,0,D.TRUCE),"cease fire")
	check(not D.act(w,1,0,D.ALLY),"requires goodwill")
	check(D.act(w,1,0,D.GIFT) and not D.act(w,1,0,D.GIFT),"limited gifts")
	check(D.act(w,1,0,D.ALLY) and D.ally(w.s,0)==1,"alliance")
	return w

func troops():
	var w=War.new(north,1,true)
	check(w.dispatch(0,3,4,1,220,10) and w.dispatch(1,5,3,5,230,10),"opposing columns")
	w.advance(10*w.TICK)
	var food=w.s.grain[3]
	check(w.threats().size()==1 and D.act(w,1,0,D.TRUCE),"stop offensive")
	check(not w.threats() and not w.threats(0) and w.s.armies.all(func(o):return o.returning),"mutual recall")
	check(w.valid_save(w.s) and w.save(slot),"recall persisted")
	var copy=War.new(north)
	check(copy.restore(slot) and copy.s==w.s,"restore ceasefire")
	w.advance(25*w.TICK)
	check(not w.s.armies and w.s.grain[3]==food+10 and w.s.men[3]==320 and w.s.men[5]==320,"return men and cargo, no cost refund")
	check(not w.dispatch(0,3,4,1,200) and not w.dispatch(1,5,3,5,200),"symmetric protection")
	check(w.dispatch(1,5,4,5,200),"can reinforce border")
	check(not w.Corps.redirect(w,w.s.armies[0],3),"no redirect into treaty")
	check(w.dispatch(1,7,10,4,180),"third front remains active")
	var p=D.pair(w.s,0,1)
	w.s.tick=p.until-1
	D.advance(w)
	check(not w.hostile(1,0),"last protected tick")
	w.s.tick+=1
	D.advance(w)
	check(w.hostile(1,0) and w.s.diplomacy.honor==[4,4,0] and not D.act(w,0,1,D.TRUCE),"expiry and cooldown")
	w=War.new(classic,1,true)
	check(L.send(w,2,7,8,40) and L.raid(w,1,5,w.s.serial),"riders sent")
	w.advance(15*w.TICK)
	check(D.act(w,1,2,D.TRUCE) and not L.options(w,1,w.s.armies[0]),"peace blocks raid")
	check(w.s.armies[1].leg==1 and w.valid_save(w.s),"riders turn back")
	w.advance(40*w.TICK)
	check(w.s.men[5]==430 and not L.raid_for(w,1),"riders return empty")

func supplies():
	var w=allied()
	check(w.s.money[7]==40 and w.s.money[12]==230,"fees and gift")
	check(not D.aid(w,0,1,12,4),"only connected borders")
	check(D.aid(w,0,1,3,4) and not D.aid(w,0,1,3,4),"one shipment per day")
	check(w.s.grain[3]==120 and L.incoming(w,4)==40,"real shipment")
	check(D.coordinate(w,1,0,10) and w.Strategy.choose(w,0)==10,"ally prioritizes requested attack")
	check(not D.coordinate(w,1,0,13),"request cooldown")
	check(w.valid_save(w.s) and w.save(slot),"save request and shipment")
	var copy=War.new(north)
	check(copy.restore(slot) and copy.s==w.s,"restore coordination")
	w.advance(w.remaining(w.s.armies[0])*w.TICK)
	check(w.s.grain[4]==104 and D.pair(w.s,0,1).trust==48,"delivery improves relations")
	var before=D.proposal(copy,1,2,D.TRUCE).score
	check(D.act(copy,1,0,D.BREAK) and copy.hostile(0,1),"break pact")
	check(copy.s.diplomacy.honor[1]==-25 and D.proposal(copy,1,2,D.TRUCE).score==before-25,"third party weighs betrayal")
	check(copy.valid_save(copy.s) and not D.act(copy,0,1,D.TRUCE),"betrayal lock")
	copy.advance(copy.remaining(copy.s.armies[0])*copy.TICK)
	check(copy.s.grain[3]==160 and copy.s.grain[4]==64,"betrayed shipment recalled")
	w=allied()
	D.aid(w,0,1,3,4)
	w.s.owners[4]=2
	w.advance(w.remaining(w.s.armies[0])*w.TICK)
	check(w.s.grain[4]==64 and w.s.grain[3]==160,"no delivery after capture")

func politics():
	var w=War.new(north,1,true)
	var base=War.new(north,1)
	check(not D.act(base,1,0,D.TRUCE) and not base.Strategy.redeploy(base,1),"baseline")
	check(not w.Strategy.redeploy(w,1),"no peace reserve")
	check(D.act(w,1,0,D.TRUCE),"quiet west")
	check(w.Strategy.redeploy(w,1),"free a western reserve")
	if w.s.armies:
		var o=w.s.armies[0]
		print("Wu reserve ",w.SITES[o.path[0]][0]," -> ",w.SITES[o.path[-1]][0]," ",o.men," / ",o.cargo)
		check(o.path[0]==5 and o.path[-1]==20 and o.cargo>0,"Yiling to Shayang")
	w=War.new(north,1,true)
	w.s.men[15]+=800
	D.council(w)
	check(D.inbox(w.s)==0 and w.valid_save(w.s),"invite against dominant Cao")
	check(D.answer(w,0,false) and D.inbox(w.s)<0 and w.hostile(1,0),"reject invitation")
	w=War.new(north,2,true)
	w.s.men[15]+=800
	D.council(w)
	check(not w.hostile(1,0),"AI treaty")
	w.s.tick+=w.DAY
	D.council(w)
	check(D.status(w.s,0,1)==D.ALLY and w.valid_save(w.s),"AI coalition")
	w=allied()
	w.s.grain[4]=0
	D.council(w)
	check(L.incoming(w,4)==40,"allied AI sends supplies")
	var bad=w.s.duplicate(true)
	bad.diplomacy.pairs[2].objective=555
	check(not w.valid_save(bad),"reject bad objective")
	bad=w.s.duplicate(true)
	bad.diplomacy.pairs[2].until=-1
	check(not w.valid_save(bad),"reject expired pact")
	bad=w.s.duplicate(true)
	bad.armies[0].recipient=0
	check(not w.valid_save(bad),"reject invalid freight")
	var old=base.s.duplicate(true)
	old.erase("diplomacy")
	old.version=10
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_var(old)
	f.close()
	check(w.restore(slot) and w.s==base.s,"v10 resumes with diplomacy disabled")

func run():
	north=Network.new(Network.offline("jingxiang"))
	classic=Network.new(Network.offline("jingzhou"))
	slot=OS.get_temp_dir().path_join("diplomacy-%d.dat"%Time.get_ticks_usec())
	troops()
	supplies()
	politics()
	DirAccess.remove_absolute(slot)
	print("Diplomacy ",checks," failed ",errors)
	quit(errors)
