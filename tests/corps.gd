extends "res://tests/jingzhou.gd"

const Corps=War.Corps
var routes
var path=OS.get_temp_dir().path_join("corps-%d.dat"%Time.get_ticks_usec())

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	posts()
	commands()
	withdrawals()
	collision()
	battle()
	relief()
	computer()
	DirAccess.remove_absolute(path)
	print("Corps and posts ",checks," failed ",errors)
	quit(errors)

func posts():
	var w=War.new(routes,0)
	check(w.s.posts.size()==5 and w.s.cities.size()==4,"nine unique sites")
	for i in 9:
		var side=w.s.owners[i]
		for k in w.catalog(i).size():
			check(w.build(i,k,side) and not w.build(i,k,side),"one project per site")
			check(w.valid_save(w.s),"all site project records")
			w=War.new(routes,0)
	var defense=w.defense(0)
	var supply=w.supply([2,3],120)
	check(w.build(0,3,0) and w.build(1,2,0) and w.build(2,4,0) and w.build(3,0,0),"parallel local projects")
	w.advance(72*w.TICK)
	var copy=War.new(routes)
	check(w.save(path) and copy.restore(path) and copy.s==w.s,"concurrent work in save")
	w.advance(60*w.TICK)
	copy.advance(60*w.TICK)
	check(w.s==copy.s and w.defense(0)>defense and w.supply([2,3],120)<supply,"post defenses and dock savings")
	check(w.levy(1)==[25,18,6] and not w.levy(2),"trained port only")
	w.s.money[1]=30
	check(w.recruit(1,0) and not w.recruit(1,0),"post daily recruitment")
	w=War.new(routes,1)
	w.s.campaign.wounded[4]=40
	check(w.build(4,4,1),"field hospital")
	w.advance(160*w.TICK)
	check(w.s.campaign.wounded[4]==16,"hospital limits")
	var legacy=w.s.duplicate(true)
	legacy.version=7
	legacy.erase("posts")
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	check(copy.restore(path) and copy.s.version==14 and copy.facility(4).levels==[0,0,0,0,0],"migrate V0.6")
	var invalid=w.s.duplicate(true)
	invalid.posts[2].type=1
	check(not w.valid_save(invalid),"reject mismatched type")

func commands():
	var w=War.new(routes,2)
	w.hire(7,16,2)
	w.appoint(7,16,2)
	var team=[Corps.unit(8,150,1),Corps.unit(9,80,2),Corps.unit(16,70,0)]
	var initial=w.s.duplicate(true)
	for invalid in [team+[team.front()],[team[0],team[0]],[Corps.unit(8,300,War.Battle.TROOPS.size())],[Corps.unit(8,100,1)],[Corps.unit(8,100,1),Corps.unit(0,200,2)]]:
		check(not w.dispatch(2,7,6,8,300,30,false,invalid) and w.s==initial,"atomic invalid formation")
	check(w.dispatch(2,7,6,8,300,30,false,team),"launch three")
	team[0].men=999
	var a=w.s.armies.front()
	check(w.governor(7)==-1 and w.officers(7).is_empty() and a.units[0].men==150 and w.s.men[7]==190,"detach entire team")
	check(not w.dispatch(2,7,8,9,10) and w.valid_save(w.s),"no repeated deputy")
	var invalid=w.s.duplicate(true)
	invalid.armies[0].units[2].hero=9
	check(not w.valid_save(invalid),"reject duplicate officer on restore")
	check(Corps.split(w,a,2) and w.valid_save(w.s),"split by officer")
	var b=w.s.armies.back()
	check(a.cargo==23 and b.cargo==7 and b.men==70 and w.s.station[16]==-1,"stores conserved")
	check(Corps.merge(w,a,b) and a.men==300 and a.cargo==30 and w.valid_save(w.s),"recombine")
	Corps.split(w,a,1)
	b=w.s.armies.back()
	check(Corps.redirect(w,b,8) and b.path==[7,8] and not Corps.merge(w,a,b),"independent destination")
	w.step()
	check(not Corps.redirect(w,b,6) and w.valid_save(w.s),"march cannot teleport")
	w=War.new(routes,2)
	w.dispatch(2,7,5,8,300,0,false,[Corps.unit(8,150,1),Corps.unit(9,150,2)])
	w.step()
	check(Corps.redirect(w,w.s.armies.front(),8),"halt at friendly post")
	w.advance(138*w.TICK)
	check(w.s.station[8]==8 and w.s.station[9]==8 and w.s.men[8]==530,"all officers garrison once")

func collision():
	var w=War.new(routes,2)
	w.interactive=true
	var team=[Corps.unit(10,120,1),Corps.unit(11,100,2)]
	w.dispatch(2,8,5,10,220,0,false,team)
	w.dispatch(1,5,8,4,50)
	w.advance(57*w.TICK)
	var sim=War.Battle.new(w.pending)
	sim.advance(76)
	check(sim.result.winner==0 and w.complete_battle(sim.result),"road battle settled")
	var o=w.s.armies[0]
	check(o.units[0].men+o.units[1].men==o.men and o.men==sim.result.left[0] and w.valid_save(w.s),"road losses per officer")
	check(w.s.campaign.fatigue[11]==36,"deputy fatigue")

