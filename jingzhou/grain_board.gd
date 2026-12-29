extends RefCounted

const L=preload("res://jingzhou/logistics.gd")
const R=preload("res://jingzhou/rations.gd")
const C=preload("res://canvas.gd")
const SITES=L.SITES
var planner=preload("res://jingzhou/plan_board.gd").new()
var planning=false
var previous=""
var at=-1
var origin=-1
var amount=40
var escort=false
var watching=false
var selected=-1
var page=0
var rider=-1

func open(ui,traffic=false,focus_id=-1):
	var w=ui.war
	previous=ui.panel
	ui.panel="grain"
	ui.dragging=0
	ui.expires=0
	ui.pins=true
	planning=false
	watching=traffic
	var low=L.low_posts(w)
	var dest=ui.intel_site if previous=="intel" else (low.front() if low else ui.chosen_site)
	if dest<0 or w.s.owners[dest]!=w.s.player:
		dest=w.s.owners.find(w.s.player)
	destination(w,dest)
	page=0
	selected=-1
	var list=orders(w)
	for o in list:
		if o.id==focus_id or (focus_id<0 and L.options(w,w.s.player,o)):
			inspect(w,o)
			page=list.find(o)/6
			break
	if selected<0 and list:
		inspect(w,list.front())

func sources(w):
	var list=[]
	for i in w.s.owners.size():
		if L.route(w,i,at):
			list.append(i)
	list.sort_custom(func(a,b):return w.s.grain[a]-L.reserve(w,a)>w.s.grain[b]-L.reserve(w,b))
	return list

func destination(w,i):
	escort=false
	at=i
	var list=sources(w)
	origin=list.front() if list else -1
	if origin>=0:
		set_amount(w,40)

func set_amount(w,value):
	amount=clampi(value,10,maxi(10,mini(L.LIMIT,w.s.grain[origin]/10*10)))

func cycle(w,delta):
	escort=false
	var list=sources(w)
	origin=list[posmod(list.find(origin)+delta,list.size())]
	set_amount(w,amount)

func send(ui):
	var w=ui.war
	if L.send(w,w.s.player,origin,at,amount,escort):
		track(ui,w.s.serial)

func track(ui,id):
	ui.panel=""
	ui.follow(id)
	ui.paused=false

func orders(w):
	return w.seen_armies().filter(func(o):return o.has("task"))

func inspect(w,o):
	selected=o.id
	var choices=L.options(w,w.s.player,o)
	rider=choices.front().at if choices else -1

func launch(ui):
	var w=ui.war
	if L.raid(w,w.s.player,rider,selected):
		track(ui,w.s.serial)

func flip(w,p):
	page=p
	inspect(w,orders(w)[p*6])

func show_plans(w):
	planning=true
	watching=false
	planner.open(w,origin,at)

func show_grain(w,traffic):
	if planning and traffic:
		var list=orders(w)
		var cart=w.s.plans.get(planner.source,{}).get("cart",0)
		for i in list.size():
			if list[i].id==cart or (not cart and selected<0):
				inspect(w,list[i])
				page=i/6
				break
	planning=false
	watching=traffic

func draw(ui):
	var w=ui.war
	var list=orders(w)
	ui.curtain(Rect2(82,78,1276,744))
	ui.label("粮 草 调 度",120,127,32,C.PAPER)
	ui.txt(w.date_text()+"    ·    战局暂停",355,130,17,C.GOLD)
	ui.btn(Rect2(610,104,135,47),"调拨粮草",show_grain.bind(w,false),0 if watching or planning else 2,true,"",17)
	ui.btn(Rect2(755,104,144,47),"补给计划",show_plans.bind(w),2 if planning else 0,true,"",17)
	ui.btn(Rect2(908,104,189,47),"粮道动向  %d"%list.size(),show_grain.bind(w,true),2 if watching else 0)
	ui.btn(Rect2(1120,104,197,47),"返回军情  L" if previous=="intel" else "返回地图  L",ui.back,0,true,"",17)
	ui.rule(120,174,1196)
	ui.line(635,202,635,775,C.EDGE)
	if planning:
		planner.draw(ui,w)
	elif watching:
		traffic(ui,w,list)
	elif at<0:
		ui.txt("暂无己方据点",380,420,21,C.DIM,1)
	else:
		stocks(ui,w)
		shipment(ui,w)

