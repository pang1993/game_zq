extends "res://tests/jingzhou.gd"
const F=War.Fronts
const R=preload("res://jingzhou/routes.gd")
var north
var classic
var slot=OS.get_temp_dir().path_join("zones-%d.dat"%Time.get_ticks_usec())

func run():
	north=R.new(R.offline("jingxiang"))
	classic=R.new(R.offline("jingzhou"))
	attack()
	interruptions()
	governors()
	files()
	DirAccess.remove_absolute(slot)
	print("Fronts ",checks," failed ",errors)
	quit(errors)

func trial():
	var w=War.new(north,2,true,true,true)
	w.interactive=true
	var z=w.s.fronts[0]
	z.sites=[13,14,15]
	z.chief=8
	z.goal=12
	return w

func attack():
	for gap in [0,6]:
		var w=trial()
		var s=w.s
		var z=s.fronts[0]
		z.spacing=gap
		var before=s.duplicate(true)
		var rows=F.preview(w,z)
		check(s==before and rows.size()==3 and rows[0].due==80,"nonmutating preview")
		check(F.start(w,0) and not F.start(w,0) and s.armies.size()==1 and z.eta==380,"schedule once")
		check(s.grain[13]==before.grain[13] and s.men[15]==70 and s.men[13]==320,"only charge on departure")
		w.advance(150*w.TICK)
		check(s.armies.size()==2 and s.station[8]==13 and w.valid_save(s) and w.save(slot),"mid-march save")
		var copy=War.new(north)
		copy.interactive=true
		check(copy.restore(slot) and copy.s==s,"schedule restored")
		w.advance(150*w.TICK)
		copy.advance(150*w.TICK)
		check(w.pending and w.pending.waves.size()==2 and w.pending==copy.pending,"same contact")
		if not w.pending:continue
		check(w.pending.waves[1].time==3+gap and w.pending.waves[0].time==3+gap*.5,"wave timings")
		check(w.save(slot) and copy.restore(slot) and copy.pending==w.pending,"contact roundtrip")
		var sim=War.Battle.new(w.pending)
		sim.reserve_lane=0
		var predicted=sim.predict()
		sim.advance(3.1+gap*.5)
		var total=0
		for i in 3:total+=sim.ranks[i].start
		var deployed=160 if gap else 410
		check(total==350+deployed and sim.ranks[0].start==105+deployed*3/5,"direct reinforcements north")
		sim.advance(76)
		check(predicted.left==sim.result.left,"forecast preserves assignment")
		var result=w.fast_result()
		check(result.joined==2 and w.complete_battle(result),"all columns arrive")
		check(s.owners[12]==2 and s.men[12]==result.left[0] and not z.active and not s.armies.any(func(o):return o.side==2),"one garrison")
		check(s.careers[8].wins==1 and s.careers[9].wins==1 and s.careers[10].wins==1 and w.valid_save(s),"credit exactly once")
		check(z.log.any(func(t):return "3 路参战，胜" in t),"battle report")

func interruptions():
	var w=trial()
	var z=w.s.fronts[0]
	F.start(w,0)
	w.advance(w.TICK*20)
	check(F.stop(w,0,true) and w.s.armies[0].returning,"recall")
	w.advance(w.TICK*50)
	check(not w.s.armies and w.s.men[15]==420 and w.s.grain[15]<235 and w.valid_save(w.s),"march costs retained")
	w=trial()
	F.start(w,0)
	w.s.grain[14]=0
	w.step()
	check(w.s.fronts[0].rows.size()==2 and w.s.station[10]==14 and w.s.men[14]==230,"loss of food cancels one order")
	check(w.dispatch(2,13,14,8,20),"manual order before muster")
	w.step()
	check(w.s.fronts[0].rows.size()==1 and F.stop(w,0,false) and w.s.armies.size()==2 and w.valid_save(w.s),"manual priority")
	w=trial()
	F.start(w,0)
	w.advance(w.TICK*150)
	var o=w.s.armies[0]
	F.detach(w,o.id)
	check(F.stop(w,0,true) and not o.get("returning",false) and w.s.armies[1].returning,"partial takeover")
	w=trial()
	F.start(w,0)
	w.Diplomacy.sign_pact(w,2,0,w.Diplomacy.TRUCE)
	w.step()
	check(not w.s.fronts[0].active and not w.s.armies and w.valid_save(w.s),"truce cancels unissued legs")
	w=trial()
	w.s.fronts[0].keep=500
	check(not F.start(w,0),"garrison floor")
	w.s.fronts[0].keep=70
	w.s.fronts[0].stock=300
	check(not F.start(w,0),"grain floor")

func governors():
	var w=War.new(classic,2)
	var z=w.s.fronts[0]
	z.sites=[7,8]
	z.chief=10
	z.mode=F.DEFEND
	check(w.dispatch(1,5,8,4,300) and F.start(w,0),"defensive mandate")
	check(w.s.armies.size()==2 and w.s.armies.back().urgent and w.s.men[7]>=z.keep and w.s.grain[7]>=z.stock,"timely relief")
	w.advance(40*w.TICK)
	check(w.s.armies.size()==2 and F.stop(w,0,false) and w.valid_save(w.s),"no double dispatch")
	w=War.new(classic,2)
	z=w.s.fronts[1]
	z.sites=[7,8]
	z.chief=9
	z.mode=F.SUPPLY
	z.stock=80
	w.s.grain[8]=35
	check(F.start(w,1) and w.s.armies.size()==1 and w.s.armies[0].cargo==50,"send a real grain cart")
	w.advance(20*w.TICK)
	check(w.s.armies.size()==1 and w.s.grain[7]>=80 and w.valid_save(w.s),"no duplicate cart")
	w.advance(w.remaining(w.s.armies[0])*w.TICK)
	check(w.s.grain[8]>=80,"delivery")
	w=trial()
	z=w.s.fronts[1]
	z.sites=[10,21]
	z.chief=11
	z.mode=F.DEFEND
	check(F.start(w,1) and F.start(w,0) and w.valid_save(w.s),"two simultaneous sectors")
	check(F.assigned(w,21,0)==1 and F.assigned(w,15,1)==0,"exclusive jurisdiction")

func files():
	var w=trial()
	F.start(w,0)
	for field in ["due","path","units","id"]:
		var data=w.s.duplicate(true)
		data.fronts[0].rows[0][field]=null
		check(not w.valid_save(data),"reject bad "+field)
	var d=w.s.duplicate(true)
	d.fronts[2].sites=[13]
	check(not w.valid_save(d),"duplicate site")
	d.erase("fronts")
	d.version=13
	var file=FileAccess.open(slot,FileAccess.WRITE)
	file.store_var(d)
	file.close()
	check(w.restore(slot) and w.s.fronts==F.initial() and w.s.story==d.story and w.s.armies==d.armies,"legacy campaign")
