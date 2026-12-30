extends RefCounted

# Operations use the ordinary map, officers, granaries and marching clock.
# A chapter scores once. The same world can then be played to unification.
const Book=preload("res://jingzhou/debrief.gd")
const Council=preload("res://jingzhou/war_council.gd")
const TITLES=["襄樊攻防","汉水争渡","江陵争夺"]
const DAYS=[10,12,14]
const LEADS=[0,1,1]
const OBJECTIVES=[
	[[12,13],[11,12],[13,12]],
	[[11,10],[20,10],[10,20]],
	[[8,7],[7,9],[9,7]]]
const STAGES=[
	[[12],[12,11,13],[12,13,15]],
	[[7],[3,5,6,7],[7,9,12]],
	[[13],[13,12],[12,9,7]]]
const AIMS=[
	["坚守襄阳","控汉水，取樊城","北伐宛城"],
	["巩固江陵","打通长江航运","水陆并进取荆襄"],
	["固守樊城","渡河南下襄阳","控制江汉平原"]]
enum {SCOUT,RING,CUT,BAIT,TRAP}
const ACTIONS=["侦察","围城","断粮","佯攻","设伏"]
const PRICE=[8,26,20,14,16]
const SPAN=[360,480,360,120,360]
const MINIMUM=[0,120,60,60,60]
const HINT=[
	"查明守军、存粮与过境部队。中伏时战力只降一成。",
	"每 6 时消耗守军，控制两条进路可加重损失。急援 80 人可解围。",
	"每 6 时劫粮，断炊后守军逃散。送达 30 粮可恢复粮道。",
	"诱使守将出击，宜先在出兵地设伏。谨慎的守将可能按兵不动。",
	"在己方据点设伏，下一场守城战令敌军战力降低三成。"]
const HOLD=240

static func start(w,chapter):
	var s=w.s
	if w.count_sites!=22 or s.serial or w.pending or not s.navy or not s.diplomacy.enabled or s.tick!=80 or s.operations or chapter not in [0,1,2]:return false
	s.operations={"book":Book.initial(),"chapter":chapter,"stage":[0,0,0],"steady":[0,0,0],"hold":[0,0,0],"result":0,"ended":0,
		"orders":[],"reports":[],"cool":[0,0,0],"last":[0,0,0],"rest":[0,0,0],"spent":[0,0,0]}
	s.campaign.tutorial=false
	match chapter:
		0:
			s.men[12]=550
			s.men[17]=310
			s.men[13]=300
			s.men[14]=190
			s.men[9]=360
		1:
			s.men[11]=390
			s.men[10]=280
			s.men[20]=420
			s.station[10]=19
			s.navy.bases[10].mode=w.Navy.PATROL
			s.navy.bases[20].ships.append(w.Navy.ship(1))
			s.navy.bases[11].ships.append(w.Navy.ship(1))
			s.grain[20]=180
		2:
			s.owners[8]=0
			s.owners[9]=2
			s.station[2]=8
			s.station[6]=6
			s.station[10]=9
			s.men[8]=360
			s.men[9]=300
			s.men[7]=460
			s.grain[7]=63
			s.grain[6]=190
			s.grain[9]=75
	for side in 3:s.campaign.peak[side]=s.owners.count(side)
	Book.sample(s)
	report(w,TITLES[chapter]+"开战，守住两处要地一日。")
	return true

static func report(w,line):
	var logs=w.s.operations.reports
	logs.push_front("%d日 %02d时   %s"%[w.s.tick/w.DAY+1,w.s.tick%w.DAY/10,line])
	if logs.size()>32:logs.pop_back()
	w.log_event(line)

static func names(w,list):
	return "、".join(list.map(func(i):return w.SITES[i][0]))

static func goals(s,side):
	return OBJECTIVES[s.operations.chapter][side]

static func deadline(s):
	return 80+DAYS[s.operations.chapter]*HOLD

static func has_all(s,side,list):
	return list.all(func(i):return s.owners[i]==side)

