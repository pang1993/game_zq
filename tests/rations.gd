extends "res://tests/jingzhou.gd"

const R=War.Rations
const L=War.Logistics
var routes
var path

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	path=OS.get_temp_dir().path_join("grain-stock-%d.dat"%Time.get_ticks_usec())
	accounting()
	projections()
	relief()
	midnight_battle()
	migration()
	DirAccess.remove_absolute(path)
	print("Rations ",checks," failed ",errors)
	quit(errors)

func accounting():
	var w=War.new(routes)
	check(R.upkeep(1)==1 and R.upkeep(10)==1 and R.upkeep(11)==2,"round once per garrison")
	check(R.net(w,7)==-2 and R.net(w,8)==13,"city income after feeding")
	w.s.grain[7]=2
	w.advance(159*w.TICK)
	check(w.s.grain[7]==2 and not R.urgent(w,7),"exact stock covers the day")
	w.step()
	check(w.s.grain[7]==0 and not w.s.unfed[7] and w.defense(7)==580,"empty granary after full issue")
	check(w.s.grain[4]==61 and w.s.grain[6]==97,"pass and port rationed")
	w=War.new(routes)
	w.s.grain[7]=0
	check(w.dispatch(2,8,7,10,100,10,true),"depart")
	w.s.tick=239
	w.step()
	check(w.s.grain[8]==140-10-w.supply([8,7],100,true)+36-13,"no daily charge in transit")
	check(w.s.unfed[7]==2 and not w.s.grain[7],"deficit recorded")
	w.advance(104*w.TICK)
	check(not w.s.unfed[7] and w.s.grain[7]==8 and w.s.men[7]==590,"escorted grain pays deficit first")
	w=War.new(routes)
	w.s.grain[7]=0
	w.daily()
	w.daily()
	var gap=R.upkeep(w.s.men[7])-w.income(7)[0]
	check(gap==3 and w.s.unfed[7]==gap,"only current deficit after famine reduces harvest")
	check(R.receive(w,7,1)==0 and w.s.unfed[7]==gap-1 and not w.s.grain[7],"partial delivery")
	check(R.receive(w,7,gap-1)==0 and not w.s.unfed[7] and w.defense(7)==580,"exact payment restores")
	w.s.men[7]=600
	w.daily()
	check(w.s.unfed[7]>0,"another shortage")
	w.s.men[7]=10
	w.daily()
	check(not w.s.unfed[7] and w.s.grain[7]>0,"next issue recovers")

func projections():
	var w=War.new(routes)
	var original=w.s.duplicate(true)
	check(R.forecast(w,7).day==0,"population growth prevents false warning")
	var after=R.after_levy(w,7,w.levy(7))
	check(after.net==-7 and after.day==28 and original==w.s,"preview has no side effects")
	w.recruit(7,2)
	for d in 27:
		w.daily()
		check((w.s.unfed[7]>0)==(d+2>=after.day),"forecast versus actual day %d"%(d+2))
	w=War.new(routes)
	w.s.grain[7]=12
	w.s.tick=120
	w.build(7,War.Works.FARM,2)
	check(not R.urgent(w,7) and not R.forecast(w,7).day,"midnight farm prevents shortage")
	w.advance(120*w.TICK)
	check(w.s.grain[7]==20 and not w.s.unfed[7],"farm first")
	w=War.new(routes)
	w.s.grain[7]=0
	w.appoint(7,9,2)
	check(R.forecast(w,7).net==15 and R.forecast(w,7,0,0,0,true).day==2,"governor departure")
	check(R.forecast(w,8,360,0,160).stock==153,"arrival at midnight after consumption")
	check(R.forecast(w,8,360,0,159).net==-23,"arrival before midnight")
	check(R.forecast(w,8,0,40,174).stock==193,"cart arrival forecast")

func relief():
	var w=War.new(routes)
	w.build(8,War.Works.WALL,2)
	L.send(w,2,8,7,100)
	w.dispatch(2,7,8,8,360)
	w.advance(140*w.TICK)
	check(R.urgent(w,8) and w.defense(8)==803 and w.s.grain[8]==12,"warning with no premature penalty")
	w.advance(20*w.TICK)
	check(w.s.unfed[8]==11 and w.defense(8)==603 and not w.recruit(8,2),"shortage affects defense")
	check(R.forecast(w,8,0,40,174).stock==29 and R.forecast(w,8,0,40,174).day==4,"relief outlook")
	check(L.send(w,2,7,8,40) and w.save(path),"save relief")
	var resumed=War.new(routes)
	check(resumed.restore(path) and resumed.s==w.s,"load without double charging")
	resumed.advance(174*w.TICK)
	check(resumed.s.grain[8]==29 and resumed.defense(8)==803 and not resumed.s.unfed[8],"restore before next issue")
	w=War.new(routes,1)
	w.s.grain[8]=0
	w.s.men[8]=480
	w.daily()
	L.computer(w,2)
	check(L.incoming(w,8)>0 and w.s.grain[7]>=L.reserve(w,7),"computer sends relief while keeping reserves")
	w=War.new(routes,1)
	w.computer_build(7,2)
	check(w.s.cities[7].kind==War.Works.FARM,"AI prioritizes food")

func midnight_battle():
	for grain in [0,4]:
		var w=War.new(routes)
		w.s.men[8]=400
		w.s.grain[8]=grain
		w.s.tick=127
		w.interactive=true
		w.dispatch(1,5,8,4,320,10)
		w.advance(113*w.TICK)
		var result=w.fast_result()
		print("Dangyang stock ",grain," power ",w.pending.power," winner ",result.winner)
		check(w.pending.hungry==(grain==0) and result.winner==int(grain>0),"supply changes outcome")
		var copy=War.new(routes)
		copy.interactive=true
		check(w.save(path) and copy.restore(path) and copy.pending.power==w.pending.power and copy.s==w.s,"restore battle once")
		copy.complete_battle(result)
		check(copy.s.grain[8]==10 and not copy.s.unfed[8],"captor has no old debt, cargo once")

func migration():
	var w=War.new(routes)
	L.send(w,2,7,8,40)
	w.advance(159*w.TICK)
	var old=w.s.duplicate(true)
	old.erase("unfed")
	old.version=4
	var f=FileAccess.open(path,FileAccess.WRITE)
	f.store_var(old)
	f.close()
	var copy=War.new(routes)
	check(copy.restore(path) and copy.s==w.s,"legacy order no back charge")
	copy.step()
	check(copy.s.grain[8]==153,"legacy first midnight")
	for entry in [[-1],[0],null,0]:
		var bad=w.s.duplicate(true)
		bad.unfed=entry
		check(not w.valid_save(bad),"invalid ration record")
	var bad=w.s.duplicate(true)
	bad.unfed[8]=10
	check(not w.valid_save(bad),"unpaid issue cannot coexist with stock")
