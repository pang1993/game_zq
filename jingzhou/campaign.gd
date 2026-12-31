extends RefCounted

# All times use campaign ticks. Gate damage survives ownership changes.
const SITE=8
const REPAIR=40
const COST=12
const HOURS=40
const REST=120
const MODES=["从容","标准","劲敌"]
const NAMES=["据襄守峡","沿汉北上","宛城南征","守荆图江","奇袭汉水","据东争北"]

static func zeros(n):
	var a=[]
	a.resize(n)
	a.fill(0)
	return a

static func initial(n,heroes,sides=3):
	return {"damage":0,"due":0,"wounded":zeros(n),"rest":zeros(n),"fatigue":zeros(heroes),
		"last":zeros(n),"displaced":[],"battles":zeros(sides),"wins":zeros(sides),"losses":zeros(sides),
		"healed":zeros(sides),"captures":zeros(sides),"orders":zeros(sides),"history":[],"level":1,
		"focus":zeros(sides).map(func(_x):return -1),"until":zeros(sides),"peak":zeros(sides),"tutorial":true}

static func valid(data,heroes):
	var c=data.campaign
	var n=data.owners.size()
	if typeof(c.get("mustered",false))!=TYPE_BOOL or typeof(c.get("guided",false))!=TYPE_BOOL:return false
	var template=initial(n,heroes,data.realms.size())
	for k in template:
		if typeof(c.get(k))!=typeof(template[k]):
			return false
		if typeof(c[k])==TYPE_ARRAY and template[k]:
			if c[k].size()!=template[k].size():
				return false
			for v in c[k]:
				if typeof(v)!=TYPE_INT or v<(-1 if k=="focus" else 0) or v>100000000:
					return false
	if c.focus.max()>=n or c.fatigue.max()>100 or c.level not in [0,1,2]:
		return false
	if c.damage<0 or c.damage>80+40*data.cities[SITE].levels[3] or (c.due and (not c.damage or c.due<=data.tick or c.due>data.tick+HOURS)):
		return false
	for at in n:
		if c.last[at]>data.tick or (c.rest[at] and (c.rest[at]<=data.tick or c.rest[at]>data.tick+REST)):
			return false
	if c.displaced.size()>n*data.realms.size() or c.history.size()>50:
		return false
	for g in c.displaced:
		if typeof(g)!=TYPE_ARRAY or g.size()!=4 or g.any(func(v):return typeof(v)!=TYPE_INT):
			return false
		if g[0]<0 or g[0]>=n or g[1] not in range(data.realms.size()) or g[2]<1 or g[2]>100000000 or g[3]<=data.tick or g[3]>data.tick+REST:
			return false
	return c.history.all(func(line):return typeof(line)==TYPE_STRING)

static func maximum(w):
	return 80+40*w.s.cities[SITE].levels[w.Works.WALL]

static func hp(w):
	return maximum(w)-w.s.campaign.damage

static func repair(w,side):
	var s=w.s
	var c=s.campaign
	if w.pending or s.outcome or s.owners[SITE]!=side or not c.damage or c.due or s.grain[SITE]<COST or s.unfed[SITE]:
		return false
	c.due=s.tick+HOURS
	s.grain[SITE]-=COST
	w.log_event("当阳修门，耗粮 %d，%s 完工。"%[COST,w.date_text(HOURS)])
	return true

static func rest(w,at,side):
	var s=w.s
	if w.pending or s.outcome or at<0 or at>=s.owners.size() or s.owners[at]!=side or s.campaign.rest[at] or s.grain[at]<8 or s.unfed[at]:
		return false
	if not s.campaign.wounded[at] and not w.officers(at).any(func(h):return s.campaign.fatigue[h]>0 or s.careers[h].wound>0):
		return false
	s.grain[at]-=8
	s.campaign.rest[at]=s.tick+REST
	w.log_event("%s休整半日，耗粮 8，出兵将中断休整。"%w.SITES[at][0])
	return true

static func heal(w,at,limit):
	var s=w.s
	var c=s.campaign
	if s.unfed[at]:
		return
	var n=mini(c.wounded[at],limit)
	c.wounded[at]-=n
	c.healed[s.owners[at]]+=n
	s.men[at]+=n
	if n and s.owners[at]==s.player:
		w.log_event("%s伤兵归队 %d 人。"%[w.SITES[at][0],n])

