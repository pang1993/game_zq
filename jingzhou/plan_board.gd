extends RefCounted

const P=preload("res://jingzhou/plans.gd")
const L=P.L
const C=preload("res://canvas.gd")
const SITES=P.SITES
var source=-1
var target=-1
var limits=[]
var rows=[]
var message=""
var blocked=""
var changed=false

func open(w,origin,destination):
	var active=P.alert(w.s)
	if active<0 and w.s.plans:
		active=origin if origin in w.s.plans else w.s.plans.keys().front()
	select(w,active if active>=0 else origin,destination)

func select(w,a,b=-1):
	source=a
	message=""
	rows=[]
	target=-1
	if a<0:
		return
	if a in w.s.plans:
		var p=w.s.plans[a]
		target=p.to
		limits=[p.goal,p.keep,p.cap]
	else:
		var choices=targets(w)
		if not choices:
			return
		target=b if b in choices else choices.front()
		limits=[suggest(w,target),mini(P.MAX_STOCK,ceili(L.reserve(w,a)/10.0)*10),40]
	refresh(w)

func suggest(w,i):
	return mini(P.MAX_STOCK,ceili((L.reserve(w,i)+2*P.R.upkeep(w.s.men[i]))/50.0)*50)

func targets(w):
	var list=[]
	if source>=0 and w.s.owners[source]==w.s.player:
		for b in w.s.owners.size():
			if L.route(w,source,b):
				list.append(b)
	return list

func cycle(w,delta):
	var choices=targets(w)
	var old=choices.find(target)
	target=choices[posmod(old+delta,choices.size())] if old>=0 else choices[0]
	limits[0]=suggest(w,target)
	refresh(w)

func adjust(w,i,delta):
	limits[i]+=delta
	refresh(w)

func refresh(w):
	message=""
	var p=w.s.plans.get(source,{})
	changed=not p or p.to!=target or limits!=[p.goal,p.keep,p.cap]
	blocked=P.blocked(w,source,target)
	rows=[] if blocked else P.preview(w,source,target,limits[0],limits[1],limits[2],changed or p.hold!="")

func start(w):
	var before=w.s.serial
	if P.configure(w,source,target,limits[0],limits[1],limits[2]):
		select(w,source)
		message="计划已启用，首批发出 %d 粮。"%w.s.armies.back().cargo if before<w.s.serial else "计划已启用，本次%s。"%P.offer(w,source,w.s.plans[source]).reason

func pause(w):
	P.halt(w,source)
	select(w,source)
	message="已暂停，已发出的粮队继续行进。"

func remove(w):
	P.cancel(w,source)
	select(w,source if w.s.owners[source]==w.s.player else w.s.owners.find(w.s.player))
	message="已取消计划，已发出的粮队继续行进。"

func draw(ui,w):
	var s=w.s
	ui.label("发粮据点",120,219,24,C.PAPER)
	ui.txt("已设 %d 条    /    每地一条"%s.plans.size(),599,219,16,C.GOLD,2)
	var sites=s.plans.keys()
	for i in w.s.owners.size():
		if s.owners[i]==s.player and i not in sites:
			sites.append(i)
	for j in 4:
		ui.txt(["发粮地","存粮","收粮地","计划状态"][j],[180,285,382,524][j],267,16,C.GOLD,1)
	sites=ui.segment(sites,"plans",6,source,260,201)
	for j in sites.size():
		var a=sites[j]
		var y=309+46*j
		var r=Rect2(120,y-21,481,42)
		var p=s.plans.get(a,{})
		var status="未设置"
		var color=C.DIM
		if p:
			status=p.hold if p.hold else ("运输中" if p.cart else "已启用")
			color=ui.DANGER if p.hold else C.JADE
		ui.box(r,Color("344c43") if a==source else (C.PANEL if r.has_point(ui.pointer) or j%2==0 else C.DEEP),C.GOLD if a==source else null)
		ui.bind_hit(r,select.bind(w,a))
		ui.txt(SITES[a][0],180,y,18,C.PAPER,1)
		ui.txt(s.grain[a] if s.owners[a]==s.player else "失守",285,y,17,C.PAPER,1)
		ui.txt(SITES[p.to][0] if p else "—",382,y,17,C.DIM,1)
		ui.txt(status,524,y,16,color,1)
	var top=316+46*maxi(3,sites.size())
	ui.rule(121,top,480)
	ui.txt("发粮地遇袭、粮道中断或被截时停运，需手动恢复。",121,top+36,16,C.DIM)
	ui.txt("暂停或取消后，已出发的粮队仍会继续行进。",121,top+69,16,C.DIM)
	if sites.size()<=5:
		ui.label("调度规则",121,top+140,21,C.PAPER)
		ui.txt("启用时立即检查，以后每天同一时刻复查。",121,top+178,17,C.GOLD)
		ui.txt("按十粮向上取整，保留后方最低库存和次日口粮。",121,top+213,16,C.DIM)
	if sites.size()<=4 and target>=0 and rows:
		var names=[]
		for i in L.route(w,source,target):
			names.append(SITES[i][0])
		var route=" → ".join(names)
		ui.txt("路线    "+route,121,top+104,16,C.JADE)
		var grains=0
		var cost=0
		for r in rows:
			grains+=r.amount
			if r.amount:
				cost+=L.fee(w,L.route(w,source,target))
		ui.box(Rect2(121,735,479,49),C.DEEP,C.EDGE)
		ui.txt("预计合计",138,760,17,C.GOLD)
		ui.txt("%d 粮    /    运费 %d 钱"%[grains,cost],582,760,18,C.JADE,2)
	if target<0:
		ui.txt("暂无连通的己方收粮地",990,413,20,C.DIM,1)
		return
	detail(ui,w)

