extends RefCounted

# Roster order is persistent within a ruleset. A start activates a prefix.
# Additional lords take their districts from the same geographic network.
const LORD=["刘备","孙权","曹操","刘表","吕布","袁绍"]
const SEAL=["刘","孙","曹","表","吕","袁"]
const COLOR=[Color("25785a"),Color("b34b31"),Color("325d96"),Color("805797"),Color("ab7430"),Color("247987")]
const STYLE=["招贤安民","水运通商","集兵攻城","固境积粮","骑军突袭","重兵合围"]
const FRACTION=[0.77,0.65,0.72,0.56,0.82,0.74]
const CAPTAINS=[0,4,8,58,53,48]
const RULERS=[1,-1,9,58,53,-1]
const BASE=preload("res://jingzhou/objectives.gd").BASE
const DISTRICTS=[
	{"sites":[8,9,11],"chiefs":[58,59],"target":7,"priority":[7,12,20]},
	{"sites":[17,16,18],"chiefs":[53,54],"target":8,"priority":[8,13,12]},
	{"sites":[21,19,10],"chiefs":[48,49],"target":14,"priority":[14,20,15]}]

static func roster(n):
	var result=[]
	for i in n:
		result.append({"since":-1,"lord":-1,"fallen":false,"plan":"整军","rival":-1,"until":0,"trend":[]})
	return result

static func layout(base,n):
	if n==BASE or base.id==preload("res://gorge/realm.gd").ID:return base
	var profile=base.duplicate(true)
	for a in range(BASE,n):
		var d=DISTRICTS[a-BASE]
		profile.home.append(d.sites[0])
		profile.first.append(d.target)
		profile.priority.append(d.priority)
		for i in d.sites:profile.owners[i]=a
		profile.men[d.sites[0]]=330
		profile.money[d.sites[0]]=175
		profile.grain[d.sites[0]]=190
	for h in profile.station.size():
		if profile.owners[profile.station[h]]!=h/4:profile.station[h]=profile.home[h/4]
	return profile

static func deploy(w):
	var s=w.s
	if w.wide:
		var posts=w.Region.Realm.POSTS.duplicate()
		for h in range(w.People.Cast.START,w.count_heroes):
			if w.HERO[h].post>=0:posts[h]=w.HERO[h].post
		for h in posts:
			s.station[h]=posts[h]
			s.factions[h]=s.owners[posts[h]]
			s.house.found.append(h)
		return
	for a in range(BASE,s.realms.size()):
		var d=DISTRICTS[a-BASE]
		for j in d.chiefs.size():
			s.station[d.chiefs[j]]=d.sites[j]
			s.factions[d.chiefs[j]]=a
			s.house.found.append(d.chiefs[j])

static func root(s,a):
	for i in s.realms.size():
		if s.realms[a].lord<0:return a
		a=s.realms[a].lord
	return -1

static func totals(s,a):
	var row=[s.tick,0,0,0,0,0]
	for i in s.owners.size():
		if s.owners[i]!=a:continue
		row[1]+=1
		row[2]+=s.people[i]
		row[3]+=s.men[i]
		row[4]+=s.money[i]
		row[5]+=s.grain[i]
	for o in s.armies:
		if o.side==a:row[3]+=o.men
	return row

static func sample(s):
	for a in s.realms.size():
		var h=s.realms[a].trend
		h.append(totals(s,a))
		if h.size()>24:h.pop_front()

static func valid(s):
	var n=s.realms.size()
	if n<BASE or n>LORD.size() or s.player not in range(n):return false
	for r in s.realms:
		if typeof(r)!=TYPE_DICTIONARY:return false
		for k in ["lord","rival","until"]:
			if typeof(r.get(k))!=TYPE_INT or r[k]< -1 or r[k]>(n-1 if k!="until" else s.tick+960):return false
		if typeof(r.get("since"))!=TYPE_INT or r.since< -1 or r.since>s.tick:return false
		if typeof(r.get("fallen"))!=TYPE_BOOL or typeof(r.get("plan"))!=TYPE_STRING or r.plan.length()>32:return false
		if typeof(r.get("trend"))!=TYPE_ARRAY or r.trend.size()>24:return false
		var last=-1
		for row in r.trend:
			if typeof(row)!=TYPE_ARRAY or row.size()!=6 or row.any(func(v):return typeof(v)!=TYPE_INT or v<0):return false
			if row[0]<=last or row[0]>s.tick:return false
			last=row[0]
	for a in n:
		if root(s,a)<0:return false
	return true

# Reconsider a front every three days, immediately if it disappears or signs
# peace. Store both intent and target so that reload doesn't reset the plan.
static func council(w):
	var s=w.s
	var d=w.Diplomacy
	for a in s.realms.size():
		if a==s.player or a not in s.owners:continue
		var r=s.realms[a]
		var danger=-1
		var scores={}
		var shortage=0
		for i in w.count_sites:
			if s.owners[i]!=a:continue
			if s.unfed[i] or s.grain[i]<w.Rations.upkeep(s.men[i]):shortage+=1
			for j in w.routes.links[i]:
				var b=s.owners[j]
				if w.hostile(a,b):scores[b]=scores.get(b,0)+100+clampi((s.men[i]-s.men[j])/4,-70,70)
		for o in s.armies:
			if o.men and not o.has("task") and s.owners[o.path.back()]==a and w.hostile(a,o.side):
				danger=o.side
				break
		if r.until<=s.tick or not scores.has(r.rival) or danger>=0 or shortage:
			var best=-1
			for b in scores:
				if best<0 or scores[b]>scores[best]:best=b
			r.rival=danger if danger>=0 else best
			r.plan="保粮" if shortage else ("救援" if danger>=0 else (STYLE[a] if best>=0 else "休整"))
			r.until=s.tick+3*w.DAY
		if not s.diplomacy.enabled:continue
		for b in s.realms.size():
			if a==b or b not in s.owners:continue
			var p=d.pair(s,a,b)
			if not p.kind:continue
			if s.realms.size()>BASE and b!=s.player and not p.trade and p.trust>=8:d.Terms.act(w,a,b,d.Terms.TRADE)
			if s.realms.size()>BASE and b!=s.player and p.kind==d.ALLY:
				if not p.defend:d.Terms.act(w,a,b,d.Terms.DEFEND)
				if not p.access:d.Terms.act(w,a,b,d.Terms.ACCESS)
				if r.rival>=0 and p.due<=s.tick:
					for at in d.targets(w,a,b):
						if s.owners[at]==r.rival:
							d.coordinate(w,a,b,at)
							break
			if p.trade:
				for q in w.Commerce.options(w,a,b):
					if q.why or q.net<8 or s.money[q.to]<q.price+40 or s.grain[q.from]<w.Logistics.reserve(w,q.from)+10:continue
					if w.Commerce.send(w,q.from,q.to,s.men[q.from]>220):break
		if a==4 or r.plan=="保粮":
			for t in s.foreign.duplicate():
				if w.Commerce.intercept(w,t,a):break
