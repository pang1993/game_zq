extends "res://tests/jingzhou.gd"

var routes
var path=OS.get_temp_dir().path_join("dangyang-%d.dat"%Time.get_ticks_usec())

func battle(level=1,men=290,cargo=20,stock=112,side=1):
	var w=War.new(routes,side)
	w.interactive=true
	w.s.cities[8].levels[War.Works.WALL]=level
	w.s.grain[8]=stock
	w.dispatch(1,5,8,4,men,cargo)
	w.advance(113*w.TICK)
	return w

func plans():
	for ram in [false,true]:
		for repair in [false,true]:
			var w=battle()
			var b=War.Battle.new(w.pending)
			var old=w.s.duplicate(true)
			check(b.siege.select(ram,repair),"funded choice")
			var fast=w.fast_result(b.siege)
			print("ram ",ram," repair ",repair,"  ",fast)
			var breach=(18 if ram else 14)+int(repair)*(2 if ram else 4)
			check(fast.breached==breach and fast.siege_loss==(12 if ram else 24)+(4 if ram else 8)*int(repair),"breach and losses")
			check(fast.winner==int(repair and not ram),"close battle")
			check(w.s==old and w.fast_result(b.siege)==fast,"preview does not consume supplies")
			b.advance(breach-0.05)
			check(b.siege.hp>0 and not b.cast(0,-1) and not b.siege.select(false,false),"hold until breach")
			b.advance(0.05)
			check(b.siege.hp==0 and b.strength(0)==290-fast.siege_loss and b.strength(1)==230,"same wall attrition")
			b.advance(75)
			check(b.result.breached==breach and b.result.repaired==repair and b.result.ram==ram,"manual report")
			check(w.complete_battle(fast) and not w.complete_battle(fast),"commit once")
			check(w.s.grain[8]==112+20*int(not ram)-20*int(repair),"only unspent cargo captured")
			check(w.s.men[8]==fast.left[fast.winner] and w.s.owners[8]==fast.winner+1,"winner garrisons")
			check(w.s.men[6]==160+fast.left[0]*fast.winner and w.s.station[4]==(6 if fast.winner else 8),"retreating attackers")
			check(w.s.cities[8].levels[War.Works.WALL]==1,"completed works preserved")

func limits():
	for level in 3:
		var w=battle(level,290,19,19)
		var b=War.Battle.new(w.pending)
		check(not b.siege.select(true,false) and not b.siege.select(false,true),"insufficient supplies")
		check(b.siege.hp==80+40*level and w.fast_result().breached==10+4*level,"wall progression")
		var bad=w.fast_result()
		bad.ram=true
		check(not w.complete_battle(bad),"no unfunded ram")
	var thin=battle(2,10,0)
	var manual=War.Battle.new(thin.pending)
	manual.advance(75)
	var quick=thin.fast_result()
	check(quick.breached==-1 and quick.left==[0,230] and quick.winner==1,"assault wiped out")
	check(manual.result.breached==-1 and manual.result.left==quick.left,"no phantom breach")
	var w=battle()
	var b=War.Battle.new(w.pending)
	b.siege.select(true,true)
	b.advance(7)
	check(w.save(path),"save during assembly")
	var restored=War.new(routes)
	restored.interactive=true
	check(restored.restore(path) and restored.pending==w.pending,"restore preorders")
	DirAccess.remove_absolute(path)
	b.withdraw()
	check(b.result.ram and not b.result.repaired and b.result.wall_hp==120,"withdraw before repair")
	check(w.complete_battle(b.result) and w.s.grain[8]==112,"spent on assembly only")
	var duel=War.Battle.new(restored.pending)
	duel.siege.select(true,true)
	duel.advance(14)
	duel.withdraw()
	check(restored.complete_battle(duel.result) and restored.s.grain[8]==92,"both spent")
	var defense=battle(1,290,20,112,2)
	check(defense.pending.ram and not defense.pending.repair,"computer uses cargo")
	check(defense.fast_result().siege_loss==12,"computer attack")
	var guess=defense.siege_estimate(4,290,20)
	check(guess.ram and guess.repair and guess.loss==16,"march projection uses both orders")
	var city=War.new(routes,2)
	city.s.cities[8].levels[War.Works.WALL]=1
	city.s.men[5]=420
	city.computer(1)
	check(city.s.armies.any(func(a):return a.path==[5,8] and a.cargo==20),"computer packs ram for close assault")

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	plans()
	limits()
	print("Siege ",checks," failed ",errors)
	quit(errors)
