extends RefCounted

# The short watch responds to contacts. The regular council still runs
# construction, staffing, mustering and the longer campaign strategy.
const STYLES=["据险持重，先援后攻","重水路，善截运","多路压境，乘虚深入"]
const KEEP=[110,90,70]
const PROBE=[60,85,110]

static func say(w,side,line):
	w.Operations.report(w,w.SEAL[side]+"军"+line+"。")
	w.s.operations.last[side]=w.s.tick+80

static func reserves(w,side,i,rush):
	var s=w.s
	var list=[]
	for a in w.count_sites:
		if a==i or s.owners[a]!=side or s.men[a]<KEEP[side]+80 or w.exposed(side,a) or s.campaign.rest[a]:continue
		if side!=s.player and s.campaign.level==2 and not s.operations.result and a in w.Operations.goals(s,side) and s.men[a]<300:continue
		var h=w.Strategy.commander(w,a,side)
		if h<0:continue
		var path=w.routes.find(a,i,s.owners)
		if not path:continue
		var cap=180 if side==s.player else [130,180,230][s.campaign.level]
		var n=mini(cap,mini((s.men[a]-KEEP[side])/10*10,w.affordable(path,rush)))
		if n>=80:list.append({"a":a,"h":h,"n":n,"eta":w.routes.travel(path)})
	list.sort_custom(func(a,b):return a.eta<b.eta)
	return list

static func reinforce(w,side,i,why):
	if w.committed(side,i):return false
	for r in reserves(w,side,i,true):
		if w.dispatch(side,r.a,i,r.h,r.n,0,true):
			say(w,side,why+"，急援"+w.SITES[i][0])
			return true
	return false

static func resupply(w,side,i):
	if w.Logistics.incoming(w,i):return false
	for a in w.routes.links[i]:
		if w.s.owners[a]!=side or w.s.grain[a]<70:continue
		if w.Logistics.send(w,side,a,i,50,w.Logistics.can_escort(w.routes,[a,i])) or w.Logistics.send(w,side,a,i,50):
			say(w,side,"改道接济"+w.SITES[i][0])
			return true
	return false

static func truce(w,side):
	var s=w.s
	var d=w.Diplomacy
	var p=d.pair(s,side,s.player)
	if not w.hostile(side,s.player) or p.invite>s.tick or d.inbox(s)>=0 or p.lock>s.tick:return
	var home=d.seat(w,side)
	if home<0 or s.money[home]<d.COST[d.TRUCE] or s.player not in s.owners:return
	p.sender=side
	p.deadline=s.tick+w.DAY
	p.invite=s.tick+4*w.DAY
	d.record(w,w.SEAL[side]+"军退守求和，一日内可遣使答复。")
	say(w,side,"遣使请和，可按 D 答复")

static func withdraw(w,side):
	var s=w.s
	var op=s.operations
	if s.owners.count(side)+2<s.campaign.peak[side] or w.Diplomacy.power(w,side)*2<w.Diplomacy.power(w,s.player):
		if op.rest[side]<=s.tick:
			op.rest[side]=s.tick+w.DAY
			truce(w,side)
			var at=w.Diplomacy.seat(w,side)
			if at>=0:reinforce(w,side,at,"收缩防线")
	return op.rest[side]>s.tick

static func intercept(w,side):
	var s=w.s
	for o in s.armies:
		if o.get("task")!="convoy" or not w.hostile(side,o.side):continue
		var b=o.path[o.leg+1]
		var options=w.Logistics.options(w,side,o)
		if options and w.Logistics.raid(w,side,options[0].at,o.id):
			say(w,side,"轻骑出动，截击"+w.SITES[b][0]+"粮队")
			return true
		if not w.routes.afloat(o.path[o.leg],b):continue
		for a in w.routes.links[b]:
			if w.routes.afloat(a,b) and w.Navy.assign(w,side,a,w.Navy.BLOCK,b):
				say(w,side,"封锁"+w.SITES[b][0]+"水道")
				return true
	return false

static func raid(w,side,i,j,bait):
	var s=w.s
	if s.campaign.rest[i] or w.committed(side,j) or w.exposed(side,i):return false
	var h=w.Strategy.commander(w,i,side)
	if h<0:return false
	var n=mini(240,mini(w.affordable([i,j]),(s.men[i]-KEEP[side])/10*10))
	if bait:n=mini(n,side*30+80)
	if n<60 or (not bait and w.attack(h,n)<w.defense(j)*1.12):return false
	if not w.dispatch(side,i,j,h,n):return false
	say(w,side,("受诱出击，趋向" if bait else "乘虚突袭")+w.SITES[j][0])
	return true

