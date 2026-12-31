extends "res://jingzhou/board.gd"

# Local commands belong to the selected map object. A roster selection
# survives destination picking, but never carries to a different garrison.
var officer_id=-1
var preferred_id=-1
var origin_page=0
var card_site=-1
var opened=false
var page=""
var project_id=0
var card=Rect2()
var compact=false
var right_start=Vector2.ZERO
var right_moved=false
var feedback=""
var until=0.
const WIDTH=364
const HEIGHT=406

func resume_map(index):
	preferred_id=-1
	super(index)
	royal.layer=0
	opened=false
	page=""

func choose(i):
	if i!=chosen_site:
		page=""
		until=0.
		preferred_id=-1
	super(i)

func inspect_column(id):
	var order=current_order(id)
	if not order or panel!="":
		return
	if order.has("task"):
		grain_board.open(self,true,id)
	elif War.Corps.editable(war,order):
		formation.inspect_armies(self,id)
	else:
		follow(id)

func open_site(i):
	choose(i)
	opened=true
	page=""
	until=0.

func pick(i):
	if panel=="target" and i==chosen_site:
		back()
	elif panel!="":
		super(i)
	elif opened and i==chosen_site:
		zoom_to(i)
	else:
		open_site(i)

func zoom_to(i):
	super(i)
	if panel=="":
		opened=true
		page=""

func waterfront():
	super()
	if panel=="":
		opened=true
		page=""

func reset_view():
	super()
	if panel!="target":preferred_id=-1
	opened=false
	page=""

func follow(id):
	opened=false
	super(id)

func dismiss():
	if page!="":
		page=""
	else:
		opened=false
	until=0.

func back():
	if panel=="prefecture":
		prefecture.close(self)
		return
	if panel=="ledger":
		ledger.back(self)
		return
	if panel=="city" and council.previous=="" and opened:
		var changed=council.at!=chosen_site
		super()
		if changed or page=="works":
			page=""
			until=0.
		if chosen_site not in marker_rects:
			zoom_to(chosen_site)
	elif panel=="armies" and formation.changing:
		formation.changing=false
	elif panel=="target":
		preferred_id=-1
		super()
		open_site(chosen_site)
	elif panel=="" and opened and pins:
		dismiss()
	else:
		super()

func _gui_input(event):
	if panel=="finder" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		overview.close(self)
		return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and panel in ["court","world","sandbox","operations","chapters","fronts","annals","navy","envoys","prefecture","ledger","order","formation","armies","campaign","grain","intel","city","log","menu","help"]:
		back()
		hits.clear()
		return
	if pins and (panel=="target" or (panel=="" and opened)):
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_RIGHT:
				if event.pressed:
					right_start=event.position
					right_moved=false
				elif dragging==MOUSE_BUTTON_RIGHT and not right_moved:
					back()
			elif panel=="" and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				if not hits.any(func(h):return h[0].has_point(event.position)):
					opened=false
					page=""
		elif event is InputEventMouseMotion and dragging==MOUSE_BUTTON_RIGHT and event.position.distance_to(right_start)>5:
			right_moved=true
	super(event)

func start_levy():
	page="levy"

func _input(event):
	if panel in ["","city","prefecture"] and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_V:
		if panel=="prefecture":back()
		elif panel!="city" or not council.managing:prefecture.open(self)
		get_viewport().set_input_as_handled()
		return
	if panel in ["","ledger"] and event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_Y:
		if panel=="ledger":panel=""
		else:ledger.open(self,officer_id if opened and page=="officer" else -1)
		get_viewport().set_input_as_handled()
		return
	if panel=="" and pins and opened and chosen_site in marker_rects and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_I,KEY_R,KEY_L] and war.s.owners[chosen_site]!=war.s.player:
			notice("请选择己方据点")
			return
		if event.keycode==KEY_R and chosen_site not in war.s.cities:
			show_roster()
			return
		if event.keycode==KEY_L:
			supply()
			get_viewport().set_input_as_handled()
			return
	super(event)

func supply():
	grain_board.open(self)
	grain_board.destination(war,chosen_site)

func local_intel():
	open_intel()
	select_front(chosen_site)

func start_build():
	var i=chosen_site
	var active=war.facility(i).kind
	project_id=active if active>=0 else 0
	page="works"

func commit_build():
	var i=chosen_site
	if war.build(i,project_id,war.s.player):
		flash(war.catalog(i)[project_id].name+"已开工")
	page=""

