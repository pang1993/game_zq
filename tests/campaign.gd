extends "res://tests/jingzhou.gd"

const C=War.Campaign
var routes
var file=OS.get_temp_dir().path_join("campaign-%d.dat"%Time.get_ticks_usec())

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	for repairs in [0,1,2,3]:
		second_battle(repairs)
	recovery()
	archive()
	strategy()
	print("Campaign ",checks," failed ",errors)
	quit(errors)

func first_battle():
	var w=War.new(routes,1)
	w.interactive=true
	w.build(8,w.Works.WALL,2)
	w.dispatch(1,5,8,4,290,20)
	w.advance(113*w.TICK)
	var plan=War.Siege.new(w.pending)
	plan.select(true,true)
	var r=w.strategic_result(plan)
	check(w.complete_battle(r) and w.s.men[8]==95 and C.hp(w)==0,"persistent breach")
	check(r.casualties[0].reduce(func(a,b):return a+b)==195 and w.s.campaign.wounded[8]==58,"losses conserved")
	check(w.s.campaign.history.size()==1 and w.s.campaign.captures[1]==1 and w.s.campaign.fatigue[4]==36,"battle statistics")
	return w

func second_battle(repairs):
	var w=first_battle()
	check(w.dispatch(2,7,8,8,160),"counterattack")
	for i in repairs:
		var before=w.s.grain[8]
		check(C.repair(w,1) and not C.repair(w,1) and w.s.grain[8]==before-12,"one payment")
		var copy=War.new(routes)
		copy.interactive=true
		check(w.save(file) and copy.restore(file) and copy.s==w.s,"construction saved")
		w=copy
		w.advance(39*w.TICK)
		check(C.hp(w)==40*i,"not early")
		w.step()
		check(C.hp(w)==40*(i+1),"each project restores forty")
	while not w.pending and w.s.tick<335:w.step()
	check(w.pending.at==8 and w.s.tick==332,"second engagement")
	var b=War.Battle.new(w.pending)
	var fast=w.strategic_result()
	check(b.siege.hp==40*repairs and fast.breached==([0,6,10,14][repairs]),"current wall not maximum")
	if not repairs:
		check(not b.siege.select(true,true),"no ram or repair at open gate")
	else:
		b.advance(fast.breached)
		check(b.siege.breached==fast.breached,"manual timing")
	print("Repairs ",repairs," men ",w.pending.men," breach ",fast.breached," left ",fast.left)
	check(fast.winner==int(repairs>=2),"two repairs reverse the result")
	check(w.complete_battle(fast) and C.hp(w)==0 and w.s.campaign.history.size()==2,"repeat attack")
	check(w.valid_save(w.s),"valid after counterattack")

func recovery():
	var w=first_battle()
	var c=w.s.campaign
	check(C.rest(w,8,1) and not C.rest(w,8,1),"rest without stacking")
	w.advance(119*w.TICK)
	check(w.s.men[8]==119 and c.wounded[8]==34,"overnight healing cap")
	w.step()
	check(w.s.men[8]==172 and not c.wounded[8] and not c.fatigue[4] and c.healed[1]==58,"rest and scattered counted once")
	w=first_battle()
	check(C.rest(w,8,1) and w.dispatch(1,8,5,4,20,0,true),"urgent march")
	check(w.s.campaign.fatigue[4]==58 and not w.s.campaign.rest[8] and w.attack(4,100)<118,"march fatigue")
	w=War.new(routes)
	w.s.campaign.wounded[8]=55
	w.s.unfed[8]=3
	w.s.grain[8]=0
	C.heal(w,8,24)
	check(w.s.campaign.wounded[8]==55 and not C.rest(w,8,2),"no recovery without grain")

func archive():
	var w=War.new(routes)
	var legacy=w.s.duplicate(true)
	legacy.erase("campaign")
	legacy.version=6
	var out=FileAccess.open(file,FileAccess.WRITE)
	out.store_var(legacy)
	out.close()
	check(w.restore(file) and w.s.version==10 and C.hp(w)==80,"migrate pre-campaign save")
	for item in [{"damage":81},{"rest":[2]},{"history":[9]},{"displaced":[[8,1,20,79]]},{"level":3},{"wounded":"bad"},{"due":95}]:
		var bad=w.s.duplicate(true)
		bad.campaign.merge(item,true)
		check(not w.valid_save(bad),"reject malformed campaign data")
	DirAccess.remove_absolute(file)

func strategy():
	for difficulty in 3:
		var w=War.new(routes,2)
		w.s.campaign.level=difficulty
		var due=w.Strategy.start(w,1)
		w.advance((due-81)*w.TICK)
		check(not w.s.campaign.orders[1],"no early attack")
		w.step()
		check(w.s.campaign.orders[1] and w.s.campaign.focus[1]>=0,"AI plans on schedule")
	var w=first_battle()
	check(w.Strategy.choose(w,2)==8,"recent loss prioritised")
	w.computer(1)
	check(w.s.campaign.due==233,"computer orders repairs")
	var multi=War.new(routes,0)
	multi.s.campaign.level=2
	multi.s.men[8]=480
	multi.s.men[5]=130
	multi.s.tick=480
	multi.computer(2)
	var columns=multi.s.armies.filter(func(o):return o.side==2 and not o.has("task"))
	check(columns.size()==2 and columns[0].path[-1]!=columns[1].path[-1],"two separate fronts")
	check(multi.valid_save(multi.s),"flanking orders persist")
