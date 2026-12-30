extends RefCounted

const War=preload("res://jingzhou/war.gd")
const Corps=War.Corps
const C=preload("res://canvas.gd")
const TROOPS=War.Battle.TROOPS
var units=[]
var draft=[]
var page=0
var slot=0
var selected=0
var changing=false

func reset():
	units=[]
	draft=[]

func open(ui):
	if ui.size_order==0:
		return
	ui.panel="formation"
	draft=units.duplicate(true) if units else [Corps.unit(ui.hero,ui.size_order,1)]
	slot=1 if draft.size()==1 and ui.size_order>=20 else 0
	page=0

func distribute(team,n):
	for k in team.size():
		team[k].men=n*3/100*10 if k else n
	for k in range(1,team.size()):
		team[k].men=maxi(10,team[k].men)
		team[0].men-=team[k].men

func resize(n):
	if units:
		distribute(units,n)

func choose(ui,h):
	var previous=draft.map(func(u):return u.hero).find(h)
	if previous>=0:
		if slot<draft.size():
			draft[previous].hero=draft[slot].hero
			draft[slot].hero=h
		else:
			slot=previous
	elif slot==draft.size():
		draft.append(Corps.unit(h,10,Corps.DEFAULT[slot]))
		distribute(draft,ui.size_order)
		if draft.size()<3 and ui.size_order>=30:
			slot=draft.size()
	else:
		draft[slot].hero=h

func remove(k):
	draft[0].men+=draft[k].men
	draft.remove_at(k)
	slot=mini(k,draft.size())

func transfer(k,n):
	draft[k].men+=n
	draft[0].men-=n

func confirm(ui,mixed=false):
	units=[] if mixed else draft.duplicate(true)
	ui.hero=draft[0].hero
	ui.order_page=ui.war.officers(ui.chosen_site).find(ui.hero)/4
	ui.panel="order"
	ui.clamp_march()

func draw(ui):
	var w=ui.war
	ui.curtain(Rect2(108,65,1224,770))
	ui.label("出 征 编 队",150,121,31,C.PAPER)
	ui.txt("%s   →   %s     /     共 %d 人"%[War.SITES[ui.chosen_site][0],War.SITES[ui.destination][0],ui.size_order],389,123,19,C.GOLD)
	ui.btn(Rect2(1081,98,210,46),"取消修改   Esc",ui.back,0,true,"",17)
	ui.rule(150,166,1140)
	var cap=War.Careers.limit(w,draft[0].hero,draft.size())
	ui.txt("点军职再选驻将，每将至少 10 人。切换兵种可发挥适性。",150,199,18,C.DIM)
	ui.txt("领兵上限  %d"%cap+("  ·  确认后减员" if cap<ui.size_order else ""),1290,199,18,C.GOLD,2)
	for k in 3:
		var x=150+386*k
		var rect=Rect2(x,232,368,232)
		var enabled=k<=draft.size() and ui.size_order>=10*(k+1)
		var color=C.GOLD if slot==k else C.EDGE
		ui.box(rect,Color("2a443d") if slot==k else C.DEEP,color,2)
		if enabled:
			ui.bind_hit(rect,func():slot=k)
		ui.label(Corps.ROLES[k],x+20,263,23,C.GOLD)
		ui.txt(["统领中军","南翼  ·  武力加成","北翼  ·  政治加成"][k],x+345,263,16,C.DIM,2)
		if k>=draft.size():
			ui.label("＋  任命"+Corps.ROLES[k] if enabled else ("须先任命副将" if k>draft.size() else "出征兵力不足"),x+184,352,21,C.PAPER if enabled else C.DIM,1)
			continue
		var u=draft[k]
		var officer=War.HERO[u.hero]
		ui.portrait(officer.portrait,x+19,293,89)
		ui.label(officer.name,x+126,316,24,C.PAPER)
		if k:
			ui.btn(Rect2(x+265,294,83,36),"卸下",remove.bind(k),0,true,"",16)
		ui.txt("武 %d    政 %d    疲劳 %d"%[War.Careers.stat(w,u.hero,"force"),War.Careers.stat(w,u.hero,"politics"),w.s.campaign.fatigue[u.hero]],x+126,349,16,C.DIM)
		var boost=War.Careers.affinity(u.hero,u.troop)
		ui.txt("擅长"+TROOPS[War.Careers.APT[u.hero]]+("   战力 +%d%%"%boost if boost else ""),x+126,378,16,C.JADE)
		ui.btn(Rect2(x+19,398,134,45),TROOPS[u.troop]+"   切换",func():u.troop=(u.troop+1)%TROOPS.size(),2,true,"",17)
		if k:
			ui.btn(Rect2(x+179,398,44,45),"−",transfer.bind(k,-10),0,u.men>10)
			ui.btn(Rect2(x+304,398,44,45),"+",transfer.bind(k,10),0,draft[0].men>10)
		ui.txt(str(u.men) if k else "本部  %d 人"%u.men,x+264,421,19,C.PAPER,1)
	var roster=w.officers(ui.chosen_site)
	ui.label("驻 将",150,509,23,C.PAPER)
	ui.txt("正在任命"+Corps.ROLES[slot]+"    /    选中已入队武将可互换军职",252,509,16,C.JADE)
	if roster.size()>6:
		ui.btn(Rect2(1092,489,90,40),"上页",func():page-=1,0,page>0,"",16)
		ui.btn(Rect2(1199,489,92,40),"下页",func():page+=1,0,roster.size()>(page+1)*6,"",16)
	var listed=roster.slice(page*6,page*6+6)
	for j in listed.size():
		var x=150+j*193
		var h=listed[j]
		var officer=War.HERO[h]
		var pos=draft.map(func(u):return u.hero).find(h)
		var rect=Rect2(x,548,176,92)
		ui.box(rect,C.PANEL,C.JADE if pos>=0 else C.EDGE)
		ui.bind_hit(rect,choose.bind(ui,h))
		ui.portrait(officer.portrait,x+9,558,72)
		ui.txt(officer.name,x+90,578,19,C.PAPER)
		ui.txt(Corps.ROLES[pos] if pos>=0 else ("太守" if w.governor(ui.chosen_site)==h else "待命"),x+90,611,16,C.GOLD)
	ui.rule(150,672,1140)
	ui.txt("枪盾拒骑，骑破刀盾，刀盾压弓，弓射枪阵。临战选中一路可发动该将的将技。",150,713,17,C.DIM)
	ui.label("军团战力   %d"%Corps.power(w,draft[0].hero,ui.size_order,draft),150,772,24,C.JADE)
	var harmony=w.Story.cohesion(w.s,draft)
	if harmony:ui.txt("将领协同  %+d%%"%harmony,638,772,19,C.JADE if harmony>0 else ui.DANGER,2)
	ui.btn(Rect2(681,740,268,58),"只带主将 · 混编",confirm.bind(ui,true),0)
	ui.btn(Rect2(965,740,325,58),"确认编队",confirm.bind(ui),1)

