extends RefCounted

# A pair occupies the slot of the third lord. Both parties therefore see
# the same clock, standing and commitments, including after a save.
const WAR=0
const TRUCE=1
const ALLY=2
const GIFT=3
const BREAK=4
const NAMES=["交战","停战","同盟"]
const DAYS=[0,3,5]
const COST=[0,35,50,40,0]
const LOAD=40

static func initial(enabled=false):
	var pairs=[]
	for i in 3:
		pairs.append({"kind":WAR,"until":0,"trust":0,"lock":0,"gift":0,"aid":0,"invite":0,
			"sender":-1,"deadline":0,"objective":-1,"leader":-1,"due":0})
	return {"enabled":enabled,"pairs":pairs,"honor":[0,0,0],"history":[]}

static func pair(s,a,b):
	return s.diplomacy.pairs[3-a-b]

static func status(s,a,b):
	if a==b or not s.diplomacy.enabled:return WAR
	return pair(s,a,b).kind

static func seat(w,side):
	var s=w.s
	var at=w.scenario.home[side]
	if s.owners[at]==side:return at
	var best=-1
	for i in s.owners.size():
		if s.owners[i]==side and (best<0 or s.money[i]>s.money[best]):best=i
	return best

static func record(w,text):
	w.Story.add(w,3,-1,-1,text)
	w.log_event(text)
	var h=w.s.diplomacy.history
	h.push_front("%d日  %s"%[w.s.tick/w.DAY+1,text])
	if h.size()>32:h.pop_back()

static func ally(s,a):
	for b in 3:
		if b!=a and status(s,a,b)==ALLY:return b
	return -1

static func trust(p,n):
	p.trust=clampi(p.trust+n,-100,100)

static func power(w,side):
	var s=w.s
	var total=0
	for i in s.owners.size():
		if s.owners[i]==side:total+=s.men[i]+80
	for o in s.armies:
		if o.side==side:total+=o.men
	return total

static func proposal(w,a,b,kind):
	var s=w.s
	var p=pair(s,a,b)
	var third=3-a-b
	var rival=power(w,third)
	var us=power(w,a)
	var them=power(w,b)
	var threat=clampi((rival-them)/55,-10,18) if rival else -18
	var balance=clampi((us-them)/75,-12,12)
	var honor=s.diplomacy.honor[a]
	var score=20+p.trust+honor+threat+balance-4*s.campaign.level
	var target=32 if kind==ALLY else 0
	var reason=""
	var home=seat(w,a)
	if not s.diplomacy.enabled:reason="本局未开启外交"
	elif w.pending or s.outcome:reason="当前不能派遣使者"
	elif home<0 or b not in s.owners:reason="一方已无领地"
	elif kind==BREAK:
		if p.kind==WAR:reason="双方没有盟约"
	elif kind==GIFT:
		if p.gift>s.tick:reason="%.1f 时后可再赠礼"%((p.gift-s.tick)/10.)
	elif kind not in [TRUCE,ALLY]:reason="无此提议"
	elif p.lock>s.tick:reason="%.1f 时后可再缔约"%((p.lock-s.tick)/10.)
	elif kind==TRUCE and p.kind!=WAR:reason="双方已有约定"
	elif kind==ALLY and p.kind!=TRUCE:reason="请先停战"
	elif kind==ALLY and third not in s.owners:reason="没有共同对手"
	elif kind==ALLY and (ally(s,a)>=0 or ally(s,b)>=0):reason="一方已有盟友"
	elif kind==ALLY and p.trust<20:reason="结盟需往来达到 20"
	elif score<target:reason="对方无意缔约，可先赠礼"
	if reason=="" and s.money[home]<COST[kind]:reason=w.SITES[home][0]+"府钱不足"
	return {"reason":reason,"score":score,"need":target,"threat":threat,"balance":balance,"at":home}

static func clear_order(p):
	p.objective=-1
	p.leader=-1
	p.due=0

static func clear_invite(p):
	p.sender=-1
	p.deadline=0

# Reverse the actual leg including different upriver and downstream times.
# A column cut off from its base demobilizes at the nearest friendly post.
static func recall(w,a,b):
	var s=w.s
	for o in s.armies.duplicate():
		if o.side!=a:continue
		if o.get("task")=="raid" and not o.leg:
			if s.armies.any(func(c):return c.id==o.target and (c.side==b or c.get("recipient",-1)==b)):
				o.leg=1
				var duration=w.routes.leg_duration(o)
				o.elapsed=clampi(duration-ceili(float(o.elapsed*duration)/o.approach),0,duration-1)
			continue
		if o.has("task") or not o.men:continue
		var first=-1
		for k in range(o.leg+1,o.path.size()):
			if s.owners[o.path[k]]!=a:
				first=s.owners[o.path[k]]
				break
		if first!=b:continue
		var at=o.path[o.leg]
		if not w.Corps.recall(w,o):
			var dest=w.shelter(o.side,at)
			if dest>=0:w.Rations.receive(w,dest,o.cargo)
			w.retreat_order(o,at,o.men)
	for side in [a,b]:
		var goal=s.campaign.focus[side]
		if goal>=0 and s.owners[goal] in [a,b]:s.campaign.focus[side]=-1

