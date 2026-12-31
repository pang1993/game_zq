extends RefCounted

# The buyer deposits the full quote. Only the current leg moves. A terminated
# contract refunds the buyer once, even after the destination has changed hands.
static func allowed(w,a,b):
	return a==b or (w.Diplomacy.status(w.s,a,b) and w.Diplomacy.pair(w.s,a,b).trade)

static func options(w,a,b):
	var list=[]
	for i in w.count_sites:
		if w.s.owners[i]!=a:continue
		for j in w.count_sites:
			if w.s.owners[j]!=b:continue
			var q=quote(w,i,j)
			if q.path:list.append(q)
	list.sort_custom(func(x,y):return x.net>y.net if x.why.is_empty()==y.why.is_empty() else not x.why)
	return list

static func quote(w,i,j):
	var s=w.s
	var a=s.owners[i]
	var b=s.owners[j]
	var path=w.routes.find(i,j,s.owners,[b])
	var p=s.province[i]
	var target=s.province[j]
	var port=false
	var blocked=false
	for k in range(1,path.size()):
		if not w.routes.afloat(path[k-1],path[k]):
			if w.wide and (w.Dominion.closed(w,s.owners[path[k-1]],path[k-1]) or w.Dominion.closed(w,s.owners[path[k]],path[k])):blocked=true
			continue
		port=true
		if w.Navy.blocker(w,a,path[k-1],path[k],b)>=0:blocked=true
	var demand=clampi(6-target.bins[0]-incoming(s,j),-3,6)
	var value=26+2*demand+int(w.Province.SPECIAL[i]!=w.Province.SPECIAL[j])*6+2*w.facility(j).levels[1]-p.bins[0]
	var tariff=5 if port else 2
	var fee=2+maxi(0,path.size()-1)*(2 if port else 3)
	var why=""
	if not path or a==b:why="没有连接两境的道路"
	elif not allowed(w,a,b):why="须先议和并通商"
	elif blocked:why="商路遭封锁"
	elif not p.bins[0] or p.order<40 or s.unfed[i]:why="缺货、断粮或治安低于 40"
	elif p.trip or p.sent==s.tick/w.DAY or busy(s,i):why="本地商队已发"
	elif target.bins[0]+incoming(s,j)>=w.Province.LIMIT:why="目的地满仓"
	elif s.grain[i]<2 or s.money[i]<fee:why="发运钱粮不足"
	elif s.money[j]<value:why="买方府钱不足"
	return {"from":i,"to":j,"path":path,"ticks":w.routes.convoy_time(path),"price":value,"port":port,
		"tariff":tariff,"cost":fee,"net":value-tariff-fee,"why":why}

static func incoming(s,j):
	var n=0
	for t in s.foreign:
		if t.path.back()==j:n+=1
	return n

static func busy(s,i):
	return s.foreign.any(func(t):return t.path[0]==i)

static func send(w,i,j,guard=false):
	var s=w.s
	if i not in range(w.count_sites) or j not in range(w.count_sites) or w.pending or s.outcome:return false
	var q=quote(w,i,j)
	if q.why or (guard and s.men[i]<60):return false
	var a=s.owners[i]
	var b=s.owners[j]
	s.province[i].sent=s.tick/w.DAY
	s.province[i].bins[0]-=1
	s.money[i]-=q.cost
	s.grain[i]-=2
	s.money[j]-=q.price
	if guard:s.men[i]-=30
	s.foreign.append({"a":a,"b":b,"path":q.path,"leg":0,"depart":s.tick,"guard":guard,
		"due":s.tick+w.routes.cart_ticks(i,q.path[1]),"price":q.price,"tariff":q.tariff})
	w.Province.record(w,i,"通商发往%s，付%d钱 2粮"%[w.SITES[j][0],q.cost])
	w.Diplomacy.record(w,"%s运%s至%s，买方预付 %d 钱。"%[w.SITES[i][0],w.Province.SPECIAL[i],w.SITES[j][0],q.price])
	return true

static func base(w,at,side):
	return at if w.s.owners[at]==side else w.Diplomacy.seat(w,side)

