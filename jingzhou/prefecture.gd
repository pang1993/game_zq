extends RefCounted

const P=preload("res://jingzhou/province.gd")
const TABS=["产业","委任","收支","四时","工坊","商路"]
var cargo=0
var page=0
var book=0
const C=preload("res://canvas.gd")
const E=preload("res://jingzhou/economy.gd")
const R=preload("res://jingzhou/rations.gd")
var at=0
var tab=0
var previous=""
var message=""
var camera={}
var draft={}
var next={}

func open(u):
	var w=u.war
	var i=u.council.at if u.panel=="city" else u.chosen_site
	if i<0 or w.s.owners[i]!=w.s.player:i=w.s.owners.find(w.s.player)
	if i<0:
		u.notice("暂无己方据点")
		return
	previous=u.panel
	u.panel="prefecture"
	u.pins=true
	u.dragging=0
	u.view.stop()
	camera={}
	for key in ["eye","pitch","distance","yaw","show_routes"]:camera[key]=u.view.get(key)
	tab=3
	select(u,i)

func select(u,i):
	at=i
	page=0
	cargo=0
	message=""
	draft=u.war.s.economy[i].duplicate(true)
	next={}
	u.view.show_routes=false
	u.view.eye=u.view.region.centers[i]
	u.view.distance=[20.,14.,14.][E.kind(i)]
	u.view.yaw=.38
	u.view.pitch=deg_to_rad(33)
	u.view.update_lens()

func close(u):
	for key in camera:u.view.set(key,camera[key])
	u.view.update_lens()
	u.panel=previous
	if previous=="city":u.council.select_city(u,at)

func change(k):
	next={}
	tab=k
	page=0
	message=""

func execute(u,action,k=0):
	var w=u.war
	var s=w.s
	var ok=false
	match action:
		"季策":ok=P.set_duty(w,at,s.player,k)
		"工务":ok=P.work(w,at,s.player,k)
		"发运":ok=P.send(w,at,k,s.player,cargo)
		"接管":
			var d=s.economy[at]
			ok=E.configure(w,at,s.player,0,d.budget,d.cash,d.stock)
			draft=d.duplicate(true)
		"赈济":ok=E.aid(w,at,s.player)
		"改营":ok=E.invest(w,at,k,s.player)
		"开工":ok=w.build(at,k,s.player)
		"任命":ok=w.appoint(at,k,s.player)
		"施政":ok=E.configure(w,at,s.player,draft.mode,draft.budget,draft.cash,draft.stock)
	if ok:
		next={}
		message=action+"完成"
		if action=="季策":message="本季起以「"+P.DUTIES[k]+"」为先，沿用至下次更改。"
		if action=="接管":message="已亲理，委任停止支出。已发商队仍将抵达。"
		if action=="发运":message="已派商队前往"+w.SITES[k][0]+"。途中失地或遭封锁会损失货物。"
		if action=="工务":
			u.paint_flags()
			message=s.province[at].records.front()
		if action=="改营":
			u.paint_flags()
			message="已开办"+E.name_at(at,k)+"，原产业加成停止。"
		if action=="改营" and s.economy[at].mode not in [0,k]:message+="委任方针可能再次改营。"
		if action=="施政":message="已改为"+E.MODES[draft.mode]+("，下次午夜执行。" if draft.mode else "，停止自动支出。")
	else:message="当前无法执行"

