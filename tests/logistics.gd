extends "res://tests/jingzhou.gd"

const L=War.Logistics
var routes

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	delivery()
	water()
	ambush()
	crossing()
	validation()
	computer_orders()
	print("Logistics ",checks," failed ",errors)
	quit(errors)

func delivery():
	var w=War.new(routes)
	check(L.low_posts(w)==[8] and L.reserve(w,8)==148 and L.shortage(w,8)==8,"two threatened roads")
	check(L.reserve(w,7)==123 and L.reserve(w,0)==20,"front and interior")
	for amount in [-10,0,15,110]:
		check(not L.send(w,2,7,8,amount),"invalid shipment")
	check(not L.send(w,2,7,5,10) and not L.send(w,2,7,7,10) and not L.send(w,1,7,8,10),"friendly routes only")
	w.s.money[7]=4
	check(not L.send(w,2,7,8,10) and w.s.serial==0 and w.s.grain[7]==175,"insufficient funds")
	w.s.money[7]=5
	check(L.send(w,2,7,8,40) and not L.send(w,2,7,8,10),"one departure per origin")
	check(w.s.grain[7]==135 and w.s.money[7]==0 and w.s.men[7]==490 and w.officers(7)==[8,9],"cost without escort")
	var cart=w.s.armies.front()
	check(w.remaining(cart)==174 and L.incoming(w,8)==40,"incoming")
	w.advance(173*War.TICK)
	check(w.remaining(cart)==1 and w.s.grain[8]==153,"midnight income before delivery")
	w.step()
	check(w.s.grain[8]==193 and L.incoming(w,8)==0 and cart not in w.s.armies,"delivered once")
	check(L.send(w,2,7,8,100),"origin available again")
	w.s.owners[7]=1
	w.s.owners[8]=1
	w.resolve()
	check(w.s.outcome==-1,"grain does not keep faction alive")

func water():
	var w=War.new(routes,1)
	check(not L.send(w,1,4,6,70),"insufficient grain")
	check(L.send(w,1,4,6,40),"river dispatch")
	var o=w.s.armies.front()
	check(o.path==[4,5,6] and w.remaining(o)==routes.travel(o.path),"water speed")
	check(not L.options(w,2,o) and not L.raid(w,2,8,o.id),"no river ambush")
	w.advance(routes.duration(4,5)*War.TICK)
	check(o.leg==1 and w.s.grain[5]==165 and L.incoming(w,6)==40,"through port")
	w.advance(w.remaining(o)*War.TICK)
	check(w.s.grain[6]==95+w.income(6)[0]-16+40 and o not in w.s.armies,"port delivery")
	w=War.new(routes,1)
	L.send(w,1,4,6,40)
	w.s.owners[5]=0
	w.advance(routes.duration(4,5)*War.TICK)
	check(w.s.grain[5]==205 and w.s.grain[6]==95 and not w.s.armies,"captured in transit")
	check(not L.route(w,4,6),"broken route")

func ambush():
	var w=War.new(routes,1)
	L.send(w,2,7,8,40)
	var cart=w.s.armies.front()
	check(L.options(w,1,cart).size()==2 and not L.options(w,2,cart),"enemy options")
	w.s.grain[5]=7
	w.s.men[6]=39
	check(not L.options(w,1,cart),"rider reserves")
	w.s.grain[5]=165
	w.s.men[6]=160
	var back=routes.duration(8,5,true)
	var margin=w.remaining(cart)-back
	w.advance(margin*War.TICK)
	check(L.raid(w,1,5,1) and not L.raid(w,1,6,1),"last possible departure and exclusive target")
	var party=L.raid_for(w,1)
	check(w.s.grain[5]==157 and w.s.men[5]==400 and w.remaining(party)==2*back,"raid cost and time")
	w.advance(back*War.TICK)
	check(party.leg==1 and party.cargo==40 and w.s.grain[8]==153 and w.s.grain[5]==159,"cargo on horses")
	check(w.valid_save(w.s) and w.remaining(party)==back,"return leg valid")
	w.advance(back*War.TICK)
	check(w.s.grain[5]==199 and w.s.men[5]==430 and party not in w.s.armies,"return delivery")
	w=War.new(routes,1)
	L.send(w,2,7,8,40)
	w.advance((margin+1)*War.TICK)
	check(not L.raid(w,1,5,1),"too late")
	w=War.new(routes,1)
	L.send(w,2,7,8,40)
	L.raid(w,1,5,1)
	w.advance(174*War.TICK)
	w.s.owners[5]=2
	var refuge=w.shelter(1,5)
	var men=w.s.men[refuge]
	var grain=w.s.grain[refuge]
	w.advance(back*War.TICK)
	check(w.s.men[refuge]==men+30 and w.s.grain[refuge]==grain+40,"return to remaining friendly post")