func enlist():
	var i=chosen_site
	var cost=war.levy(i)
	if war.recruit(i,war.s.player):
		flash("新募 %d 人    钱 −%d    粮 −%d"%cost)
	page=""

func flash(message):
	feedback=message
	until=time+3.

func draw_map():
	overview.landscape(self)
	if war.s.navy and view.distance>60:admiralty.lanes(self)
	if panel=="target" and view.distance>80:
		for i in life.routes.links[chosen_site]:
			if reachable(i):
				route_line([chosen_site,i],Color("ffda86"))
	for o in war.s.armies:
		if o.side==war.s.player and view.distance>60:
			route_line(o.path.slice(o.leg),JADE if o.get("task")=="convoy" else GOLD)
	for a in alerts:
		if view.distance>60:
			route_line(a.path,Color("ff7356"))
	draw_merchants()
	draw_sites()
	if panel=="target":
		draw_destinations()
	else:
		army_labels()
		if war.s.navy and view.distance>60:admiralty.markers(self)
		draw_hud()
		if opened and chosen_site in marker_rects:
			draw_commands()
	if time<expires:
		box(Rect2(405,91,554,43),INK,EDGE)
		txt(note,682,112,16,PAPER,1)

func draw_merchants():
	var s=war.s
	var moving=[]
	for i in war.count_sites:
		var item=s.province[i].trip
		if item and item.side==s.player:moving.append([i,item])
	for cargo in s.foreign:
		var step=cargo.leg
		moving.append([cargo.path[step],{"to":cargo.path[step+1],"due":cargo.due,"kind":0}])
	for entry in moving:
		var i=entry[0]
		var t=entry[1]
		var ratio=1.-float(t.due-s.tick)/war.routes.cart_ticks(i,t.to)
		var p=war.routes.sample(i,t.to,ratio)+Vector3.UP*.65
		if view.lens.is_position_behind(p):continue
		var a=view.lens.unproject_position(p).round()
		var water=war.routes.afloat(i,t.to)
		var lines=["  g  "," gg  ","ggg  ","  g  ","bbbbb"," bbb "] if water else [" ggg ","ggggg"," bbb ","bbbbb"," b b "]
		for y in lines.size():
			for x in 5:
				var c=lines[y][x]
				if c!=" ":box(Rect2(a.x+3*x-7,a.y+3*y-8,3,3),GOLD if c=="g" else Color("673628"))
		if view.distance<100:
			box(Rect2(a.x-30,a.y-34,60,23),Color(INK,.9),GOLD)
			txt(War.Province.GOODS[t.kind] if t.kind else "商队",a.x,a.y-23,14,GOLD,1)

