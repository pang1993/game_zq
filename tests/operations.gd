extends "res://tests/jingzhou.gd"
const O=War.Operations
const R=preload("res://jingzhou/routes.gd")
var network
var slot=OS.get_temp_dir().path_join("operations-%d.dat"%Time.get_ticks_usec())

func trial(c=0,f=0):
	var w=War.new(network,f,true,true,true)
	check(O.start(w,c),"start")
	return w

func run():
	network=R.new(R.offline("jingxiang"))
	for c in 3:
		for f in 3:
			var w=trial(c,f)
			check(w.valid_save(w.s),"new %d %d"%[c,f])
			for n in 700:
				w.step()
				if n%100==0:check(w.valid_save(w.s),"step %d %d %d"%[c,f,n])
	campaigns()
	signals()
	council()
	progress()
	files()
	DirAccess.remove_absolute(slot)
	print("Operations ",checks," failed ",errors)
	quit(errors)

func reported(w,word):
	return w.s.operations.reports.any(func(line):return word in line)

func play(w,ticks):
	for n in ticks:
		if w.s.operations.result or w.s.outcome:break
		w.step()
		while w.pending:
			var r=w.fast_result()
			if not w.complete_battle(r):
				check(false,"fast battle settlement")
				return

func campaigns():
	# Identical fresh starts. Only issue player orders, then use the default
	# battle deployment, including river crossings and AI reinforcements.
	var survivors=[]
	for tactic in [-1,O.RING,O.CUT]:
		var w=trial()
		w.interactive=true
		var s=w.s
		var force=420
		if tactic==O.RING:
			check(O.issue(w,0,O.RING,13) and w.dispatch(0,17,16,2,300),"pressure and western approach")
			play(w,160)
			check(reported(w,"发现围军") and reported(w,"围困解除"),"rush breaks siege")
			check(O.issue(w,0,O.RING,13),"restore siege")
			play(w,190)
			check(s.owners[16]==0,"second bank captured")
			force=330
		elif tactic==O.CUT:
			check(O.issue(w,0,O.CUT,13),"cut")
			play(w,170)
			check(reported(w,"接济樊城") and reported(w,"粮道恢复"),"defender resupplies")
			check(O.issue(w,0,O.CUT,13),"renew interdiction")
			play(w,240)
			check(s.unfed[13]>0 and s.grain[13]==0,"starve")
			force=320
		check(w.dispatch(0,12,13,0,force),"advance")
		play(w,590)
		if tactic==-1:check(reported(w,"发现主力进军"),"react to direct attack")
		check(s.operations.result==1 and s.operations.hold[0]==240 and not s.outcome,"win and continue %d"%tactic)
		check(w.valid_save(s),"result save")
		survivors.append(s.men[13])
		print("Xiangfan ",tactic," force ",force," tick ",s.tick," remaining ",s.men[13])
	check(survivors[0]!=survivors[1] and survivors[1]!=survivors[2],"different campaign outcomes")
	var han=trial(1,1)
	han.interactive=true
	check(han.dispatch(1,7,20,4,260,0,true) and O.issue(han,1,O.CUT,10),"reinforce river port")
	play(han,205)
	check(han.dispatch(1,20,10,7,500),"cross Han")
	play(han,630)
	check(han.s.operations.result==1,"control crossing")
	var south=trial(2,1)
	south.interactive=true
	check(War.Diplomacy.act(south,1,0,War.Diplomacy.TRUCE),"secure flank")
	check(War.Logistics.send(south,1,6,7,80) and south.dispatch(1,5,7,5,240),"feed Jiangling")
	check(O.issue(south,1,O.RING,9),"besiege Jingmen")
	play(south,180)
	check(south.s.grain[7]>80 and south.dispatch(1,7,9,4,450),"counterattack")
	play(south,600)
	check(south.s.operations.result==1,"hold Jiangling")
	print("Han / Jiangling ",han.s.operations.ended," / ",south.s.operations.ended)