func crossing():
	var w=War.new(routes,1)
	L.send(w,2,7,8,40)
	L.raid(w,1,5,1)
	w.s.owners[8]=1
	w.s.station[10]=7
	w.s.station[11]=7
	w.s.station[4]=8
	check(w.dispatch(1,8,7,4,60),"countermarch")
	var army=w.s.armies.back()
	w.advance(77*War.TICK)
	check(army.cargo==0 and w.s.armies.size()==3,"before crossing")
	w.step()
	check(army.cargo==40 and w.s.armies.size()==2 and w.valid_save(w.s),"army seizes grain on road")
	w.advance(96*War.TICK)
	check(w.s.armies.front().leg==1 and w.s.armies.front().cargo==0,"riders cannot collect twice")
	w.s.owners.fill(1)
	w.resolve()
	check(w.s.outcome==0,"Guan Yu still marching")
	w=War.new(routes,1)
	L.send(w,2,7,8,40)
	w.s.owners.fill(1)
	w.resolve()
	check(w.s.outcome==1,"only hostile grain left")

func validation():
	var w=War.new(routes,1)
	L.send(w,2,7,8,40)
	L.raid(w,1,5,1)
	w.advance(22*War.TICK)
	var slot=OS.get_temp_dir().path_join("raid-%d.dat"%Time.get_ticks_usec())
	check(w.save(slot),"save at approach")
	var copy=War.new(routes)
	check(copy.restore(slot) and copy.s==w.s,"restore both orders")
	DirAccess.remove_absolute(slot)
	for edit in [{"hero":9},{"cargo":15},{"men":30},{"side":4},{"path":[7,4]},{"elapsed":174},{"task":"unknown"}]:
		var bad=w.s.duplicate(true)
		bad.armies[0].merge(edit,true)
		check(not w.valid_save(bad),"broken cart "+str(edit))
	for edit in [{"id":1},{"target":2},{"approach":173},{"cargo":40},{"men":0},{"path":[5,8,6]},{"elapsed":21}]:
		var bad=w.s.duplicate(true)
		bad.armies[1].merge(edit,true)
		check(not w.valid_save(bad),"broken raid "+str(edit))
	copy.advance(152*War.TICK)
	check(copy.s.armies.front().cargo==40 and copy.s.armies.front().leg==1,"resumed interception")

func computer_orders():
	var w=War.new(routes,1)
	w.advance(230*War.TICK)
	var cart=w.s.armies.back()
	check(cart.get("task")=="convoy" and cart.path==[7,8] and cart.cargo==40,"day two resupply")
	L.computer(w,2)
	check(L.incoming(w,8)==40 and L.raid(w,1,5,cart.id),"raid enemy AI")
	w.advance(174*War.TICK)
	check(w.s.armies.any(func(o):return o.get("task")=="raid" and o.cargo==40),"intercept at Dangyang")
	w.advance(85*War.TICK)
	check(not w.s.armies.any(func(o):return o.get("task")=="raid") and w.s.tick==569,"back at Yiling")
	w=War.new(routes)
	L.send(w,2,7,8,60)
	L.computer(w,1)
	check(L.raid_for(w,1)!=null,"computer raids large load")
