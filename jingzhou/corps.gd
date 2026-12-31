extends RefCounted

# Entries stay in command order. The first officer always commands the centre.
const ROLES=["主将","副将","军师"]
const DEFAULT=[1,2,0]
const WINDOW=20

static func unit(h,n,kind):
	return {"hero":h,"men":n,"troop":kind}

static func roster(o):
	return o.get("units",[unit(o.hero,o.men,1)])

static func heroes(o):
	return roster(o).map(func(u):return u.hero)

static func valid(units,h,total,deploy=false):
	if typeof(units)!=TYPE_ARRAY or units.is_empty() or units.size()>3:
		return false
	var seen=[]
	var count=0
	for u in units:
		if typeof(u)!=TYPE_DICTIONARY or typeof(u.get("hero"))!=TYPE_INT or typeof(u.get("men"))!=TYPE_INT:
			return false
		if u.hero in seen or u.men<0 or typeof(u.get("troop"))!=TYPE_INT or u.troop not in [0,1,2,3]:
			return false
		if deploy and (u.men<10 or u.men%10):
			return false
		seen.append(u.hero)
		count+=u.men
	return total>0 and count==total and seen.front()==h

static func power(w,h,men,units):
	if not units:
		return w.attack(h,men)
	var strength=0.0
	var bonus=1.0
	for k in units.size():
		var u=units[k]
		var rating=w.Careers.stat(w,u.hero,("wit" if w.wide else "politics") if k==2 else "force")
		strength+=u.men*(0.82+rating*0.0046)*w.readiness(u.hero)*(1.+w.Careers.affinity(u.hero,u.troop)/100.)
		if u.men and k>0:
			bonus+=rating*0.00055
	return roundi(strength*bonus*(1.+w.Story.cohesion(w.s,units)/100.))

static func lines(w,units,urgent=false):
	if not units:
		return []
	var result=[]
	for lane in 3:
		var k=mini([2,0,1][lane],units.size()-1)
		if lane==0 and units.size()==2:
			k=0
		var u=units[k]
		var n=u.men
		if units.size()==1:
			var wing=roundi(u.men*0.3)
			n=wing if lane!=1 else u.men-wing*2
		elif units.size()==2 and not k:
			n=u.men/3 if lane==0 else u.men-u.men/3
		var extra=(22 if urgent else 10) if w.s.station[u.hero]>=0 else 0
		var row=unit(u.hero,n,u.troop)
		row.morale=100-w.Campaign.penalty(w,u.hero,extra)
		result.append(row)
	return result

# A victorious road column stays on the map. Preserve the actual wing losses
# when available, otherwise apportion the strategic losses cumulatively.
static func survivors(o,total,counts):
	if o.has("units"):
		var cumulative=0
		var assigned=0
		for k in o.units.size():
			var u=o.units[k]
			cumulative+=u.men
			var next=roundi(float(total)*cumulative/o.men)
			u.men=counts.get(u.hero,next-assigned)
			assigned=next
	o.men=total

static func editable(w,o):
	return not w.pending and not w.s.outcome and o in w.s.armies and not o.has("task") and o.side==w.s.player and o.men>0

static func can_merge(w,a,b):
	if not editable(w,a) or not editable(w,b) or a.id==b.id:
		return false
	if a.men+b.men>w.Careers.limit(w,a.hero,roster(a).size()+roster(b).size()):
		return false
	return a.path.slice(a.leg)==b.path.slice(b.leg) and a.elapsed==b.elapsed and a.get("urgent",false)==b.get("urgent",false) and a.get("relay",false)==b.get("relay",false) and roster(a).size()+roster(b).size()<=3

static func merge(w,a,b):
	if not can_merge(w,a,b):
		return false
	w.Fronts.detach(w,a.id)
	w.Fronts.detach(w,b.id)
	if b.get("returning",false):a.returning=true
	a.units=roster(a)+roster(b)
	a.men+=b.men
	a.cargo+=b.cargo
	w.s.armies.erase(b)
	w.log_event("%s并入%s军，共 %d 人。"%[w.HERO[b.hero].name,w.HERO[a.hero].name,a.men])
	return true

static func can_split(w,o,k):
	if not editable(w,o) or k<1 or k>=roster(o).size():
		return false
	var u=o.units[k]
	if u.men==0 or u.men==o.men:
		return false
	return u.men<=w.Careers.limit(w,u.hero) and o.men-u.men<=w.Careers.limit(w,o.hero,o.units.size()-1)

