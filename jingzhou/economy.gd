extends RefCounted

const Region=preload("res://gorge/region.gd")
const Works=preload("res://jingzhou/works.gd")
const Rations=preload("res://jingzhou/rations.gd")
const MODES=["亲理","重农","通商","备战"]
const NAMES=[["","官田","织坊","军械所"],["","山屯","关市","烽燧"],["","漕仓","商港","水驿"]]
const SPECIAL=[Works.BARRACKS,Works.WALL,Works.SPECIAL]
const RATE=[10,12,25]
const BUDGETS=[40,80,120,160]
const FLOORS=[0,20,40,60,80,100,120,160,200]
const START=75
const OPEN=20
const AID=20
const FOOD=10
const DRAFT=6

static func initial(n=Region.CATALOG.size()):
	var entries=[]
	for i in n:
		entries.append({"trust":START,"sector":0,"changed":-1,"aided":-1,"mode":0,
			"budget":80,"cash":40,"stock":40,"report":[]})
	return entries

static func valid(s,day):
	if s.economy.size()!=s.owners.size():return false
	var template=initial()[0]
	for i in s.economy.size():
		var d=s.economy[i]
		if typeof(d)!=TYPE_DICTIONARY:return false
		for key in template:
			if typeof(d.get(key))!=typeof(template[key]):return false
		if d.trust<0 or d.trust>100 or d.sector not in [0,1,2,3] or d.mode not in [0,1,2,3]:return false
		if d.budget not in BUDGETS or d.cash not in FLOORS or d.stock not in FLOORS:return false
		for stamp in [d.changed,d.aided]:
			if stamp< -1 or stamp>s.tick/day:return false
		if d.sector and not level(s,i,d.sector):return false
		if d.report.size()>5 or d.report.any(func(t):return typeof(t)!=TYPE_STRING or t.length()>120):return false
	return true

static func kind(i):
	return Region.CATALOG[i][1]

static func name_at(i,sector):
	return NAMES[kind(i)][sector]

static func base(i,sector):
	return [Works.FARM,Works.MARKET,SPECIAL[kind(i)]][sector-1]

static func level(s,i,sector):
	var site=s.cities[i] if i in s.cities else s.posts[i]
	return site.levels[base(i,sector)]

static func bonus(s,i,sector):
	if s.economy[i].sector!=sector:return 0
	return level(s,i,sector)*[8,9,RATE[kind(i)]][sector-1]

static func benefit(i,sector,tier):
	if sector==1:return "日产粮 +%d"%(8*tier)
	if sector==2:return "日税收 +%d"%(9*tier)
	return ["每次征兵 +%d","守备 +%d%%","发粮运费 −%d%%"][kind(i)]%(RATE[kind(i)]*tier)

static func taxes(raw,trust):
	if trust<40:return raw*6/10
	if trust<60:return raw*8/10
	if trust>=90:return raw*11/10
	return raw

static func population(pop,food,trust,shortage):
	if shortage:return -mini(maxi(0,pop-240),maxi(4,pop/100))
	var gain=Rations.growth(food)
	if trust<40:return 0
	if trust<60:return gain/2
	if trust>=90:return gain*3/2
	return gain

static func recovery(trust,shortage):
	if shortage:return maxi(0,trust-12)
	return mini(80,trust+3) if trust<80 else trust

static func local(w,i,side):
	return not w.pending and not w.s.outcome and i>=0 and i<w.s.owners.size() and w.s.owners[i]==side

static func aid_reason(w,i):
	var d=w.s.economy[i]
	if d.aided==w.s.tick/w.DAY:return "今日已赈"
	if d.trust==100:return "民心已满"
	if w.s.money[i]<AID or w.s.grain[i]<FOOD:return "钱粮不足"
	return ""

static func aid(w,i,side):
	if not local(w,i,side) or aid_reason(w,i):return false
	var d=w.s.economy[i]
	w.s.money[i]-=AID
	w.s.grain[i]-=FOOD
	d.aided=w.s.tick/w.DAY
	d.trust=mini(100,d.trust+12)
	w.log_event("%s赈济百姓，民心升至 %d。"%[w.SITES[i][0],d.trust])
	return true

static func reason(w,i,sector):
	var d=w.s.economy[i]
	if d.sector==sector:return "经营中"
	if not level(w.s,i,sector):return "需建"+w.catalog(i)[base(i,sector)].name
	if d.changed==w.s.tick/w.DAY:return "今日已改"
	if w.s.money[i]<OPEN:return "府钱不足"
	return ""

static func invest(w,i,sector,side):
	if not local(w,i,side) or sector not in [1,2,3] or reason(w,i,sector):return false
	var d=w.s.economy[i]
	w.s.money[i]-=OPEN
	d.sector=sector
	d.changed=w.s.tick/w.DAY
	w.log_event("%s改营%s，耗钱 %d。"%[w.SITES[i][0],name_at(i,sector),OPEN])
	return true

