extends RefCounted

# Prioritise the home theatre, recently lost strongholds and a persistent
# objective. This only scores visible frontiers, never future player orders.


static func interval(w):
	return [192,w.GatePlan.CADENCE,112][w.s.campaign.level]

static func start(w,side):
	return 246+side*32+[72,0,-48][w.s.campaign.level]

static func choose(w,side):
	var s=w.s
	var c=s.campaign
	var best=-1
	var top=-INF
	var request=w.Diplomacy.objective(w,side)
	var coalition=s.diplomacy.pairs.any(func(p):return p.kind==w.Diplomacy.ALLY and side not in [p.a,p.b])
	for j in s.owners.size():
		if not w.hostile(side,s.owners[j]) or not w.routes.links[j].any(func(i):return s.owners[i]==side):
			continue
		var value=-w.defense(j)*0.35+(500 if request==j else 0)
		if w.wide and w.Dominion.state(w,side).mandate.goal==j:value+=280
		if not s.operations and (s.realms.size()>w.Realms.BASE or s.diplomacy.pairs.any(func(p):return p.trade or p.access or p.defend)) and s.realms[side].until>s.tick:
			if s.realms[side].rival==s.owners[j]:value+=115
			if side==1 and w.SITES[j][1]==w.Region.PORT:value+=70
			if side==4:value-=s.men[j]*.24
			if side==5:value+=50*w.routes.links[j].filter(func(i):return s.owners[i]==side).size()
		if s.operations:
			if not s.operations.result and j in w.Operations.goals(s,side):value+=260
			if j in w.Operations.STAGES[side][mini(2,s.operations.stage[side])]:value+=120
		if coalition:
			# Break an allied supply link at a weak border, especially a port.
			if w.routes.links[j].any(func(k):return w.Diplomacy.status(s,s.owners[k],s.owners[j])==w.Diplomacy.ALLY):value+=120
			if w.SITES[j][1]==w.Region.PORT:value+=55
		var p=w.scenario.priority[side].find(j)
		if p>=0:
			value+=120-25*p
		if c.last[j]>0 and s.tick-c.last[j]<w.DAY*2:
			value+=150
		if c.focus[side]==j and c.until[side]>s.tick:
			value+=85
		if value>top:
			best=j
			top=value
	if c.focus[side]!=best or c.until[side]<=s.tick:
		c.focus[side]=best
		c.until[side]=s.tick+w.DAY*2
	return best

static func commander(w,at,side):
	var best=-1
	var top=-INF
	for h in w.officers(at):
		var score=w.attack(h,100)-int(h==w.governor(at))*40-w.s.campaign.fatigue[h]/5+w.s.careers[h].rank*3
		if side==0:
			score+=w.Careers.stat(w,h,"force")/2
		if score>top:
			best=h
			top=score
	return best

static func prepare(w,side):
	var s=w.s
	var c=s.campaign
	var site=w.Siege.SITE
	if s.owners[site]==side and c.damage and s.grain[site]>=w.Campaign.COST+w.Rations.upkeep(s.men[site]):
		w.Campaign.repair(w,side)
	for at in s.owners.size():
		if s.owners[at]!=side or w.exposed(side,at) or c.rest[at]:
			continue
		if (c.wounded[at]>=30 or w.officers(at).any(func(h):return s.careers[h].wound>0)) and s.grain[at]>w.Rations.upkeep(s.men[at])+16:
			w.Campaign.rest(w,at,side)
	return choose(w,side)

static func score(w,side,from,to):
	var c=w.s.campaign
	var value=55 if c.focus[side]==to else 0
	if w.wide and w.Dominion.state(w,side).mandate.goal==to:value+=175
	if w.s.operations and not w.s.operations.result and to in w.Operations.goals(w.s,side):value+=200
	if w.Diplomacy.objective(w,side)==to:value+=350
	if c.last[to]>0 and w.s.tick-c.last[to]<=w.DAY*2:
		value+=100
	if side==1 and w.routes.afloat(from,to):
		value+=35
	if side==2 and w.s.owners[to]!=side and to==8:
		value+=35
	return value

