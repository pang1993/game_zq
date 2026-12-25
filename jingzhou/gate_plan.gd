extends RefCounted

# Only Nanjin uses the gate simulation. Keep a small, per-campaign cache
# outside the save file so redrawing the orders panel never replays a siege.
const SITE=preload("res://skirmish/pass.gd").SITE
const HOLD=40
const CADENCE=144
var cache={}

func forecast(w,hero,men,eta,extra=0,leader=-1,order_id=-1,units=[]):
	var s=w.s
	var guards=s.men[SITE]+extra
	var captain=w.stronger_guard(leader,w.guard_at(SITE))
	# Orders settle in dispatch order on a tie. A proposed attack is newer
	# than all columns already moving. Ignore broken routes and through traffic.
	for o in s.armies:
		if o.has("task") or o.side!=s.owners[SITE] or o.path[-1]!=SITE:
			continue
		var due=w.remaining(o)
		if due>eta or (due==eta and order_id>=0 and o.id>order_id):
			continue
		if o.path.slice(o.leg+1).any(func(i):return s.owners[i]!=o.side):
			continue
		guards+=o.men
		for h in w.Corps.heroes(o):
			captain=w.stronger_guard(h,captain)
	var post=w.facility(SITE)
	var wall=int(post.kind==w.Works.WALL and post.due<=s.tick+eta)
	var power=[w.Corps.power(w,hero,men,units),w.defense_for(SITE,guards,captain,wall)]
	var morale=[100-w.Campaign.penalty(w,hero,10 if s.station[hero]>=0 else 0),100-w.Campaign.penalty(w,captain)-(15 if s.unfed[SITE] else 0)]
	var lines=w.Corps.lines(w,units)
	var key=[hero,men,captain,guards,power[0],power[1],morale,lines]
	if not cache.has(key):
		var data={"lines":[lines,[]],"morale":morale,"at":SITE,"kind":w.Region.PASS,"heroes":[hero,captain],"men":[men,guards],"power":power}
		var result=w.gate_result(data)
		if cache.size()>=64:
			cache.clear()
		cache[key]={"win":result.winner==0,"left":result.left[0],"defenders":guards,
			"enemy_left":result.left[1],"power":power,"loss":men-result.left[0]}
	return cache[key]

static func viable(w,result):
	# Do not trade an army for a handful of occupiers unless this is the
	# last enemy stronghold.
	return result.win and (result.left>=HOLD or w.s.owners.count(w.s.owners[SITE])==1)

func assault(w,side,at,hero):
	var s=w.s
	var path=[at,SITE]
	var eta=w.routes.travel(path)
	var cap=mini(w.affordable(path),w.Careers.limit(w,hero))
	var men=mini(cap,floori(s.men[at]*.7/10)*10)
	if men<10 or w.exposed(side,at):
		return {}
	var now=forecast(w,hero,men,eta)
	if viable(w,now):
		return {"kind":"attack","from":at,"to":SITE,"hero":hero,"men":men,
			"score":120+now.left-.35*now.loss}
	# A blocked front may still take an exposed road convoy. The ordinary
	# road and muster constraints also apply here, including no raids at sea.
	var best={}
	for o in s.armies:
		if o.get("task")!="convoy" or o.cargo<40 or s.men[at]<120:
			continue
		if s.grain[at]<w.Logistics.reserve(w,at)+w.Logistics.RAID_COST:
			continue
		if w.Logistics.options(w,side,o).any(func(c):return c.at==at):
			if best.is_empty() or best.score<o.cargo:
				best={"kind":"raid","from":at,"id":o.id,"score":o.cargo}
	if w.committed(side,at):
		return best
	# Draw reserves only from a safe neighbouring post. Reassess next
	# council rather than committing a second, speculative attack order.
	for rear in w.routes.links[at]:
		if s.owners[rear]!=side or w.Logistics.frontier(w,rear) or w.exposed(side,rear):
			continue
		var officers=w.officers(rear)
		if not officers:
			continue
		var officer=officers[1] if officers.size()>1 and officers[0]==w.governor(rear) else officers[0]
		var support=mini(w.affordable([rear,at]),floori(s.men[rear]*.6/10)*10)
		support=mini(support,w.Careers.limit(w,officer))
		var combined=mini(floori((s.men[at]+support)*.7/10)*10,w.affordable(path,false,support))
		combined=mini(combined,w.Careers.limit(w,hero))
		if support<10 or combined<=men:
			continue
		var wait=ceili(float(w.routes.duration(rear,at))/CADENCE)*CADENCE
		var later=forecast(w,hero,combined,wait+eta)
		if viable(w,later):
			var score=clampi(later.left-later.loss/5,45,95)
			if best.is_empty() or best.score<score:
				best={"kind":"muster","from":rear,"to":at,"hero":officer,"men":support,"score":score}
	return best

func relieve(w,side):
	var threat
	for o in w.s.armies:
		if not w.hostile(o.side,side) or o.has("task") or not o.men or o.path[-1]!=SITE:
			continue
		if o.path.slice(o.leg+1,-1).any(func(i):return w.s.owners[i]!=o.side):
			continue
		if threat==null or w.remaining(o)<w.remaining(threat):
			threat=o
	if threat==null:
		return false
	var eta=w.remaining(threat)
	if not forecast(w,threat.hero,threat.men,eta,0,-1,threat.id,threat.get("units",[])).win:
		return false
	for at in w.routes.links[SITE]:
		if w.s.owners[at]!=side or w.exposed(side,at) or not w.officers(at):
			continue
		var path=[at,SITE]
		var urgent=w.routes.travel(path)>=eta
		if w.routes.travel(path,urgent)>=eta:
			continue
		var h=w.guard_at(at)
		var cap=mini(w.affordable(path,urgent),floori(w.s.men[at]*.5/10)*10)
		cap=mini(cap,w.Careers.limit(w,h))
		if cap<10:
			continue
		# Try one quarter before emptying half the garrison.
		for men in [floori(cap/20.)*10,cap]:
			if men<10:
				continue
			var after=forecast(w,threat.hero,threat.men,eta,men,h,threat.id,threat.get("units",[]))
			if not after.win and w.dispatch(side,at,SITE,h,men,0,urgent):
				w.log_event("%s军增援南津关，预计比攻方早 %.1f 小时抵达。"%[w.SEAL[side],(eta-w.routes.travel(path,urgent))/10.])
				return true
	return false