static func configure(w,i,side,mode,budget,cash,stock):
	if not local(w,i,side) or mode not in [0,1,2,3] or budget not in BUDGETS or cash not in FLOORS or stock not in FLOORS:return false
	var d=w.s.economy[i]
	d.mode=mode
	d.budget=budget
	d.cash=cash
	d.stock=stock
	return true

static func manager(w,i):
	if i in w.s.cities:return w.governor(i)
	var best=-1
	for h in w.officers(i):
		if best<0 or w.Careers.stat(w,h,"politics")>w.Careers.stat(w,best,"politics"):best=h
	return best

static func pause_reason(w,i):
	if manager(w,i)<0:return "缺太守" if i in w.s.cities else "缺驻将"
	if w.s.unfed[i]:return "断粮停办"
	return ""

static func capture(w,i):
	var old=w.s.economy[i]
	var fresh=initial(1)[0]
	fresh.trust=maxi(0,old.trust-15)
	fresh.sector=old.sector
	fresh.changed=old.changed
	fresh.aided=old.aided
	w.s.economy[i]=fresh

# One paid order per midnight. Check both local reserves before spending.
static func delegate(w,i):
	var s=w.s
	var d=s.economy[i]
	var side=s.owners[i]
	var pause=pause_reason(w,i)
	if pause:return pause
	var funds=mini(d.budget,s.money[i]-d.cash)
	var food=s.grain[i]-d.stock
	if d.trust<60:
		if funds>=AID and food>=FOOD and aid(w,i,side):return "赈济"
		return "赈济待款"
	if s.province[i].order<50:
		var patrol=w.Province.manage(w,i,1,funds,food)
		if patrol:return patrol
	var k=base(i,d.mode)
	var site=w.facility(i)
	if site.levels[k] and d.sector!=d.mode:
		if funds>=OPEN and invest(w,i,d.mode,side):return "开办"+name_at(i,d.mode)
		return "产业待款"
	if d.mode==3 and s.men[i]<360 and d.trust>=66 and not w.recruit_reason(i):
		var levy=w.levy(i)
		if funds>=levy[1] and food>=levy[2] and w.recruit(i,side):return "征兵 %d"%levy[0]
	if d.mode in [2,3] and d.sector==d.mode:
		var order=w.Province.manage(w,i,d.mode,funds,food)
		if order:return order
	if site.kind>=0:return "施工中"
	var choices=[k,Works.FARM,Works.MARKET]
	if d.mode==3:choices.append_array([Works.WALL,Works.BARRACKS])
	for project in choices:
		if site.levels[project]>=Works.MAX_LEVEL:continue
		var cost=Works.quote(site,project)
		if funds>=cost.money and food>=cost.grain and w.build(i,project,side):
			return "建"+w.catalog(i)[project].name
		var title=w.catalog(i)[project].name
		if cost.money>d.budget:return title+"需预算 %d"%cost.money
		if cost.money>funds:return title+"还缺 %d 钱"%(cost.money-funds)
		return title+"还缺 %d 粮"%(cost.grain-food)
	return "已达目标"

static func settle(w,i,yields,cut=false):
	var s=w.s
	var d=s.economy[i]
	var shortage=s.unfed[i]>0
	var delta=population(s.people[i],yields[0],d.trust,shortage)
	s.people[i]+=delta
	d.trust=recovery(d.trust,shortage)
	var money=s.money[i]
	var grain=s.grain[i]
	var net=yields[0]-Rations.demand(s.men[i],cut)
	var result=delegate(w,i) if d.mode else "亲理"
	var line="%d日  人口%+d  税+%d  净粮%+d  %s"%[s.tick/w.DAY+1,delta,yields[1],net,result]
	if s.money[i]!=money:line+="  −%d钱"%(money-s.money[i])
	if s.grain[i]!=grain:line+=" −%d粮"%(grain-s.grain[i])
	d.report.push_front(line)
	if d.report.size()>5:d.report.pop_back()
	return {"action":result,"cost":money-s.money[i],"food":grain-s.grain[i],"money":s.money[i],
		"grain":s.grain[i],"people":s.people[i],"delta":delta,"trust":d.trust,"tax":yields[1],"net":net}

# AI funds local priorities out of its own surplus, alongside military orders.
static func computer(w,i,side):
	var d=w.s.economy[i]
	if w.s.money[i]<60 or w.s.unfed[i]:return
	if d.trust<60 and w.s.grain[i]>=50:
		aid(w,i,side)
	elif not d.sector:
		var plan=1 if Rations.net(w,i)<0 else (3 if w.Logistics.frontier(w,i) else 2)
		invest(w,i,plan,side)
