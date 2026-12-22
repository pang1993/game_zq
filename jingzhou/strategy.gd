extends RefCounted

# Prioritise the home theatre, recently lost strongholds and a persistent
# objective. This only scores visible frontiers, never future player orders.
const PRIORITY=[[4,5,8],[6,8,7],[8,6,5]]

static func interval(w):
	return [192,w.GatePlan.CADENCE,112][w.s.campaign.level]

static func start(w,side):
	return 246+side*32+[72,0,-48][w.s.campaign.level]

static func choose(w,side):
	var s=w.s
	var c=s.campaign
	var best=-1
	var top=-INF
	for j in s.owners.size():
		if s.owners[j]==side or not w.routes.links[j].any(func(i):return s.owners[i]==side):
			continue
		var value=-w.defense(j)*0.35
		var p=PRIORITY[side].find(j)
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
		var score=w.attack(h,100)-int(h==w.governor(at))*40
		if side==0:
			score+=w.HERO[h].force/2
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
		if c.wounded[at]>=30 and s.grain[at]>w.Rations.upkeep(s.men[at])+16:
			w.Campaign.rest(w,at,side)
	return choose(w,side)

static func score(w,side,from,to):
	var c=w.s.campaign
	var value=55 if c.focus[side]==to else 0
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
		var keep=100 if w.routes.links[i].any(func(j):return s.owners[j]!=side) else 50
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
	if s.campaign.level!=2 or s.owners[primary.to]==side:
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
		for j in w.routes.links[at]:
			if j in [primary.to,w.GatePlan.SITE] or s.owners[j]!=s.owners[primary.to] or w.committed(side,j):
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