func draw(u):
	var w=u.war
	var s=w.s
	var all=range(s.owners.size()).filter(func(i):return s.owners[i]==s.player)
	u.curtain(Rect2(66,45,1308,810))
	u.label("州 郡 政 务",106,100,32)
	u.txt(w.LORD[s.player]+"军    /    "+P.SEASONS[P.cycle(w)%4]+"季    "+w.date_text(),360,100,19,C.PAPER)
	var totals=[0,0,0]
	for i in all:
		totals[0]+=w.income(i)[1]
		totals[1]+=R.net(w,i)
		totals[2]+=int(s.economy[i].mode!=0)
	u.txt("日税  +%d      净粮  %+d      委任  %d 处"%totals,1145,100,19,C.JADE,2)
	u.btn(Rect2(1174,77,154,46),"返回   Esc",u.back)
	u.rule(106,149,1222)
	for k in 5:
		u.txt(["辖地","民心","净粮","税收","治策"][k],[160,250,325,405,500][k],188,17,C.DIM,1)
	all=u.segment(all,"economy",7,at,397,780)
	for j in all.size():
		var i=all[j]
		var d=s.economy[i]
		var y=213+61*j
		var rect=Rect2(106,y,447,55)
		u.box(rect,Color("304b40") if i==at else (C.PANEL if rect.has_point(u.pointer) else C.DEEP),C.GOLD if i==at else Color(C.EDGE,.42))
		u.bind_hit(rect,select.bind(u,i))
		u.label(w.SITES[i][0],160,y+27,20,C.PAPER,1)
		u.txt(d.trust,250,y+27,18,u.DANGER if d.trust<60 else C.GOLD,1)
		var net=R.net(w,i)
		u.txt("断粮" if s.unfed[i] else "%+d"%net,325,y+27,17,u.DANGER if net<0 or s.unfed[i] else C.JADE,1)
		u.txt("+%d"%w.income(i)[1],405,y+27,17,C.PAPER,1)
		var halted=d.mode and E.pause_reason(w,i)!=""
		u.txt("暂停" if halted else E.MODES[d.mode],500,y+27,17,u.DANGER if halted else C.DIM,1)
	if not next:next=w.outlook(at,draft if tab==1 else s.economy[at])
	if all.size()<=5:
		forecast(u,w)
	else:
		u.box(Rect2(106,650,447,109),C.PANEL,C.EDGE)
		u.label("午夜预估",122,675,19,C.GOLD)
		u.txt(w.SITES[at][0]+"   ·   "+next.action,538,675,16,C.JADE,2)
		u.txt("支出   %d 钱    %d 粮"%[next.cost,next.food],122,706,16,C.PAPER)
		u.txt("结余   %d 钱    %d 粮"%[next.money,next.grain],122,735,16,C.PAPER)
		if next.extra_money or next.extra_food:
			u.txt("另入  %d 钱  %d 粮"%[next.extra_money,next.extra_food],538,705,15,C.GOLD,2)
	u.txt("民心低于 60 时税收与人口增长放缓",106,801,16,C.DIM)
	u.line(580,177,580,820)
	summary(u,w)
	var order=[3,0,4,1,5,2]
	for j in order.size():
		var k=order[j]
		u.btn(Rect2(611+120*j,413,114,47),TABS[k],change.bind(k),2 if k==tab else 0)
	match tab:
		0:industry(u,w)
		1:policy(u,w)
		2:reports(u,w)
		3:season(u,w)
		4:workshop(u,w)
		5:market(u,w)
	u.rule(611,767,717)
	var hint=["每地经营一项产业，随设施升级。改营每日一次，原加成停止。","委任每日最多办一件事。按「施政」保存本地设置。","净粮未扣委任支出。季收与商队到账另记在地方簿。",
		"每三日结季一次。低治安减产，低于 45 或民心不足 50 时百姓可能外迁。",
		"工坊每日扩建或生产一次。每次生产另耗特产一批，二级可产两批。",
		"每日可发一队。途中失地、遭封锁将损失货物。军需送至友城自用。"][tab]
	u.txt(message if message else hint,611,801,17,C.JADE if message else C.DIM)

func forecast(u,w):
	var d=draft if tab==1 else w.s.economy[at]
	u.rule(106,520,447)
	u.label("午夜预估",106,552,21,C.GOLD)
	u.txt(w.SITES[at][0]+"   /   "+E.MODES[d.mode],552,552,17,C.PAPER,2)
	u.txt("日税 +%d      日净粮 %+d      民心 %d"%[next.tax,next.net,next.trust],106,600,17,C.PAPER)
	u.box(Rect2(106,629,447,48),C.PANEL)
	u.txt(next.action,120,653,17,C.JADE)
	u.txt("耗 %d 钱  %d 粮"%[next.cost,next.food],538,653,16,C.GOLD,2)
	u.txt("结余   %d 钱      %d 粮"%[next.money,next.grain],106,710,18,C.PAPER)
	var line="未计在途军粮、战事与后续命令。"
	if next.extra_money or next.extra_food:
		line="另含商款与季收   钱 +%d    粮 +%d"%[next.extra_money,next.extra_food]
	u.txt(line,106,746,16,C.DIM)

