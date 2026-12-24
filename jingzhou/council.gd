extends RefCounted

const Works=preload("res://jingzhou/works.gd")
const War=preload("res://jingzhou/war.gd")
const SITES=War.SITES
const C=preload("res://canvas.gd")
const ACCENTS=[Color("a2cc93"),Color("eac083"),Color("8cbfd1"),Color("ed9676"),Color("9bd5c6")]
var appointments=preload("res://jingzhou/appointments.gd").new()
var managing=false
var at=-1
var selected=0
var previous=""
var camera={}

func open(ui,people=false):
	managing=people
	var w=ui.war
	previous=ui.panel
	var i=ui.intel_site if previous=="intel" else ui.chosen_site
	if i<0 or (people and i not in w.s.cities) or w.s.owners[i]!=w.s.player:
		i=-1
		for j in (w.s.cities.keys() if people else range(w.s.owners.size())):
			if w.s.owners[j]==w.s.player:
				i=j
				break
	if i<0:
		ui.notice("暂无可管理的据点")
		return
	ui.panel="city"
	ui.pins=true
	ui.dragging=0
	ui.expires=0
	ui.alerts=w.threats()
	var view=ui.view
	camera={"eye":view.eye,"pitch":view.pitch,"distance":view.distance,"yaw":view.yaw,"show_routes":view.show_routes}
	view.stop()
	view.show_routes=false
	select_city(ui,i)

func close(ui):
	for key in camera:
		ui.view.set(key,camera[key])
	ui.view.update_lens()
	ui.panel=previous
	if previous=="intel":
		ui.select_front(at)
	else:
		ui.chosen_site=at

func select_city(ui,i):
	at=i
	var city=ui.war.facility(at)
	selected=city.kind
	if selected<0:
		selected=Works.WALL if ui.alerts.any(func(a):return a.at==at) else Works.FARM
		if city.levels[selected]==Works.MAX_LEVEL:
			selected=city.levels.find(city.levels.min())
	# Use the existing city model for a live view without a second 3D viewport.
	var view=ui.view
	view.eye=view.region.centers[at]
	view.pitch=deg_to_rad(36)
	view.yaw=0.44
	view.distance=24.0 if at==7 else 21.0
	view.update_lens()
	if managing:
		appointments.reset(ui.war,at)

func toggle(ui):
	if at not in ui.war.s.cities:
		return
	managing=not managing
	if managing:
		appointments.reset(ui.war,at)

func choose_project(kind):
	selected=kind

func draw(ui):
	var w=ui.war
	var s=w.s
	var city=w.facility(at)
	ui.curtain(Rect2(79,58,1282,784))
	ui.label("人 才 任 用" if managing else "据 点 内 政",119,109,32,C.PAPER)
	ui.btn(Rect2(316,87,158,45),"据点内政   I" if managing else ("人才任用   R" if at in s.cities else "人才限城池"),toggle.bind(ui),0,at in s.cities,"",17)
	var cities=range(w.s.owners.size()).filter(func(i):return s.owners[i]==s.player and (not managing or i in s.cities))
	cities=ui.segment(cities,"council",7,at,501,92)
	var step=mini(114,(460 if s.owners.count(s.player)>7 else 636)/maxi(1,cities.size()))
	if cities.size()<=4:
		ui.txt(w.date_text(),499,111,17,C.GOLD)
	for j in cities.size():
		var i=cities[j]
		var x=1120-(cities.size()-j)*step
		ui.btn(Rect2(x,87,step-7,45),SITES[i][0],select_city.bind(ui,i),2 if at==i else 0,true,"",16 if step<90 else 18)
		if w.facility(i).kind>=0:
			ui.diamond(x+step-14,96,4,C.GOLD)
	ui.btn(Rect2(1140,87,180,45),"返回军情  Esc" if previous=="intel" else "返回地图  Esc",ui.back,0,true,"",17)
	ui.rule(118,155,1202)
	if managing:
		appointments.draw(ui)
		return
	ui.line(648,185,648,804,Color(C.EDGE,0.7))
	city_summary(ui,w)
	ui.label("营 建",682,202,25,C.PAPER)
	ui.txt("每处同时施工一项    /    最高二级",1318,202,16,C.DIM,2)
	for kind in w.catalog(at).size():
		project_row(ui,w,kind)
	var cost=Works.quote(city,selected)
	var reason=w.build_reason(at,selected,s.player)
	var spec=w.catalog(at)[selected]
	var active=city.kind>=0
	var done=city.levels[selected]>=Works.MAX_LEVEL
	var ticks=city.due-s.tick if active else w.build_ticks(at,selected)
	ui.rule(682,631,636)
	var heading=spec.name+"  ·  "+("已至最高级" if done else "%d 级"%cost.level)
	if selected==Works.BARRACKS and not done:
		heading+="    每次征兵耗 %d 粮"%(w.levy(at)[2]+4 if at in s.cities else 6*cost.level)
	ui.label(heading,682,666,23,C.PAPER)
	if not done:
		ui.txt("预计完工    "+w.date_text(ticks),1318,666,17,C.GOLD,2)
	var danger=ui.alerts.filter(func(a):return a.at==at)
	if danger and not done:
		var gap=danger[0].eta-ticks
		var when="恰好赶上首战" if gap==0 else ("早于敌军 %.1f 小时" if gap>0 else "晚于敌军 %.1f 小时")%(abs(gap)/10.0)
		ui.txt("%s来袭    /    %s"%[War.HERO[danger[0].order.hero].name,when+"完工" if gap!=0 else when],682,710,18,C.JADE if gap>=0 else ui.DANGER)
	else:
		ui.txt("据点易主时保留已建成果，在建工程中止，钱粮不退。",682,710,16,C.DIM)
	if active:
		var ratio=Works.progress(city)
		ui.txt("施工中    %d%%    ·    还需 %.1f 小时"%[floori(100*ratio),ticks/10.0],683,756,17,C.JADE)
		ui.box(Rect2(683,781,324,6),C.PANEL)
		if ratio>0:
			ui.box(Rect2(683,781,324*ratio,6),C.JADE)
		ui.btn(Rect2(1038,743,280,56),"返回军情" if previous=="intel" else "返回地图",ui.back,2)
	else:
		if not done:
			var funds=s.money[at]-cost.money
			var food=s.grain[at]-cost.grain
			var balance="开工后余钱 %d    余粮 %d"%[funds,food]
			if funds<0 or food<0:
				var missing=[]
				if funds<0: missing.append("%d 钱"%(-funds))
				if food<0: missing.append("%d 粮"%(-food))
				balance="尚缺 "+"、".join(missing)
			ui.txt(balance,683,770,17,C.GOLD if not reason else ui.DANGER)
		ui.btn(Rect2(1038,743,280,56),reason if reason else "开工  ·  "+spec.name,w.build.bind(at,selected,s.player),1,not reason)