static func sign_pact(w,a,b,kind):
	var s=w.s
	var p=pair(s,a,b)
	clear_invite(p)
	p.kind=kind
	p.until=s.tick+w.DAY*DAYS[kind]
	trust(p,8)
	recall(w,a,b)
	recall(w,b,a)
	w.Navy.reconcile(w)
	record(w,"%s、%s两军%s %d 日，至%s。"%[w.SEAL[a],w.SEAL[b],NAMES[kind],DAYS[kind],w.date_text(p.until-s.tick)])

static func act(w,a,b,kind):
	if a not in [0,1,2] or b not in [0,1,2] or a==b or kind not in [TRUCE,ALLY,GIFT,BREAK]:return false
	var terms=proposal(w,a,b,kind)
	if terms.reason:return false
	var s=w.s
	var p=pair(s,a,b)
	s.money[terms.at]-=COST[kind]
	if kind==GIFT:
		s.money[seat(w,b)]+=COST[GIFT]
		trust(p,24)
		p.gift=s.tick+w.DAY
		record(w,"%s军赠%s军 40 钱，往来增加 24。"%[w.SEAL[a],w.SEAL[b]])
	elif kind==BREAK:
		p.kind=WAR
		p.until=0
		p.lock=s.tick+3*w.DAY
		clear_order(p)
		clear_invite(p)
		trust(p,-45)
		s.diplomacy.honor[a]=maxi(-100,s.diplomacy.honor[a]-25)
		record(w,"%s军撕毁与%s军的约定，信义下降 25。"%[w.SEAL[a],w.SEAL[b]])
		w.Story.return_loan(w)
	else:sign_pact(w,a,b,kind)
	return true

# A grain grant is an actual one-leg shipment over an allied frontier.
# The donor pays loading costs and keeps enough stock for the next levy.
static func crossings(w,a,b):
	var list=[]
	var s=w.s
	if status(s,a,b)!=ALLY:return list
	for i in s.owners.size():
		if s.owners[i]!=a:continue
		for j in w.routes.links[i]:
			if s.owners[j]!=b:continue
			var fee=w.Logistics.fee(w,[i,j])
			var reason=""
			if pair(s,a,b).aid>s.tick:reason="%.1f 时后可再援粮"%((pair(s,a,b).aid-s.tick)/10.)
			elif s.armies.any(func(o):return o.get("task")=="convoy" and o.path[0]==i):reason="粮队在途"
			elif s.money[i]<fee:reason="运费不足"
			elif s.grain[i]<LOAD+w.Rations.upkeep(s.men[i]):reason="留粮不足"
			list.append({"from":i,"to":j,"fee":fee,"reason":reason,"eta":w.routes.cart_ticks(i,j)})
	return list

static func aid(w,a,b,origin,dest):
	var s=w.s
	if w.pending or s.outcome or a==b or a not in [0,1,2] or b not in [0,1,2]:return false
	for item in crossings(w,a,b):
		if item.from!=origin or item.to!=dest or item.reason:continue
		s.grain[origin]-=LOAD
		s.money[origin]-=item.fee
		s.serial+=1
		s.armies.append({"task":"convoy","id":s.serial,"hero":-1,"side":a,"leg":0,
			"path":[origin,dest],"elapsed":0,"men":0,"cargo":LOAD,"recipient":b})
		pair(s,a,b).aid=s.tick+w.DAY
		record(w,"%s军从%s向盟军%s发粮 %d。"%[w.SEAL[a],w.SITES[origin][0],w.SITES[dest][0],LOAD])
		return true
	return false

static func targets(w,a,b):
	var list=[]
	var s=w.s
	if status(s,a,b)!=ALLY:return list
	for i in s.owners.size():
		if s.owners[i]==3-a-b and w.hostile(b,s.owners[i]) and w.routes.links[i].any(func(j):return s.owners[j]==b):
			list.append(i)
	return list

static func coordinate(w,a,b,at):
	if a not in [0,1,2] or b not in [0,1,2] or a==b:return false
	if w.pending or w.s.outcome or at not in targets(w,a,b):return false
	var p=pair(w.s,a,b)
	if p.due>w.s.tick:return false
	p.leader=a
	p.objective=at
	p.due=w.s.tick+w.DAY
	record(w,"%s军请%s军一日内优先攻取%s。"%[w.SEAL[a],w.SEAL[b],w.SITES[at][0]])
	return true

static func objective(w,side):
	var other=ally(w.s,side)
	if other<0:return -1
	var p=pair(w.s,side,other)
	if p.leader!=other or p.objective not in targets(w,other,side):return -1
	return p.objective

static func answer(w,other,accept):
	var s=w.s
	if other not in [0,1,2] or other==s.player:return false
	var p=pair(s,s.player,other)
	if w.pending or s.outcome or p.sender!=other or p.deadline<=s.tick:return false
	if accept:
		var home=seat(w,other)
		if home<0 or s.player not in s.owners or s.money[home]<COST[TRUCE]:return false
		s.money[home]-=COST[TRUCE]
		sign_pact(w,other,s.player,TRUCE)
	else:
		clear_invite(p)
		record(w,"%s军谢绝了%s军的停战提议。"%[w.SEAL[s.player],w.SEAL[other]])
	return true