static func score(w):
	var s=w.s
	var op=s.operations
	for side in 3:
		var stage=op.stage[side]
		if stage==0:
			op.steady[side]=op.steady[side]+1 if has_all(s,side,STAGES[side][0]) else 0
		if stage<3 and op.steady[side]>=HOLD and has_all(s,side,STAGES[side][stage]):
			op.stage[side]+=1
			report(w,"%s军达成方略 · %s"%[w.SEAL[side],AIMS[side][stage]])
		if not op.result:
			op.hold[side]=op.hold[side]+1 if has_all(s,side,goals(s,side)) else 0
	if op.result:return
	var winner=op.hold.find(HOLD)
	if winner<0 and not s.outcome and s.tick<deadline(s):return
	op.result=1 if s.outcome>0 or winner==s.player else -1
	op.ended=s.tick
	var text=w.LORD[winner]+"守住"+names(w,goals(s,winner)) if winner>=0 else ("全境已定" if s.outcome else "期限已至，未能守住要地")
	report(w,text+"，战役"+("告捷" if op.result>0 else "失利")+"。")

static func active(w,o):
	var s=w.s
	if o.until<=s.tick or s.owners[o.base]!=o.side or s.men[o.base]<MINIMUM[o.kind]:return false
	if o.kind==TRAP:return true
	return s.owners[o.at]==o.enemy and (o.kind==SCOUT or w.hostile(o.side,o.enemy))

static func find(w,kind,at,side=-1):
	if not w.s.operations:return {}
	for o in w.s.operations.orders:
		if o.kind==kind and o.at==at and (side<0 or side==o.side) and active(w,o):return o
	return {}

static func known(w,i):
	return not w.s.operations or w.s.owners[i]==w.s.player or not find(w,SCOUT,i,w.s.player).is_empty()

static func visible(w,o):
	if not w.s.operations or o.side==w.s.player:return true
	for i in [o.path[o.leg],o.path[o.leg+1]]:
		if known(w,i) or w.routes.links[i].any(func(j):return w.s.owners[j]==w.s.player):return true
	return false

static func quote(w,side,kind,at):
	var s=w.s
	var op=s.operations
	var q={"base":-1,"reason":""}
	if not op or side not in [0,1,2] or kind not in range(5) or at not in range(w.count_sites) or w.pending or s.outcome:
		q.reason="当前无法行计"
		return q
	if kind==TRAP and s.owners[at]!=side:q.reason="限己方据点"
	elif kind!=TRAP and s.owners[at]==side:q.reason="请选择他方据点"
	elif kind not in [TRAP,SCOUT] and not w.hostile(side,s.owners[at]):q.reason="盟约生效中"
	elif find(w,kind,at,side if kind==SCOUT else -1):q.reason="计策已在执行"
	elif op.cool[side]>s.tick:q.reason="%.1f 时后可再行计"%((op.cool[side]-s.tick)/10.)
	if q.reason:return q
	var sites=w.routes.links[at]
	if kind==SCOUT:sites=[w.Diplomacy.seat(w,side)]
	if kind==TRAP:sites=[at]
	var near=false
	for i in sites:
		if i<0 or s.owners[i]!=side:continue
		near=true
		if s.men[i]<MINIMUM[kind] or s.grain[i]<PRICE[kind]:continue
		if q.base<0 or s.men[i]>s.men[q.base]:q.base=i
	if q.base<0:q.reason="需邻接据点" if not near else "需驻兵 %d、粮 %d"%[MINIMUM[kind],PRICE[kind]]
	return q

static func issue(w,side,kind,at):
	var q=quote(w,side,kind,at)
	if q.reason:return false
	var s=w.s
	var op=s.operations
	var o={"kind":kind,"side":side,"base":q.base,"at":at,"enemy":s.owners[at],"until":s.tick+SPAN[kind]}
	op.orders.append(o)
	if kind==SCOUT and side==s.player:Book.observe(s,at)
	op.cool[side]=s.tick+30
	if not op.result:op.spent[side]+=PRICE[kind]
	s.grain[q.base]-=PRICE[kind]
	if side==s.player or (s.owners[at]==s.player and kind!=SCOUT):
		report(w,"%s军在%s施行%s。"%[w.SEAL[side],w.SITES[at][0],ACTIONS[kind]])
	return true

static func lift(w,i,kind,amount):
	if not w.s.operations or amount<(80 if kind==RING else 30):return
	var o=find(w,kind,i)
	if o:
		w.s.operations.orders.erase(o)
		report(w,w.SITES[i][0]+("援军入城，围困解除。" if kind==RING else "接到粮草，粮道恢复。"))