func city_summary(ui,w):
	var s=w.s
	var income=w.income(at)
	var terms=w.levy(at)
	var reason=w.recruit_reason(at)
	var photo=Rect2(119,186,495,287)
	ui.draw_texture_rect_region(ui.view.get_texture(),photo,Rect2(262,152,916,531))
	ui.box(photo,Color.TRANSPARENT,C.EDGE,2)
	ui.box(Rect2(132,199,48,25+37*SITES[at][0].length()),Color(C.INK,0.91),C.GOLD)
	for j in SITES[at][0].length():
		ui.label(SITES[at][0][j],156,229+j*37,25,C.PAPER,1)
	var danger=ui.alerts.filter(func(a):return a.at==at)
	if danger:
		ui.box(Rect2(119,429,495,44),Color("652e22ee"))
		var a=danger[0]
		ui.txt("敌军 %d 人    /    战力 %d    /    %.1f 小时后抵达"%[a.order.men,w.column_power(a.order),a.eta/10.0],366,451,17,C.PAPER,1)
	ui.label("府 库",120,519,23,C.PAPER)
	var gov=w.governor(at)
	if at in s.cities:
		ui.btn(Rect2(215,497,218,42),"太守  %s   ·   R"%(War.HERO[gov].name if gov>=0 else "空缺"),toggle.bind(ui),2 if gov>=0 else 0,true,"",16)
	else:
		ui.txt("驻将  "+ui.stationed_names(at,2),215,519,17,C.JADE)
	ui.btn(Rect2(445,497,169,42),"民心 %d · 政务 V"%s.economy[at].trust,ui.prefecture.open.bind(ui),0,true,"",16)
	ui.txt("人口 %d"%s.people[at],237,692,16,C.DIM)
	for k in 2:
		var x=120+k*256
		ui.box(Rect2(x,551,237,76),C.PANEL)
		ui.txt(["存粮","府钱"][k],x+16,573,16,C.DIM)
		ui.label([s.grain[at],s.money[at]][k],x+15,604,25,C.PAPER)
		if k==0:
			var balance=w.Rations.net(w,at)
			ui.txt("产 %d   耗 %d"%[income[k],w.Rations.upkeep(s.men[at])],x+219,573,15,C.DIM,2)
			ui.txt("净粮 %+d"%balance,x+219,604,17,C.JADE if balance>=0 else ui.DANGER,2)
		else:
			ui.txt("每日 +%d"%income[k],x+219,604,17,C.JADE,2)
	ui.rule(120,653,492)
	ui.label("守 备",120,692,23,C.PAPER)
	ui.txt("驻军 %d     /     防守 %d"%[s.men[at],w.defense(at)],611,692,18,C.GOLD,2)
	if not reason:
		var after=w.Rations.after_levy(w,at,terms)
		ui.txt("征兵后  "+w.Rations.summary(after),120,724,16,ui.DANGER if after.net<0 else C.JADE)
	elif s.unfed[at]:
		ui.txt("缺 %d 粮，守军战力降低 25%%，补齐即恢复。"%s.unfed[at],120,724,16,ui.DANGER)
	if not terms:
		ui.txt("建成%s后可就地募兵"%w.catalog(at)[Works.BARRACKS].name,120,771,17,C.DIM)
		ui.btn(Rect2(367,743,245,56),"查看"+w.catalog(at)[Works.BARRACKS].name,choose_project.bind(Works.BARRACKS),0,w.facility(at).kind<0)
		return
	ui.txt("每次征兵 %d 人"%terms[0],120,752,18,C.PAPER)
	ui.txt("钱 %d   粮 %d   民心 −6"%[terms[1],terms[2]],120,784,16,C.DIM)
	ui.btn(Rect2(367,743,245,56),reason if reason else "征兵  +%d"%terms[0],w.recruit.bind(at,s.player),2,not reason,"",17)