func draw_hud():
	overview.cartouche(self)
	overview.controls(self)
	var s=war.s
	box(Rect2(22,20,510,58),Color(INK,.96),EDGE)
	box(Rect2(31,29,40,40),War.COLOR[s.player],GOLD)
	label(War.SEAL[s.player],51,49,24,PAPER,1)
	txt(War.Province.SEASONS[War.Province.cycle(war)%4]+"  "+war.date_text(),82,49,16,PAPER)
	btn(Rect2(243,28,88,42),"继续" if paused else "暂停",toggle_clock,2,true,"",17)
	for k in 3:
		btn(Rect2(341+k*62,28,56,42),str(RATE[k])+"×",set_rate.bind(RATE[k]),1 if not paused and speed==RATE[k] else 0,true,"",16)
	btn(Rect2(632,26,93,44),"政务  V",prefecture.open.bind(self),0,true,"",17)
	var prisoners=ledger.roster(war,true).size()
	btn(Rect2(732,26,93,44),"俘将 %d"%prisoners if prisoners else "将册  Y",ledger.open.bind(self),1 if prisoners else 0,true,"",17)
	var count=formation.columns(war).size()
	if not opened:
		var active_zones=s.fronts.filter(func(z):return z.active).size()
		var y=206 if s.armies.any(func(o):return o.side==s.player) else 103
		var label_text="战区 %d   X"%active_zones if active_zones else "战区   X"
		var focus=s.fronts.find_custom(func(z):return z.active and z.mode==War.Fronts.ATTACK)
		if focus>=0:
			var z=s.fronts[focus]
			var issued=z.rows.filter(func(row):return row.id>0).size()
			label_text="合围%s    已发 %d / %d 路      战区  X"%[SITES[z.goal][0],issued,z.rows.size()]
		btn(Rect2(26,y,365 if focus>=0 else 153,43),label_text,fronts.open.bind(self,focus),2 if active_zones else 0,true,"",17)
		btn(Rect2(404 if focus>=0 else 188,y,139,43),"天下   O",world_board.open.bind(self),0,true,"诸侯实力、盟约与商队",17)
		if war.wide:
			var x=554 if focus>=0 else 338
			btn(Rect2(x,y,116,43),"朝堂  B",royal.open.bind(self),2,true,"州郡、财税、诸侯与名将",17)
			btn(Rect2(x+127,y,132,43),["图层 · 疆域","图层 · 州郡","图层 · 补给"][royal.layer],royal.cycle.bind(self),2 if royal.layer else 0,true,"轮换疆域、州郡与都城补给线",17)
	var names=["全景  F","军团 %d"%count,"军情 %d"%alerts.size(),"粮道","整备  K","军帐"]
	var actions=[reset_view,formation.inspect_armies.bind(self),open_intel,grain_board.open.bind(self),command.open.bind(self),func():panel="menu"]
	for k in names.size():
		btn(Rect2(831+99*k,26,93,44),names[k],actions[k],1 if (k==2 and alerts) or (k==3 and L.low_posts(war)) else 0,true,"",17)
	if alerts:
		var a=alerts[0]
		btn(Rect2(964,91,455,47),"%s告急    敌军 %d 人    %.1f 时后抵达"%[SITES[a.at][0],a.order.men,a.eta/10.],open_intel,1)
	if not opened or chosen_site not in marker_rects:
		march_status()
		grain_warning()
		if following<0:
			box(Rect2(26,821,432,46),Color(INK,.94),EDGE)
			var visitor=War.Diplomacy.inbox(s)
			btn(Rect2(26,821,154,46),War.SEAL[visitor]+"使来访 D" if visitor>=0 else "外交  D",envoys.open.bind(self),1 if visitor>=0 else 2,true,"",18)
			if s.navy:
				btn(Rect2(187,821,143,46),"水军  W",admiralty.open.bind(self),2,true,"",18)
				if not s.story:txt("H 隐藏",392,844,16,DIM,1)
			elif not s.story:txt("点据点下令    ·    H 隐藏",319,844,17,PAPER,1)
			if s.story:
				var active=not s.story.current.is_empty()
				btn(Rect2(338 if s.navy else 188,821,120 if s.navy else 270,46),"待议  T" if active else "纪事  T",annals.open.bind(self),1 if active else 2,true,"",17)
			if s.diplomacy.enabled:envoys.ribbons(self)
			if s.operations:
				var goal=War.Operations.TITLES[s.operations.chapter]
				var status="%.1f / 24 时"%(s.operations.hold[s.player]/10.) if not s.operations.result else ("告捷" if s.operations.result>0 else "失利")
				btn(Rect2(1095,821,320,46),goal+"   "+status+"   军议 S",operations.open.bind(self),2,true,"",17)
			else:btn(Rect2(1095,821,320,46),command.mission(s) if s.campaign.tutorial else "战役目标与史册",command.open.bind(self,1 if s.campaign.tutorial else 2),0,true,"",16)
		else:
			var order=current_order(following)
			var inspectable=order!=null and (order.has("task") or War.Corps.editable(war,order))
			btn(Rect2(28,821,239,46),"查看所随部队" if inspectable else "结束跟随",inspect_column.bind(following) if inspectable else reset_view,2)
		if s.events:
			btn(Rect2(475,821,604,46),s.events.front().left(32),func():panel="log",0,true,"",16)
	elif War.Plans.alert(s)>=0:
		btn(Rect2(978,151 if alerts else 91,440,44),"补给计划停运    查看计划",open_plans,1)