static func pressure(w,o):
	var s=w.s
	var i=o.at
	var ring=o.kind==RING
	var encircled=w.routes.links[i].filter(func(j):return s.owners[j]==o.side).size()>=2
	var drain=(24 if encircled else 12) if ring else 52
	if w.Navy.blocker(w,s.owners[i],i,i)>=0:drain+=18
	var lost=mini(drain,s.grain[i])
	s.grain[i]-=lost
	if lost<drain:s.unfed[i]=maxi(s.unfed[i],drain-lost)
	var rate=(15 if encircled else 7) if ring else 0
	if s.unfed[i]:rate+=12
	var loss=mini(s.men[i]-1,ceili(s.men[i]*rate*.01))
	s.men[i]-=loss
	if not s.operations.result:s.operations.book.attrition[o.enemy]+=loss
	if s.player in [o.side,o.enemy]:
		report(w,"%s%s，损粮 %d，减员 %d。"%[w.SITES[i][0],"合围" if ring and encircled else ACTIONS[o.kind],lost,loss])

# Never consume a trap while preparing a contact. Loading a tactical save
# recomputes this preview, and settlement consumes the order exactly once.
static func prepare(w):
	var p=w.pending
	if not w.s.operations or p.other!=null:return
	if find(w,TRAP,p.at):
		var warned=not find(w,SCOUT,p.at,p.sides[0]).is_empty()
		p.power[0]=maxi(1,roundi(p.power[0]*(.9 if warned else .7)))
		p.morale[0]=maxi(10,p.morale[0]-(8 if warned else 25))
		p.title+=" · 识破伏兵" if warned else " · 中伏"
		p.ambush=true
		p.warned=warned

static func settle(w,p):
	if p.get("ambush",false):
		w.s.operations.orders.erase(find(w,TRAP,p.at))
		report(w,w.SITES[p.at][0]+("伏兵被斥候识破，攻势稍缓。" if p.warned else "伏兵四起，进攻方受挫。"))

static func advance(w):
	var s=w.s
	if not s.operations:return
	var op=s.operations
	for o in op.orders.duplicate():
		if not active(w,o):
			op.orders.erase(o)
			if s.player==o.side or (s.player==o.enemy and o.kind not in [SCOUT,TRAP]):report(w,w.SITES[o.at][0]+ACTIONS[o.kind]+"结束。")
		elif o.kind in [RING,CUT] and (o.until-s.tick)%60==0:
			pressure(w,o)
		if o.kind==SCOUT and o.side==s.player and active(w,o):Book.observe(s,o.at)
	var running=not op.result
	score(w)
	if running and (op.result or (s.tick-80)%60==0):Book.sample(s)
	if s.tick%[40,20,10][s.campaign.level]==0 and not s.outcome:
		for side in 3:
			if side!=s.player and side in s.owners:Council.react(w,side)

static func valid(s,links):
	var op=s.operations
	if not op:return true
	if not Book.valid(s):return false
	if links.size()!=22 or not s.navy or not s.diplomacy.enabled:return false
	for k in ["chapter","result","ended"]:
		if typeof(op.get(k))!=TYPE_INT:return false
	if op.chapter not in [0,1,2] or op.result not in [-1,0,1] or op.ended>s.tick or op.ended<0:return false
	if (op.result==0)!=(op.ended==0) or (op.result and (op.ended<80 or op.ended>deadline(s))):return false
	if not op.result and s.tick>deadline(s):return false
	for k in ["stage","steady","hold","last","rest","cool","spent"]:
		if typeof(op.get(k))!=TYPE_ARRAY or op[k].size()!=3:return false
		for v in op[k]:
			if typeof(v)!=TYPE_INT or v<0:return false
			if k=="stage" and v>3 or k in ["steady","hold"] and v>HOLD or k in ["last","rest","cool"] and v>s.tick+HOLD:return false
	if (op.result==1 and op.hold[s.player]!=HOLD and s.outcome!=1) or (not op.result and HOLD in op.hold):return false
	if typeof(op.get("reports"))!=TYPE_ARRAY or not op.reports or op.reports.size()>32:return false
	for line in op.reports:
		if typeof(line)!=TYPE_STRING or line.length()>160:return false
	if typeof(op.get("orders"))!=TYPE_ARRAY or op.orders.size()>110:return false
	for o in op.orders:
		if typeof(o)!=TYPE_DICTIONARY:return false
		for k in ["kind","side","base","at","enemy","until"]:
			if typeof(o.get(k))!=TYPE_INT:return false
		if o.kind not in range(5) or o.side not in range(3) or o.enemy not in range(3):return false
		if o.base not in range(22) or o.at not in range(22) or o.until<s.tick or o.until>s.tick+SPAN[o.kind]:return false
		if o.kind==TRAP:
			if o.base!=o.at or o.side!=o.enemy:return false
		elif o.side==o.enemy or (o.kind!=SCOUT and o.at not in links[o.base]):return false
	return true
