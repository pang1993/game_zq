extends RefCounted

var n=6
var wide=true
const Realm=preload("res://gorge/realm.gd")
var empire=preload("res://gorge/scenarios.gd").profile(true)
var ambition=false
var selected=0
var tab=0
var trade_page=0
var feedback=""

func setup(u):
	u.panel="sandbox"
	u.hits.clear()
	u.opening.controls=false

func mode(size):
	wide=size==0
	n=6 if wide else size

func start(u,side):
	u.switch_map(wide)
	u.war=u.War.new(u.life.routes,side,u.diplomacy_on,u.navy_on,u.story_on,n)
	u.war.s.campaign.level=u.command.level
	u.war.s.ambition=ambition
	if ambition:u.war.log_event("控制三十二地，六座治所任取四座，守满一日。" if wide else "控制十二地，江陵、襄阳、宛城任两处守满一日。")
	u.resume_map(u.war.scenario.home[side])

func choose(u):
	u.curtain(Rect2(88,80,1264,740))
	u.label("天 下 初 展" if wide else "群 雄 逐 鹿",145,147,34,u.PAPER)
	u.txt("架空自由开局    /    天下六十四地    ·    六方    ·    一百五十将" if wide else "架空自由开局    /    荆襄二十二地",383,149,19,u.GOLD)
	u.btn(Rect2(1121,121,167,49),"返回  Esc",u.back)
	u.rule(142,198,1150)
	u.btn(Rect2(142,225,118,48),"天下",mode.bind(0),2 if wide else 0)
	for i in range(4,u.War.LORD.size()+1):
		u.btn(Rect2(270+(i-4)*135,225,118,48),"荆襄 %d 方"%i,mode.bind(i),2 if n==i and not wide else 0,true,"",17)
	u.txt(("六镇为成都、建业、宛城、江陵、下邳、许昌" if wide else "三都为江陵、襄阳、宛城") if ambition else "选定势力后直接起兵",1285,249,18,u.DIM,2)
	var cfg=empire if wide else u.War.Realms.layout(u.life.routes.scenario,n)
	for a in n:
		var x=145+390*(a%3)
		var y=307+192*(a/3)
		var col=u.War.COLOR[a]
		var r=Rect2(x,y,365,168)
		u.box(r,col.darkened(.66),u.GOLD if r.has_point(u.pointer) else col.lightened(.22),2)
		u.box(Rect2(x+19,y+20,54,56),col,u.GOLD)
		u.label(u.War.SEAL[a],x+46,y+48,27,u.PAPER,1)
		u.label(u.War.LORD[a],x+94,y+42,26,u.PAPER)
		u.txt(Realm.PLANS[a] if wide else u.War.Realms.STYLE[a],x+340,y+42,18,u.GOLD,2)
		u.txt("%s    /    %d 地    ·    驻军 %d"%[cfg.sites[cfg.home[a]][0],cfg.owners.count(a),cfg.men[cfg.home[a]]],x+22,y+101,18)
		u.txt(Realm.GUIDE[a] if wide else "主将  "+u.War.HERO[u.War.Realms.CAPTAINS[a]].name,x+22,y+137,16,u.DIM)
		u.txt("起兵  ›",x+340,y+137,18,u.GOLD,2)
		u.bind_hit(r,start.bind(u,a))
	u.rule(142,707,1150)
	u.btn(Rect2(145,741,170,47),"难度  "+u.War.Campaign.MODES[u.command.level],u.command.difficulty)
	for j in 3:
		var enabled=[u.diplomacy_on,u.navy_on,u.story_on][j]
		u.btn(Rect2(330+145*j,741,135,47),["外交","水战","群英"][j]+("  开" if enabled else "  关"),u.opening.rule_toggle.bind(u,j),2 if enabled else 3)
	u.btn(Rect2(794,741,492,47),("称霸  ·  控制三十二地及四镇一日" if wide else "称霸  ·  控制十二地及两都一日") if ambition else "统一  ·  占领全境或令其余诸侯臣服",func():ambition=not ambition,2,true,"点击切换统一或称霸条件。",17)

func open(u):
	u.panel="world"
	u.dragging=0
	u.pins=true
	u.hits.clear()
	selected=u.war.s.player
	change(0)