func draw_destinations():
	var general=" · "+War.HERO[preferred_id].name if preferred_id>=0 else ""
	var hint="自%s出征%s    请点选目的地"%[SITES[chosen_site][0],general]
	for i in marker_rects:
		if i<0 or i==chosen_site or not (marker_rects[i].has_point(pointer) or view.screen(i).distance_to(pointer)<18):
			continue
		var path=reachable(i)
		if path:
			var own=war.s.owners[i]==war.s.player
			route_line(path,JADE if own else DANGER)
			hint="%s  →  %s     %s   ·   %.1f 小时"%[SITES[chosen_site][0],SITES[i][0],"增援" if own else "进攻",life.routes.travel(path)/10.]
		elif not war.hostile(war.s.player,war.s.owners[i]) and war.s.owners[i]!=war.s.player:
			hint=envoys.state(war,war.s.player,war.s.owners[i])+"，不可进攻或驻扎"
		else:
			hint="无法抵达，请选择可通行的据点"
	box(Rect2(401,25,638,62),INK,EDGE)
	txt(hint,422,56,20,PAPER)
	btn(Rect2(901,34,126,44),"取消  Esc",back,0,true,"",17)
	btn(Rect2(1050,34,117,44),"全景  F",reset_view,0,true,"",16)

func position_card(anchor,extent):
	if view.distance<61:
		return Vector2(26 if view.screen(chosen_site).x>810 else 1050,224)
	# Look for free map space by the marker, including above and below it.
	var best=Vector2.ZERO
	var score=INF
	var center=anchor.get_center()
	for x in [anchor.end.x+18,anchor.position.x-extent.x-18,center.x-extent.x/2,anchor.position.x,anchor.end.x-extent.x,14,1426-extent.x]:
		for y in [anchor.end.y+18,anchor.position.y-extent.y-18,center.y-extent.y/2,884-extent.y,142.]:
			var pos=Vector2(x,y).clamp(Vector2(14,204 if alerts and War.Plans.alert(war.s)>=0 else 146),Vector2(1426,884)-extent)
			var zone=Rect2(pos,extent).grow(6)
			if zone.intersects(anchor):continue
			var cost=center.distance_to(center.clamp(zone.position,zone.end))+.05*center.distance_to(zone.get_center())
			for r in marker_rects.values():
				cost+=zone.intersection(r).get_area()
			for n in SITES.size():
				if zone.has_point(view.screen(n)):cost+=18000
			if cost<score:
				score=cost
				best=pos
	return best

