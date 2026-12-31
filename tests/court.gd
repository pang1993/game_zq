extends "res://tests/suite.gd"

const Net=preload("res://jingzhou/routes.gd")
const D=War.Dominion
const L=War.Legends
const Riders=preload("res://skirmish/pixel/company.gd")

func run():
	var net=Net.new(Net.offline(true))
	var w=War.new(net,0,true,true,true)
	var s=w.s
	var seen=[]
	for row in D.AREAS:
		for i in row[2]:
			check(i not in seen and row==D.area(w,i),"unique county")
			seen.append(i)
	check(seen.size()==64 and s.court.heroes.size()==150,"full territory")
	for a in 6:check(D.lines(w,a).size()==s.owners.count(a),"initial lines")
	check(net.slope[Vector2i(46,47)]>=12,"pass penalty")
	var full=w.income(45)
	s.owners[47]=2
	check(w.income(45)[0]==full[0]-D.area(w,45)[4],"regional production")
	s.men[47]=180
	s.grain[47]=100
	check(D.patrol(w,2,47,46),"gate patrol")
	check(s.grain[47]==75 and not D.patrol(w,2,47,46),"once per two days")
	check(w.Logistics.route(w,45,46).is_empty() and 46 not in D.lines(w,0),"no cart access")
	s.men[46]=500
	s.grain[46]=0
	w.Rations.settle(w,46,50,true)
	check(s.unfed[46]==28 and w.Rations.net(w,46)==w.income(46)[0]-78,"isolation causes shortage")
	var trust=s.economy[46].trust
	D.settle(w,46,false)
	check(s.economy[46].trust==trust-2,"isolation trust with relief policy")
	check(not D.edict(w,0,"aid",46),"no isolated aid")
	s.tick+=2*w.DAY
	D.maintain(w)
	check(46 in D.lines(w,0) and not s.court.locks,"lock expiry")
	home(net)
	careers(net)
	strategy(net)
	var compact=War.new(Net.new(Net.offline()),0)
	check(not compact.s.court and compact.valid_save(compact.s),"regional isolation")
	sprites()
	print("Court ",checks," failed ",errors)
	quit(errors)

func home(net):
	var w=War.new(net,0,false,false,false)
	var s=w.s
	var n=D.state(w,0)
	var grain=w.supply([45,46],400)
	check(D.upgrade(w,0,45,true) and D.upgrade(w,0,45,true) and not D.upgrade(w,0,45,true),"two road levels")
	check(grain>w.supply([45,46],400),"reduced campaign cost")
	s.money[46]=500
	s.grain[46]=300
	s.people[46]=6000
	check(D.upgrade(w,0,46,false) and D.upgrade(w,0,46,false) and not D.upgrade(w,0,46,false),"town levels")
	check(not D.upgrade(w,0,47,false) and not D.upgrade(w,0,37,true),"dependencies and enemy")
	check(D.delegate(w,45,1)==3 and w.governor(45)>=0 and s.economy[47].mode==1,"local autonomy")
	var income=w.income(45)[1]
	check(D.edict(w,0,"tax",2) and w.income(45)[1]>income,"tax")
	var men=w.levy(45)[0]
	check(D.edict(w,0,"policy",2) and w.levy(45)[0]==men+10,"policy")
	check(not D.edict(w,0,"capital",47) and D.edict(w,0,"capital",46) and n.silver==30,"migration")
	check(not D.edict(w,0,"research",0),"treasury bound")
	while s.tick<=w.DAY:w.step()
	check(n.revenue>0 and n.silver==30+n.revenue,"revenue")
	check(D.edict(w,0,"research",2) and not D.edict(w,0,"research",0),"one project")
	var before=w.supply([45,46],400)
	var due=n.due
	while s.tick<due-1:w.step()
	check(not n.tech[2] and w.valid_save(s),"pending project")
	w.step()
	check(n.tech[2] and n.research<0 and w.supply([45,46],400)<before and w.valid_save(s),"completion off the hour")
	var clone=s.duplicate(true)
	clone.court.index[12]=0
	check(not w.valid_save(clone),"malformed county")
	clone=s.duplicate(true)
	clone.court.towns[47].tier=1
	check(not w.valid_save(clone),"malformed scale")

func careers(net):
	var w=War.new(net,0,true,true,true)
	var s=w.s
	var n=D.state(w,0)
	var base=w.Careers.stat(w,0,"force")
	check(L.train(w,0,0) and not L.train(w,0,0),"training gate")
	w.Careers.earn(w,0,200,160,"大捷")
	check(L.train(w,0,0) and w.Careers.stat(w,0,"force")==base+12,"tier two")
	check(L.grant(w,0) and not L.grant(w,1) and w.Careers.stat(w,0,"force")==base+20,"unique treasure")
	check(L.confer(w,0,0) and L.confer(w,0,0) and not L.confer(w,0,0),"title threshold")
	check(D.appoint(w,0,1,0) and not D.appoint(w,0,0,0) and L.salary(w,0)==8,"salary and one office")
	check(w.Story.relation(s,0,69)=="亲族","kin")
	check(not L.swear(w,0,62),"friendship required")
	w.Story.change(s,0,62,30)
	check(L.swear(w,0,62) and w.Story.relation(s,62,0)=="结义" and s.court.heroes[0].deeds.size()>3,"oath and history")
	check(w.valid_save(s),"court save")
	for field in ["relic","oath","path"]:
		var data=s.duplicate(true)
		data.court.heroes[1][field]={"relic":0,"oath":0,"path":[1,1,0]}[field]
		check(not w.valid_save(data),"invalid "+field)
	var silver=n.silver
	D.daily(w)
	check(n.salary==8 and n.silver==silver+n.revenue-8,"paid from treasury")
	s.station[0]=w.Careers.CAPTIVE
	D.maintain(w)
	check(n.jobs[1]==-1,"office lost after capture")

func strategy(net):
	var w=War.new(net,0,false,true,true)
	var s=w.s
	var a=4
	var p=D.state(w,a).mandate
	D.Plans.council(w,a)
	check(p.mode==3 and p.goal>=0 and p.until==s.tick+6*w.DAY,"offensive stance")
	var goal=p.goal
	s.tick+=w.DAY
	D.Plans.council(w,a)
	check(p.goal==goal,"persistent frontier")
	s.campaign.losses[a]+=600
	D.Plans.council(w,a)
	check(p.mode==0 and not D.Plans.can_attack(w,a) and p.strain==100,"recover after losses")
	for j in 3:
		s.tick+=w.DAY
		D.Plans.council(w,a)
	check(p.strain<40 and p.mode>=2,"recovery")

func sprites():
	var sheet=Image.new()
	check(sheet.load("res://skirmish/pixel/captains.png")==OK,"rider sheet")
	for h in 150:
		if h in [0,6]:continue
		var row=Riders.captain_row(h)
		check(row not in [0,6] and row<33,"rider slot "+str(h))
		if h in Riders.NAMED or h<20:
			for f in 14:check(sheet.get_region(Rect2i(f*128,row*104,128,104)).get_used_rect().has_area(),"frame exists")
		else:check(row>=29,"generic rows separate")