# Compare live arrival times on every watch. A shorter column only leaves
# when it can join the lead in the battle window. There are no ghost orders
# to persist or cancel if the lead turns back or the route changes.
static func coordinate(w,side):
	var s=w.s
	if s.campaign.level==0 or s.operations.rest[side]>s.tick:return false
	for lead in s.armies:
		if lead.side!=side or lead.has("task") or lead.men<80:continue
		var j=lead.path[-1]
		if not w.hostile(side,s.owners[j]) or w.column_power(lead)>w.defense(j)*1.15:continue
		if s.armies.any(func(o):return o.side==side and o.id!=lead.id and o.path[-1]==j and not o.has("task")):continue
		for i in w.routes.links[j]:
			if i==lead.path[0] or s.owners[i]!=side or w.exposed(side,i) or s.campaign.rest[i]:continue
			var path=w.routes.find(i,j,s.owners)
			if not path or absi(w.routes.travel(path)-w.remaining(lead))>w.Corps.WINDOW:continue
			var h=w.Strategy.commander(w,i,side)
			if h<0:continue
			var n=mini(260,mini(w.affordable(path),(s.men[i]-KEEP[side])/10*10))
			if n>=80 and w.dispatch(side,i,j,h,n):
				say(w,side,"从"+w.SITES[i][0]+"发兵，会攻"+w.SITES[j][0])
				return true
	return false

static func react(w,side):
	var s=w.s
	var op=s.operations
	var rules=w.Operations
	if op.rest[side]>s.tick:return
	# On hard, screen objective posts before sending a column away. A trap
	# still costs grain, shares the tactic cooldown and can be scouted.
	if s.campaign.level==2 and not op.result:
		for a in w.threats(side):
			if a.at in rules.goals(s,side) and a.order.men*2>=s.men[a.at] and rules.issue(w,side,rules.TRAP,a.at):return
	if coordinate(w,side):return
	if op.last[side]>s.tick or withdraw(w,side):return
	# A feint is not a phantom army. Whoever takes the bait must pay for
	# a real march, and may expose their own garrison.
	for o in op.orders.duplicate():
		if o.enemy!=side or not rules.active(w,o):continue
		if o.kind==rules.BAIT:
			if (side!=0 or s.men[o.at]>=s.men[o.base]) and raid(w,side,o.at,o.base,true):
				op.orders.erase(o)
				return
		if o.kind==rules.CUT and resupply(w,side,o.at):return
		if o.kind==rules.RING and reinforce(w,side,o.at,"发现围军"):return
	if intercept(w,side):return
	for a in w.threats(side):
		if a.order.men>=[280,220,160][s.campaign.level] and reinforce(w,side,a.at,"发现主力进军"):return
		if s.men[a.at]<a.order.men and rules.issue(w,side,rules.TRAP,a.at):return
	for i in w.count_sites:
		if s.owners[i]!=side:continue
		for j in w.routes.links[i]:
			if not w.hostile(side,s.owners[j]):continue
			if s.men[j]<=PROBE[side] and raid(w,side,i,j,false):return
			var force=s.men[j]
			for o in s.armies:
				if not o.has("task") and o.side==s.owners[j] and o.path[-1]==j:force+=o.men
			if force>=maxi(480,s.men[i]*2) and (force>s.men[j] or s.men[j]>=600) and reinforce(w,side,i,"察觉邻境集结"):return
	if s.tick<240:return
	var targets=rules.goals(s,side) if not op.result else rules.STAGES[side][mini(2,op.stage[side])]
	for j in targets:
		if not w.hostile(side,s.owners[j]) or w.committed(side,j):continue
		if w.Strategy.converge(w,side,j):
			say(w,side,"分道合击"+w.SITES[j][0])
			return
		if side==1:
			for i in w.routes.links[j]:
				if w.routes.afloat(i,j) and w.Navy.assign(w,side,i,w.Navy.BLOCK,j):
					say(w,side,"封锁"+w.SITES[j][0]+"水道")
					return
		var kind=rules.CUT if side==1 or s.grain[j]<90 else rules.RING
		if not rules.find(w,rules.RING,j) and not rules.find(w,rules.CUT,j) and rules.issue(w,side,kind,j):
			op.last[side]=s.tick+100
			return