func columns(w):
	return w.s.armies.filter(func(o):return not o.has("task") and o.side==w.s.player and o.men>0)

func inspect_armies(ui,id=-1):
	ui.panel="armies"
	ui.pins=true
	ui.dragging=0
	selected=maxi(0,columns(ui.war).find_custom(func(o):return o.id==id))
	page=selected/5
	changing=false

func track(ui,id):
	ui.panel=""
	ui.following=-1
	ui.follow(id)

func combine(ui,a,b):
	if Corps.merge(ui.war,a,b):
		if ui.following==b.id:ui.following=a.id
		selected=columns(ui.war).find(a)
		page=selected/5

func change_route(ui,o,to):
	if Corps.redirect(ui.war,o,to):
		changing=false
		if ui.following==o.id:
			ui.follow_target=to

func withdraw(ui,o):
	if not Corps.withdraw(ui.war,o):return
	if ui.following==o.id:
		if o in ui.war.s.armies:ui.follow_target=o.path[-1]
		else:ui.reset_view()
	selected=maxi(0,mini(selected,columns(ui.war).size()-1))
	page=selected/5
	changing=false

func draw_armies(ui):
	var w=ui.war
	var all=columns(w)
	ui.curtain(Rect2(116,90,1208,720))
	ui.label("行 军 军 团",160,147,30,C.PAPER)
	ui.txt("在途 %d 支     /     "%all.size()+w.date_text(),420,148,18,C.GOLD)
	ui.btn(Rect2(847,124,198,46),"战区军令",ui.fronts.open.bind(ui),2,true,"",17)
	ui.btn(Rect2(1080,124,203,46),"返回地图   Esc",ui.back,0,true,"",17)
	ui.rule(160,193,1120)
	if not all:
		ui.label("暂无军团在途",720,406,29,C.PAPER,1)
		ui.txt("点击己方据点的「出征」，选择目的地后进入「编队」，可任命副将和军师。",720,469,19,C.DIM,1)
		ui.txt("选择「连续发令」可暂停时间，继续派出另一支军团。",720,511,19,C.DIM,1)
		return
	var o=all[selected]
	var group=all.slice(page*5,page*5+5)
	for j in group.size():
		var army=group[j]
		var pos=page*5+j
		var y=223+88*j
		var rect=Rect2(160,y,420,76)
		ui.box(rect,Color("2a443d") if selected==pos else C.DEEP,C.GOLD if selected==pos else C.EDGE)
		ui.bind_hit(rect,func():selected=pos;changing=false)
		ui.txt("%s军   ·   %d 人"%[War.HERO[army.hero].name,army.men],178,y+22,19,C.PAPER)
		ui.txt("余 %.1f 时"%(w.remaining(army)/10.0),559,y+22,16,C.GOLD,2)
		var dest=War.SITES[army.path[-1]][0]
		ui.txt("撤回  "+dest if army.get("returning",false) else "%s  →  %s"%[War.SITES[army.path[army.leg]][0],dest],178,y+53,16,C.DIM)
	if all.size()>5:
		ui.btn(Rect2(160,673,120,40),"上页",func():page-=1,0,page>0)
		ui.btn(Rect2(460,673,120,40),"下页",func():page+=1,0,all.size()>(page+1)*5)
	ui.label(War.HERO[o.hero].name+"军",633,254,26,C.PAPER)
	ui.txt("兵 %d     粮 %d     战力 %d"%[o.men,o.cargo,w.column_power(o)],1281,254,18,C.JADE,2)
	var choices=Corps.alternatives(w,o)
	var recall=Corps.withdrawal(w,o)
	if changing:
		ui.txt("可撤回上一处己方据点，途中可提前驻扎。已耗行粮不退。",632,329,17,C.DIM)
		for k in choices.size():
			var item=choices[k]
			var to=item.path[-1]
			var extra=item.extra
			var text=War.SITES[to][0]+("    补 %d 粮"%extra if extra else "    无需补粮")
			ui.btn(Rect2(633+k%2*334,375+k/2*70,312,54),text,change_route.bind(ui,o,to),2 if w.s.owners[to]==o.side else 1,w.s.grain[o.path[0]]>=extra,"",18)
		if choices.is_empty():
			draw_return_route(ui,o,recall)
		if recall:
			var when="%.1f 时"%(recall.ticks/10.) if recall.ticks else "立即驻扎"
			ui.btn(Rect2(633,705,312,58),"撤回%s    %s"%[War.SITES[recall.at][0],when],withdraw.bind(ui,o),1)
		ui.btn(Rect2(978,705,302,58),"保留原军令",func():changing=false,0)
		return
	var team=Corps.roster(o)
	for k in team.size():
		var u=team[k]
		var y=303+95*k
		ui.box(Rect2(630,y,650,82),C.PANEL)
		ui.portrait(War.HERO[u.hero].portrait,640,y+9,64)
		ui.txt(Corps.ROLES[k]+"   "+War.HERO[u.hero].name,722,y+41,20,C.PAPER)
		ui.txt("%s   %d 人    疲劳 %d"%[TROOPS[u.troop] if o.has("units") else "混编",u.men,w.s.campaign.fatigue[u.hero]],898,y+41,17,C.GOLD)
		if k:
			ui.btn(Rect2(1150,y+20,112,43),"分兵",Corps.split.bind(w,o,k),0,Corps.can_split(w,o,k),"分兵后两军均须符合领兵上限",17)
	var other=all.filter(func(b):return Corps.can_merge(w,o,b))
	ui.txt("分合兵均受领兵上限约束。合兵需同路、同步、行军方式相同。",630,612,16,C.DIM)
	ui.txt("攻同一据点时，最后一段路程相差不超过 2 小时的部队可入场增援。",630,650,16,C.DIM)
	ui.btn(Rect2(633,705,242,58),"合入"+War.HERO[other[0].hero].name+"军" if other else "暂无可合并军团",combine.bind(ui,o,other.front() if other else null),2,not other.is_empty())
	ui.btn(Rect2(890,705,187,58),"撤回途中" if o.get("returning",false) else "改令 / 撤回",func():changing=true,0,not choices.is_empty() or not recall.is_empty())
	ui.btn(Rect2(1092,705,188,58),"随军查看",track.bind(ui,o.id),1)

