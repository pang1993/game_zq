extends RefCounted

enum {TRADE,ACCESS,DEFEND,MONEY,GRAIN,CEDE,VASSAL,YIELD,FREE}
const NAMES=["通商协定","军事借道","共同防御","索取府钱","索取粮草","割地求和","招为臣属","劝降并入","解除臣属"]
const INFO=["停战或结盟期间可交易，再按一次禁运","结盟双方可经对方辖地进军","边境遇袭时邻接盟军调拨 30 兵","索取 30 钱，损失 12 往来","索取 40 粮，损失 12 往来","交出一处边地与守军，停战三日，驻将撤走","对方保留领地，每日纳贡至多 12 钱，自动续盟","对方交出全部辖地，守军和非君主驻将归顺","结束朝贡与保护，停战一日"]

static func close(p):
	p.trade=false
	p.access=false
	p.defend=false

static func border(w,a,b):
	var list=[]
	for i in w.count_sites:
		if w.s.owners[i]==a and w.routes.links[i].any(func(j):return w.s.owners[j]==b):
			if i==7 and w.s.story and w.s.story.loan:continue
			list.append(i)
	return list

static func reason(w,a,b,k,at=-1):
	var s=w.s
	var d=w.Diplomacy
	if w.pending or s.outcome or not s.diplomacy.enabled or not d.participants(s,a,b) or a not in s.owners or b not in s.owners:return "当前不能交涉"
	var p=d.pair(s,a,b)
	var dest=d.seat(w,b)
	var us=d.power(w,a)
	var them=d.power(w,b)
	if k==FREE:return "" if s.realms[b].lord==a or s.realms[a].lord==b else "无臣属关系"
	if k==TRADE:
		if not p.kind:return "需先停战"
		if not p.trade and not border(w,a,b):return "两国未接壤"
		if not p.trade and p.trust<0:return "往来需达到 0"
	elif k in [ACCESS,DEFEND]:
		if p.kind!=d.ALLY:return "需先结盟"
	elif k in [MONEY,GRAIN]:
		if p.demand>s.tick:return "今日已索取"
		if us*4<them*5 and s.realms[b].lord!=a:return "军力须达对方的 1.25 倍"
		if k==MONEY and s.money[dest]<50:return "对方府钱不足"
		if k==GRAIN and s.grain[dest]<40+w.Logistics.reserve(w,dest):return "对方无余粮"
	elif k==CEDE:
		if p.kind:return "交战中可割地"
		if s.owners.count(a)<2 or at not in border(w,a,b):return "须有可让出的边地"
	elif k in [VASSAL,YIELD]:
		if s.realms[a].lord>=0:return "须先独立"
		if s.realms[b].lord not in [-1,a]:return "已有其他宗主"
		if s.realms.any(func(r):return r.lord==b):return "对方仍有臣属"
		if not border(w,a,b):return "须接壤"
		if k==VASSAL:
			if s.realms[b].lord==a:return "已臣服"
			if us<2*them:return "军力须达对方两倍"
		else:
			if s.armies.any(func(o):return o.side==b):return "对方尚有在途队伍"
			if s.owners.count(b)>2 or us<3*them:return "对方至多两地，且军力须达三倍"
			if s.story and s.story.loan and s.owners[7]==b:return "借城尚未归还"
	else:return "无此条款"
	return ""

static func transfer(w,i,to,absorb):
	var s=w.s
	var old=s.owners[i]
	var people=w.officers(i)
	var site=w.facility(i)
	site.merge({"governor":-1,"appointed":false,"kind":-1,"work":0,"due":0},true)
	w.Province.capture(w,i)
	w.Economy.capture(w,i)
	s.owners[i]=to
	s.campaign.rest[i]=0
	s.campaign.peak[to]=maxi(s.campaign.peak[to],s.owners.count(to))
	if i==w.Campaign.SITE:s.campaign.due=0
	for h in people:
		if absorb and not w.Careers.ruler(s,h):
			s.factions[h]=to
			s.careers[h].defected=true
		else:s.station[h]=-2 if absorb else w.shelter(old,i)
	for h in s.station.size():
		if s.careers[h].jail==i:w.Careers.release_officer(w,h)
	if s.navy and i in s.navy.bases:s.navy.bases[i]=w.Navy.empty()