# A second column may cover an attacker's home while it marches. Avoid
# stripping a threatened front. Unopposed reserves can mass for next council.
static func support(w,side,at,target,muster=false):
	var s=w.s
	if at<0 or w.committed(side,at) or w.exposed(side,at):
		return false
	for i in w.routes.links[at]:
		if s.owners[i]!=side or i==target or w.exposed(side,i) or s.campaign.rest[i]:
			continue
		var keep=100 if w.routes.links[i].any(func(j):return w.hostile(side,s.owners[j])) else 50
		var h=commander(w,i,side)
		var count=mini(150,mini(s.men[i]-keep,w.affordable([i,at]))/10*10)
		if h<0 or count<50 or (w.officers(i).size()==1 and keep>=100):
			continue
		if w.dispatch(side,i,at,h,count):
			w.log_event("%s军向%s%s，目标%s。"%[w.SEAL[side],w.SITES[at][0],"集结" if muster else "补防",w.SITES[target][0]])
			return true
	return false

static func muster(w,side,goal):
	if goal<0 or goal in [w.GatePlan.SITE,w.Harbour.SITE] or w.committed(side,goal):
		return false
	for at in w.routes.links[goal]:
		if w.s.owners[at]==side and w.s.men[at]<w.defense(goal)+100 and support(w,side,at,goal,true):
			return true
	return false

# A commander with a second, secure front may strike a different holding
# of the same opponent. Do not send a duplicate column into the same fight.
static func flank(w,side,primary):
	var s=w.s
	if s.campaign.level==0 or s.owners[primary.to]==side:
		return false
	var best={}
	var lead=40
	for at in s.owners.size():
		if at==primary.from or s.owners[at]!=side or s.campaign.rest[at] or w.exposed(side,at):
			continue
		var h=commander(w,at,side)
		var n=s.men[at]*6/100*10
		if h<0 or n<100:
			continue
		n=mini(n,w.Careers.limit(w,h))
		for j in w.routes.links[at]:
			if j in [primary.to,w.GatePlan.SITE] or not w.hostile(side,s.owners[j]) or w.committed(side,j):
				continue
			if w.supply([at,j],n)+w.Rations.upkeep(s.men[at]-n)>s.grain[at]:
				continue
			var power=w.siege_estimate(h,n,0).power if j==w.Siege.SITE else w.attack(h,n)
			if power-w.defense(j)>lead:
				lead=power-w.defense(j)
				best={"at":at,"h":h,"men":n,"to":j}
	if best and w.dispatch(side,best.at,best.to,best.h,best.men):
		w.log_event("%s军分兵进攻%s和%s。"%[w.SEAL[side],w.SITES[primary.to][0],w.SITES[best.to][0]])
		return true
	return false

# Leave the governor on duty. Take the strongest deputy and, if available,
# a strategist who can lead the archers. Fractions round down to tens.
static func formation(w,origin,h,men):
	if men<100 or w.s.tick<2*w.DAY:
		return []
	var free=w.officers(origin).filter(func(n):return n!=h and n!=w.governor(origin) and w.s.campaign.fatigue[n]<65 and not w.s.careers[n].wound)
	if free.is_empty():
		return []
	free.sort_custom(func(a,b):return w.attack(a,100)>w.attack(b,100))
	var deputy=free.pop_front()
	var flank=men*3/100*10
	var team=[w.Corps.unit(h,men-flank,w.Careers.APT[h]),w.Corps.unit(deputy,flank,w.Careers.APT[deputy])]
	if free and men>=150:
		var key="wit" if w.wide else "politics"
		free.sort_custom(func(a,b):return w.Careers.stat(w,a,key)>w.Careers.stat(w,b,key))
		team[0].men-=flank
		team.append(w.Corps.unit(free[0],flank,w.Careers.APT[free[0]]))
	return team

# Where neither approach can carry the objective alone, compare the actual
# routes and send the two columns together only if the relief will arrive.
static func converge(w,side,goal):
	var s=w.s
	if goal<0 or goal==w.GatePlan.SITE or s.campaign.level==0 or w.committed(side,goal):
		return false
	var options=[]
	var defense=w.defense(goal)
	for at in w.routes.links[goal]:
		if s.owners[at]!=side or s.campaign.rest[at] or w.exposed(side,at):
			continue
		var h=commander(w,at,side)
		var path=w.routes.find(at,goal,s.owners)
		if h<0:continue
		var count=mini(w.affordable(path),s.men[at]*6/100*10)
		count=mini(count,w.Careers.limit(w,h))
		if count<80 or s.grain[at]<w.supply(path,count)+w.Rations.upkeep(s.men[at]-count):
			continue
		var team=formation(w,at,h,count)
		var strength=w.Corps.power(w,h,count,team)
		if strength>defense:
			return false
		options.append({"at":at,"h":h,"men":count,"team":team,"power":strength,"eta":w.routes.travel(path)})
	for a in options:
		for b in options:
			if a.at>=b.at or absi(a.eta-b.eta)>w.Corps.WINDOW or a.power+b.power<defense*1.18:
				continue
			for c in [a,b]:
				w.dispatch(side,c.at,goal,c.h,c.men,0,false,c.team)
			w.log_event("%s军自%s、%s合击%s。"%[w.SEAL[side],w.SITES[a.at][0],w.SITES[b.at][0],w.SITES[goal][0]])
			return true
	return false