func battle():
	var w=War.new(routes,0)
	w.interactive=true
	w.hire(3,12,0)
	var team=[Corps.unit(0,160,1),Corps.unit(1,90,2),Corps.unit(12,80,0)]
	var eta=routes.duration(3,4)
	var forecast=w.gate_plan.forecast(w,0,330,eta,0,-1,-1,team)
	w.dispatch(0,3,4,0,330,0,false,team)
	w.advance(eta*w.TICK)
	var sim=War.Battle.new(w.pending)
	check(sim.ranks[0].hero==12 and sim.ranks[2].troop==2 and sim.ranks[1].men==160,"independent weapons and counts")
	check(sim.cast(0,1) and sim.cast(0,2) and not sim.cast(0,1),"skills cool down by officer")
	check(w.fast_result().left[0]==forecast.left,"formation preview")
	check(w.complete_battle(w.fast_result()) and w.valid_save(w.s),"three officer contact")
	w=War.new(routes,2)
	w.interactive=true
	w.dispatch(2,7,6,8,270,20)
	w.advance(10*w.TICK)
	w.dispatch(2,7,6,9,190,30)
	w.advance(97*w.TICK)
	check(w.pending.waves[0].time==8 and w.s.armies.size()==2,"trailing column")
	var copy=War.new(routes)
	copy.interactive=true
	check(w.save(path) and copy.restore(path) and copy.pending==w.pending,"recover exact encounter")
	sim=War.Battle.new(w.pending)
	sim.advance(7.95)
	check(not sim.joined and sim.clash.men[0]==270,"no early entry")
	sim.advance(0.05)
	check(sim.joined==1 and sim.clash.men[0]==460 and w.pending.men[0]==270,"arrival once, preview immutable")
	sim.advance(76)
	check(w.complete_battle(sim.result) and w.s.armies.is_empty() and w.valid_save(w.s),"manual joint settlement")
	check(w.s.grain[6]==145 and w.s.station[8]==w.s.station[9] and w.s.campaign.battles[2]==1,"joint cargo and single victory")
	check(w.s.careers[9].wins==1 and w.s.careers[9].merit==70,"credit arriving reinforcement")
	check(copy.fast_result()==copy.fast_result(),"repeatable joint resolution")
	check(copy.complete_battle(copy.fast_result()) and copy.valid_save(copy.s),"quick reinforcement settlement")

func relief():
	var w=War.new(routes,2)
	w.interactive=true
	w.dispatch(1,5,8,4,300)
	w.advance(18*w.TICK)
	w.dispatch(2,7,8,8,260,10,true)
	w.advance(95*w.TICK)
	check(w.pending.waves.size()==1 and w.pending.waves[0].side==1,"defensive relief")
	var sim=War.Battle.new(w.pending)
	sim.advance(8.1)
	check(sim.joined==1 and sim.clash.men[1]==490,"relief during siege")
	sim.advance(77)
	check(w.complete_battle(sim.result) and w.valid_save(w.s) and w.s.station[8]==w.s.station[10],"relief settled")
	w=War.new(routes,0)
	w.interactive=true
	w.dispatch(0,3,4,0,200)
	w.advance(20*w.TICK)
	w.dispatch(0,3,4,1,200)
	w.advance(92*w.TICK)
	sim=War.Battle.new(w.pending)
	sim.withdraw()
	check(w.complete_battle(sim.result) and w.s.armies.size()==1 and w.s.station[1]==-1 and w.s.campaign.fatigue[1]==10,"uncommitted column continues")
	check(w.s.careers[1].battles==0 and w.s.careers[1].merit==0,"no credit before deployment")

func computer():
	var w=War.new(routes,0)
	w.s.tick=480
	w.s.men[6]=330
	w.s.men[7]=360
	w.s.men[8]=320
	check(w.Strategy.converge(w,2,6) and w.s.armies.size()==2 and w.valid_save(w.s),"coordinate two approaches")
	check(w.s.armies.all(func(o):return o.units.size()==2 and o.path[-1]==6),"AI forms deputy columns")
	w.advance(95*w.TICK)
	check(w.valid_save(w.s) and w.s.campaign.battles[2]==1,"AI joint fight")

func withdrawals():
	var w=War.new(routes,2)
	var initial=w.s.grain[7]
	w.dispatch(2,7,6,8,100,10)
	var army=w.s.armies.front()
	check(Corps.withdraw(w,army) and not w.s.armies and w.s.men[7]==490 and w.s.grain[7]==initial-w.supply([7,6],100),"cancel retains march cost")
	var team=[Corps.unit(8,80,1),Corps.unit(9,20,2)]
	w.dispatch(2,7,6,8,100,10,false,team)
	army=w.s.armies.front()
	w.advance(31*w.TICK)
	var outbound=w.progress(army)
	w.s.owners[7]=1
	check(not Corps.withdraw(w,army),"no withdrawal to lost post")
	w.s.owners[7]=2
	check(Corps.withdraw(w,army) and army.path==[6,7] and not Corps.withdraw(w,army),"reverse once")
	check(absf(1.-outbound-w.progress(army))<=1./routes.leg_duration(army),"retain river position within one tick")
	var copy=War.new(routes)
	check(w.save(path) and copy.restore(path) and copy.s==w.s,"load returning army")
	var ticks=w.remaining(army)
	copy.advance((ticks+0.1)*w.TICK)
	check(copy.s.men[7]==490 and copy.officers(7)==[8,9] and copy.s.grain[7]==initial-2*w.supply([7,6],100),"return all troops officers and cargo once")
	w=War.new(routes,1)
	w.dispatch(1,5,6,4,160,0,true)
	army=w.s.armies.front()
	w.advance(20*w.TICK)
	check(army.get("relay",false) and Corps.withdraw(w,army) and not army.has("relay") and w.valid_save(w.s),"relay ends on return")
