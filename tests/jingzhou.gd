extends SceneTree

const War=preload("res://jingzhou/war.gd")
var checks=0
var errors=0

func _initialize():
	run.call_deferred()

func check(ok,message):
	checks+=1
	if not ok:
		errors+=1
		push_error(message)

# Use the same orders as the player. The opposing two lords keep their regular AI.
static func play_day_step(w,use_talent=false):
	var side=w.s.player
	# Hold the western gate while developing the river ports.
	if side==0 and not w.routes.region.north and w.s.tick==80:
		w.dispatch(0,2,3,2,120)
		w.dispatch(0,1,3,3,80)
	if side==1 and not w.routes.region.north and w.s.tick==80:
		w.dispatch(1,5,4,5,360)
	use_talent=use_talent or side==0
	if w.s.tick%60==0:
		w.Careers.council(w,side)
		for i in w.s.owners.size():
			if not use_talent or w.s.owners[i]!=side:continue
			if i in w.s.cities and w.governor(i)<0 and w.officers(i):w.appoint(i,w.officers(i)[-1],side)
			if w.s.economy[i].trust<60:w.Economy.aid(w,i,side)
	if use_talent:
		if (w.s.tick-80)%120==0:
			w.Logistics.computer(w,side)
		for i in w.s.cities:
			if w.s.owners[i]==side:
				if w.s.cities[i].levels[w.Works.FARM]>0:
					w.build(i,w.Works.BARRACKS,side)
				w.build(i,w.Works.FARM,side)
		for i in w.s.posts:
			var post=w.facility(i)
			if w.s.owners[i]!=side or post.kind>=0:
				continue
			if side==1 and i==4 and post.levels[3]==0:
				w.build(i,w.Works.WALL,side)
			elif not post.levels[0]:
				w.build(i,w.Works.FARM,side)
			elif not post.levels[2]:
				w.build(i,w.Works.BARRACKS,side)
			else:
				w.build(i,w.Works.WALL,side)
	for i in w.s.owners.size():
		if w.s.owners[i]==side and (not use_talent or w.Logistics.frontier(w,i) or w.officers(i)):
			w.recruit(i,side)
	# A lord fighting on two fronts hires the strongest local candidates,
	# holds threatened posts and sends the best available field commander.
	if use_talent:
		for i in w.s.cities:
			if w.s.owners[i]!=side:
				continue
			var candidates=w.candidates(i)
			candidates.sort_custom(func(a,b):return w.HERO[a].force>w.HERO[b].force)
			if candidates:
				w.hire(i,candidates.front(),side)
	if use_talent and w.s.tick%5!=0:
		w.step()
		return
	var choices=[]
	for i in w.s.owners.size():
		if w.s.owners[i]!=side or w.officers(i).is_empty():
			continue
		var men=int((w.s.men[i]-10)/10)*10
		var h=w.officers(i)[0]
		if use_talent:
			if w.threats().any(func(a):return a.at==i):
				continue
			for n in w.officers(i):
				if w.attack(n,100)>w.attack(h,100):
					h=n
		for j in w.s.owners.size():
			if w.s.owners[j]==side or w.s.armies.any(func(o): return o.side==side and o.path[-1]==j):
				continue
			var path=w.routes.find(i,j,w.s.owners)
			if not path:
				continue
			var troops=mini(men,w.Careers.limit(w,h))
			while troops>0 and w.supply(path,troops)>w.s.grain[i]:
				troops-=10
			var advantage=w.attack(h,troops)-w.defense(j)
			if advantage>0 and (not use_talent or troops>=150) and (side!=1 or w.s.tick>=120):
				var score=advantage+(60 if w.SITES[j][1]==0 else 0)-w.routes.travel(path)/3
				choices.append([i,j,h,troops,score])
	if choices:
		choices.sort_custom(func(a,b):return a[4]>b[4])
		var m=choices.front()
		var team=[w.Corps.unit(m[2],m[3],w.Careers.APT[m[2]])] if use_talent else []
		w.dispatch(side,m[0],m[1],m[2],m[3],0,false,team)
	elif use_talent and w.s.tick%60==0:
		for i in w.s.owners.size():
			if w.s.owners[i]!=side or not w.officers(i) or w.Logistics.frontier(w,i):continue
			for j in w.s.owners.size():
				if w.s.owners[j]!=side or not w.Logistics.frontier(w,j):continue
				path_to_front(w,i,j,side)
				break
	w.step()

static func path_to_front(w,i,j,side):
	var path=w.routes.find(i,j,w.s.owners)
	if not path:return
	var h=w.Strategy.commander(w,i,side)
	var n=mini(w.Careers.limit(w,h),mini(w.affordable(path), (w.s.men[i]-30)/10*10))
	if n>=60:w.dispatch(side,i,j,h,n)