func change(k):
	tab=k
	feedback=""
	trade_page=0

func draw(u):
	var w=u.war
	var s=w.s
	u.curtain(Rect2(60,55,1320,790))
	u.label("天 下 形 势",111,115,32,u.PAPER)
	u.txt(w.date_text(),342,116,18,u.GOLD)
	for k in 4:
		u.btn(Rect2(548+155*k,91,142,48),["诸侯实力","盟约与交战","商队动向","天下大事"][k],change.bind(k),2 if k==tab else 0,true,"",17)
	u.btn(Rect2(1188,91,138,48),"返回  O",u.back)
	u.rule(110,165,1218)
	match tab:
		0:power(u,w,s)
		1:matrix(u,w,s)
		2:carts(u,w,s)
		3:events(u,w,s)

func power(u,w,s):
	var xs=[139,356,463,583,705,822,941,1065,1222]
	# Measure the same influence cells that are shaded on the map.
	if u.overview.owner_key!=s.owners:u.overview.partition(u.view.region.centers,s.owners)
	var areas=w.Campaign.zeros(s.realms.size())
	for i in u.overview.cells.size():
		var poly=u.overview.cells[i].polygon
		var area=0.
		for j in poly.size():area+=poly[j-1].cross(poly[j])
		areas[s.owners[i]]+=absf(area)*.5
	var total_area=maxf(1.,areas.reduce(func(total,v):return total+v,0.))
	for i in xs.size():u.txt(["势力","辖地","疆域","人口","兵力","武将","府钱","粮草","战略"][i],xs[i],205,17,u.GOLD,0 if not i else 1)
	for a in s.realms.size():
		var y=259+51*a
		var box=Rect2(111,y-22,1216,46)
		u.box(box,Color("304942") if selected==a else u.PANEL,u.GOLD if selected==a else u.EDGE)
		u.box(Rect2(126,y-15,33,31),w.COLOR[a])
		u.txt(w.SEAL[a],142,y,17,u.PAPER,1)
		u.txt(w.LORD[a]+("  ·  我" if a==s.player else ""),175,y,19)
		var row=w.Realms.totals(s,a)
		var officers=0
		for h in s.station.size():
			if s.factions[h]==a and s.station[h]>=-1:officers+=1
		var r=s.realms[a]
		var plan="覆灭" if r.fallen else ("臣属"+w.LORD[r.lord] if r.lord>=0 else ("亲掌" if a==s.player else r.plan))
		var values=[row[1],"%d%%"%roundi(100.*areas[a]/total_area),row[2],row[3],officers,row[4],row[5],plan]
		for j in values.size():u.txt(values[j],xs[j+1],y,17,u.GOLD if not j else u.PAPER,1)
		u.bind_hit(box,func():selected=a)
	var r=s.realms[selected]
	var seq=r.trend.duplicate()
	if not seq or seq.back()[0]!=s.tick:seq.append(w.Realms.totals(s,selected))
	u.label(w.LORD[selected]+"  ·  辖地变迁",121,596,22,u.PAPER)
	if r.rival>=0 and r.rival in s.owners and selected!=s.player:u.txt("当前对手  "+w.LORD[r.rival],1049,597,16,u.GOLD,2)
	u.txt("第 %d 日至今    /    疆域按地图势力范围估算"%[seq.front()[0]/240+1],424,597,16,u.DIM)
	if selected!=s.player and selected in s.owners:
		u.btn(Rect2(1100,573,218,44),"遣使交涉   ›",u.envoys.open.bind(u,selected),2)
	var peak=1
	for row in seq:peak=maxi(peak,row[1])
	u.rule(124,770,1182)
	for j in seq.size():
		var x=146+roundi(1135.*j/maxi(1,seq.size()-1))
		var height=roundi(100.*seq[j][1]/peak)
		u.box(Rect2(x-13,770-height,26,maxi(height,2)),w.COLOR[selected].lightened(.22))
		u.txt(seq[j][1],x,750-height,15,u.PAPER,1)
		if j%3==0:u.txt("%d日"%(seq[j][0]/240+1),x,795,14,u.DIM,1)