static func inbox(s):
	for p in s.diplomacy.pairs:
		if p.sender>=0:return p.sender
	return -1

static func council(w):
	var s=w.s
	var strengths=[]
	for i in 3:strengths.append(power(w,i))
	for a in 3:
		if a==s.player or a not in s.owners:continue
		var b=ally(s,a)
		if b<0:continue
		for item in crossings(w,a,b):
			if not item.reason and w.Logistics.shortage(w,item.to)>w.Logistics.incoming(w,item.to) and s.grain[item.from]>=LOAD+w.Logistics.reserve(w,item.from):
				aid(w,a,b,item.from,item.to)
				break
	if not (0 in s.owners and 1 in s.owners and 2 in s.owners):return
	# The two smaller factions seek a breathing space against the leader.
	var leader=strengths.find(strengths.max())
	var a=(leader+1)%3
	var b=(leader+2)%3
	if a==s.player:
		a=b
		b=s.player
	var pact=pair(s,a,b)
	if strengths[leader]*10<11*strengths.min() or pact.invite>s.tick:return
	if b==s.player:
		if pact.kind!=WAR or inbox(s)>=0 or proposal(w,a,b,TRUCE).reason:return
		pact.sender=a
		pact.deadline=s.tick+w.DAY
		pact.invite=s.tick+4*w.DAY
		record(w,"%s军遣使请停战，一日内可在外交答复。"%w.SEAL[a])
	elif pact.kind==WAR:
		if act(w,a,b,TRUCE):pact.invite=s.tick+w.DAY
	elif pact.kind==TRUCE:
		if pact.trust<20:act(w,a,b,GIFT)
		if act(w,a,b,ALLY):pact.invite=s.tick+6*w.DAY

static func advance(w):
	var s=w.s
	if not s.diplomacy.enabled:return
	for i in 3:
		var p=s.diplomacy.pairs[i]
		var a=(i+1)%3
		var b=(i+2)%3
		var lost=a not in s.owners or b not in s.owners
		if p.sender>=0 and (p.deadline<=s.tick or lost):
			if not lost:record(w,w.SEAL[p.sender]+"军的使者已离去。")
			clear_invite(p)
		if p.due and (p.due<=s.tick or s.owners[p.objective]!=i):clear_order(p)
		if not p.kind:continue
		if lost or p.until<=s.tick:
			if not lost:
				for side in [a,b]:s.diplomacy.honor[side]=mini(50,s.diplomacy.honor[side]+4)
				trust(p,5)
			record(w,"%s、%s两军%s结束。"%[w.SEAL[a],w.SEAL[b],NAMES[p.kind]])
			p.kind=WAR
			p.until=0
			p.lock=s.tick+w.DAY
			clear_order(p)
		elif p.until-s.tick==60:
			record(w,"%s、%s两军%s将在 6 时后结束。"%[w.SEAL[a],w.SEAL[b],NAMES[p.kind]])
	if s.tick%w.DAY==0:council(w)

static func valid(s,day):
	var d=s.diplomacy
	if typeof(d.get("enabled"))!=TYPE_BOOL:return false
	if not d.enabled:return d==initial()
	for key in ["pairs","honor","history"]:
		if typeof(d.get(key))!=TYPE_ARRAY:return false
	if d.pairs.size()!=3 or d.honor.size()!=3 or d.history.size()>32:return false
	for entry in d.history:
		if typeof(entry)!=TYPE_STRING or entry.length()>240:return false
	var alliances=0
	var invitations=0
	var template=initial().pairs[0]
	for i in 3:
		if typeof(d.honor[i])!=TYPE_INT or d.honor[i]<-100 or d.honor[i]>50:return false
		var p=d.pairs[i]
		if typeof(p)!=TYPE_DICTIONARY:return false
		for k in template:
			if typeof(p.get(k))!=TYPE_INT or (k!="trust" and p[k]<-1) or p[k]>s.tick+6*day:return false
		if p.kind not in [WAR,TRUCE,ALLY] or absi(p.trust)>100:return false
		if p.kind==ALLY:alliances+=1
		if p.kind:
			if p.until<=s.tick or p.until>s.tick+DAYS[p.kind]*day or p.lock>s.tick:return false
		elif p.until!=0:return false
		for key in ["lock","gift","aid","invite","deadline","due"]:
			if p[key]<0:return false
		if p.sender!=-1:
			invitations+=1
			if p.sender not in [0,1,2] or i==s.player or p.sender!=3-i-s.player or p.kind!=WAR or p.deadline<=s.tick or p.deadline>s.tick+day:return false
		elif p.deadline:return false
		if p.objective!=-1:
			if p.kind!=ALLY or p.leader not in [0,1,2] or p.leader==i or p.objective>=s.owners.size() or p.due<=s.tick or p.due>s.tick+day:return false
		elif p.due or p.leader!=-1:return false
	return alliances<=1 and invitations<=1
