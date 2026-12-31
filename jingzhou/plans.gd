extends RefCounted

const L=preload("res://jingzhou/logistics.gd")
const R=preload("res://jingzhou/rations.gd")
const SITES=L.SITES
const MAX_STOCK=1000
const MANUAL="手动暂停"
const LOST="粮队被截"
const CUT="粮道中断"
const RAID="敌骑截粮"
const ATTACK="发粮地遇袭"

static func valid_settings(b,goal,keep,cap):
	for n in [b,goal,keep,cap]:
		if typeof(n)!=TYPE_INT:
			return false
	return b>=0 and b<SITES.size() and goal>=10 and goal<=MAX_STOCK and keep>=0 and keep<=MAX_STOCK and cap>=10 and cap<=L.LIMIT and goal%10==0 and keep%10==0 and cap%10==0

static func looped(plans,a,b):
	var seen=[a]
	while b in plans:
		if b in seen:
			return true
		seen.append(b)
		b=plans[b].to
	return b==a

static func blocked(w,a,b):
	if not L.route(w,a,b) or w.s.owners[a]!=w.s.player:
		return CUT
	if w.threats().any(func(t):return t.at==a):
		return ATTACK
	if a in w.s.plans and L.raid_for(w,w.s.plans[a].cart)!=null:
		return RAID
	if looped(w.s.plans,a,b):
		return "粮道形成循环"
	return ""

static func halt(w,a,why=MANUAL):
	if a not in w.s.plans or w.s.plans[a].hold:
		return
	var p=w.s.plans[a]
	p.hold=why
	w.log_event("%s至%s停运，%s。"%[SITES[a][0],SITES[p.to][0],why])

static func alert(s):
	for a in s.plans:
		if s.plans[a].hold not in ["",MANUAL]:
			return a
	return -1

# A manual shipment or a previous, cancelled plan cannot halt a replacement.
static func delivered(w,o,lost):
	var a=o.path[0]
	if a not in w.s.plans or w.s.plans[a].cart!=o.id:
		return
	w.s.plans[a].cart=0
	if lost:
		if w.s.plans[a].hold==RAID:
			w.s.plans[a].hold=LOST
		else:
			halt(w,a,LOST)

static func configure(w,a,b,goal,keep,cap):
	if w.pending or w.s.outcome or not valid_settings(b,goal,keep,cap) or blocked(w,a,b):
		return false
	var old=w.s.plans.get(a,{})
	var path=L.route(w,a,b)
	var cart=old.get("cart",0) if old.get("path")==path else 0
	w.s.plans[a]={"to":b,"goal":goal,"keep":keep,"cap":cap,"next":w.s.tick,
		"cart":cart,"hold":"","path":path}
	w.log_event("%s至%s启用每日补给。"%[SITES[a][0],SITES[b][0]])
	dispatch(w,a)
	return true

static func cancel(w,a):
	if w.s.plans.erase(a):
		w.log_event("%s取消补给计划，已发粮队继续行进。"%SITES[a][0])

static func offer(w,a,p):
	var s=w.s
	var b=p.to
	var need=p.goal+s.unfed[b]-s.grain[b]-L.incoming(w,b)
	var spare=s.grain[a]-maxi(p.keep,-R.net(w,a))
	var amount=mini(p.cap,mini(spare/10*10,ceili(need/10.0)*10))
	var reason=""
	if need<=0:
		reason="已达标" if s.grain[b]>=p.goal else "在途足够"
	elif amount<10:
		reason="保留口粮"
	else:
		reason=L.reason(w,s.player,a,b,amount)
		if reason=="此地已有粮队在途":
			reason="粮队在途"
	return {"amount":0 if reason else amount,"reason":reason}

static func dispatch(w,a):
	var p=w.s.plans[a]
	var order=offer(w,a,p)
	p.next=w.s.tick+w.DAY
	if order.amount and L.send(w,w.s.player,a,p.to,order.amount):
		p.cart=w.s.serial
		p.path=w.s.armies.back().path.duplicate()
	return order

static func update(w):
	if not w.s.plans:
		return
	var threats=w.threats()
	for a in w.s.plans:
		var p=w.s.plans[a]
		if p.hold:
			continue
		if p.path.any(func(i):return w.s.owners[i]!=w.s.player):
			halt(w,a,CUT)
		elif threats.any(func(t):return t.at==a):
			halt(w,a,ATTACK)
		elif p.cart and L.raid_for(w,p.cart)!=null:
			halt(w,a,RAID)
		elif w.s.tick>=p.next:
			dispatch(w,a)

# The menu is paused. Run the next three checks on a private copy, keeping
# friendly freight, construction and the midnight economy but no new battles.
static func preview(w,a,b,goal,keep,cap,restart):
	if not valid_settings(b,goal,keep,cap) or blocked(w,a,b) or (not restart and (a not in w.s.plans or w.s.plans[a].hold)):
		return []
	var sim=w.get_script().new(w.routes,w.s.player,false,false,false,w.s.realms.size())
	sim.s=w.s.duplicate(true)
	var s=sim.s
	s.armies=s.armies.filter(func(o):return o.side==s.player and o.get("task")=="convoy")
	if restart:
		s.plans[a]={"to":b,"goal":goal,"keep":keep,"cap":cap,"next":s.tick,"hold":"","cart":0}
	var travel=w.routes.convoy_time(L.route(w,a,b))
	var rows=[]
	for tick in 3*w.DAY+1:
		for from in s.plans:
			var plan=s.plans[from]
			if plan.hold or plan.next>s.tick:
				continue
			var quote=dispatch(sim,from)
			if from==a:
				quote.tick=s.tick-w.s.tick
				quote.eta=quote.tick+travel
				quote.gap=maxi(0,goal+s.unfed[b]-s.grain[b]-L.incoming(sim,b))
				rows.append(quote)
		if rows.size()==3:
			break
		s.tick+=1
		sim.finish_works()
		if s.tick%sim.DAY==0:
			sim.daily()
		for o in s.armies.duplicate():
			o.elapsed+=1
			if o.elapsed>=sim.routes.leg_duration(o):
				L.arrive(sim,o,o.path[o.leg+1])
	return rows

static func valid(data,routes,day):
	for a in data.plans:
		if typeof(a)!=TYPE_INT or a<0 or a>=routes.links.size():
			return false
		var p=data.plans[a]
		if typeof(p)!=TYPE_DICTIONARY or not p.has_all(["to","goal","keep","cap","next","hold","cart","path"]):
			return false
		if not valid_settings(p.to,p.goal,p.keep,p.cap) or p.to==a or p.hold not in ["",MANUAL,LOST,CUT,ATTACK,RAID]:
			return false
		if typeof(p.next)!=TYPE_INT or p.next<80 or p.next>data.tick+day or (not p.hold and p.next<data.tick):
			return false
		if typeof(p.path)!=TYPE_ARRAY or p.path.size()<2 or p.path.size()>routes.links.size() or p.path[0]!=a or p.path[-1]!=p.to:
			return false
		for j in p.path.size():
			var i=p.path[j]
			if typeof(i)!=TYPE_INT or i<0 or i>=routes.links.size() or p.path.find(i)!=j or (j and i not in routes.links[p.path[j-1]]):
				return false
		if typeof(p.cart)!=TYPE_INT or (p.cart and not data.armies.any(func(o):return o.id==p.cart and o.side==data.player and o.get("task")=="convoy" and not o.get("escort",false) and o.path==p.path)):
			return false
	for a in data.plans:
		if looped(data.plans,a,data.plans[a].to):
			return false
	return true