func draw_commands():
	var i=chosen_site
	if card_site!=i:
		page=""
		until=0.
		card_site=i
	var s=war.s
	var side=s.owners[i]
	var own=side==s.player
	var anchor=marker_rects[i]
	compact=(own or page=="attack") and view.distance>=61
	var extent=Vector2(714,230) if compact else Vector2(WIDTH,HEIGHT if own or page=="attack" else 252)
	card=Rect2(position_card(anchor,extent),extent)
	var x=card.position.x
	var y=card.position.y
	if view.distance>=61:
		var tip=anchor.get_center().clamp(card.position,card.end)
		var start=tip.clamp(anchor.position,anchor.end)
		draw_line(start,tip,Color(DEEP,.7),4,true)
		draw_line(start,tip,GOLD,1.5,true)
	box(Rect2(card.position+Vector2(5,7),card.size),Color(0,0,0,.22))
	frame(card)
	bind_hit(card,func():pass)
	box(Rect2(x+9,y+9,346,76),War.COLOR[side].darkened(.48))
	var officers=war.officers(i) if war.known(i) else []
	var chief=war.governor(i) if war.known(i) else -1
	if chief<0 and officers:chief=officers.front()
	if own and page=="officer":
		if officer_id in officers:
			chief=officer_id
		else:
			page=""
	if chief>=0:
		portrait(War.HERO[chief].portrait,x+17,y+17,60)
	else:
		label(War.SEAL[side],x+47,y+46,36,PAPER,1)
	if own and officers:
		var area=Rect2(x+15,y+15,181,64)
		bind_hit(Rect2(x+196,y+53,100,28),show_roster)
		if area.has_point(pointer):
			box(area,Color(GOLD,.09),GOLD)
		bind_hit(area,show_roster)
	label(SITES[i][0],x+91,y+34,28,PAPER)
	if own and page=="officer":
		btn(Rect2(x+200,y+16,94,35),"将册  Y",ledger.open.bind(self,officer_id),2,true,"",16)
	elif own:
		btn(Rect2(x+200,y+16,94,35),"近观  C" if compact else "全景  F",zoom_to.bind(i) if compact else reset_view,0,true,"",15)
	else:
		if war.s.diplomacy.enabled:
			var treaty=War.Diplomacy.status(war.s,side,war.s.player)
			btn(Rect2(x+200,y+16,94,35),War.Diplomacy.NAMES[treaty]+"  D",envoys.open.bind(self,side),2 if treaty else 0,true,"",15)
		else:txt(Scenarios.ROLES.get(i,KIND_FULL[SITES[i][1]]),x+197,y+35,16,GOLD)
	var role="太守" if chief>=0 and chief==war.governor(i) else "驻将"
	var title_text=role+"  "+(War.HERO[chief].name if chief>=0 else "无")
	if own and officers:title_text+="    %d 将  ›"%officers.size()
	if war.known(i):txt(title_text,x+91,y+65,16,PAPER)
	else:
		var q=War.Operations.quote(war,s.player,War.Operations.SCOUT,i)
		var hint=War.Operations.Book.old_report(s,i) if i in s.operations.book.intel else "点此侦察   ·   8 粮"
		btn(Rect2(x+87,y+48,253,36),hint,scout_here.bind(i),2,not q.reason,q.reason if q.reason else "遣斥候侦察 36 时，耗粮 8",14)
	btn(Rect2(x+303,y+19,41,41),"‹" if page else "×",dismiss,3,true,"",24)
	for k in 3:
		var cx=x+70+112*k
		txt(["驻军","府钱","存粮"][k],cx,y+107,16,DIM,1)
		label([s.men[i],s.money[i],s.grain[i]][k] if war.known(i) else "？",cx,y+137,25,PAPER,1)
		if k<2:line(cx+56,y+98,cx+56,y+149,EDGE)
	if compact:
		line(x+362,y+16,x+362,y+214)
		rule(x+20,y+158,324)
		txt("人口  %d       防守  %d"%[s.people[i],war.defense(i)] if war.known(i) else "尚未侦察",x+182,y+182,17,GOLD,1)
		txt("右键返回    ·    再点地名近观",x+182,y+207,15,DIM,1)
		x+=350
		y-=165
	else:
		rule(x+20,y+162,324)
	if not own:
		if page=="attack":
			draw_origins(x,y,i)
			return
		btn(Rect2(x+20,y+181,87,49),"近观",zoom_to.bind(i),0,true,"",17)
		btn(Rect2(x+114,y+181,96,49),"军议 S" if s.operations else "本阵",operations.open.bind(self) if s.operations else home,0,true,"",17)
		if war.hostile(war.s.player,side):
			btn(Rect2(x+217,y+181,127,49),"发兵攻取",attack_site,1,true,"",17)
		else:btn(Rect2(x+217,y+181,127,49),"遣使交涉",envoys.open.bind(self,side),2,true,"",17)
		return
	match page:
		"officer":draw_officer(x,y,i,officers)
		"works":draw_projects(x,y,i)
		"levy":draw_levy(x,y,i)
		_:draw_actions(x,y,i)

func scout_here(i):
	if War.Operations.issue(war,war.s.player,War.Operations.SCOUT,i):
		field_sound.cue("horn",-19)
		notice(SITES[i][0]+"驻军 %d 人，粮 %d。情报维持 36 时。"%[war.s.men[i],war.s.grain[i]])