static func split(w,o,k):
	if not can_split(w,o,k):return false
	var u=o.units[k]
	w.Fronts.detach(w,o.id)
	var part=o.duplicate(true)
	w.s.serial+=1
	part.id=w.s.serial
	part.hero=u.hero
	part.units=[u]
	part.men=u.men
	part.cargo=o.cargo*u.men/o.men
	o.units.remove_at(k)
	o.men-=part.men
	o.cargo-=part.cargo
	w.s.armies.append(part)
	w.log_event("%s分兵 %d 人，沿原路随主军进发。"%[w.HERO[u.hero].name,u.men])
	return true

# Freeze the eligible columns at contact. They remain real campaign orders
# until the tactical clock reaches their entry time. No save-time mutation.
static func waves(w,first,at):
	var result=[]
	for o in w.s.armies:
		if o.id==first.id or o.has("task") or not o.men or o.path[-1]!=at or o.leg!=o.path.size()-2:
			continue
		var side=0 if o.side==first.side else 1
		if side and (o.side!=w.s.owners[at] or not o.get("urgent",false)):
			continue
		var eta=w.remaining(o)
		if eta<0 or eta>WINDOW:
			continue
		result.append({"id":o.id,"side":side,"time":3.0+eta*0.5,"men":o.men,
			"hero":o.hero,"name":w.HERO[o.hero].name,"power":w.column_power(o),"lines":lines(w,o.get("units",[]))})
	result.sort_custom(func(a,b):return a.time<b.time if a.time!=b.time else a.id<b.id)
	return result

# A column can change destination at the mustering point. Once on the road
# it can only shorten its march at a friendly stop. Never refund spent stores.
static func alternatives(w,o):
	var choices=[]
	if not editable(w,o) or o.get("returning",false):
		return choices
	if o.elapsed or o.leg:
		for k in range(o.leg+1,o.path.size()-1):
			if w.s.owners[o.path[k]]!=o.side:
				break
			choices.append({"path":o.path.slice(0,k+1),"extra":0})
		return choices
	var at=o.path[0]
	var rush=o.get("urgent",false)
	for i in w.s.owners.size():
		if w.Diplomacy.status(w.s,o.side,w.s.owners[i]) or i==o.path[-1] or (rush and w.s.owners[i]!=o.side):
			continue
		var path=w.march_path(at,i)
		if path:
			var extra=maxi(0,w.supply(path,o.men,rush)-w.supply(o.path,o.men,rush))
			choices.append({"path":path,"extra":extra})
	return choices

static func redirect(w,o,dest):
	for item in alternatives(w,o):
		if item.path[-1]!=dest or w.s.grain[o.path[0]]<item.extra:
			continue
		w.s.grain[o.path[0]]-=item.extra
		w.Fronts.detach(w,o.id)
		o.path=item.path
		if not o.leg and not o.elapsed:
			o.erase("relay")
			if o.get("urgent",false) and w.routes.reception(o.path):
				o.relay=true
		w.log_event("%s改赴%s，追加行粮 %d。"%[w.HERO[o.hero].name,w.SITES[dest][0],item.extra])
		return true
	return false

# A withdrawal reverses the current leg. River speeds and port relays can
# differ by direction, so convert distance covered, not elapsed hours.
static func withdrawal(w,o,recalling=false):
	if (not recalling and not editable(w,o)) or o.get("returning",false):
		return {}
	var at=o.path[o.leg]
	if w.s.owners[at]!=o.side:
		return {}
	var toward=o.path[o.leg+1]
	var duration=w.routes.duration(toward,at)
	var ticks=ceili(float(o.elapsed*duration)/w.routes.leg_duration(o))
	return {"at":at,"path":[toward,at],"ticks":ticks,"elapsed":duration-ticks}

static func withdraw(w,o):
	if not editable(w,o):return false
	if not recall(w,o):return false
	w.Fronts.detach(w,o.id)
	return true

static func recall(w,o):
	var move=withdrawal(w,o,true)
	if not move:return false
	if not move.ticks:
		w.settle(o,move.at)
		w.s.armies.erase(o)
	else:
		o.erase("cleared")
		o.path=move.path
		o.leg=0
		o.elapsed=move.elapsed
		o.urgent=false
		o.erase("relay")
		o.returning=true
	w.log_event("%s军撤回%s，已付行粮不退。"%[w.HERO[o.hero].name,w.SITES[move.at][0]])
	return true
