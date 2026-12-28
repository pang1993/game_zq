extends "res://tests/jingzhou.gd"

const S=War.Story
const R=preload("res://jingzhou/routes.gd")
const D=War.Diplomacy
var north
var classic
var slot=OS.get_temp_dir().path_join("chronicle-%d.dat"%Time.get_ticks_usec())

func run():
	north=R.new(R.offline("jingxiang"))
	classic=R.new(R.offline("jingzhou"))
	alliance()
	relations()
	prison()
	incidents()
	natural_events()
	persistence()
	DirAccess.remove_absolute(slot)
	print("Stories ",checks," failed ",errors)
	quit(errors)

func alliance():
	var w=War.new(north,1,true,true,true)
	var s=w.s
	var e=s.story.current
	check(e.id==S.TALENT,"opening")
	var money=s.money[e.at]
	s.money[e.at]=39
	check(S.decide(w,0)=="" and s.money[e.at]==39,"no overdraft")
	s.money[e.at]=money
	check(S.decide(w,0)!="" and s.station[e.h]==e.at and s.money[e.at]==money-40 and S.decide(w,0)=="","one hire")
	w.advance(100*w.TICK)
	check(s.story.current.get("id")==S.PACT and S.decide(w,0)!="" and D.status(s,0,1)==D.ALLY,"pact")
	w.advance(40*w.TICK)
	check(s.story.current.get("id")==S.LOAN and S.decide(w,0)!="" and s.owners[7]==0 and s.story.loan==s.tick+2*w.DAY,"handover")
	check(w.valid_save(s) and w.save(slot),"save on loan")
	var copy=War.new(north)
	check(copy.restore(slot) and copy.s==s and D.act(copy,1,0,D.BREAK) and copy.s.owners[7]==1 and not copy.s.story.loan,"early recall")
	w.advance(40*w.TICK)
	check(s.story.current.get("id")==S.RAID and w.save(slot),"raid available")
	var men=s.men[7]
	check(S.decide(w,0)!="" and s.owners[7]==0 and not s.story.loan and s.men[7]==men-men/5 and D.status(s,0,1)==D.WAR and w.valid_save(s),"surprise attack")
	check(copy.restore(slot) and S.decide(copy,1)!="","honor loan")
	copy.s.story.loan=copy.s.tick+1
	copy.step()
	check(copy.s.owners[7]==1 and not copy.s.story.loan and copy.valid_save(copy.s),"return city")

func relations():
	var w=War.new(classic,0,true,true,true)
	var s=w.s
	var team=[w.Corps.unit(0,100,0),w.Corps.unit(2,100,1)]
	var strength=w.Corps.power(w,0,200,team)
	check(S.cohesion(s,team)==6 and S.relation(s,0,2)=="结义","brothers")
	S.change(s,0,2,-150)
	check(S.cohesion(s,team)==-5 and w.Corps.power(w,0,200,team)<strength,"rivals reduce power")
	var money=s.money[3]
	check(S.teach(w,0,1) and not S.teach(w,1,0) and s.money[3]==money-25,"teacher chain")
	check(S.relation(s,0,1)=="恩师" and w.valid_save(s),"relationship saved")
	var threshold=S.threshold(w,7,0)
	S.change(s,7,0,70)
	check(S.threshold(w,7,0)>threshold,"friends improve persuasion")
	s.story.current={}
	check(S.issue(w,S.proposal(S.FEUD,3,0,1)) and S.decide(w,1)!="" and S.link(s,0,1)==60,"feud")
	s.careers[0].loyalty=20
	S.household(w)
	check(s.factions[0]!=0 and w.valid_save(s),"defection")

func prison():
	var w=War.new(classic,2,true,true,true)
	w.dispatch(2,7,6,8,480)
	w.advance(115*w.TICK)
	check(w.s.station[7]==-4 and w.save(slot),"battle capture")
	var honor=w.s.diplomacy.honor[2]
	check(S.sentence(w,7,true) and not S.sentence(w,7,false) and w.s.station[7]==S.DEAD and w.s.diplomacy.honor[2]==honor-18 and w.valid_save(w.s),"execution")
	check(w.restore(slot) and S.sentence(w,7,false) and w.valid_save(w.s),"exile")
	w.advance((2*w.DAY-1)*w.TICK)
	check(w.s.station[7]==S.EXILED,"full term")
	w.step()
	check(w.s.station[7]>=0 and w.s.factions[7]!=2 and w.valid_save(w.s),"return from exile")

func incidents():
	for choice in 2:
		for id in [S.FLOOD,S.ESCAPE,S.HIGH,S.DRY,S.HARVEST,S.PLAGUE,S.REVOLT,S.BANDITS]:
			var w=War.new(north,0,true,true,true)
			var s=w.s
			s.story.current={}
			s.story.defeat=s.tick
			s.careers[0].wound=0 if id==S.FLOOD else s.tick+20
			var i=13 if id==S.FLOOD else 12
			var before=s.men[13]
			check(S.issue(w,S.proposal(id,i,0)) and S.decide(w,choice)!="" and w.valid_save(s),S.TITLES[id]+str(choice))
			if id==S.FLOOD and not choice:check(s.men[13]==before-before/5,"flood casualties")
			if id==S.ESCAPE and not choice:check(s.careers[0].wound==0,"rescue")
	var w=War.new(north,0,false,false,true)
	w.s.story.current={}
	check(S.issue(w,S.proposal(S.HIGH,12)),"flood warning")
	w.s.story.current.until=w.s.tick
	var grain=w.s.grain[12]
	S.advance(w)
	check(w.s.grain[12]==grain-24 and not w.s.story.current,"expired local choice")

func natural_events():
	var w=War.new(north,0,true,true,true)
	check(S.decide(w,1)!="","decline talent")
	w.advance(80*w.TICK)
	check(w.s.story.current.get("id")==S.FLOOD and S.decide(w,1)!="","Guan holds Xiangyang")
	w=War.new(north,0,false,false,true)
	var e=w.s.story.current
	check(w.hire(e.at,e.h,0) and not w.s.story.current and not S.decide(w,0),"normal hiring closes the event")
	check(w.dispatch(0,12,13,0,60),"Guan attacks Fancheng")
	w.advance(120*w.TICK)
	check(w.s.story.current.get("id")==S.ESCAPE and S.decide(w,0)!="" and w.valid_save(w.s),"defeat opens rescue")
	w=War.new(north,2,false,false,true)
	S.decide(w,1)
	w.advance((2*w.DAY-w.s.tick)*w.TICK)
	check(w.s.story.current.get("id")==S.HARVEST and w.valid_save(w.s),"first local report")

func persistence():
	var w=War.new(north,1,true,true,true)
	var broken=w.s.duplicate(true)
	broken.story.teachers={0:1,1:0}
	check(not w.valid_save(broken),"reject cyclic mentorship")
	broken.story.teachers={}
	broken.story.current.h=99
	check(not w.valid_save(broken),"reject bad candidate")
	var data=w.s.duplicate(true)
	data.erase("story")
	data.version=12
	var file=FileAccess.open(slot,FileAccess.WRITE)
	file.store_var(data)
	file.close()
	check(w.restore(slot) and w.s.version==14 and not w.s.story and w.s.navy and w.s.diplomacy.enabled,"legacy rules retained")