static func finish(w,t,success,reason):
	var s=w.s
	var i=base(w,t.path[0],t.a)
	var j=base(w,t.path.back(),t.b)
	var p=w.Diplomacy.pair(s,t.a,t.b)
	if t.guard and i>=0:s.men[i]+=30
	if success:
		s.money[i]+=t.price-t.tariff
		s.money[j]+=t.tariff
		s.province[j].bins[0]+=1
		w.Diplomacy.trust(p,5)
		w.Province.record(w,j,"到货一批，收税 %d 钱"%t.tariff)
		w.Province.record(w,i,"通商回款 %d 钱"%(t.price-t.tariff))
	else:
		if j>=0:s.money[j]+=t.price
		w.Diplomacy.trust(p,-5)
	s.foreign.erase(t)
	w.Diplomacy.record(w,"%s至%s商队%s。"%[w.SITES[t.path[0]][0],w.SITES[t.path.back()][0],reason])

static func intercept(w,t,side):
	if t not in w.s.foreign or w.s.outcome or w.pending or not w.hostile(side,t.a) or not w.hostile(side,t.b):return false
	var s=w.s
	var at=t.path[t.leg+1]
	for i in w.routes.links[at]:
		if s.owners[i]!=side or s.men[i]<(180 if t.guard else 90) or s.grain[i]<8 or s.unfed[i]:continue
		if w.routes.afloat(i,at) and (not s.navy or not w.Navy.ready(s,i)):continue
		s.grain[i]-=8
		s.men[i]-=20 if t.guard else 5
		s.money[i]+=12
		s.diplomacy.honor[side]=maxi(-100,s.diplomacy.honor[side]-8)
		finish(w,t,false,"被%s军劫掠，退回货款"%w.SEAL[side])
		return true
	return false

static func advance(w):
	var s=w.s
	for t in s.foreign.duplicate():
		var i=t.path[t.leg]
		var j=t.path[t.leg+1]
		if not allowed(w,t.a,t.b) or s.owners[t.path[0]]!=t.a or s.owners[t.path.back()]!=t.b or t.path.slice(t.leg).any(func(at):return s.owners[at] not in [t.a,t.b]):
			finish(w,t,false,"因禁运或易主中断，退回货款")
		elif w.wide and not w.routes.afloat(i,j) and (w.Dominion.closed(w,s.owners[i],i) or w.Dominion.closed(w,s.owners[j],j)):
			finish(w,t,false,"遭关隘封锁，退回货款")
		elif w.routes.afloat(i,j) and w.Navy.blocker(w,t.a,i,j,t.b)>=0:
			finish(w,t,false,"遭封锁，退回货款")
		elif s.tick>=t.due:
			if t.leg+2==t.path.size():
				var ok=s.province[j].bins[0]<w.Province.LIMIT
				finish(w,t,ok,"抵达成交" if ok else "满仓退回货款")
			else:
				t.leg+=1
				t.due+=w.routes.cart_ticks(j,t.path[t.leg+1])

static func valid(s,routes):
	var origins=[]
	for t in s.foreign:
		if typeof(t)!=TYPE_DICTIONARY or typeof(t.get("path"))!=TYPE_ARRAY or typeof(t.get("guard"))!=TYPE_BOOL:return false
		for key in ["a","b","price","tariff","due","depart","leg"]:
			if typeof(t.get(key))!=TYPE_INT:return false
		if not s.diplomacy.enabled or t.a==t.b or t.a not in range(s.realms.size()) or t.b not in range(s.realms.size()):return false
		if t.price<10 or t.price>48 or t.tariff not in [2,5] or t.depart<80 or t.depart>s.tick:return false
		if t.path.size()<2 or t.path.size()>s.owners.size() or t.leg<0 or t.leg+1>=t.path.size():return false
		if t.path[0] in origins:return false
		origins.append(t.path[0])
		for k in t.path.size():
			if typeof(t.path[k])!=TYPE_INT or t.path[k] not in range(s.owners.size()) or t.path.count(t.path[k])!=1:return false
			if k and t.path[k] not in routes.links[t.path[k-1]]:return false
		if t.depart+routes.convoy_time(t.path.slice(0,t.leg+1))>s.tick:return false
		if t.due<=s.tick or t.due!=t.depart+routes.convoy_time(t.path.slice(0,t.leg+2)):return false
	return true