static func advance(w):
	var s=w.s
	var c=s.campaign
	if c.due==s.tick:
		c.damage=maxi(0,c.damage-REPAIR)
		c.due=0
		w.log_event("当阳修门完工，耐久 %d。"%hp(w))
	for i in s.owners.size():
		if c.rest[i]==s.tick:
			c.rest[i]=0
			heal(w,i,40)
			for h in w.officers(i):
				c.fatigue[h]=maxi(0,c.fatigue[h]-40)
			w.log_event("%s休整结束。"%w.SITES[i][0])
		if s.tick%w.DAY==0 and c.wounded[i]:
			var bonus=w.building_bonus(i,w.Works.SPECIAL) if w.SITES[i][1]==w.Region.PASS else 0
			heal(w,i,24 if i in s.cities else 12+bonus)
	if s.tick%20==0:
		for h in s.station.size():
			if s.station[h]>=0 and c.fatigue[h]:
				var at=s.station[h]
				c.fatigue[h]=clampi(c.fatigue[h]+(1 if s.unfed[at] else -2),0,100)
	for group in c.displaced.duplicate():
		if group[3]!=s.tick:
			continue
		c.displaced.erase(group)
		var dest=group[0] if s.owners[group[0]]==group[1] else w.shelter(group[1],group[0])
		if dest>=0:
			s.men[dest]+=group[2]
			w.log_event("%s收拢溃兵 %d 人。"%[w.SITES[dest][0],group[2]])

static func penalty(w,h,extra=0):
	if h<0:
		return 0
	return mini(20,maxi(0,w.s.campaign.fatigue[h]+extra-30)/3)

static func rally(w,side,at,n):
	if n<=0 or at<0:
		return
	var groups=w.s.campaign.displaced
	for g in groups:
		if g[0]==at and g[1]==side:
			g[2]+=n
			return
	groups.append([at,side,n,w.s.tick+REST])

# Resolve casualties against the new owners, after surviving troops retreat.
static func record(w,b,r):
	var s=w.s
	var c=s.campaign
	var at=b.at
	var taken=b.other==null and r.winner==0
	if b.has("wall"):
		c.damage=maximum(w)-r.get("wall_hp",hp(w))
		if taken:
			c.due=0
	if taken:
		c.last[at]=s.tick
		c.rest[at]=0
		c.captures[b.sides[0]]+=1
		var refuge=w.shelter(b.sides[1],at)
		if refuge>=0:
			c.wounded[refuge]+=c.wounded[at]
		c.wounded[at]=0
		c.peak[b.sides[0]]=maxi(c.peak[b.sides[0]],s.owners.count(b.sides[0]))
	c.wins[b.sides[r.winner]]+=1
	r.casualties=[]
	for i in 2:
		var f=b.sides[i]
		var lost=b.men[i]-r.left[i]
		var dest=at if s.owners[at]==f and b.other==null else w.shelter(f,at)
		var hurt=lost*3/10 if dest>=0 else 0
		var routed=lost/10 if dest>=0 else 0
		if hurt>0:
			c.wounded[dest]+=hurt
		rally(w,f,dest,routed)
		c.battles[f]+=1
		c.losses[f]+=lost
		for h in b.teams[i]:
			if h>=0:
				c.fatigue[h]=mini(100,c.fatigue[h]+26+(8 if i!=r.winner else 0))
		r.casualties.append([lost-hurt-routed,hurt,routed])
	var place=w.SITES[at][0]+("驿道" if b.other!=null else "")
	w.Careers.battle(w,b,r)
	w.Story.battle(w,b,r)
	w.Fronts.report(w,b,r)
	c.history.push_front("%s    %s    %s %d → %d    %s %d → %d    %s胜"%[w.date_text(),place,w.SEAL[b.sides[0]],b.men[0],r.left[0],w.SEAL[b.sides[1]],b.men[1],r.left[1],w.SEAL[b.sides[r.winner]]])
	c.history.resize(mini(50,c.history.size()))