func draw_actions(x,y,i):
	var city=war.facility(i)
	var busy=city.kind>=0
	var income=war.income(i)
	var balance=R.net(war,i)
	var state="钱 +%d   粮 %+d   民心 %d"%[income[1],balance,war.s.economy[i].trust]
	if not compact:state+="     防守 %d"%war.defense(i)
	if busy:
		state="%s在建   %d%%     还需 %.1f 时"%[war.catalog(i)[city.kind].name,floori(War.Works.progress(city)*100),(city.due-war.s.tick)/10.]
	if time<until:state=feedback
	if war.s.unfed[i]:state="断粮！缺 %d 粮，守军战力降低 25%%"%war.s.unfed[i]
	if war.wide:
		var brief="钱 +%d   净粮 %+d   民心 %d"%[income[1],balance,war.s.economy[i].trust]
		if busy:brief="%s在建   还需 %.1f 时"%[war.catalog(i)[city.kind].name,(city.due-war.s.tick)/10.]
		if time<until:brief=feedback.left(14)
		if war.s.unfed[i]:brief="缺粮 %d   守军战力 −25%%"%war.s.unfed[i]
		btn(Rect2(x+20,y+166,220,38),brief,prefecture.open.bind(self),1 if war.s.unfed[i] else 3,true,state,14)
		btn(Rect2(x+246,y+166,98,38),War.Dominion.area(war,i)[1]+"郡",royal.open.bind(self),2,true,"朝堂 · 州郡   B",16)
	else:
		btn(Rect2(x+20,y+166,324,38),state+"   ›",prefecture.open.bind(self),1 if war.s.unfed[i] else 3,true,"州郡政务   V",15)
	if busy:
		line(x+22,y+206,x+342,y+206,PANEL,4)
		line(x+22,y+206,x+22+320*War.Works.progress(city),y+206,JADE,4)
	var city_site=i in war.s.cities
	var reason=war.recruit_reason(i)
	var can_send=not war.officers(i).is_empty() and (max_size()>0 or war.s.owners.count(war.s.player)>1)
	var camp=war.s.campaign
	var readiness="战后整备"
	if camp.wounded[i]:readiness="伤兵 %d · 整备"%camp.wounded[i]
	elif i==War.Siege.SITE and camp.damage:readiness="整备 · 修门"
	var names=["营建" if not busy else "工程进度","人才任用" if city_site else "驻防军情",reason if reason else "征兵 +%d"%war.levy(i)[0],"调粮入城" if city_site else "调入粮草",readiness,"出征" if max_size()>0 else "调将"]
	var actions=[start_build,council.open.bind(self,true) if city_site else local_intel,start_levy,supply,command.open.bind(self,0,i),target]
	for k in 6:
		var r=Rect2(x+20+166*(k%2),y+218+55*(k/2),157,47)
		var enabled=(k!=2 or not reason) and (k!=5 or can_send)
		if k==5 and not enabled:names[k]="无将可派" if not war.officers(i) else "兵力不足"
		var tips=["扩建据点，查看工期","查看驻将和人事安排","补充守军","从其他据点调入军粮","安置伤兵与整修","选定目标并编组军团"]
		var mark=names[k].length()<=5
		btn(r,("    " if mark else "")+names[k],actions[k],1 if k==5 else (2 if k==0 else 0),enabled,tips[k],16 if names[k].length()>7 else 18)
		if mark:order_icon(r.position+Vector2(11,14),k,GOLD if enabled else DIM)

func draw_projects(x,y,i):
	var city=war.facility(i)
	var choices=war.catalog(i)
	var n=choices.size()
	for k in n:
		var width=324./n
		btn(Rect2(x+20+k*width,y+178,width-3,42),choices[k].name,func():project_id=k,2 if k==project_id else 0,city.kind<0 or city.kind==k,"",16)
	var kind=project_id
	var cost=War.Works.quote(city,kind)
	var reason=war.build_reason(i,kind,war.s.player)
	var active=city.kind>=0
	var done=city.levels[kind]>=War.Works.MAX_LEVEL
	var spec=choices[kind]
	var benefit=["日产粮 +","日收入 +","每次征兵 +","守备 +","每日收治 +" if SITES[i][1]==Region.PASS else "水路省粮 "][kind]
	var effect=benefit+str(spec.gain)+("%" if kind==3 or (kind==4 and SITES[i][1]==Region.PORT) else "")
	label(spec.name+"   "+str(mini(cost.level,2))+" 级",x+22,y+249,21,PAPER)
	txt(effect,x+341,y+249,16,JADE,2)
	var detail="预计 "+war.date_text(war.build_ticks(i,kind))+" 完工"
	if active:detail="还需 %.1f 小时"%((city.due-war.s.tick)/10.)
	txt("已至最高级" if done else "钱 %d    粮 %d"%[cost.money,cost.grain],x+22,y+283,17)
	if not done:txt(detail,x+22,y+312,16,GOLD)
	btn(Rect2(x+20,y+339,112,45),"全部内政",council.open.bind(self),0,true,"",16)
	btn(Rect2(x+142,y+339,202,45),reason if reason else "开工 · "+spec.name,commit_build,1,not reason, "",17)

func draw_levy(x,y,i):
	var terms=war.levy(i)
	if not terms or war.recruit_reason(i):
		txt(war.recruit_reason(i),x+182,y+232,18,DANGER,1)
		return
	var plan=R.after_levy(war,i,terms)
	label("征募 %d 人"%terms[0]+("   军械 −1" if war.s.province[i].bins[1] else ""),x+22,y+204,23,PAPER)
	txt("钱 −%d   粮 −%d   民心 %d → %d"%[terms[1],terms[2],war.s.economy[i].trust,war.s.economy[i].trust-War.Economy.DRAFT],x+22,y+245,18,GOLD)
	txt("驻军   %d → %d"%[war.s.men[i],war.s.men[i]+terms[0]],x+22,y+279,18)
	txt(R.summary(plan),x+22,y+312,16,DANGER if plan.net<0 else JADE)
	btn(Rect2(x+20,y+339,112,45),"返回",dismiss)
	btn(Rect2(x+142,y+339,202,45),"确认征兵",enlist,1)

