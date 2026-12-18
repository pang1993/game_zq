extends "res://tests/jingzhou.gd"

const P=War.Plans
const L=War.Logistics
var routes
var slot

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	slot=OS.get_temp_dir().path_join("supply-plan-%d.dat"%Time.get_ticks_usec())
	river()
	limits()
	dangers()
	validation()
	DirAccess.remove_absolute(slot)
	print("Plans ",checks," failed ",errors)
	quit(errors)

func river():
	var w=War.new(routes,0)
	var original=w.s.duplicate(true)
	var rows=P.preview(w,1,3,250,20,40,true)
	check(w.s==original and rows.size()==3,"read-only forecast")
	check(rows[0].amount==40 and rows[1].amount==20 and rows[2].amount==10,"daily amounts")
	check(rows[0].gap==50 and rows[0].eta==149,"first trip")
	check(P.configure(w,1,3,250,20,40),"enable upriver base")
	check(w.s.plans[1].path==[1,2,3] and w.s.money[1]==50 and w.s.grain[1]==42,"fee and two reaches")
	var future=P.preview(w,1,3,250,20,40,false)
	check(future[0]==rows[1] and future[1]==rows[2],"advance forecast after first dispatch")
	w.advance(239*w.TICK)
	check(w.s.grain[3]==197 and not w.s.plans[1].cart and w.s.plans[1].next==320,"first delivery")
	check(w.save(slot),"save before check")
	var copy=War.new(routes)
	check(copy.restore(slot) and copy.s==w.s,"restore plan without immediate dispatch")
	for j in [1,2]:
		w.advance((1 if j==1 else 240)*w.TICK)
		copy.advance((1 if j==1 else 240)*w.TICK)
		check(w.s==copy.s and w.s.tick==80+rows[j].tick,"one review per day")
		var cart=w.s.armies.filter(func(o):return o.id==w.s.plans[1].cart).front()
		check(cart.cargo==rows[j].amount and w.remaining(cart)==149 and w.s.grain[1]>=20,"forecast and reserve")
	P.halt(w,1)
	w.advance(240*w.TICK)
	check(not w.s.plans[1].cart and w.s.plans[1].hold==P.MANUAL and P.alert(w.s)==-1,"pause lets current shipment finish")
	check(w.valid_save(w.s) and P.configure(w,1,3,250,20,40) and w.s.plans[1].next==w.s.tick+240,"resume from now")
	P.cancel(w,1)
	check(not w.s.plans,"cancel")

func limits():
	var w=War.new(routes)
	var original=w.s.duplicate(true)
	for pair in [[7,7],[7,5],[4,5],[-1,8]]:
		check(not P.configure(w,pair[0],pair[1],200,100,40),"invalid route")
	for settings in [[0,10,10],[100,11,10],[200,-10,20],[200,10,110],[200,10,0],[1001,0,40]]:
		check(not P.configure(w,7,8,settings[0],settings[1],settings[2]),"invalid limits")
	check(w.s==original,"no charge on invalid settings")
	check(P.configure(w,7,8,150,130,100) and w.s.grain[7]==165,"only ship deficit")
	check(not P.configure(w,8,7,300,40,40),"no circular hauls")
	check(P.configure(w,7,8,250,130,100) and w.s.armies.size()==1 and w.s.plans[7].cart==1,"editing does not duplicate")
	P.cancel(w,7)
	check(L.incoming(w,8)==10 and w.s.money[7]==145,"cancel preserves paid shipment")
	w=War.new(routes)
	w.s.grain[7]=105
	P.configure(w,7,8,250,90,100)
	check(w.s.grain[7]==95,"round spare down to convoy units")
	w=War.new(routes)
	w.s.money[7]=4
	P.configure(w,7,8,200,0,40)
	check(not w.s.armies and not w.s.plans[7].hold and w.s.money[7]==4,"wait for fare")
	w.advance(240*w.TICK)
	check(w.s.plans[7].cart>0,"retry after income")
	w=War.new(routes)
	w.s.men[7]=750
	w.s.grain[7]=35
	P.configure(w,7,8,300,0,100)
	check(not w.s.armies,"protect next ration even with minimum zero")
	w=War.new(routes,0)
	L.send(w,0,1,3,40)
	P.configure(w,2,3,200,20,40)
	check(w.s.armies.size()==1 and not w.s.plans[2].cart,"inbound cargo already enough")
	w.s.grain[3]=0
	w.s.unfed[3]=11
	P.configure(w,2,3,40,20,40)
	check(L.incoming(w,3)==60,"include ration debt before target stock")

func dangers():
	var w=War.new(routes)
	P.configure(w,7,8,200,100,40)
	L.raid(w,1,5,1)
	w.step()
	check(P.alert(w.s)==7 and w.s.plans[7].hold==P.RAID,"stop before intercept")
	check(not P.configure(w,7,8,200,100,40),"no unsafe restart")
	w.advance(173*w.TICK)
	check(w.s.plans[7].hold==P.LOST and w.s.grain[8]==153 and not w.s.plans[7].cart,"load lost")
	w.advance(66*w.TICK)
	check(P.alert(w.s)==7 and L.incoming(w,8)==0,"no automatic restart")
	check(P.configure(w,7,8,200,100,40) and P.alert(w.s)==-1 and L.incoming(w,8)==30 and w.s.grain[7]==103,"explicit resume respects reserve")
	w=War.new(routes)
	P.configure(w,7,8,100,30,40)
	w.dispatch(1,6,7,7,60)
	w.step()
	check(w.s.plans[7].hold==P.ATTACK and not P.configure(w,7,8,100,30,40),"rear under attack")
	w=War.new(routes,0)
	P.configure(w,1,3,250,20,40)
	w.s.owners[2]=1
	w.step()
	check(w.s.plans[1].hold==P.CUT and P.blocked(w,1,3)==P.CUT,"lost transit")
	w.s.owners[2]=0
	w.step()
	check(w.s.plans[1].hold==P.CUT and P.configure(w,1,3,250,20,40) and w.s.armies.size()==1,"retaken transit still needs consent")
	w=War.new(routes)
	L.send(w,2,7,8,40)
	P.configure(w,7,8,300,20,40)
	L.raid(w,1,5,1)
	w.advance(174*w.TICK)
	check(P.alert(w.s)==-1,"manual shipment not tracked as scheduled cargo")

func validation():
	var w=War.new(routes)
	P.configure(w,7,8,200,130,40)
	for fields in [{"to":7},{"keep":-10},{"goal":0},{"cap":200},{"hold":3},{"cart":9},{"path":[7,5,8]},{"next":321},{"next":-1}]:
		var bad=w.s.duplicate(true)
		bad.plans[7].merge(fields,true)
		check(not w.valid_save(bad),"invalid saved plan "+str(fields))
	var legacy=w.s.duplicate(true)
	legacy.version=5
	legacy.erase("plans")
	var f=FileAccess.open(slot,FileAccess.WRITE)
	f.store_var(legacy)
	f.close()
	var copy=War.new(routes)
	check(copy.restore(slot) and not copy.s.plans and copy.s.armies==w.s.armies and copy.s.grain==w.s.grain,"v5 with convoy, no standing instructions")