func logistics(routes):
	var w=War.new(routes,2)
	check(routes.find(7,5,w.s.owners)==[7,8,5],"road bypass via Dangyang")
	check(routes.find(7,3,w.s.owners)==[],"cannot bypass hostile cities")
	check(routes.find(7,7,w.s.owners)==[],"same site")
	check(routes.duration(3,4)<routes.duration(4,3),"downstream speed")
	check(routes.mode([5,8,6,7])=="水陆联运","mixed route")
	check(not w.recruit(3,2) and w.recruit(7,2) and not w.recruit(7,2),"recruit once per city")
	check(w.s.men[7]==540 and w.s.money[7]==110 and w.s.grain[7]==163 and w.s.people[7]==7150,"costs")
	var before=w.s.duplicate(true)
	check(not w.dispatch(2,7,3,8,100) and not w.dispatch(2,7,5,8,0),"illegal attack")
	check(not w.dispatch(2,7,8,8,540) and not w.dispatch(2,7,8,8,100,200),"reserves and supply")
	check(not w.dispatch(2,7,8,8,0,100) and before==w.s,"no free transport")
	check(w.dispatch(2,7,8,8,100,50) and not w.dispatch(2,7,8,8,50),"commit once")
	check(w.dispatch(2,7,8,9,0),"unaccompanied officer")
	check(w.s.grain[7]==163-50-w.supply([7,8],100) and w.s.men[7]==440,"deduct provisions")
	w.advance(w.TICK*10.5)
	check(w.s.tick==90 and is_equal_approx(w.progress(w.s.armies[0]),10.5/routes.duration(7,8)),"fixed steps")
	var invalid=w.s.duplicate(true)
	invalid.armies[0].path=[7,0]
	check(not w.valid_save(invalid),"damaged route")
	var path=OS.get_temp_dir().path_join("test_jingzhou_%d.dat"%Time.get_ticks_usec())
	var copy=War.new(routes)
	check(w.save(path) and copy.restore(path) and copy.s==w.s,"restore in transit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for t in w.remaining(w.s.armies[0]):
		w.step()
		copy.step()
	check(copy.s==w.s and w.s.men[8]==330 and w.s.grain[8]==190,"reinforce once")
	check(w.s.station[8]==8 and w.s.station[9]==8 and w.s.armies.is_empty(),"officer transfer")
	while w.s.tick<240:
		w.step()
	check(w.s.grain[8]>190 and w.recruit(7,2),"daily income and recruitment reset")
	w=War.new(routes,0)
	for t in 600:
		w.step()
	check(w.s.serial>0,"opponents issue orders")

func combat(routes):
	var w=War.new(routes,0)
	check(w.dispatch(0,3,4,0,10,10),"small attack")
	for t in routes.duration(3,4):
		w.step()
	check(w.s.owners[4]==1 and w.s.station[0]==3 and w.s.grain[4]==74,"retreat and capture cargo")
	w=War.new(routes,2)
	check(w.dispatch(2,7,5,8,480) and w.dispatch(1,5,8,4,420),"racing for Dangyang")
	for t in routes.duration(7,8):
		w.step()
	check(w.s.armies.is_empty() and w.s.station[8]==8 and w.s.owners[5]==1,"interrupted at lost transit")
	w=War.new(routes,0)
	w.s.owners[3]=1
	check(w.recruit(2,0) and w.s.men[2]==150,"militia without a city")
	w=War.new(routes,0)
	w.dispatch(0,3,4,0,10)
	w.s.owners.fill(1)
	w.step()
	check(w.s.outcome==0,"last army remains")
	for t in routes.duration(3,4):
		w.step()
	check(w.s.outcome==-1,"last army defeated")

func run():
	var view=preload("res://gorge/panorama.gd").new()
	root.add_child(view)
	view.setup()
	var routes=preload("res://jingzhou/routes.gd").new(view.region)
	logistics(routes)
	combat(routes)
	for side in 3:
		var w=War.new(routes,side)
		for tick in 7000:
			play_day_step(w,side==1)
			if w.s.outcome!=0:
				break
		print(w.LORD[side]," ",w.date_text()," ",w.s.owners)
		check(w.valid_save(w.s),"valid final state")
		check(w.s.outcome==1 and w.s.owners.count(side)==9,"unify as "+w.LORD[side])
		var final_tick=w.s.tick
		w.advance(1.0)
		check(w.s.tick==final_tick and not w.recruit(7,side),"freeze at victory")
	view.queue_free()
	await process_frame
	print("Jingzhou simulation ",checks," failed ",errors)
	quit(errors)