func stocks(ui,w):
	var s=w.s
	var low=L.low_posts(w)
	ui.label("收粮据点",120,219,24,C.PAPER)
	ui.txt("%d 处低于储粮线"%low.size(),599,219,17,ui.DANGER if low else C.JADE,2)
	for j in 6:
		ui.txt(["据点","存粮","建议","日净粮","在途","预计断粮"][j],[167,249,318,389,460,548][j],271,16,C.GOLD,1)
	var sites=low.duplicate()
	for i in w.s.owners.size():
		if s.owners[i]==s.player and i not in sites:
			sites.append(i)
	sites=ui.segment(sites,"stocks",8,at,260,201)
	for j in sites.size():
		var i=sites[j]
		var y=317+39*j
		var r=Rect2(120,y-18,481,36)
		var need=L.shortage(w,i)
		ui.box(r,Color("344c43") if i==at else (C.PANEL if r.has_point(ui.pointer) or j%2==0 else C.DEEP),C.GOLD if i==at else null)
		ui.bind_hit(r,destination.bind(w,i))
		if need:
			ui.box(Rect2(121,y-17,4,34),C.RED)
		ui.txt(SITES[i][0],167,y,17,C.PAPER,1)
		ui.txt(s.grain[i],249,y,17,C.PAPER,1)
		ui.txt(L.reserve(w,i),318,y,17,C.DIM,1)
		var inbound=L.incoming(w,i)
		ui.txt("+%d"%inbound if inbound else "—",460,y,16,C.JADE if inbound else C.DIM,1)
		var plan=R.forecast(w,i)
		ui.txt("%+d"%plan.net,389,y,17,ui.DANGER if plan.net<0 else C.JADE,1)
		var status="第%d日"%plan.day if plan.day else ("自给" if plan.net>=0 else "30日+")
		if plan.debt: status="已断粮"
		ui.txt(status,548,y,16,ui.DANGER if plan.debt else (C.GOLD if plan.day else C.DIM),1)
	var y=344+sites.size()*39
	var supply=R.forecast(w,at)
	var produced=w.income(at)[0]
	var cost=R.upkeep(s.men[at])
	ui.rule(121,y,480)
	ui.label(SITES[at][0]+"  ·  驻军 %d"%s.men[at],121,y+38,21,C.PAPER)
	ui.txt("每日净粮  %+d"%supply.net,597,y+38,18,ui.DANGER if supply.net<0 else C.JADE,2)
	if sites.size()<=6:
		for k in 2:
			var row=y+82+40*k
			var value=[produced,cost][k]
			ui.txt(["产粮","军需"][k],122,row,17,C.DIM)
			ui.box(Rect2(189,row-6,325,12),C.PANEL)
			ui.box(Rect2(189,row-6,325.0*value/maxi(produced,cost),12),ui.DANGER if k else C.JADE)
			ui.txt(value,596,row,18,C.PAPER,2)
		y+=82
	else:
		ui.txt("日产 %d    驻军消耗 %d"%[produced,cost],122,y+68,17,C.DIM)
		y+=14
	var note="午夜先收粮，再按每 10 人 1 粮发放，余数进一。"
	if supply.debt:
		note="今日缺 %d 粮，守军战力降低 25%%，补齐即恢复。"%supply.debt
	elif supply.day:
		note="预计第 %d 日午夜断粮。"%supply.day
	ui.txt(note,121,mini(y+87,795),17,ui.DANGER if supply.debt or supply.day else C.GOLD)
	if sites.size()<=4 and origin>=0:
		var path=L.route(w,origin,at)
		var delivery=R.forecast(w,at,L.ESCORT if escort else 0,amount,w.routes.express(path) if escort else w.routes.convoy_time(path))
		ui.rule(121,697,480)
		ui.txt("本批抵达后",121,732,17,C.GOLD)
		ui.txt(R.summary(delivery),598,732,16,ui.DANGER if delivery.debt else C.JADE,2)
	if sites.size()<=6:
		ui.txt("推算 30 日，计入人口增长和在建农田，不含在途粮。",121,778,16,C.DIM)