func draw_return_route(ui,o,recall):
	var w=ui.war
	var start=o.path[o.leg]
	var end=o.path[o.leg+1]
	var ratio=float(o.elapsed)/w.routes.leg_duration(o)
	var x=681+550*ratio
	ui.box(Rect2(634,377,646,221),C.DEEP,C.EDGE)
	ui.txt("当前路段   /   "+w.routes.mode([start,end]),660,410,17,C.DIM)
	ui.txt("已行 %.1f 时"%(o.elapsed/10.),1253,410,17,C.GOLD,2)
	ui.line(681,470,1231,470,C.EDGE,3)
	ui.line(681,470,x,470,C.JADE,4)
	ui.diamond(681,470,7)
	ui.diamond(1231,470,7)
	ui.portrait(War.HERO[o.hero].portrait,x-25,445,50)
	ui.label(War.SITES[start][0],661,517,19,C.PAPER)
	ui.label(War.SITES[end][0],1253,517,19,C.PAPER,2)
	ui.txt("继续前进    "+w.date_text(w.remaining(o))+" 抵达"+War.SITES[o.path[-1]][0],661,564,17,C.PAPER)
	if recall:
		ui.txt("撤回后    "+w.date_text(recall.ticks)+" 进驻"+War.SITES[start][0]+"，带回 %d 人、%d 粮。"%[o.men,o.cargo],634,640,17,C.JADE)
