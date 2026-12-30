extends RefCounted

const SITE=preload("res://jingzhou/routes.gd").ZHIJIANG
const L=preload("res://jingzhou/logistics.gd")
const NAMES=["护粮入港","水路急援","水陆合援"]
enum { FREIGHT, FLEET, JOINT }

# Project only known arrivals before the first fight. Equal-time arrivals
# resolve by serial number. Supply at midnight precedes all arrivals.
static func strength(w,side,alert,columns):
	var arrivals=columns.duplicate()
	for o in w.s.armies:
		if o.side!=side or o.path[-1]!=SITE or o.get("task")=="raid":
			continue
		var due=w.remaining(o)
		if due>alert.eta or (due==alert.eta and o.id>alert.order.id):
			continue
		if o.path.slice(o.leg+1).any(func(i):return w.s.owners[i]!=side):
			continue
		arrivals.append({"eta":due,"hero":o.hero,"men":o.men,"cargo":o.cargo})
	arrivals.sort_custom(func(a,b):return a.eta<b.eta)
	var captain=w.guard_at(SITE)
	var men=w.s.men[SITE]
	var balance=w.s.grain[SITE]-w.s.unfed[SITE]
	var midnight=w.DAY-w.s.tick%w.DAY
	var pop=w.s.people[SITE]
	var trust=w.s.economy[SITE].trust
	var security=w.s.province[SITE].order
	var farm=w.facility(SITE)
	var level=farm.levels[w.Works.FARM]
	var base=w.income(SITE)[0]-w.Rations.harvest(pop)
	arrivals.append({"eta":alert.eta,"hero":-1,"men":0,"cargo":0})
	for a in arrivals:
		while midnight<=a.eta:
			var tick=w.s.tick+midnight
			if farm.kind==w.Works.FARM and farm.due<=tick and level==farm.levels[w.Works.FARM]:
				level+=1
				base+=w.catalog(SITE)[w.Works.FARM].gain+int(w.s.economy[SITE].sector==1)*8
			if tick%(w.DAY*w.Province.DAYS)==0:
				var q=tick/w.DAY/w.Province.DAYS-1
				var income=w.Province.estimate(w,SITE,q,level,trust,security)
				balance=maxi(0,balance)+income.food
				trust=income.trust
				security=income.order
			var harvest=base+w.Rations.harvest(pop)
			balance=maxi(0,balance)+harvest-w.Rations.upkeep(men)
			pop+=w.Economy.population(pop,harvest,trust,balance<0)
			trust=w.Economy.recovery(trust,balance<0)
			midnight+=w.DAY
		balance+=a.cargo
		men+=a.men
		captain=w.stronger_guard(a.hero,captain)
	var power=w.defense_for(SITE,men,captain,0,balance<0)
	return {"men":men,"balance":balance,"power":power,"holds":power>=w.column_power(alert.order)}

static func column(w,side,at,freight,share):
	var path=[at,SITE]
	var eta=w.routes.express(path)
	if freight:
		var why=L.reason(w,side,at,SITE,40,true)
		if why:
			return {"reason":why}
		return {"at":at,"eta":eta,"hero":-1,"men":L.ESCORT,"cargo":40,"cost":w.supply(path,L.ESCORT,true),"fee":L.fee(w,path)}
	var heroes=w.officers(at)
	if not heroes:
		return {"reason":w.SITES[at][0]+"无驻将"}
	var h=heroes[1] if heroes.size()>1 and heroes[0]==w.governor(at) else heroes[0]
	var limit=mini(w.s.men[at]-40,floori(w.s.men[at]*share/10)*10)
	limit=mini(limit,w.Careers.limit(w,h))
	var men=mini(w.affordable(path,true),floori(limit/10.)*10)
	if men<10:
		return {"reason":w.SITES[at][0]+"兵粮不足，须留守 40 人"}
	return {"at":at,"eta":eta,"hero":h,"men":men,"cargo":0,"cost":w.supply(path,men,true),"fee":0}

static func options(w,side):
	if w.pending or w.s.outcome or w.s.owners[SITE]!=side:
		return {}
	var threats=w.threats(side).filter(func(a):return a.at==SITE)
	if not threats:
		return {}
	var first=threats.front()
	var water=[]
	var road=-1
	for i in w.routes.links[SITE]:
		if w.s.owners[i]!=side:
			continue
		if w.routes.afloat(i,SITE):
			water.append(i)
		else:
			road=i
	var plans=[]
	for kind in NAMES.size():
		var best={"reason":"没有相邻的己方水路据点"}
		if kind==JOINT and road<0:
			plans.append({"reason":"须控制当阳，方可从驿道合援"})
			continue
		for source in water:
			var group=[column(w,side,source,kind==FREIGHT,.40 if kind==JOINT else .70)]
			if kind==JOINT:
				group.append(column(w,side,road,false,.40))
			var why=""
			for c in group:
				if c.has("reason"):
					why=c.reason
					break
				if c.eta>=first.eta:
					why="%s需 %.1f 小时，赶不上首战"%[w.SITES[c.at][0],c.eta/10.]
					break
			if why:
				if best.has("reason"):
					best.reason=why
				continue
			var result=strength(w,side,first,group)
			if best.has("reason") or result.power>best.result.power:
				best={"columns":group,"result":result}
		plans.append(best)
	return {"first":first,"base":strength(w,side,first,[]),"plans":plans}

static func send(w,side,kind):
	# Rebuild the quote at confirmation. The two adjacent donors are
	# distinct, so neither order can spend the other column's resources.
	var offer=options(w,side)
	if not offer or kind<0 or kind>=offer.plans.size():
		return false
	var plan=offer.plans[kind]
	if plan.has("reason"):
		return false
	for c in plan.columns:
		if kind==FREIGHT:
			return L.send(w,side,c.at,SITE,c.cargo,true)
		if not w.dispatch(side,c.at,SITE,c.hero,c.men,0,true):
			return false
	w.log_event("%s军%s，预计枝江港首战可集结 %d 人。"%[w.SEAL[side],NAMES[kind],plan.result.men])
	return true

static func computer(w,side):
	var offer=options(w,side)
	if not offer or offer.base.holds:
		return false
	for k in offer.plans.size():
		var p=offer.plans[k]
		if p.has("reason") or not p.result.holds:
			continue
		if p.columns.any(func(c):return w.exposed(side,c.at) or w.s.grain[c.at]-c.cost-c.cargo<20):
			continue
		return send(w,side,k)
	return false