func shipment(ui,w):
	var s=w.s
	var list=sources(w)
	ui.label("粮道",674,219,24,C.PAPER)
	ui.txt("护粮船    /    40 名驻军随船入港，无需武将" if escort else "独立运输    /    不占用武将与驻军",1316,219,16,C.DIM,2)
	if origin<0:
		ui.txt("没有其他相连的己方据点",993,417,20,C.DIM,1)
		return
	var path=L.route(w,origin,at)
	var ticks=w.routes.express(path) if escort else w.routes.convoy_time(path)
	var price=L.fee(w,path)
	ui.box(Rect2(674,261,642,147),C.DEEP,C.EDGE)
	ui.btn(Rect2(688,293,44,56),"‹",cycle.bind(w,-1),0,list.size()>1)
	ui.btn(Rect2(884,293,44,56),"›",cycle.bind(w,1),0,list.size()>1)
	ui.txt("发粮地",808,286,15,C.GOLD,1)
	ui.label(SITES[origin][0],808,326,27,C.PAPER,1)
	ui.txt("存粮 %d"%s.grain[origin],808,373,17,C.DIM,1)
	ui.label(SITES[at][0],1210,325,27,C.PAPER,1)
	ui.txt("收粮地",1210,286,15,C.GOLD,1)
	ui.txt("存粮 %d"%s.grain[at],1210,373,17,C.DIM,1)
	ui.txt(w.routes.mode(path),1035,294,16,C.GOLD,1)
	ui.line(951,333,1114,333,C.GOLD,2)
	ui.diamond(952,333,4,C.GOLD)
	ui.poly([Vector2(1106,326),Vector2(1121,333),Vector2(1106,340)],C.GOLD)
	ui.txt("%.1f 小时"%(ticks/10.0),1035,372,17,C.JADE,1)
	var names=[]
	for i in path:
		names.append(SITES[i][0])
	ui.txt(" → ".join(names),675,443,16 if path.size()<7 else 14,C.PAPER)
	ui.txt("预计抵达   "+w.date_text(ticks),675,487,18,C.JADE)
	ui.txt("运费 %d 钱   /   现有 %d 钱"%[price,s.money[origin]],1314,487,17,C.GOLD,2)
	ui.rule(675,522,640)
	ui.label("发粮",674,571,22,C.PAPER)
	ui.btn(Rect2(764,546,58,50),"−",set_amount.bind(w,amount-10),0,amount>10)
	ui.txt(amount,880,571,24,C.PAPER,1)
	ui.btn(Rect2(938,546,58,50),"+",set_amount.bind(w,amount+10),0,amount+10<=mini(s.grain[origin],L.LIMIT))
	for j in 3:
		ui.btn(Rect2(1018+j*102,546,92,50),["20","50","最多"][j],set_amount.bind(w,[20,50,100][j]),0,s.grain[origin]>=[20,50,10][j],"",17)
	var extra=w.supply(path,L.ESCORT,true) if escort else 0
	if L.can_escort(w.routes,path):
		ui.btn(Rect2(1050,420,264,43),"护航 40 人 · 另耗 %d 粮  ✓"%extra if escort else "加派 40 人护航",func():escort=not escort,2 if escort else 0,true,"",16)
	var remain=s.grain[origin]-amount-extra
	var line=L.reserve(w,origin)
	ui.txt("发出后余粮 %d    /    建议留粮 %d"%[maxi(0,remain),line],675,633,17,ui.DANGER if remain<line else C.PAPER)
	var after=R.forecast(w,at,L.ESCORT if escort else 0,amount,ticks)
	var result="到站仍缺 %d 粮"%after.debt if after.debt else "预计到站存粮 %d"%after.stock
	ui.txt(result,1314,633,17,ui.DANGER if after.debt else C.JADE,2)
	var hint="驿道可能遭轻骑截粮。需要护送时可改用随军运粮。" if w.routes.mode(path) in ["驿道","水陆联运"] else "水路不受轻骑拦截，沿途据点失守会被缴获。"
	var danger=ui.alerts.filter(func(a):return a.at==at)
	if danger:
		hint="首支敌军 %.1f 小时后抵达，若据点失守粮草将被缴获。"%(danger[0].eta/10.0)
	if escort:
		hint="护卫到港后编入驻军，港口失守则携粮返航。"
		if danger:
			hint+="早于敌军抵达。" if ticks<danger[0].eta else "赶不上首战。"
	var before=R.forecast(w,at)
	var unsafe=remain>=0 and R.forecast(w,origin,-L.ESCORT if escort else 0,-amount-extra).day==w.s.tick/w.DAY+2
	if unsafe:
		hint="发粮后%s将在午夜断粮，建议减少发粮量。"%SITES[origin][0]
	elif before.debt and w.s.tick%w.DAY+ticks<w.DAY:
		hint="到站先补今日口粮 %d，余粮入库。"%mini(amount,before.debt)
	elif before.day and not before.debt and w.s.tick+ticks>=(before.day-1)*w.DAY:
		hint="预计到站前断粮，可尝试急行增援并随军带粮。"
	var water=w.Navy.warning(w,path)
	if water and not unsafe:hint=water
	ui.txt(hint,675,682,16,ui.DANGER if water or danger or w.routes.mode(path) in ["驿道","水陆联运"] or unsafe else C.DIM)
	var reason=L.reason(w,s.player,origin,at,amount,escort)
	ui.btn(Rect2(675,721,640,56),reason if reason else ("护航并跟随" if escort else "发粮并跟随")+"    /    %d 粮"%amount,send.bind(ui),1,not reason)

