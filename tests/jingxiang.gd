extends "res://tests/suite.gd"
const Network=preload("res://jingzhou/routes.gd")

func council(w):
	var s=w.s
	var side=s.player
	# With a contested river, Sun keeps the last officer on each front
	# and concentrates transports before launching a landing.
	var massed=side==1 and not s.navy.is_empty()
	# Sun and Cao supply the front with local workshops and use the
	# rear markets to fund recruitment. In diplomacy-only games keep
	# their original offer/army script as the negotiation control.
	var develop=side!=0 and (s.navy or not s.diplomacy.enabled)
	w.Careers.council(w,side)
	for i in s.owners.size():
		if s.owners[i]!=side:continue
		if develop and not s.navy and s.money[i]>110 and not w.candidates(i):w.House.search(w,i,side)
		if develop and s.tick%w.DAY==0:
			var p=s.province[i]
			var front=w.Logistics.frontier(w,i)
			w.Province.set_duty(w,i,side,2 if p.order<65 else (0 if front else 1))
			w.Province.manage(w,i,3 if front else 2,s.money[i]-55,s.grain[i]-50)
		for h in w.candidates(i):w.hire(i,h,side)
		if w.officers(i) and i in s.cities:
			w.appoint(i,w.officers(i)[-1],side)
		if s.economy[i].trust<60:w.Economy.aid(w,i,side)
		w.recruit(i,side)
		if i in s.posts and not s.posts[i].levels[2]:w.build(i,2,side)
		else:w.computer_build(i,side)
	if s.tick%60==0:w.Logistics.computer(w,side)
	for i in s.owners.size():
		if s.owners[i]!=side or not w.officers(i) or w.exposed(side,i):continue
		var h=w.Strategy.commander(w,i,side)
		var best=[]
		var top=-INF
		for j in s.owners.size():
			if not w.hostile(side,s.owners[j]) or w.committed(side,j):continue
			var p=w.routes.find(i,j,s.owners)
			if not p:continue
			var n=mini(w.Careers.limit(w,h),w.affordable(p))
			if massed and n<(250 if s.story else 200):continue
			var diff=w.attack(h,n)-w.defense(j)
			var risk=(10 if s.story else 160) if massed else [40,130,10][side]
			if side==1:
				# Press the final fortified pocket in successive waves.
				if n>=350 and s.owners.count(side)>=16:risk=1100
				elif n>=410:risk=360
			if diff< -risk or n<(100 if side==2 else 80):continue
			var score=diff-w.routes.travel(p)*.75
			if side==1 and s.owners[j]==0:score+=360
			if score>top:
				best=[j,n]
				top=score
		if best:
			var path=w.routes.find(i,best[0],s.owners)
			var cargo=mini(0 if side==2 else 70,s.grain[i]-w.supply(path,best[1]))
			var team=[w.Corps.unit(h,best[1],w.Careers.APT[h])] if develop else []
			w.dispatch(side,i,best[0],h,best[1],cargo,false,team)
			continue
		if s.tick%60:continue
		var reinforcement=[]
		for j in s.owners.size():
			if s.owners[j]!=side or i==j or w.committed(side,j) or not w.Logistics.frontier(w,j):continue
			var p=w.routes.find(i,j,s.owners)
			if not p:continue
			if w.Logistics.frontier(w,i) and (massed or side==2 or s.men[i]>270) and w.officers(i).size()==1:continue
			var n=mini(w.Careers.limit(w,h),w.affordable(p))
			if massed and n<80:continue
			var score=-w.routes.travel(p)-int(w.officers(j).size()>0)*180-s.men[j]*(.3 if side==2 else .08)
			if score>top:
				reinforcement=[j,n]
				top=score
		if reinforcement:
			var path=w.routes.find(i,reinforcement[0],s.owners)
			var cargo=mini(0 if side==2 else 60,s.grain[i]-w.supply(path,reinforcement[1])) if reinforcement[1] else 0
			w.dispatch(side,i,reinforcement[0],h,reinforcement[1],cargo)

# One set of orders per engagement. No combat retries or changes to the
# other factions. A long march needs cargo and a reserve at the frontier.
func campaign(routes,side,diplomatic=false,naval=false,living=false):
	var w=War.new(routes,side,diplomatic,naval,living)
	if diplomatic and side==0:check(w.Diplomacy.act(w,0,1,w.Diplomacy.TRUCE),"Liu secures his southern front")
	w.interactive=true
	for t in 55*War.DAY:
		if w.s.tick%20==0:council(w)
		w.step()
		while w.pending:
			if w.pending.get("naval",false):
				if not w.complete_battle(w.fast_result()):
					check(false,"naval results rejected")
					return
				continue
			var battle=War.Battle.new(w.pending)
			battle.formation(0)
			for i in 3:battle.delegate(i)
			battle.advance(5)
			for k in 3:
				battle.drum()
				battle.advance(24)
			if not w.complete_battle(battle.result):
				check(false,"battle rejected")
				return
		if w.s.outcome:break
		if diplomatic and t%w.DAY==0:check(w.valid_save(w.s),"diplomacy and campaign agree")
	print(w.LORD[side]," ",w.date_text()," ",w.s.owners.count(side)," / ",w.count_sites)
	check(w.s.outcome==1 and w.s.owners.count(side)==22 and w.valid_save(w.s),"unify Jingxiang as "+w.LORD[side])

func run():
	var routes=Network.new(Network.offline())
	var w=War.new(routes,0)
	check(w.count_sites==22 and routes.region.ROWS==677 and w.valid_save(w.s),"expanded map")
	var unified=w.s.owners.duplicate()
	unified.fill(0)
	for a in w.count_sites:
		check(routes.find(0,a,unified) or not a,"unreachable "+w.SITES[a][0])
		for b in routes.links[a]:
			check(routes.links[a].count(b)==1 and a in routes.links[b],"unique symmetric graph")
			check(routes.sample(a,b,.35).distance_to(routes.sample(b,a,.65))<.01,"reversible geometry")
	for pair in routes.scenario.water:
		check(routes.duration(pair[0],pair[1])<routes.duration(pair[1],pair[0]),"current affects travel")
	check(routes.mode([12,13])=="渡河" and not routes.on_board(12,13,.05) and routes.on_board(12,13,.5),"embark at ferry")
	check(not routes.find(12,14,w.s.owners) and routes.find(12,14,unified)==[12,13,14],"Fancheng guards Xinye")
	check(w.Logistics.send(w,0,12,11,40) and w.Logistics.incoming(w,11)==40,"Han grain shipment")
	check(not w.Logistics.send(w,0,11,10,20),"hostile port blocks supply")
	check(w.dispatch(0,12,13,0,320) and w.dispatch(0,3,4,1,240),"two fronts")
	check(w.valid_save(w.s),"savable simultaneous orders")
	var bad=w.s.duplicate(true)
	bad.scenario="invalid"
	check(not w.valid_save(bad),"wrong scenario")
	bad=w.s.duplicate(true)
	bad.men.pop_back()
	check(not w.valid_save(bad),"truncated garrison")
	var defense=War.new(routes,0)
	defense.s.men[17]=500
	check(defense.dispatch(0,17,8,2,380),"threaten Dangyang from Shangyong")
	check(defense.Strategy.regional(defense,1) and defense.committed(1,8),"Wu reinforces a threatened town")
	check(not defense.Strategy.regional(defense,1),"avoid redundant relief")
	for side in 3:campaign(routes,side)
	print("Jingxiang ",checks," failed ",errors)
	quit(errors)
