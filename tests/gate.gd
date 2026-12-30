extends "res://tests/suite.gd"

const Field=War.Battle

func play(data,at=-1.0):
	var f=Field.new(data)
	if at>=0:
		f.advance(at)
		check(f.cast(0,1),"cast on center")
	f.advance(Field.LIMIT)
	print("Gate ",data.kind," cast ",at," ",f.result)
	check(f.result.winner in [0,1] and f.clock<=Field.LIMIT,"resolution within time limit")
	for r in f.ranks:
		check(r.men<=r.start and r.men>=r.get("reserve",0) and f.deployed(r)>=0,"casualties bounded")
	return f

func reserves(data):
	var f=Field.new(data)
	check(f.strength(0,true)==112 and f.strength(1,true)==112,"equal frontage")
	check(f.reserve_count(0)==68 and f.reserve_count(1)==28,"excess waits in reserve")
	check(f.rotate(-1)==0,"no premature relief")
	var r=f.ranks[1]
	f.hurt(r,10)
	var morale=r.morale
	check(f.replacements(1)==10 and f.replacements(2)==0,"one damaged lane")
	check(f.rotate(1)==10 and r.morale>morale,"fresh soldiers raise morale")
	check(f.deployed(r)==48 and r.reserve==14 and f.strength(0)==170,"no free troops")
	f.hurt(r,6)
	check(f.rotate(-1)==0,"cooldown applies to all-army command too")
	f.clock=8
	check(f.rotate(-1)==6 and r.reserve==8,"rotation ready after eight seconds")
	f.hurt(r,100)
	check(r.men==8 and r.reserve==0 and not r.routed,"emergency relief protects reserves")
	f.hurt(r,100)
	check(r.routed and r.men==0,"line breaks once exhausted")
	f=Field.new(data)
	f.hurt(f.ranks[1],24)
	check(f.gate.committed==[24,0],"automatic relief at half strength")
	f.withdraw()
	check(f.rotate(-1)==0 and f.result.left[0]==floori(156*0.78),"retreat counts all survivors")

func approaches(data):
	var f=Field.new(data)
	f.order(1,f.BRACE)
	f.advance(Field.LIMIT)
	check(f.clock==Field.LIMIT and f.result.winner==1 and f.gate.hp==100,"unbroken door at timeout")
	f=Field.new(data)
	f.ranks[5].routed=true
	f.ranks[4].routed=true
	var p=f.ranks[2].position
	f.advance(5)
	check(f.ranks[2].position==p and f.gate.hp<100,"no melee bypass and unguarded door takes hits")
	f.advance(8)
	check(not f.gate.hp and f.ranks[2].position!=p,"free wing flanks after breach")
	check([f.gate.width(0),f.gate.width(1),f.gate.width(2)]==[48,80,40],"wider formation")
	var small=data.duplicate(true)
	small.men=[1,1]
	small.power=[1,1]
	small.heroes=[-1,-1]
	f=Field.new(small)
	f.advance(Field.LIMIT)
	check(f.result and f.gate.committed==[0,0],"small unled units")
	small.at=0
	check(Field.new(small).gate==null,"other passes unchanged")

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	var routes=preload("res://jingzhou/routes.gd").new(view.region)
	var w=War.new(routes,0)
	w.drill_at(4)
	w.interactive=true
	check(w.dispatch(0,3,4,0,180),"dispatch from Zigui")
	w.advance(routes.duration(3,4)*w.TICK)
	var data=w.pending
	check(data.men==[180,140] and data.power==[229,193],"practice and campaign match")
	reserves(data)
	approaches(data)
	var road=data.duplicate(true)
	road.kind=3
	var field=play(road)
	var standard=play(data)
	var early=play(data,0)
	var late=play(data,6.1)
	check(not field.gate and field.result.winner==0 and standard.result.winner==1,"terrain changes outcome")
	check(early.result.winner==1 and late.result.winner==0 and late.gate.breached<early.gate.breached,"timing changes outcome")
	check(w.fast_result()==standard.result,"quick follows default assault")
	var path=OS.get_temp_dir().path_join("gate-contact-%d.dat"%Time.get_ticks_usec())
	var copy=War.new(routes,0)
	copy.interactive=true
	check(w.save(path) and copy.restore(path) and copy.pending==data,"restore before gate")
	DirAccess.remove_absolute(path)
	copy.pending.player=1
	check(copy.strategic_result()==standard.result,"strategic estimate independent of side")
	check(w.complete_battle(late.result) and w.s.owners[4]==0 and w.s.men[4]==late.result.left[0],"assault occupies pass")
	check(copy.complete_battle(standard.result) and copy.s.owners[4]==1 and copy.s.men[4]==standard.result.left[1],"successful defense")
	print("Gate ",checks," failed ",errors)
	quit(errors)