func traffic(ui,w,list):
	ui.label("水陆在途",120,218,24,C.PAPER)
	if not list:
		ui.txt("暂无粮队或截粮骑兵",360,410,19,C.DIM,1)
		ui.txt("通过「调拨粮草」发出第一支粮队。",990,410,18,C.GOLD,1)
		return
	if list.size()>6:
		ui.btn(Rect2(363,195,97,43),"上页",flip.bind(w,page-1),0,page>0,"",16)
		ui.btn(Rect2(482,195,97,43),"下页",flip.bind(w,page+1),0,(page+1)*6<list.size(),"",16)
	var visible=list.slice(page*6,page*6+6)
	for j in visible.size():
		var o=visible[j]
		var y=264+83*j
		var r=Rect2(120,y,479,73)
		ui.box(r,Color("344c43") if selected==o.id else C.DEEP,C.GOLD if selected==o.id or r.has_point(ui.pointer) else C.EDGE)
		ui.bind_hit(r,inspect.bind(w,o))
		ui.box(Rect2(134,y+13,47,47),w.COLOR[o.side],C.GOLD)
		ui.label(w.SEAL[o.side],157,y+36,25,C.PAPER,1)
		ui.txt("%s → %s"%[SITES[o.path[o.leg]][0],SITES[o.path[o.leg+1]][0]],198,y+22,17,C.PAPER)
		ui.txt(L.freight_name(o)+"  %d 粮"%o.cargo if o.task=="convoy" else "截粮轻骑  %d 人"%o.men,198,y+52,16,C.GOLD)
		ui.txt("余 %.1f 小时"%(w.remaining(o)/10.0),578,y+37,17,C.JADE,2)
	ui.txt("点击队伍查看路线和可用军令。",121,779,16,C.DIM)
	var order=ui.current_order(selected)
	if order==null:
		return
	var b=order.path[order.leg+1]
	var eta=w.routes.leg_duration(order)-order.elapsed
	ui.label("%s军  ·  %s"%[w.LORD[order.side],L.freight_name(order) if order.task=="convoy" else "截粮轻骑"],674,218,25,C.PAPER)
	ui.btn(Rect2(1130,195,184,46),"跟随队伍",track.bind(ui,order.id),2,true,"",17)
	ui.box(Rect2(675,269,640,153),C.DEEP,C.EDGE)
	ui.txt("%s  →  %s"%[SITES[order.path[order.leg]][0],SITES[b][0]],695,307,21,C.PAPER)
	ui.txt("携粮 %d"%order.cargo,1290,307,18,C.GOLD,2)
	ui.line(697,346,1290,346,C.PANEL,5)
	ui.diamond(697+593*w.progress(order),346,7,C.GOLD)
	ui.txt("下一站    "+w.date_text(eta),695,384,17,C.DIM)
	ui.txt("余 %.1f 小时"%(eta/10.0),1290,384,17,C.JADE,2)
	if order.get("escort",false):
		ui.label("护粮船返航" if order.leg else "护粮入港",674,479,23,C.PAPER)
		ui.txt("40 名护卫随船返航，归队后粮草入库。" if order.leg else "40 名护卫到港后编入守军，若港口失守则携粮返航。",675,548,17,C.GOLD)
		return
	ui.label("驿道截粮",674,479,23,C.PAPER)
	var choices=L.options(w,w.s.player,order)
	if choices:
		ui.txt("选择出发地，派 30 骑在%s外截粮，耗粮 8。"%SITES[b][0],675,537,18,C.GOLD)
		for k in choices.size():
			var i=choices[k].at
			ui.btn(Rect2(675+215*k,582,202,53),"%s  驻军 %d"%[SITES[i][0],w.s.men[i]],func():rider=i,2 if rider==i else 0,true,"",16)
		ui.txt("截粮成功后原路返回，归营时缴获入库。",675,681,17,C.DIM)
		ui.btn(Rect2(675,721,640,56),"从%s派骑截粮"%SITES[rider][0],launch.bind(ui),1)
		return
	var hint="无可及时抵达的轻骑，需相邻驿道、至少 40 人和 8 粮。"
	if order.task=="raid":
		hint="轻骑正在返程，归营后兵粮入库。" if order.leg else "轻骑正在赶往截粮点，无需再下令。"
	elif L.raid_for(w,order.id)!=null:
		hint="已有敌对轻骑出动，准备在%s外截粮。"%SITES[b][0]
	elif order.has("recipient"):
		hint="援粮送往%s军。盟约结束或收粮地易主时撤回。"%w.SEAL[order.recipient]
	elif not w.hostile(order.side,w.s.player) and order.side!=w.s.player:
		hint="双方有约，不能截取对方粮草。"
	elif order.side==w.s.player:
		hint="己方粮队正在运输，沿途据点失守时粮草会被缴获。"
	elif w.routes.afloat(order.path[order.leg],b):
		hint="粮船正在水路航行，轻骑无法拦截。"
	ui.txt(hint,675,548,17,C.GOLD)