# A council in Jingxiang may issue a second command from a different front.
# Rescue a threatened post first. Only idle, supplied garrisons can supply it.
static func regional(w,side):
	var s=w.s
	if s.campaign.level==0:return false
	for warning in w.threats(side):
		var at=warning.at
		if w.committed(side,at) or w.defense(at)>=w.column_power(warning.order):continue
		var rescue={}
		var best=-INF
		for origin in s.owners.size():
			if s.owners[origin]!=side or origin==at or w.exposed(side,origin) or s.campaign.rest[origin]:continue
			var h=commander(w,origin,side)
			if h<0:continue
			var path=w.routes.find(origin,at,s.owners)
			if not path:continue
			var rush=w.routes.travel(path)>=warning.eta
			var eta=w.routes.travel(path,rush)
			if eta>=warning.eta and (not rush or eta>warning.eta+w.Corps.WINDOW):continue
			var reserve=150 if w.Logistics.frontier(w,origin) else 60
			var n=mini(240,mini(w.affordable(path,rush),(s.men[origin]-reserve)/10*10))
			if n<50 or w.supply(path,n,rush)+w.Rations.upkeep(s.men[origin]-n)>s.grain[origin]:continue
			var merit=n-eta*.6-(32 if rush else 0)
			if merit>best:
				best=merit
				rescue={"origin":origin,"hero":h,"men":n,"rush":rush}
		if rescue and w.dispatch(side,rescue.origin,at,rescue.hero,rescue.men,0,rescue.rush):
			w.log_event("%s军从%s抽调 %d 人驰援%s。"%[w.SEAL[side],w.SITES[rescue.origin][0],rescue.men,w.SITES[at][0]])
			return true
	return false

# A truce frees a garrison on the quiet front. Keep a local reserve and
# avoid stripping it if the pact will expire before the march is useful.
static func redeploy(w,side):
	var s=w.s
	if not s.diplomacy.enabled:return false
	var best={}
	var top=-INF
	for friend in s.realms.size():
		if not w.Diplomacy.status(s,side,friend):continue
		var remaining=w.Diplomacy.pair(s,side,friend).until-s.tick
		if remaining<=60:continue
		for i in w.count_sites:
			if s.owners[i]!=side or s.men[i]<210 or s.campaign.rest[i] or w.exposed(side,i) or w.Logistics.frontier(w,i):continue
			var h=commander(w,i,side)
			if h<0:continue
			var quiet=false
			for n in w.routes.links[i]:
				if s.owners[n]==friend or (s.owners[n]==side and w.routes.links[n].any(func(k):return s.owners[k]==friend)):
					quiet=true
					break
			if not quiet:continue
			for j in w.count_sites:
				if s.owners[j]!=side or not w.Logistics.frontier(w,j) or w.committed(side,j):continue
				var path=w.routes.find(i,j,s.owners)
				if not path:continue
				var eta=w.routes.travel(path)
				var count=mini(180,mini((s.men[i]-140)/10*10,w.affordable(path)))
				if eta+60>=remaining or count<60:continue
				var stock=s.grain[i]-w.supply(path,count)-w.Rations.upkeep(s.men[i]-count)
				if stock<0:continue
				var cargo=mini(40,stock)
				var score=count-eta*.25-s.men[j]*.3+minf(w.Logistics.shortage(w,j),50)
				if i==w.scenario.home[side]:score-=100
				if w.exposed(side,j):score+=160
				if score>top:
					top=score
					best={"origin":i,"dest":j,"hero":h,"men":count,"cargo":cargo}
	if not best or not w.dispatch(side,best.origin,best.dest,best.hero,best.men,best.cargo):return false
	w.Diplomacy.record(w,"%s军趁停战从%s调 %d 人、%d 粮支援%s。"%[w.SEAL[side],w.SITES[best.origin][0],best.men,best.cargo,w.SITES[best.dest][0]])
	return true
