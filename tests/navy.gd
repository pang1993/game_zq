extends "res://tests/jingzhou.gd"

const R=preload("res://jingzhou/routes.gd")
const N=War.Navy
const D=War.Diplomacy
var routes
var slot

func reload_war(w):
	var copy=War.new(routes)
	copy.interactive=true
	check(w.save(slot) and copy.restore(slot),"water campaign reload")
	check(copy.s==w.s and copy.pending==w.pending,"preserve exact encounter and resources")
	return copy

func convoy(guarded,block):
	var w=War.new(routes,1,true,true)
	w.interactive=true
	check(N.build(w,0,11,1),"build enemy squadron")
	w.advance(90*w.TICK)
	for k in [D.TRUCE,D.GIFT,D.ALLY]:check(D.act(w,1,2,k),"sign alliance")
	check(N.assign(w,2,10,N.PATROL),"station crossing patrol")
	check(N.assign(w,1,20,N.ESCORT if guarded else N.PATROL),"cover mode")
	if block:check(N.assign(w,0,11,N.BLOCK,10),"block Zhongxiang")
	check(D.aid(w,1,2,20,10),"aid from Shayang")
	w.advance(80*w.TICK)
	if block:
		check(w.pending.get("naval",false) and w.pending.origin==20 and w.pending.at==10,"midstream")
		w=reload_war(w)
		var verdict=w.fast_result()
		var fake=verdict.duplicate(true)
		fake.hulls[0][0]+=1
		check(not w.complete_battle(fake) and w.pending,"reject forged result")
		check(verdict.winner==(0 if guarded else 1) and w.complete_battle(verdict),"cover changes outcome")
		check(w.valid_save(w.s),"surviving cargo valid")
		if guarded:
			check(w.s.navy.bases[20].ships[0].hp<78 and N.blocker(w,1,20,10)<0,"damage stays, blockade lifted")
			w=reload_war(w)
		else:check(w.s.navy.bases[11].mode==N.BLOCK,"blockade holds")
	else:check(not w.pending,"peaceful passage")
	w.advance(80*w.TICK)
	check(w.valid_save(w.s),"valid on arrival")
	check(D.pair(w.s,1,2).trust==(48 if guarded or not block else 40),"trust only after arrival")
	return w.s.grain[10]

func land(cross):
	var w=War.new(routes,0,true,true)
	w.interactive=true
	check(w.dispatch(0,12,13,0,320,20),"launch")
	if cross:check(w.dispatch(2,13,12,8,80),"opposite army")
	else:
		check(N.assign(w,2,13,N.PATROL),"patrol")
		check(N.warning(w,[12,13])!="","forewarn")
	w.advance(80*w.TICK)
	check(w.pending.get("naval",false) and (w.pending.orders[1]!=null)==cross,"naval contact before landing")
	w=reload_war(w)
	var verdict=w.fast_result()
	check(verdict.winner==0 and w.complete_battle(verdict) and w.s.owners[13]==2,"crossing alone cannot take Fancheng")
	check(w.valid_save(w.s),"afloat save")
	w.advance(80*w.TICK)
	check(w.pending.at==13 and not w.pending.get("naval",false) and w.pending.men[0]<320 and w.pending.order.cargo<20,"land with survivors")
	print("Fancheng survivors ",w.pending.men[0])
	check(w.complete_battle(w.fast_result()) and w.valid_save(w.s),"shore battle resolution")

func zhijiang():
	# The original 40-man escort can fight alongside the resident squadron.
	var w=War.new(R.new(R.offline("jingzhou")),1,false,true)
	w.interactive=true
	check(N.assign(w,2,7,N.BLOCK,6) and w.Logistics.send(w,1,5,6,40,true),"Yangtze escort")
	var garrison=w.s.men[6]
	var stores=w.s.grain[6]
	w.advance(100*w.TICK)
	check(w.pending.get("naval",false) and w.complete_battle(w.fast_result()),"engage blockade")
	check(w.s.armies.front().men==38 and w.valid_save(w.s),"escort losses persist")
	w.advance(50*w.TICK)
	check(w.s.men[6]==garrison+38 and w.s.grain[6]==stores+40 and w.valid_save(w.s),"survivors enter port")

func fleets():
	var w=War.new(routes,0,true,true)
	var f=w.s.navy.bases[1]
	check(not N.build(w,0,0,2) and not N.build(w,2,1,1),"dock and owner")
	check(N.transfer(w,0,1,2) and N.room(w.s,2)==1,"reserve berth")
	check(N.build(w,0,2,1) and not N.transfer(w,0,1,2),"no double booking")
	w=reload_war(w)
	w.advance(100*w.TICK)
	check(w.s.navy.bases[2].ships.size()==4 and not w.s.navy.moves,"fleet arrives")
	f=w.s.navy.bases[1]
	f.ships[0].hp=6
	check(N.build(w,0,1,3) and not N.ready(w.s,1),"in repair")
	w.advance(40*w.TICK)
	check(f.ships[0].hp==78 and N.ready(w.s,1),"repair complete")
	var data=w.s.duplicate(true)
	data.navy.bases[1].ships[0].hp=1000
	check(not w.valid_save(data),"invalid ship rejected")
	w=War.new(routes,2,true,true)
	w.interactive=true
	check(N.assign(w,0,11,N.BLOCK,10) and not N.assign(w,0,11,N.BLOCK,10),"block once")
	var grain=w.s.grain[10]
	check(N.sortie(w,2,10),"breakout")
	w=reload_war(w)
	var fight=N.River.new(w.pending)
	check(fight.command(8) and w.complete_battle(fight.result),"ordered retreat")
	check(w.s.grain[10]==grain-8 and not w.s.navy.sortie and w.valid_save(w.s),"charge only once")
	D.sign_pact(w,0,2,D.TRUCE)
	check(w.s.navy.bases[11].mode==N.ESCORT and not N.assign(w,0,11,N.BLOCK,10),"truce lifts blockade")
	w=War.new(routes,0,true,true)
	check(N.assign(w,0,11,N.BLOCK,10),"timed blockade")
	w.s.tick+=2*w.DAY
	N.advance(w)
	check(w.s.navy.bases[11].mode==N.ESCORT,"blockade expires")
	var old=w.s.duplicate(true)
	old.version=11
	old.erase("navy")
	var file=FileAccess.open(slot,FileAccess.WRITE)
	file.store_var(old)
	file.close()
	check(w.restore(slot) and not w.s.navy and w.s.version==13,"migration keeps former rules")

func run():
	routes=R.new(R.offline("jingxiang"))
	slot=OS.get_temp_dir().path_join("jz-ships-%d.dat"%Time.get_ticks_usec())
	fleets()
	zhijiang()
	var loss=convoy(false,true)
	var win=convoy(true,true)
	var free=convoy(false,false)
	print("Zhongxiang stocks ",[loss,win,free])
	check(win-loss==30 and free-loss==40,"net effect on grain")
	land(false)
	land(true)
	for side in 3:
		var w=War.new(routes,side,true,true)
		for day in 6:
			w.advance(w.DAY*w.TICK)
			check(w.valid_save(w.s),"AI campaign %d day %d"%[side,day])
		check(w.s.navy.history.size()>0,"AI fleet activity")
	DirAccess.remove_absolute(slot)
	print("Navy ",checks," failed ",errors)
	quit(errors)