func summary(u,w):
	var s=w.s
	var d=s.economy[at]
	var rect=Rect2(611,181,317,205)
	u.draw_texture_rect_region(u.view.get_texture(),rect,Rect2(270,159,900,582))
	u.box(rect,Color.TRANSPARENT,C.EDGE,2)
	u.box(Rect2(611,339,317,47),Color(C.INK,.88))
	u.label(w.SITES[at][0],628,362,22,C.PAPER)
	u.txt(E.name_at(at,d.sector) if d.sector else "尚未专营",910,362,17,C.GOLD,2)
	var security=s.province[at].order
	u.box(Rect2(618,188,96,36),Color(C.INK,.9))
	u.label("民心  %d"%d.trust,955,200,23,C.GOLD)
	u.txt("治安 %d"%security,628,206,17,C.PAPER if security>=45 else u.DANGER)
	u.box(Rect2(1095,195,231,9),C.PANEL)
	u.box(Rect2(1095,195,2.31*d.trust,9),C.JADE if d.trust>=60 else u.DANGER)
	u.txt("人口  %d    预计增减 %+d"%[s.people[at],next.people-s.people[at]],955,248,18,C.PAPER)
	u.txt("府钱  %d       存粮  %d"%[s.money[at],s.grain[at]],955,288,18,C.PAPER)
	var why=E.aid_reason(w,at)
	u.btn(Rect2(955,331,372,55),why if why else "赈济   20 钱  10 粮    民心 +%d"%mini(12,100-d.trust),execute.bind(u,"赈济"),0,not why,"",18)

func industry(u,w):
	for k in range(1,4):
		var base=E.base(at,k)
		var y=482+92*(k-1)
		var tier=E.level(w.s,at,k)
		var name=w.catalog(at)[base].name
		var active=w.s.economy[at].sector==k
		u.box(Rect2(611,y,717,80),C.PANEL if active else C.DEEP,C.JADE if active else Color(C.EDGE,.5))
		u.label(E.name_at(at,k),630,y+27,21,C.GOLD)
		u.txt("%s %d 级"%[name,tier],630,y+57,16,C.DIM)
		u.txt(E.benefit(at,k,maxi(1,tier)),790,y+27,18,C.JADE)
		var why=E.reason(w,at,k)
		var note="开办费  %d 钱"%E.OPEN if not active else "已计入本地收益"
		var action="改营"
		if not tier:
			var cost=w.Works.quote(w.facility(at),base)
			note="开工  %d 钱  %d 粮"%[cost.money,cost.grain]
			action="开工"
			why=w.build_reason(at,base,w.s.player)
			if w.facility(at).kind==base:
				why="营建中"
				note="余 %.1f 小时"%((w.facility(at).due-w.s.tick)/10.)
		u.txt(note,790,y+57,16,C.DIM)
		var text=("改营" if w.s.economy[at].sector else "开办") if tier else "建"+name
		u.btn(Rect2(1118,y+15,190,50),why if why else text,execute.bind(u,action,k if tier else base),2 if tier else 0,not why,"",17)

func edit(key,value):
	next={}
	draft[key]=value
	message="尚未保存，按施政生效。"

