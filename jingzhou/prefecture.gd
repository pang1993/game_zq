extends RefCounted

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
	tab=0
	select(u,i)

func select(u,i):
	at=i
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
	message=""

func execute(u,action,k=0):
	var w=u.war
	var s=w.s
	var ok=false
	match action:
		"赈济":ok=E.aid(w,at,s.player)
		"改营":ok=E.invest(w,at,k,s.player)
		"开工":ok=w.build(at,k,s.player)
		"任命":ok=w.appoint(at,k,s.player)
		"施政":ok=E.configure(w,at,s.player,draft.mode,draft.budget,draft.cash,draft.stock)
	if ok:
		next={}
		message=action+"完成"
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
	u.txt(w.LORD[s.player]+"军     /     "+w.date_text(),360,100,19,C.PAPER)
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
	all=u.segment(all,"economy",9,at,397,780)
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
	if all.size()<=5:forecast(u,w)
	u.txt("民心低于 60 时税收与人口增长放缓",106,801,16,C.DIM)
	u.line(580,177,580,820)
	summary(u,w)
	for k in 3:
		u.btn(Rect2(611+243*k,413,231,47),["地方产业","委任方针","收支簿"][k],change.bind(k),2 if k==tab else 0)
	match tab:
		0:industry(u,w)
		1:policy(u,w)
		2:reports(u,w)
	u.rule(611,767,717)
	var hint=["每地经营一项产业，随设施升级。改营每日一次，原加成停止。","委任每日最多办一件事。按「施政」保存本地设置。","记录最近五次午夜结算，净粮未扣除委任支出。"][tab]
	if all.size()>5 and tab==1 and message.begins_with("尚未保存"):message=""
	if all.size()>5:
		hint="午夜预估   %s   耗 %d 钱 %d 粮   余 %d 钱 %d 粮"%[next.action,next.cost,next.food,next.money,next.grain]
	u.txt(message if message else hint,611,801,17,C.JADE if message else C.DIM)

func forecast(u,w):
	var d=draft if tab==1 else w.s.economy[at]
	u.rule(106,520,447)
	u.label("午夜预估",106,552,21,C.GOLD)
	u.txt(w.SITES[at][0]+"   /   "+E.MODES[d.mode],552,552,17,C.PAPER,2)
	u.txt("税收 +%d      净粮 %+d      民心 %d"%[next.tax,next.net,next.trust],106,600,17,C.PAPER)
	u.box(Rect2(106,629,447,48),C.PANEL)
	u.txt(next.action,120,653,17,C.JADE)
	u.txt("耗 %d 钱  %d 粮"%[next.cost,next.food],538,653,16,C.GOLD,2)
	u.txt("结余   %d 钱      %d 粮"%[next.money,next.grain],106,710,18,C.PAPER)
	u.txt("按当前部署估算，未计在途军粮与战事。",106,746,16,C.DIM)

func summary(u,w):
	var s=w.s
	var d=s.economy[at]
	var rect=Rect2(611,181,317,205)
	u.draw_texture_rect_region(u.view.get_texture(),rect,Rect2(270,159,900,582))
	u.box(rect,Color.TRANSPARENT,C.EDGE,2)
	u.box(Rect2(611,339,317,47),Color(C.INK,.88))
	u.label(w.SITES[at][0],628,362,22,C.PAPER)
	u.txt(E.name_at(at,d.sector) if d.sector else "尚未专营",910,362,17,C.GOLD,2)
	var change_pop=next.delta
	u.label("民心  %d"%d.trust,955,200,23,C.GOLD)
	u.box(Rect2(1095,195,231,9),C.PANEL)
	u.box(Rect2(1095,195,2.31*d.trust,9),C.JADE if d.trust>=60 else u.DANGER)
	u.txt("人口  %d    自然增减 %+d"%[s.people[at],change_pop],955,248,18,C.PAPER)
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
	var target=E.name_at(at,draft.mode)
	u.txt("只接受手动命令" if not draft.mode else "优先发展"+target+("，驻军不足 360 时募兵" if draft.mode==3 else "，再补齐农商设施"),611,723,17,C.DIM)
	u.btn(Rect2(1119,697,208,52),"施政   ·   "+w.SITES[at][0],execute.bind(u,"施政"),1)

func reports(u,w):
	var list=w.s.economy[at].report
	if not list:u.txt("尚未到首次午夜结算。",611,521,19,C.DIM)
	for j in list.size():
		u.box(Rect2(611,480+j*55,717,47),C.DEEP if j%2==0 else C.PANEL)
		u.txt(list[j],627,504+j*55,17,C.PAPER)
