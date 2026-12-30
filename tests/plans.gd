extends "res://tests/suite.gd"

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
	var w=War.new(routes,1)
	var s=w.s
	s.grain[20]=20
	var before=s.duplicate(true)
	var forecast=P.preview(w,7,20,140,80,40,true)
	check(s==before and forecast.size()==3 and forecast[0].amount==40,"read-only Shayang forecast")
	for bad in [[7,7],[7,10],[10,20]]:
		check(not P.configure(w,bad[0],bad[1],140,80,40),"invalid route")
	for bad in [[1001,0,30],[80,-1,20],[80,0,25]]:
		check(not P.configure(w,7,20,bad[0],bad[1],bad[2]),"invalid limits")
	check(P.configure(w,7,20,140,80,40) and L.incoming(w,20)==40 and s.grain[7]==170,"Jiangling to Shayang")
	check(not P.configure(w,20,7,140,80,40),"no circular plans")
	check(P.configure(w,7,20,200,80,40) and s.armies.size()==1,"no duplicate delivery")
	check(w.save(slot),"save transport")
	var copy=War.new(routes)
	check(copy.restore(slot) and copy.s==s,"restore plan")
	for key in ["cart","next","path","to"]:
		var invalid=s.duplicate(true)
		invalid.plans[7][key]=null
		check(not copy.valid_save(invalid),"reject malformed plan")
	var eta=w.remaining(s.armies[0])
	for trial in [w,copy]:trial.advance(eta*War.TICK)
	check(copy.s==s and s.grain[20]>=60 and not s.plans[7].cart,"same arrival after reload")
	P.halt(w,7)
	w.advance(240*w.TICK)
	check(not s.plans[7].cart and s.plans[7].hold==P.MANUAL,"suspended")
	DirAccess.remove_absolute(slot)
	print("Plans ",checks," failed ",errors)
	quit(errors)
