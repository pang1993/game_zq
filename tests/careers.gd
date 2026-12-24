extends "res://tests/jingzhou.gd"

const Book=War.Careers
var routes
var path=OS.get_temp_dir().path_join("careers-%d.dat"%Time.get_ticks_usec())

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	progression()
	duties()
	prisoners()
	persistence()
	DirAccess.remove_absolute(path)
	print("Officer careers ",checks," failed ",errors)
	quit(errors)

func progression():
	var w=War.new(routes,2)
	var skills=[]
	for h in War.HERO.size():
		var name=War.Battle.SKILLS[h][0]
		check(name not in skills and Book.affinity(h,Book.APT[h])>=4,"individual skill and troop affinity")
		skills.append(name)
	var army=[War.Corps.unit(8,50,1),War.Corps.unit(9,650,2)]
	w.s.men[7]=1000
	var before=w.s.duplicate(true)
	check(not Book.promote(w,8,2) and not Book.train(w,8,0,2) and not w.dispatch(2,7,8,8,700) and w.s==before,"no unearned rank or force")
	check(w.dispatch(2,7,6,8,700,0,false,army),"deputy expands command")
	check(not War.Corps.split(w,w.s.armies[0],1) and w.s.armies.size()==1,"split respects new commander limit")
	check(not Book.reward(w,8,2) and not Book.rotate(w,8,11,2),"no remote management")
	w.advance(115*w.TICK)
	var c=w.s.careers[8]
	check(w.s.owners[6]==2 and c.merit==70 and c.wins==1 and c.xp==75 and w.s.careers[9].wins==1,"first victory credits whole formation")
	check(w.s.careers[10].xp==0 and Book.promote(w,8,2) and Book.limit(w,8)==800,"promotion at 60 merit")
	check(not Book.promote(w,8,2) and not Book.train(w,8,1,2),"next rank and skill locked")
	var old=w.attack(8,500)
	Book.earn(w,8,25,0,"")
	check(Book.level(c)==2 and Book.points(c)==1 and Book.stat(w,8,"guard")==99,"level and innate defense")
	check(Book.train(w,8,0,2) and w.attack(8,500)>old and not Book.train(w,8,1,2),"training changes attack once")
	Book.earn(w,8,1000,320,"")
	check(Book.level(c)==10 and Book.points(c)==8 and Book.promote(w,8,2) and Book.promote(w,8,2) and not Book.promote(w,8,2),"level and rank caps")
	check(Book.limit(w,8,3)==1900,"maximum column")
	for i in 24:Book.note(w,8,str(i))
	check(c.history.size()==16 and c.history[0].ends_with("23") and w.valid_save(w.s),"bounded personal history")

func duties():
	var w=War.new(routes,0)
	check(w.appoint(3,1,0) and w.build(3,0,0),"governor starts farm")
	check(not Book.rotate(w,1,2,0) and not Book.rotate(w,0,4,0) and not w.s.armies,"cannot exchange governors or enemies")
	check(Book.rotate(w,0,2,0) and w.s.armies.size()==2 and w.s.station[2]==-1 and w.s.armies[1].men==0,"two simultaneous journeys")
	w.advance(160*w.TICK)
	var c=w.s.careers[1]
	check(w.s.station[2]==3 and w.s.station[0]==2 and w.valid_save(w.s),"arrive in exchanged garrisons")
	check(c.merit==40 and c.xp==55,"midnight and completed work")
	Book.earn(w,1,45,20,"")
	var income=w.income(3)
	check(Book.train(w,1,2,0) and w.income(3)[0]==income[0]+3 and w.income(3)[1]==income[1]+3,"politics benefits city")
	w=War.new(routes,1)
	var healthy=w.attack(4,300)
	w.s.careers[4].wound=w.s.tick+w.DAY
	check(w.attack(4,300)<healthy and w.Campaign.rest(w,5,1),"wound penalty and rest")
	w.advance(120*w.TICK)
	check(not w.s.careers[4].wound and w.attack(4,300)==healthy,"rest heals early")
	Book.earn(w,8,100,80,"")
	w.s.careers[8].loyalty=40
	Book.council(w,2)
	check(w.s.careers[8].rank==1 and Book.points(w.s.careers[8])==0 and w.s.careers[8].loyalty==57,"AI manages rank, specialization and loyalty")

func take_port():
	var w=War.new(routes,2)
	w.dispatch(2,7,6,8,480)
	w.advance(115*w.TICK)
	return w

func prisoners():
	var w=take_port()
	var c=w.s.careers[7]
	check(c.wound and c.jail==6 and c.loyalty==75 and w.s.station[7]==Book.CAPTIVE and w.valid_save(w.s),"capture defeated guard")
	var before=w.s.duplicate(true)
	check(not Book.dispose(w,7,1,false) and not Book.dispose(w,7,2,true) and w.s==before,"no premature recruitment or foreign release")
	check(Book.dispose(w,7,2,false) and w.s.owners[w.s.station[7]]==1 and w.valid_save(w.s),"release returns to original side")
	w=take_port()
	w.dispatch(2,8,6,10,180)
	w.advance(w.DAY*w.TICK)
	c=w.s.careers[7]
	check(c.loyalty==63 and not c.wound,"held one day, wound healed")
	var funds=w.s.money[6]
	check(Book.dispose(w,7,2,true) and w.s.money[6]==funds-40 and w.s.factions[7]==2 and w.s.station[7]==6 and c.loyalty==55,"change allegiance")
	var attack=w.attack(7,100)
	check(Book.reward(w,7,2) and not Book.reward(w,7,2) and w.attack(7,100)>attack and w.s.money[6]==funds-60,"reward once daily restores morale")
	var copy=War.new(routes)
	check(w.save(path) and copy.restore(path) and copy.s==w.s,"defector survives reload")
	w=take_port()
	w.s.tick=w.s.careers[7].held+4*w.DAY
	Book.advance(w)
	check(w.s.station[7]>=0 and not Book.held_by(w,7,2),"automatic release at four days")
	w=War.new(routes,2)
	w.dispatch(2,7,6,8,360)
	w.advance(355*w.TICK)
	check(w.s.owners[6]==1 and w.s.station[7]==6 and w.s.careers[7].jail==-1,"recapture frees prisoner")

func persistence():
	var w=take_port()
	var copy=War.new(routes)
	check(w.save(path) and copy.restore(path) and copy.s==w.s,"custody, injuries and merits persist")
	for field in ["loyalty","wound","jail","rank","study","history","held"]:
		var data=w.s.duplicate(true)
		data.careers[7][field]={"loyalty":101,"wound":2,"jail":9,"rank":1,"study":[0,1,0],"history":[123],"held":0}[field]
		check(not w.valid_save(data),"reject malformed "+field)
	w=War.new(routes,2)
	w.hire(7,16,2)
	w.dispatch(2,7,6,8,300)
	w.advance(30*w.TICK)
	var old=w.s.duplicate(true)
	old.erase("careers")
	old.version=8
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_var(old)
	file.close()
	check(copy.restore(path) and copy.s.version==10 and copy.s.careers==Book.initial() and copy.s.armies==old.armies and copy.s.factions==old.factions,"V0.7.9 keeps orders and hires without invented awards")