func policy(u,w):
	var h=E.manager(w,at)
	var title="太守" if at in w.s.cities else "主事驻将"
	var reason=E.pause_reason(w,at)
	u.txt(title+"  "+(w.HERO[h].name if h>=0 else "空缺"),611,498,19,C.GOLD)
	if h<0 and at in w.s.cities and w.officers(at):
		var list=w.officers(at)
		list.sort_custom(func(a,b):return w.Careers.stat(w,a,"politics")>w.Careers.stat(w,b,"politics"))
		u.btn(Rect2(1081,477,246,41),"任命"+w.HERO[list[0]].name+"为太守",execute.bind(u,"任命",list[0]),0,not w.appoint_reason(at,list[0],w.s.player),"",17)
	else:
		u.txt("暂停 · "+reason if reason else "午夜执行    优先赈济低民心据点",1328,498,16,u.DANGER if reason else C.DIM,2)
	for k in 4:
		u.btn(Rect2(611+182*k,533,170,45),E.MODES[k],edit.bind("mode",k),2 if k==draft.mode else 0)
	for k in 3:
		var key=["budget","cash","stock"][k]
		var choices=E.BUDGETS if k==0 else E.FLOORS
		var pos=choices.find(draft[key])
		var x=611+244*k
		u.txt(["日支出上限 · 钱","至少留钱","至少留粮"][k],x+109,610,16,C.DIM,1)
		u.btn(Rect2(x,633,56,43),"−",edit.bind(key,choices[maxi(0,pos-1)]),0,pos>0)
		u.txt(draft[key],x+109,655,21,C.PAPER,1)
		u.btn(Rect2(x+162,633,56,43),"+",edit.bind(key,choices[mini(choices.size()-1,pos+1)]),0,pos+1<choices.size())
	var plans=["只接受手动命令","先发展农田，再补商市","开办后择优售货，缺货补建","驻军不足 360 先募兵，再备军需"]
	u.txt(plans[draft.mode],611,723,16,C.DIM)
	if w.s.economy[at].mode:u.btn(Rect2(941,697,158,52),"立即接管",execute.bind(u,"接管"),0,true,"停止自动支出",17)
	u.btn(Rect2(1119,697,208,52),"施政   ·   "+w.SITES[at][0],execute.bind(u,"施政"),1)

func reports(u,w):
	for k in 2:
		u.btn(Rect2(611+185*k,479,175,39),["每日收支","地方簿"][k],func():book=k;page=0,2 if book==k else 0,true,"",17)
	var list=w.s.economy[at].report if not book else w.s.province[at].records
	if not list:u.txt("暂无记录",611,568,19,C.DIM)
	page_buttons(u,list.size(),5,479)
	for j in mini(5,list.size()-page*5):
		u.box(Rect2(611,529+j*46,717,42),C.DEEP if j%2==0 else C.PANEL)
		u.txt(list[page*5+j],627,550+j*46,16,C.PAPER)

func page_buttons(u,n,per,y):
	var last=maxi(0,(n-1)/per)
	page=mini(page,last)
	if last:
		u.btn(Rect2(1131,y,48,39),"‹",func():page-=1,0,page>0)
		u.txt("%d / %d"%[page+1,last+1],1228,y+19,16,C.DIM,1)
		u.btn(Rect2(1278,y,48,39),"›",func():page+=1,0,page<last)

func season(u,w):
	var p=w.s.province[at]
	var q=P.cycle(w)
	var f=w.facility(at)
	var due=(q+1)*P.DAYS
	var r=P.estimate(w,at,q)
	u.box(Rect2(611,481,316,132),C.PANEL,C.EDGE)
	u.label("%s季  ·  %s"%[P.SEASONS[q%4],P.SKY[r.sky]],627,509,22,C.GOLD if r.sky<2 else u.DANGER)
	u.txt("第 %d 日入库"%(due+1),913,509,16,C.PAPER,2)
	u.txt("按现状   粮 +%d    钱 +%d    %s +%d"%[r.food,r.cash,P.SPECIAL[at],r.goods],627,549,16,C.JADE)
	u.txt("季末治安 %d     民心 %d"%[r.order,r.trust],627,586,17,C.PAPER)
	for k in 2:
		var y=481+k*70
		var name=w.catalog(at)[k].name
		var why=w.build_reason(at,k,w.s.player)
		var level=f.levels[k]
		var cost=w.Works.quote(f,k)
		u.txt("%s  %d 级"%[name,level],951,y+15,18,C.GOLD)
		u.txt(["增粮","增税"][k]+"   每级 +%d / 日"%w.catalog(at)[k].gain,951,y+45,15,C.DIM)
		var text="建设  %d 钱  %d 粮"%[cost.money,cost.grain]
		if level==2:text="已至最高级"
		elif f.kind==k:text="在建  余 %.1f 小时"%((f.due-w.s.tick)/10.)
		elif f.kind>=0:text="其他工程在建"
		u.btn(Rect2(1118,y+4,208,52),text,execute.bind(u,"开工",k),0,not why,why,16)
	for k in 3:
		var title=P.DUTIES[k]+"  ·  "+["多收粮","多钱货","保治安"][k]
		u.btn(Rect2(611+241*k,633,232,48),title,execute.bind(u,"季策",k),2 if p.duty==k else 0,true,["季粮基数加 6，受天气和治安影响","钱粮取舍，增钱货，治安额外减 6","治安额外加 18，民心加 4"][k],17)
	var t=P.quote(w,at,0)
	u.txt("治安  %d → %d"%[p.order,mini(100,p.order+20)],611,726,19,C.GOLD)
	u.txt("巡防可提高税粮与商价",796,726,16,C.DIM)
	u.btn(Rect2(1072,701,254,50),t.why if t.why else "巡防    12 钱  4 粮",execute.bind(u,"工务",0),0,not t.why,"",17)