func project_row(ui,w,kind):
	var city=w.facility(at)
	var compact=at in w.s.posts
	var y=244+kind*(76 if compact else 95)
	var r=Rect2(682,y,636,68 if compact else 82)
	if compact: y-=7
	var spec=w.catalog(at)[kind]
	var level=city.levels[kind]
	var active=city.kind==kind
	var done=level==Works.MAX_LEVEL
	var picked=selected==kind
	var hover=r.has_point(ui.pointer) and city.kind<0
	ui.box(r,Color("2d4541") if picked else (C.PANEL if hover else C.DEEP),C.GOLD if picked or hover else Color(C.EDGE,0.5),2 if picked else 1)
	if city.kind<0:
		ui.bind_hit(r,choose_project.bind(kind))
	icon(ui,Vector2(728,y+41),kind)
	ui.label(spec.name,772,y+26,22,C.PAPER)
	ui.txt(["未建","一级","二级"][level] if not active else "建至%d级"%(level+1),772,y+58,15,C.DIM)
	var pass_site=SITES[at][1]==War.Region.PASS
	var levy=w.levy(at)
	var values=[w.income(at)[0],w.income(at)[1],levy[0] if levy else 0,w.defense(at),0]
	if compact:
		values[4]=w.building_bonus(at,4)+(12 if pass_site else 0)
	var effect=["每日产粮","每日税收","每次征兵","守备战力","每日疗伤" if pass_site else "水路省粮 %"][kind]
	ui.txt(effect,895,y+25,16,C.DIM)
	var after=w.defense(at,1) if kind==Works.WALL else values[kind]+spec.gain
	if compact and kind==Works.BARRACKS: after=(level+1)*spec.gain
	ui.txt(str(values[kind]) if done else "%d  →  %d"%[values[kind],after],895,y+57,19,C.JADE)
	if done:
		ui.txt("已至最高级",1296,y+41,16,C.GOLD,2)
	elif active:
		ui.txt("正在施工",1296,y+41,18,C.JADE,2)
	else:
		var cost=Works.quote(city,kind)
		ui.txt("钱 %d    粮 %d"%[cost.money,cost.grain],1296,y+25,17,C.GOLD,2)
		ui.txt("%.1f 小时"%(w.build_ticks(at,kind)/10.0),1296,y+57,16,C.DIM,2)

func icon(ui,p,kind):
	var color=ACCENTS[kind]
	ui.draw_circle(p,28,Color(color,0.09))
	ui.draw_arc(p,28,0,TAU,48,Color(color,0.52),1.5,true)
	match kind:
		Works.FARM:
			ui.draw_line(p+Vector2(0,18),p+Vector2(0,-15),color,2,true)
			for k in 3:
				for d in [-1,1]:
					var a=p+Vector2(0,11-8*k)
					ui.poly([a,a+Vector2(d*9,-4),a+Vector2(d*13,-13),a+Vector2(d*4,-9)],color)
			ui.diamond(p.x,p.y-15,5,color)
		Works.MARKET:
			for radius in [15,19]:
				ui.draw_arc(p,radius,0,TAU,36,color,2,true)
			ui.box(Rect2(p-Vector2(6,6),Vector2(12,12)),Color.TRANSPARENT,color,3)
		Works.BARRACKS:
			for d in [-1,1]:
				ui.draw_line(p+Vector2(-d*12,16),p+Vector2(d*11,-14),color,2.5,true)
				ui.poly([p+Vector2(d*10,-8),p+Vector2(d*15,-20),p+Vector2(d*5,-12)],color)
				ui.draw_line(p+Vector2(d*3,12),p+Vector2(d*14,4),color,2,true)
		Works.SPECIAL:
			for angle in [0,PI/2]:
				var v=Vector2.from_angle(angle)*15
				ui.draw_line(p-v,p+v,color,6,true)
		Works.WALL:
			for j in 3:
				ui.box(Rect2(p+Vector2(13*j-17,-14),Vector2(8,8)),color)
			ui.box(Rect2(p+Vector2(-17,-7),Vector2(34,21)),color)
			ui.draw_circle(p+Vector2(0,6),6,C.INK)
			ui.box(Rect2(p+Vector2(-6,6),Vector2(12,9)),C.INK)