static func act(w,a,b,k,at=-1):
	if reason(w,a,b,k,at):return false
	var s=w.s
	var d=w.Diplomacy
	var p=d.pair(s,a,b)
	var note=NAMES[k]
	match k:
		TRADE,ACCESS,DEFEND:
			var flag=["trade","access","defend"][k]
			p[flag]=not p[flag]
			note+=("生效" if p[flag] else "中止")
		MONEY,GRAIN:
			var pool=s.money if k==MONEY else s.grain
			var qty=30 if k==MONEY else 40
			pool[d.seat(w,b)]-=qty
			if k==GRAIN:w.Rations.receive(w,d.seat(w,a),qty)
			else:pool[d.seat(w,a)]+=qty
			d.trust(p,-12)
			p.demand=s.tick+w.DAY
			note+=" %d"%qty
		CEDE:
			d.sign_pact(w,a,b,d.TRUCE)
			p.lock=0
			transfer(w,at,b,false)
			note+=" · "+w.SITES[at][0]
		VASSAL:
			p.lock=0
			d.sign_pact(w,a,b,d.ALLY)
			s.realms[b].lord=a
			p.defend=true
			p.access=true
		FREE:
			var subject=a if s.realms[a].lord==b else b
			s.realms[subject].lord=-1
			close(p)
			d.clear_order(p)
			p.kind=d.TRUCE
			p.until=s.tick+w.DAY
		YIELD:
			for i in w.count_sites:
				if s.owners[i]==b:transfer(w,i,a,true)
			extinction(w)
	if k in [YIELD,CEDE,VASSAL]:
		w.Navy.reconcile(w)
		w.Plans.update(w)
		w.Fronts.advance(w)
		w.check_outcome()
		w.Operations.update(w)
	w.Commerce.advance(w)
	d.record(w,"%s军与%s军议定%s。"%[w.SEAL[a],w.SEAL[b],note])
	return true

static func extinction(w):
	var s=w.s
	for a in s.realms.size():
		if s.realms[a].fallen or a in s.owners or s.armies.any(func(o):return o.side==a and not o.has("task")):continue
		s.realms[a].fallen=true
		s.realms[a].lord=-1
		for r in s.realms:
			if r.lord==a:r.lord=-1
		for p in s.diplomacy.pairs:
			if a not in [p.a,p.b]:continue
			p.kind=w.Diplomacy.WAR
			p.until=0
			close(p)
			w.Diplomacy.clear_order(p)
			w.Diplomacy.clear_invite(p)
		w.log_event(w.LORD[a]+"军失去最后的据点与军团。")
		if s.diplomacy.enabled:w.Diplomacy.record(w,w.LORD[a]+"军覆灭，所属盟约解除。")

static func maintain(w):
	var s=w.s
	var d=w.Diplomacy
	if s.tick%w.DAY==0:
		for a in s.realms.size():
			var b=s.realms[a].lord
			if b<0 or a not in s.owners or b not in s.owners:continue
			var home=d.seat(w,a)
			var qty=clampi(s.money[home]-30,0,12)
			if qty:
				s.money[home]-=qty
				s.money[d.seat(w,b)]+=qty
				d.record(w,"%s军向%s军纳贡 %d 钱。"%[w.SEAL[a],w.SEAL[b],qty])
	for p in s.diplomacy.pairs:
		if not p.defend or p.rescue>s.tick:continue
		for o in s.armies:
			if o.has("task") or o.men<=0:continue
			var dest=o.path.back()
			var b=s.owners[dest]
			if b not in [p.a,p.b] or not w.hostile(o.side,b):continue
			var a=p.b if b==p.a else p.a
			if not w.hostile(o.side,a):continue
			for i in w.routes.links[dest]:
				if s.owners[i]!=a or s.unfed[i] or s.men[i]<120 or s.grain[i]<10 or w.exposed(a,i):continue
				s.men[i]-=30
				s.grain[i]-=10
				s.men[dest]+=30
				p.rescue=s.tick+w.DAY
				d.record(w,"%s军从%s调 30 人协防%s。"%[w.SEAL[a],w.SITES[i][0],w.SITES[dest][0]])
				break
			if p.rescue>s.tick:break