func detail(ui,w):
	var s=w.s
	var p=s.plans.get(source,{})
	var choices=targets(w)
	var toggle=choices.size()>1 or (choices and target not in choices)
	ui.label(SITES[source][0]+"    →",675,220,24,C.PAPER)
	ui.btn(Rect2(806,197,44,46),"‹",cycle.bind(w,-1),0,toggle)
	ui.label(SITES[target][0],921,220,24,C.PAPER,1)
	ui.btn(Rect2(992,197,44,46),"›",cycle.bind(w,1),0,toggle)
	ui.txt("现存 %d    在途 %d"%[s.grain[target],L.incoming(w,target)] if target in choices else "粮道中断",1314,221,17,C.GOLD,2)
	for i in 3:
		var x=675+218*i
		var n=limits[i]
		var low=0 if i==1 else 10
		var high=L.LIMIT if i==2 else P.MAX_STOCK
		ui.box(Rect2(x,267,204,115),C.DEEP,C.EDGE)
		ui.txt(["前线目标库存","后方最低留粮","单批上限"][i],x+102,295,17,C.GOLD,1)
		ui.btn(Rect2(x+10,318,46,48),"−",adjust.bind(w,i,-10),0,n>low)
		ui.label(n,x+102,342,24,C.PAPER,1)
		ui.btn(Rect2(x+148,318,46,48),"+",adjust.bind(w,i,10),0,n<high)
	ui.label("三次调度预估",675,428,22,C.PAPER)
	var path=L.route(w,source,target)
	if path:
		ui.txt("%s  %.1f 小时    每批 %d 钱    余钱 %d"%[w.routes.mode(path),w.routes.convoy_time(path)/10.0,L.fee(w,path),s.money[source]],1314,429,16,C.GOLD,2)
	ui.rule(675,458,640)
	if blocked:
		ui.txt(blocked+"，暂不可启用。",995,531,20,ui.DANGER,1)
		var help="请改选收粮地，或取消冲突的计划。"
		if blocked==P.RAID: help="敌骑正赶往截粮点，请等这批粮队结算。"
		if blocked==P.ATTACK: help="先保卫发粮地，敌军退去后可恢复。"
		if blocked==P.CUT: help="请收复沿途据点，或重新选择相连的收粮地。"
		ui.txt(help,995,577,17,C.DIM,1)
	else:
		var columns=[756,912,1075,1242]
		for j in 4:
			ui.txt(["检查时刻","发粮","预计抵达","尚缺"][j],columns[j],485,16,C.DIM,1)
		for j in rows.size():
			var r=rows[j]
			var y=529+44*j
			ui.box(Rect2(675,y-20,640,40),C.PANEL if j%2==0 else C.DEEP)
			ui.txt(w.date_text(r.tick),columns[0],y,16,C.PAPER,1)
			ui.txt("%d 粮"%r.amount if r.amount else r.reason,columns[1],y,17,C.JADE if r.amount else C.DIM,1)
			ui.txt(w.date_text(r.eta) if r.amount else "—",columns[2],y,16,C.PAPER,1)
			ui.txt(r.gap,columns[3],y,17,ui.DANGER if r.gap else C.JADE,1)
	var hint="尚缺已扣除在途粮，预估不含战事与新军令。启用后立即检查。"
	if blocked:
		hint="停运期间不会继续扣除钱粮。" if p and p.hold else "尚未修改计划。"
	elif p and p.hold:
		hint=p.hold+"，以上按立即恢复预估。"
	if message:
		hint=message
	ui.txt(hint,675,677,17,C.JADE if message else C.GOLD)
	ui.btn(Rect2(675,722,150,55),"取消计划",remove.bind(w),0,not p.is_empty())
	ui.btn(Rect2(836,722,143,55),"暂停",pause.bind(w),0,p and not p.hold)
	var action="启用计划" if not p else ("保存并启用" if changed else ("恢复计划" if p.hold else "执行中"))
	ui.btn(Rect2(990,722,325,55),action,start.bind(w),2,not blocked and (changed or p.hold!=""))