func show_roster():
	var list=war.officers(chosen_site)
	if not list:
		notice("此处暂无驻将")
		return
	officer_id=war.governor(chosen_site)
	if officer_id<0:officer_id=list.front()
	page="officer"

func appoint_officer():
	council.open(self,true)
	var roster=council.appointments
	roster.select(officer_id)
	roster.page=war.officers(chosen_site).find(officer_id)/roster.PAGE

func lead():
	target()
	if panel=="target":preferred_id=officer_id

func prepare(i):
	super(i)
	if panel=="order" and preferred_id in war.officers(chosen_site):
		hero=preferred_id
		order_page=war.officers(chosen_site).find(hero)/4
		clamp_march()
	preferred_id=-1

func draw_officer(x,y,i,list):
	var h=War.HERO[officer_id]
	var n=list.find(officer_id)
	btn(Rect2(x+20,y+177,45,40),"‹",func():officer_id=list[n-1],0,list.size()>1)
	btn(Rect2(x+298,y+177,45,40),"›",func():officer_id=list[(n+1)%list.size()],0,list.size()>1)
	label("%s   %d级    %d / %d"%[h.name,War.Careers.level(war.s.careers[officer_id]),n+1,list.size()],x+182,y+196,21,PAPER,1)
	txt("武力 %d      守备 %d      内政 %d"%[War.Careers.stat(war,officer_id,"force"),War.Careers.stat(war,officer_id,"guard"),War.Careers.stat(war,officer_id,"politics")],x+182,y+243,18,GOLD,1)
	var skill=War.Battle.SKILLS.get(officer_id,War.Battle.SKILLS[War.Battle.RALLY])
	txt("%s   ·   %s   ·   疲劳 %d"%[h.trait,skill[0],war.s.campaign.fatigue[officer_id]],x+182,y+278,17,JADE,1)
	txt(skill[1],x+182,y+309,15,DIM,1)
	var city=i in war.s.cities
	btn(Rect2(x+20,y+336,155,45),"任免太守" if city else "驻防军情",appoint_officer if city else local_intel,0,true,"",17)
	btn(Rect2(x+186,y+336,158,45),"率军出征" if max_size()>0 else "调将",lead,1,max_size()>0 or war.s.owners.count(war.s.player)>1,"",17)

func attack_site():
	card_site=chosen_site
	page="attack"
	origin_page=0

func march_from(source,dest):
	choose(source)
	reset_view()
	panel="target"
	prepare(dest)

func draw_origins(x,y,dest):
	var sources=[]
	for j in SITES.size():
		if war.s.owners[j]!=war.s.player or not war.officers(j) or war.capacity(j)<=0:
			continue
		var path=war.march_path(j,dest)
		if path:
			var available=war.officers(j)
			var cap=available.map(func(id):return War.Careers.limit(war,id,mini(3,available.size()))).max()
			var limit=mini(war.affordable(path),cap)
			if limit:sources.append([j,life.routes.travel(path),limit])
	sources.sort_custom(func(a,b):return a[1]<b[1])
	var last=maxi(0,(sources.size()-1)/3)
	origin_page=mini(origin_page,last)
	label("选择出发地",x+21,y+195,20,PAPER)
	if last:
		btn(Rect2(x+201,y+176,66,37),"上页",func():origin_page-=1,0,origin_page>0,"",15)
		btn(Rect2(x+275,y+176,66,37),"下页",func():origin_page+=1,0,origin_page<last,"",15)
	if not sources:
		txt("暂无可达且兵粮充足的出发地",x+182,y+269,16,DIM,1)
		btn(Rect2(x+22,y+324,320,46),"返回",dismiss)
	for k in mini(3,sources.size()-origin_page*3):
		var entry=sources[origin_page*3+k]
		var j=entry[0]
		var text="%s    可派 %d 人    %.1f 时"%[SITES[j][0],entry[2],entry[1]/10.]
		btn(Rect2(x+21,y+224+54*k,322,46),text,march_from.bind(j,dest),0,true,"",17)
