extends "res://tests/suite.gd"

const Book=War.Careers
var routes

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	progression()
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
	w.s.men[13]=1000
	w.s.station[9]=13
	var before=w.s.duplicate(true)
	check(not Book.promote(w,8,2) and not Book.train(w,8,0,2) and not w.dispatch(2,13,12,8,700) and w.s==before,"no unearned rank or force")
	check(w.dispatch(2,13,12,8,700,0,false,army),"deputy expands command")
	check(not War.Corps.split(w,w.s.armies[0],1) and w.s.armies.size()==1,"split respects new commander limit")
	check(not Book.reward(w,8,2) and not Book.rotate(w,8,11,2),"no remote management")
	w.advance(routes.duration(13,12)*w.TICK)
	var c=w.s.careers[8]
	check(w.s.owners[12]==2 and c.merit==70 and c.wins==1 and c.xp==75 and w.s.careers[9].wins==1,"first victory credits whole formation")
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