func workshop(u,w):
	var p=w.s.province[at]
	var build=P.quote(w,at,1)
	u.label("工坊  %d 级"%p.shop,612,508,23,C.GOLD)
	u.txt("本地特产   %s   %d / 9"%[P.SPECIAL[at],p.bins[0]],824,509,18,C.PAPER)
	var cost=("扩建" if p.shop else "建造")+"  %d 钱  %d 粮"%[build.cost,build.food]
	u.btn(Rect2(1081,483,245,48),build.why if build.why else cost,execute.bind(u,"工务",1),0,not build.why,"",17)
	for k in range(1,4):
		var y=547+(k-1)*71
		var t=P.quote(w,at,k+1)
		u.box(Rect2(611,y,716,63),C.PANEL if k%2 else C.DEEP)
		u.label(P.GOODS[k]+"   %d / 9"%p.bins[k],629,y+32,19,C.GOLD)
		u.txt(["征兵自动抵 12 钱","出征全队少增 6 疲劳","造船自动抵 16 钱"][k-1],795,y+19,17,C.PAPER)
		u.txt("每次用  %d 钱   %d 粮   %s 1"%[t.cost,t.food,P.SPECIAL[at]],795,y+46,15,C.DIM)
		u.btn(Rect2(1118,y+9,190,45),t.why if t.why else "生产  +%d"%t.n,execute.bind(u,"工务",k+1),2,not t.why,"",17)

func choose_cargo(k):
	cargo=k
	message=""

func market(u,w):
	var p=w.s.province[at]
	for k in 4:
		var title=("售"+P.SPECIAL[at] if not k else "运"+P.GOODS[k])+"   ×%d"%p.bins[k]
		u.btn(Rect2(611+181*k,479,171,45),title,choose_cargo.bind(k),2 if cargo==k else 0,true,"每次发货一批",17)
	var sites=w.routes.links[at].filter(func(i):return w.s.owners[i]==w.s.player)
	var text="限相邻自辖地。市场与治安影响商价，每季调价。"
	if not sites:text="暂无相邻自辖地，占领邻地后可通商。"
	if p.trip:
		var t=p.trip
		text="%s运往%s   余 %.1f 小时"%[P.GOODS[t.kind],w.SITES[t.to][0],(t.due-w.s.tick)/10.]
		if not t.kind:text+="   到账 %d 钱"%t.price
	u.txt(text,611,556,17,C.GOLD)
	page_buttons(u,sites.size(),3,536)
	for j in mini(3,sites.size()-3*page):
		var b=sites[page*3+j]
		var t=P.offer(w,at,b,cargo)
		var y=585+59*j
		u.box(Rect2(611,y,716,52),C.PANEL if j%2==0 else C.DEEP)
		u.label(w.SITES[b][0],627,y+26,19,C.PAPER)
		u.txt(("水路" if w.routes.afloat(at,b) else "陆路")+"  %.1f 时    %d 钱  2 粮"%[t.ticks/10.,t.cost],727,y+26,16,C.DIM)
		u.txt("净收 %+d 钱"%(t.price-t.cost) if not cargo else "当地库存 %d"%w.s.province[b].bins[cargo],1014,y+26,17,C.JADE)
		u.btn(Rect2(1150,y+5,162,42),t.why if t.why else "发运一批",execute.bind(u,"发运",b),0,not t.why,"",16)