func signals():
	var w=trial()
	var s=w.s
	check(not w.known(15) and not O.issue(w,0,O.TRAP,15) and not O.issue(w,0,O.RING,15),"fog and range")
	check(w.dispatch(2,15,21,9,120) and not w.seen_armies(),"hidden in rear")
	check(O.issue(w,0,O.SCOUT,15) and w.known(15) and w.seen_armies().size()==1,"scout exposes column")
	check(not O.issue(w,0,O.RING,13) and s.grain[12]==222,"no double spend")
	s.tick+=360
	check(not w.known(15) and not w.seen_armies(),"scout expires")
	w=trial()
	w.interactive=true
	check(O.issue(w,0,O.TRAP,12),"trap")
	for i in 30:w.step()
	check(O.issue(w,0,O.BAIT,13),"bait")
	for i in 110:
		w.step()
		if w.pending:break
	check(w.pending.get("ambush",false) and reported(w,"受诱出击"),"bait drew real army")
	if w.pending:
		var replay=trial()
		replay.interactive=true
		check(w.save(slot) and replay.restore(slot) and replay.pending==w.pending,"ambush contact restore")
		check(w.complete_battle(w.fast_result()) and not O.find(w,O.TRAP,12),"consume once")
	w=trial()
	w.interactive=true
	check(O.issue(w,0,O.SCOUT,13) and O.issue(w,2,O.TRAP,13),"scout enemy trap")
	check(w.dispatch(0,12,13,0,420),"scouted attack")
	for n in 80:
		w.step()
		if w.pending:break
	check(w.pending.get("warned",false) and w.pending.power[0]==roundi(w.column_power(w.pending.order)*.9),"reduce ambush after scouting")
	w=trial()
	check(O.issue(w,0,O.RING,13) and War.Diplomacy.act(w,0,2,1),"truce")
	w.step()
	check(not w.s.operations.orders,"end hostile scheme on treaty")
	w=trial()
	check(O.issue(w,0,O.RING,13) and w.dispatch(0,12,13,0,480),"withdraw besiegers")
	w.step()
	check(not O.find(w,O.RING,13),"no phantom siege")

func council():
	var w=trial()
	check(w.dispatch(0,11,12,3,120),"muster")
	O.Council.react(w,2)
	check(reported(w,"察觉邻境集结") and w.committed(2,13),"anticipate assault")
	w=trial(2,1)
	check(w.dispatch(1,20,7,7,100),"open rear")
	O.Council.react(w,2)
	check(reported(w,"乘虚突袭沙洋港") and w.committed(2,20),"raid empty rear")
	w=trial(2,1)
	check(War.Logistics.send(w,1,7,20,30),"road convoy")
	check(O.Council.intercept(w,2),"intercept grain")
	w=trial()
	w.s.campaign.peak[2]=w.s.owners.count(2)+3
	O.Council.react(w,2)
	check(w.s.operations.rest[2]>w.s.tick and War.Diplomacy.inbox(w.s)==2 and w.valid_save(w.s),"contract and seek peace")
	w=trial(0,1)
	check(w.dispatch(2,14,12,10,120),"long column")
	for j in 98:w.step()
	check(O.Council.coordinate(w,2) and w.committed(2,12),"staggered advance")
	check(w.s.armies.filter(func(o):return o.side==2 and o.path[-1]==12).size()==2,"two real columns")

func progress():
	var w=trial()
	var s=w.s
	s.owners[13]=0
	for i in 230:O.score(w)
	s.owners[12]=2
	O.score(w)
	check(not s.operations.hold[0] and not s.operations.steady[0],"interrupted hold resets")
	s.owners[12]=0
	for i in 240:O.score(w)
	check(s.operations.result==1 and s.operations.stage[0]==1,"first objective")
	s.owners[15]=0
	O.score(w)
	O.score(w)
	check(s.operations.stage[0]==3,"post victory strategy")
	w=trial()
	w.s.tick=O.deadline(w.s)
	O.score(w)
	check(w.s.operations.result==-1,"deadline")
	w=trial()
	w.s.owners[12]=2
	for i in 240:O.score(w)
	check(w.s.operations.result==-1 and w.s.operations.hold[2]==240,"opponent wins")

func files():
	var w=trial()
	var copy=War.new(network)
	check(O.issue(w,0,O.CUT,13),"save active operation")
	for n in 65:w.step()
	check(w.save(slot) and copy.restore(slot) and copy.s==w.s,"restore timers, report, convoy")
	for i in 135:
		w.step()
		copy.step()
	check(w.s==copy.s,"identical continuation")
	var malformed=w.s.duplicate(true)
	malformed.operations.orders.append({"side":0,"base":12,"at":29,"enemy":2,"kind":2,"until":300})
	check(not w.valid_save(malformed),"invalid post")
	for key in ["orders","chapter","reports","stage","result"]:
		var bad=w.s.duplicate(true)
		bad.operations[key]=null
		check(not w.valid_save(bad),"reject malformed "+key)
	var old=War.new(network)
	var file=FileAccess.open(slot,FileAccess.WRITE)
	old.s.erase("operations")
	file.store_var(old.s)
	file.close()
	check(w.restore(slot) and not w.s.operations and w.known(15),"v19 migration")