func matrix(u,w,s):
	u.txt("选择双方交叉处查看关系。点任意他方名称即可遣使。",123,209,18,u.GOLD)
	for a in s.realms.size():
		var y=323+a*67
		u.txt(w.LORD[a],384+167*a,265,19,u.PAPER,1)
		u.btn(Rect2(119,y-25,165,50),w.LORD[a],u.envoys.open.bind(u,a),2,a!=s.player and a in s.owners)
		for b in s.realms.size():
			var r=Rect2(306+167*b,y-26,156,52)
			if a==b:
				u.box(r,w.COLOR[a])
				u.label(w.SEAL[a],r.get_center().x,y,22,u.PAPER,1)
				continue
			var p=w.Diplomacy.pair(s,a,b)
			var text=w.Diplomacy.NAMES[p.kind]+(" · 商" if p.trade else "")
			if s.realms[a].lord==b:text="臣服"
			if s.realms[b].lord==a:text="宗主"
			if a not in s.owners or b not in s.owners:text="失地"
			var col=[Color("582f2a"),Color("514738"),Color("244b42")][p.kind]
			u.box(r,col,u.GOLD if r.has_point(u.pointer) else u.EDGE)
			u.txt(text,r.get_center().x,y,17,u.PAPER,1)
			u.bind_hit(r,inspect.bind(w,a,b))
	u.txt(feedback if feedback else "红色为交战，金色为停战，绿色为盟友。商表示双方通商。",124,774,18,u.GOLD)

func inspect(w,a,b):
	var p=w.Diplomacy.pair(w.s,a,b)
	feedback="%s与%s    往来 %+d    %s    %s    %s"%[w.LORD[a],w.LORD[b],p.trust,u_state(w,p),"准许借道" if p.access else "无借道","共同防御" if p.defend else "无联防"]

func u_state(w,p):
	return w.Diplomacy.NAMES[p.kind]+("至"+w.date_text(p.until-w.s.tick) if p.kind else "")

func raid(w,t):
	feedback="劫掠成功，获 12 钱，信义 −8" if w.Commerce.intercept(w,t,w.s.player) else "需与两方交战，邻接下一站，有 8 粮及 90 兵（有护卫需 180），水路还需战船。"

func carts(u,w,s):
	u.txt("跨境商队    /    沿线军情",123,210,21,u.GOLD)
	u.btn(Rect2(1104,188,213,47),"前往外交通商",u.envoys.open.bind(u),2,s.diplomacy.enabled)
	if not s.foreign:u.txt("尚无在途商队。先与邻国停战，再到外交的「条约」签订通商协定。",125,332,19)
	for j in mini(6,s.foreign.size()-trade_page):
		var t=s.foreign[trade_page+j]
		var y=287+67*j
		var route=t.path
		var title="%s军  %s → %s军  %s"%[w.SEAL[t.a],w.SITES[route[0]][0],w.SEAL[t.b],w.SITES[route.back()][0]]
		u.txt(title,123,y,19)
		u.txt("下一站 "+w.SITES[route[t.leg+1]][0]+"   %.1f 时"%((t.due-s.tick)/10.),535,y,17,u.DIM)
		u.txt("%d 钱    %s"%[t.price,"护卫 30" if t.guard else "无护卫"],848,y,18,u.GOLD)
		if s.player not in [t.a,t.b]:u.btn(Rect2(1134,y-21,157,44),"派兵劫掠",raid.bind(w,t),1)
	u.txt(feedback if feedback else "劫掠耗 8 粮，损失 5 兵，遇护卫损失 20 兵。成功获 12 钱，信义 −8。",122,719,17,u.GOLD)
	pages(u,s.foreign.size(),6)

func events(u,w,s):
	var items=s.events
	u.txt("军情、交涉、贸易与兴亡    /    近期三十条",122,213,19,u.GOLD)
	for i in mini(10,items.size()-trade_page):
		u.txt(items[trade_page+i],123,269+i*46,18,u.PAPER if i%2==0 else u.DIM)
	pages(u,items.size(),10)

func pages(u,count,limit):
	u.btn(Rect2(119,753,147,46),"上一页",func():trade_page-=limit,0,trade_page>0)
	u.txt("%d / %d"%[trade_page/limit+1,maxi(1,ceili(float(count)/limit))],720,775,17,u.GOLD,1)
	u.btn(Rect2(1171,753,147,46),"下一页",func():trade_page+=limit,0,trade_page+limit<count)
