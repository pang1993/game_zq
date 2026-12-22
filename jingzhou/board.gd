extends "res://gorge/atlas.gd"

const War=preload("res://jingzhou/war.gd")
const GUIDE=["据秭归守峡口，顺江争南津关","扼守夷陵，先取当阳或防守峡口","自江陵出发，经当阳进军夷陵"]
const RATE=[1,2,4]
const L=War.Logistics
const R=War.Rations
var command=preload("res://jingzhou/campaign_board.gd").new()
var grain_board=preload("res://jingzhou/grain_board.gd").new()
var war
var council=preload("res://jingzhou/council.gd").new()
var panel="lords"
var destination=-1
var hero=-1
var formation=preload("res://jingzhou/formation.gd").new()
var order_page=0
var size_order=0
var cargo=0
var urgent=false
var auto_pause=true
var from_intel=false
var intel_site=-1
var threat_index=0
var timely_only=false
var port_plans=false
var alerts=[]
const DANGER=Color("ff9a76")
var paused=true
var speed=1
var following=-1
var save_path=War.SLOT
var note=""
var expires=0.0
var choice_rects={}
var follow_target=-1
var combat
var drilling=false
var previous_panel=""
var quitting=false

func _ready():
	super()
	load_portraits()
	tour_finished.connect(choose_lord)
	choose_lord()

func open_tour():
	if panel!="lords":
		return
	panel="tour"
	light_preset=0
	route_index=0
	time=0.0
	chosen_site=0
	view.show_routes=false
	for i in SITES.size():
		view.site_sides[i]=SITES[i][1]
		view.flags[i].set_shader_parameter("tint",Panorama.SHADES[SITES[i][1]])
	reset_view()

func paint_flags():
	for i in war.s.cities:
		view.update_town(i,war.s.cities[i].levels)
	for i in SITES.size():
		view.site_sides[i]=war.s.owners[i]
		view.flags[i].set_shader_parameter("tint",War.COLOR[war.s.owners[i]])

func notice(message):
	note=message
	expires=time+3.5

func choose_lord():
	war=War.new(life.routes)
	expires=0
	panel="lords"
	chosen_site=0
	dragging=0
	view.show_routes=true
	paused=true
	pins=true
	paint_flags()
	reset_view()

func corps_start():
	begin(2)
	war.hire(7,16,2)
	prepare(6)
	formation.open(self)
	formation.choose(self,9)
	formation.choose(self,16)

func guided_start():
	begin(0)
	command.open(self,1)

func begin(side):
	war=War.new(life.routes,side)
	war.s.campaign.level=command.level
	resume_map(War.HOME[side])

func resume_map(index):
	# A different save may reuse the same ID for a cart, riders or an army.
	life.troops([],0)
	war.interactive=true
	panel="end" if war.s.outcome else ""
	chosen_site=index
	paused=true
	speed=1
	following=-1
	pins=true
	expires=0
	view.reset()
	paint_flags()
	if war.pending:
		begin_combat()
	else:
		life.update(0,war.s.tick%War.DAY/10.0,war.s.armies)

func restore_game(path=""):
	var saved=War.new(life.routes)
	saved.interactive=true
	if not saved.restore(save_path if path=="" else path):
		notice("无法读取荆州存档")
		return
	war=saved
	resume_map(war.s.owners.find(war.s.player) if war.s.player in war.s.owners else 7)

func save_game(return_to_title=false):
	if not war.save(save_path):
		notice("保存失败，仍保留当前战局")
		return
	if return_to_title:
		choose_lord()
	notice("已保存荆州战局")

func confirm_leave(exit_game):
	if drilling:
		if exit_game: get_tree().quit()
		else: return_from_combat()
		return
	if combat!=null:
		combat.hide()
		queue_redraw()
	if panel!="confirm":
		previous_panel=panel
	quitting=exit_game
	pins=true
	dragging=0
	panel="confirm"

func finish_leave(save_first=false):
	if save_first and not war.save(save_path):
		notice("保存失败，仍保留当前战局")
		return
	if quitting:
		get_tree().quit()
	else:
		choose_lord()

func _process(delta):
	if combat!=null:
		if panel=="confirm":
			time+=delta
			pointer=get_local_mouse_position()
			queue_redraw()
		return
	super(delta)

# Use a disposable campaign for practice. No save or battle result is committed.
func practice(side=0,city=false):
	if panel!="lords" and not drilling:
		return
	if combat!=null:
		combat.hide()
		combat.queue_free()
		combat=null
	war=War.new(life.routes,side+int(city))
	war.interactive=true
	if city:
		war.build(8,War.Works.WALL,2)
		war.dispatch(1,5,8,4,290,War.Siege.RAM_COST)
	else:
		war.dispatch(0,3,4,0,180)
	for i in 300:
		if war.pending:
			break
		war.step()
	if not war.pending:
		drilling=false
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		choose_lord()
		notice("演武未能开场")
		return
	if city:
		war.pending.ram=false
		war.pending.repair=false
	drilling=true
	begin_combat()

func begin_combat():
	paused=true
	panel="battle"
	dragging=0
	pins=true
	following=-1
	hits.clear()
	expires=0
	chosen_site=war.pending.at
	view.reset()
	view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	combat=preload("res://skirmish/combat.gd").new()
	add_child(combat)
	combat.setup(war,textures,view)
	combat.training=drilling
	if drilling:
		combat.restart.connect(practice.bind(combat.sim.siege!=null),CONNECT_ONE_SHOT)
	else:
		combat.resolved.connect(war.complete_battle,CONNECT_ONE_SHOT)
	combat.dismissed.connect(return_from_combat,CONNECT_ONE_SHOT)
	combat.regroup.connect(after_battle,CONNECT_ONE_SHOT)

func after_battle():
	var at=chosen_site
	if combat:
		var h=combat.sim.clash.heroes
		var captain=h[combat.sim.player]
		if captain>=0 and war.s.station[captain]>=0:
			at=war.s.station[captain]
	return_from_combat()
	if panel=="":
		command.open(self,0,at)

func return_from_combat():
	combat.hide()
	combat.queue_free()
	combat=null
	if drilling:
		drilling=false
		view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		choose_lord()
		return
	paint_flags()
	if war.pending:
		begin_combat()
		return
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	panel="end" if war.s.outcome else ""
	paused=true
	reset_view()
	life.update(0,war.s.tick%War.DAY/10.0,war.s.armies)
	queue_redraw()

func can_move():
	return panel in ["","target","tour"]

func current_order(id):
	for order in war.s.armies:
		if order.id==id:
			return order
	return null

func order_pos(order,extra=0.0):
	var a=order.path[order.leg]
	var b=order.path[order.leg+1]
	return life.routes.sample(a,b,war.progress(order)+extra)

func update_world(delta):
	if panel=="tour":
		super(delta)
		return
	if panel=="lords" or (panel=="confirm" and previous_panel=="lords"):
		life.update(delta,9.0,[])
		return
	var elapsed=minf(delta,0.25)*speed if not paused and panel=="" and war.s.outcome==0 else 0.0
	if elapsed>0:
		var tracked=current_order(following) if following>=0 else null
		var day=war.s.tick/War.DAY
		if war.advance(elapsed,auto_pause and war.interactive):
			paused=true
			pins=true
		if war.interactive and war.s.tick/War.DAY!=day and not war.s.outcome:
			if not war.save(command.path(self,3+day%2)):
				notice("自动保存失败，请在军帐手动保存")
		if war.pending:
			begin_combat()
			return
		if tracked!=null:
			# A captured stop can end a march before its planned destination.
			follow_target=tracked.path[tracked.leg+1]
		paint_flags()
	if war.s.outcome and panel=="":
		panel="end"
		pins=true
		following=-1
		paused=true
	if following>=0 and panel!="city" and not (panel=="confirm" and previous_panel=="city"):
		var order=current_order(following)
		if order==null:
			following=-1
			reset_view()
			if panel!="end":
				chosen_site=follow_target
		else:
			var p=order_pos(order)
			view.eye=Vector2(p.x,p.z)
			view.update_lens()
	life.update(elapsed,(war.s.tick%War.DAY+war.carry/War.TICK)/10.0,war.s.armies,war.carry/War.TICK)

func follow(id):
	if following==id:
		reset_view()
		return
	var order=current_order(id)
	if order==null:
		return
	view.stop()
	following=id
	follow_target=order.path[-1]
	var p=order_pos(order)
	view.eye=Vector2(p.x,p.z)
	view.distance=21.0
	view.pitch=deg_to_rad(38.0)
	view.yaw=-0.25
	view.update_lens()

func reset_view():
	following=-1
	view.reset()

func choose(i):
	following=-1
	super(i)

func pick(i):
	if panel=="target":
		if i==chosen_site:
			panel=""
		else:
			prepare(i)
	elif panel in ["","tour"]:
		super(i)

func set_rate(rate):
	speed=rate
	paused=false

func toggle_clock():
	paused=not paused

func back():
	pins=true
	match panel:
		"lords": confirm_leave(true)
		"confirm":
			panel=previous_panel
			if combat!=null:
				combat.show()
		"archive","campaign": panel=command.previous
		"end": choose_lord()
		"formation": panel="order"
		"armies": panel=""
		"order": panel="intel" if from_intel else "target"
		"intel": panel=""
		"grain": panel=grain_board.previous
		"city": council.close(self)
		"menu","target","log": panel=""
		"help": panel="menu"
		_: panel="menu"

func _input(event):
	if panel=="battle":
		return
	if panel=="tour":
		super(event)
		return
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode==KEY_ESCAPE:
		back()
	elif event.keycode==KEY_U and panel in ["","armies","order","formation"]:
		if panel=="":
			formation.inspect_armies(self)
		elif panel=="order":
			formation.open(self)
		else:
			back()
	elif event.keycode==KEY_K and panel in ["","campaign"]:
		if panel=="campaign": back()
		else: command.open(self)
	elif event.keycode==KEY_M and panel in ["lords","menu","archive"]:
		if panel=="archive": back()
		else: command.archive(self)
	elif panel in ["","intel","grain"] and event.keycode==KEY_L:
		if panel=="grain": back()
		else: grain_board.open(self)
	elif panel in ["","intel","city"] and event.keycode in [KEY_I,KEY_R]:
		var people=event.keycode==KEY_R
		if panel!="city":
			council.open(self,people)
		elif council.managing==people:
			back()
		else:
			council.toggle(self)
	elif panel in ["","intel"] and event.keycode==KEY_J:
		if panel=="intel": back()
		else: open_intel()
	elif panel=="lords" and event.keycode==KEY_U:
		corps_start()
	elif panel=="lords" and event.keycode==KEY_N:
		guided_start()
	elif panel=="lords" and event.keycode==KEY_D:
		practice(0,true)
	elif panel=="lords" and event.keycode==KEY_B:
		practice()
	elif panel=="lords" and event.keycode==KEY_P:
		open_tour()
	elif panel=="lords" and event.keycode in [KEY_1,KEY_2,KEY_3]:
		begin(event.keycode-KEY_1)
	elif panel=="order" and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		send(event.shift_pressed)
	elif can_move():
		match event.keycode:
			KEY_F: reset_view()
			KEY_C: zoom_to(chosen_site)
			KEY_Z:
				if panel=="": waterfront()
			KEY_H: toggle_labels()
			KEY_Q,KEY_E:
				view.stop()
				view.yaw+=0.2 if event.keycode==KEY_Q else -0.2
			KEY_SPACE:
				if panel=="": toggle_clock()
			KEY_1,KEY_2,KEY_3:
				if panel=="": set_rate(RATE[event.keycode-KEY_1])
			_: return
	else:
		return
	get_viewport().set_input_as_handled()

func _gui_input(event):
	if panel=="battle":
		return
	if not can_move():
		dragging=0
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			super(event)
			dragging=0
		return
	if event is InputEventPanGesture or event is InputEventMagnifyGesture or (event is InputEventMouseMotion and dragging):
		following=-1
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		following=-1
	super(event)

func recruit():
	var terms=war.levy(chosen_site)
	if war.recruit(chosen_site,war.s.player):
		notice("新募 %d 人，消耗 %d 钱、%d 粮"%terms)
	else:
		notice(war.recruit_reason(chosen_site))

func target():
	if war.s.owners[chosen_site]!=war.s.player or war.officers(chosen_site).is_empty():
		return
	reset_view()
	panel="target"
	expires=0

func reachable(i):
	return life.routes.find(chosen_site,i,war.s.owners) if max_size()>0 or war.s.owners[i]==war.s.player else []

func prepare(i):
	var path=reachable(i)
	if path.is_empty():
		notice("兵力不足，仅可调将至己方据点" if max_size()==0 else "沿途有敌军，须先夺取中间据点")
		return
	destination=i
	urgent=false
	from_intel=false
	var actors=war.officers(chosen_site)
	hero=actors[1] if actors.size()>1 and actors[0]==war.governor(chosen_site) else actors[0]
	formation.reset()
	order_page=0
	cargo=0
	set_fraction(0.75)
	panel="order"
	expires=0

func max_size():
	return war.capacity(chosen_site)

func set_fraction(f):
	size_order=clampi(roundi(max_size()*f/10.0)*10,10,max_size()) if max_size()>0 else 0

	if formation.units:
		size_order=maxi(formation.units.size()*10,size_order)
		formation.resize(size_order)

func deploying(h):
	return hero==h or formation.units.any(func(u):return u.hero==h)

func send(continuous=false):
	if war.dispatch(war.s.player,chosen_site,destination,hero,size_order,cargo,urgent,formation.units):
		panel=""
		paused=continuous
		if continuous:
			following=-1
			if war.officers(chosen_site) and max_size()>0:
				target()
				notice("已发令，时间暂停。可继续选择目标，Esc 返回地图")
			else:
				reset_view()
				notice("已发令，时间暂停。可切换据点继续调兵")
		else:
			follow(war.s.serial)
	else:
		notice("粮草不足或军令已失效")

func draw_pin(i):
	if panel=="tour":
		super(i)
		return
	var p=view.screen(i)
	if p.y<102 or p.y>715 or p.x<0 or p.x>1440:
		return
	var side=war.s.owners[i]
	var name=SITES[i][0]
	var w=92+name.length()*21
	var offset=SITES[i][3]
	var close=view.distance<61
	if close:
		offset=Vector2(0,-237)
	elif view.distance<150:
		offset=Vector2(signf(offset.x)*112,signf(offset.y)*125)
	var center=(p+offset).clamp(Vector2(w/2.0+9,123),Vector2(1431-w/2.0,639 if panel=="lords" else 711))
	var rect=Rect2(center-Vector2(w*0.5,22),Vector2(w,44))
	for shift in [0,51,-51,102,-102,153,-153]:
		var test=Rect2(rect.position+Vector2(0,shift),rect.size)
		if test.position.y>88 and test.end.y<738 and not marker_rects.values().any(func(other):return other.grow(4).intersects(test)):
			rect=test
			break
	marker_rects[i]=rect
	center=rect.get_center()
	var active=chosen_site==i and panel!="lords"
	var available=panel!="target" or active or not reachable(i).is_empty()
	var ink=Color("ebd9b0") if active else Color(INK,0.93 if available else 0.68)
	var edge=GOLD if active or (available and rect.has_point(pointer)) else EDGE
	if not close:
		var anchor=p-Vector2(0,clampf(2400/view.distance,6,40))
		var base=Vector2(center.x,center.y+signf(p.y-center.y)*22)
		draw_line(anchor,base,Color(DEEP,0.78),3,true)
		draw_line(anchor,base,GOLD,1,true)
		draw_circle(anchor,5,INK)
		diamond(anchor.x,anchor.y,4,GOLD)
		if active:
			draw_arc(anchor,10+1.5*sin(time*3.0),0,TAU,32,GOLD,1.4,true)
	box(Rect2(rect.position+Vector2(2,3),rect.size),Color(0.025,0.05,0.045,0.38))
	box(rect,ink,edge,2 if active else 1)
	var x=rect.position.x
	box(Rect2(x+4,center.y-18,34,36),War.COLOR[side],Color(GOLD,0.6))
	label(War.SEAL[side],x+21,center.y,21,PAPER,1)
	label(name,x+46,center.y,20,DEEP if active else (PAPER if available else DIM))
	txt(war.s.men[i],rect.end.x-8,center.y,16,INK if active else (GOLD if available else DIM),2)
	if panel=="target" and available and not active:
		line(x+2,rect.end.y-2,rect.end.x-2,rect.end.y-2,JADE if side==war.s.player else Color("ff9862"),3)
	if alerts.any(func(a):return a.at==i):
		box(Rect2(x-3,rect.position.y,5,44),RED)
		line(x,rect.end.y-1,rect.end.x,rect.end.y-1,DANGER,3)
	if side==war.s.player and panel=="":
		var city=war.facility(i)
		if city.kind>=0:
			var ratio=War.Works.progress(city)
			line(x,rect.position.y,rect.end.x,rect.position.y,DEEP,4)
			line(x,rect.position.y,x+ratio*w,rect.position.y,JADE,4)
			diamond(x+ratio*w,rect.position.y,4,JADE)
	bind_hit(rect,pick.bind(i))

func route_line(path,tint):
	for k in range(1,path.size()):
		var points=PackedVector2Array()
		for j in 48:
			var p=life.routes.sample(path[k-1],path[k],j/47.0)
			if view.lens.is_position_behind(p):
				continue
			points.append(view.lens.unproject_position(p+Vector3.UP*0.25))
		if points.size()>1:
			draw_polyline(points,Color(DEEP,0.74),5,true)
			draw_polyline(points,tint,2.4,true)
			for j in range(5,points.size(),10):
				draw_circle(points[j],3,tint)

func army_labels():
	for order in war.s.armies:
		var p=order_pos(order)
		if view.lens.is_position_behind(p):
			continue
		var at=view.lens.unproject_position(p)
		if not Rect2(16,115,1408,610).has_point(at):
			continue
		var pos=Vector2(clampf(at.x,88,1352),clampf(at.y-58,118,716))
		if view.distance<50:
			pos.y=maxf(144,pos.y-91)
		var rect=Rect2(pos-Vector2(73,17),Vector2(146,34))
		for delta in [0,-46,65,-95,107]:
			var other=Rect2(rect.position+Vector2(0,delta),rect.size)
			if other.position.y>88 and other.end.y<728 and not marker_rects.values().any(func(r):return r.grow(3).intersects(other)):
				rect=other
				break
		var c=rect.get_center()
		draw_line(c,at,Color(DEEP,0.86),3,true)
		draw_line(c,at,GOLD,1.3,true)
		diamond(at.x,at.y,5)
		box(rect,War.COLOR[order.side].darkened(0.22),GOLD)
		var caption=""
		if order.get("task")=="convoy":
			caption=L.freight_name(order)+"  %d 粮"%order.cargo
		elif order.get("task")=="raid":
			caption="截粮轻骑" if not order.leg else "返程  %d 粮"%order.cargo
		else:
			caption="%s  %s"%[War.HERO[order.hero].name,str(order.men) if order.men else "赴任"]
		txt(War.SEAL[order.side]+"  "+caption,c.x,c.y,16,PAPER,1)
		marker_rects[-order.id]=rect
		bind_hit(rect,follow.bind(order.id))

func draw_lords():
	box(Rect2(0,0,1440,85),Color(INK,0.97))
	line(0,84,1440,84,GOLD,2)
	label("荆 州 风 云",42,42,37,PAPER)
	line(285,18,285,66)
	txt("荆州战役    /    V"+ProjectSettings.get_setting("application/config/version"),316,43,20,GOLD)
	var has_save=FileAccess.file_exists(save_path)
	btn(Rect2(612,19,130,46),"存档  M",command.archive.bind(self),0,true,"",17)
	btn(Rect2(45,590,220,48),"难度    "+War.Campaign.MODES[command.level]+"   ›",command.difficulty,2,true,"",17)
	box(Rect2(276,590,386,48),Color(INK,0.94),EDGE)
	txt(["敌军决策较慢    ·    适合熟悉水陆调度","标准节奏    ·    敌军每 14.4 小时决策","敌军提前行动    ·    集结并补防后方"][command.level],469,614,16,GOLD,1)
	btn(Rect2(759 if has_save else 1008,19,189,46),"峡江巡游  P",open_tour,0,true,"",17)
	if has_save:
		btn(Rect2(967,19,231,46),"继续战局",restore_game,2,true,"",18)
	btn(Rect2(1216,19,190,46),"退出游戏  Esc",back,3,true,"",17)
	box(Rect2(0,658,1440,242),Color(INK,0.967))
	line(0,658,1440,658,GOLD,2)
	label("择 主 开 局",45,692,25)
	txt("点击势力或按 1 / 2 / 3 开局",245,692,17,DIM)
	btn(Rect2(495,671,210,43),"军团试开局   U",corps_start,2,true,"",18)
	btn(Rect2(719,671,214,43),"新手引导   N",guided_start,0,true,"",18)
	btn(Rect2(947,671,214,43),"当阳演武   D",practice.bind(0,true),2,true,"",18)
	btn(Rect2(1175,671,220,43),"南津关演武   B",practice,2,true,"",18)
	for f in 3:
		var x=45+f*454
		var rect=Rect2(x,726,438,139)
		var hover=rect.has_point(pointer)
		box(rect,War.COLOR[f].darkened(0.49 if hover else 0.68),GOLD if hover else EDGE,2 if hover else 1)
		box(Rect2(x+15,744,73,102),War.COLOR[f],GOLD)
		label(War.SEAL[f],x+51,791,42,PAPER,1)
		label(War.LORD[f],x+108,761,29,PAPER)
		txt("%d 处据点"%war.s.owners.count(f),x+409,761,16,GOLD,2)
		txt(GUIDE[f],x+109,801,17,PAPER)
		txt("主城  %s     /     驻军 %d"%( [SITES[War.HOME[f]][0],war.s.men[War.HOME[f]]] ),x+109,835,16,DIM)
		bind_hit(rect,begin.bind(f))

func header():
	var s=war.s
	box(Rect2(0,0,1440,82),Color(INK,0.97))
	line(0,81,1440,81,GOLD,2)
	box(Rect2(25,17,46,47),War.COLOR[s.player],GOLD)
	label(War.SEAL[s.player],48,40,28,PAPER,1)
	label("荆州风云",89,39,28,PAPER)
	txt("据点  %d / 9"%s.owners.count(s.player),230,41,17,GOLD)
	line(347,17,347,63)
	txt(war.date_text(),370,41,19,PAPER)
	btn(Rect2(557,18,122,45),"暂停  空格" if not paused else "继续  空格",toggle_clock,2 if paused else 0,panel=="","",16)
	for j in 3:
		btn(Rect2(689+j*59,18,52,45),"%d×"%RATE[j],set_rate.bind(RATE[j]),1 if speed==RATE[j] else 0,panel=="","",16)
	btn(Rect2(879,18,88,45),"全景  F",reset_view,0,true,"",16)
	btn(Rect2(977,18,84,45),"隐去  H",toggle_labels,0,true,"",16)
	btn(Rect2(1071,18,105,45),"粮道  L",grain_board.open.bind(self),1 if L.low_posts(war) else 0,panel=="","",16)
	btn(Rect2(1186,18,73,45),"军报",func():panel="log",0,panel=="","",17)
	btn(Rect2(1270,18,143,45),"军帐  Esc" if panel=="" else "取消  Esc",back,0,true,"",17)

func stationed_names(at,limit):
	var list=war.officers(at)
	if not list:
		return "无"
	var names=[]
	for h in list.slice(0,limit):
		names.append(War.HERO[h].name)
	return "  ".join(names)+(" 等%d人"%list.size() if list.size()>limit else "")

func footer():
	var i=chosen_site
	var s=war.s
	var side=s.owners[i]
	var own=side==s.player
	var list=war.officers(i)
	var yields=war.income(i)
	box(Rect2(0,746,1440,154),Color(INK,0.98))
	line(0,746,1440,746,GOLD,2)
	box(Rect2(26,771,49,49),War.COLOR[side],GOLD)
	label(War.SEAL[side],51,795,29,PAPER,1)
	label(SITES[i][0],94,794,32,PAPER)
	txt("%s   /   驻军 %d"%( [KIND_FULL[SITES[i][1]],s.men[i]] ),27,851,18,GOLD)
	line(258,770,258,875)
	txt("人口  %d      钱  %d     粮  %d"%[s.people[i],s.money[i],s.grain[i]],285,780,19,PAPER)
	var plan=R.forecast(war,i)
	txt("日产 %d   耗 %d   净粮 %+d   钱 +%d    防守 %d"%[yields[0],R.upkeep(s.men[i]),plan.net,yields[1],war.defense(i)],285,813,16,DANGER if plan.debt else GOLD)
	var outlook=R.summary(plan)
	if own and not war.recruit_reason(i):
		var levy=war.levy(i)
		outlook="征兵后  "+R.summary(R.after_levy(war,i,levy))
	if plan.debt:
		outlook="今日缺 %d 粮    守军战力降低 25%%    补足即恢复"%plan.debt
	txt(outlook,285,842,16,DANGER if plan.debt else DIM)
	txt("驻将    "+stationed_names(i,4),285,872,16,DIM)
	line(709,770,709,875)
	btn(Rect2(734,771,139,52),"近观  C",zoom_to.bind(i))
	var reason=war.recruit_reason(i)
	var terms=war.levy(i)
	btn(Rect2(884,771,224,52),"征兵 +%d   钱%d 粮%d"%terms if not reason else reason,recruit,2,own and not reason,"",16)
	btn(Rect2(1119,771,287,52),("选择进军目标" if max_size()>0 else "调将回防") if own else "返回己方据点",target if own else home,1,not own or (not list.is_empty() and (max_size()>0 or s.owners.count(side)>1)),"",19)
	var has_city=s.cities.keys().any(func(n):return s.owners[n]==s.player)
	var gov=war.governor(i) if own else -1
	var text="太守  "+War.HERO[gov].name if gov>=0 else "人才任用"
	btn(Rect2(734,839,211,43),text+"   R",council.open.bind(self,true),0,has_city,"",17)
	var hint=KIND_FULL[SITES[i][1]]+"内政" if own else "据点内政"
	if own and war.facility(i).kind>=0:
		var city=war.facility(i)
		hint="%s在建  余 %.1f 时"%[war.catalog(i)[city.kind].name,(city.due-s.tick)/10.0]
	btn(Rect2(959,839,216,43),hint+"   I",council.open.bind(self),0,s.player in s.owners,"",17)
	btn(Rect2(1190,839,216,43),"前线军情   J",open_intel,1 if alerts else 0,true,"",17)

func home():
	var i=War.HOME[war.s.player]
	if war.s.owners[i]!=war.s.player:
		i=war.s.owners.find(war.s.player)
	if i>=0:
		reset_view()
		choose(i)

func targets():
	box(Rect2(0,746,1440,154),Color(INK,0.97))
	line(0,746,1440,746,GOLD,2)
	label("从%s出发"%SITES[chosen_site][0],34,783,25)
	txt("选择地图上的据点或下方目的地     /     绿色增援，朱色攻取。途中须经过己方据点。",259,784,17,PAPER)
	choice_rects.clear()
	for i in SITES.size():
		var path=reachable(i)
		if path.is_empty():
			continue
		var rect=Rect2(34+choice_rects.size()*172,817,161,54)
		choice_rects[i]=rect
		btn(rect,"%s  %.1f时"%[SITES[i][0],life.routes.travel(path)/10.0],prepare.bind(i),2 if war.s.owners[i]==war.s.player else 1,true,"",17)

func curtain(rect):
	box(MAP,Color(0.025,0.047,0.046,0.58))
	hits.clear()
	frame(rect)

func orders():
	curtain(Rect2(244,102,952,697))
	var path=life.routes.find(chosen_site,destination,war.s.owners)
	var names=[]
	for i in path:
		names.append(SITES[i][0])
	var own=war.s.owners[destination]==war.s.player
	var t=life.routes.travel(path,urgent)
	var cost=war.supply(path,size_order,urgent)
	var danger=alerts.filter(func(a):return a.at==destination)
	var blocking=alerts.filter(func(a):return a.at==chosen_site and war.intercept_target(a)==destination)
	var grain=war.s.grain[chosen_site]
	var title_text="调将赴任" if size_order==0 else ("急行驰援" if urgent else "调兵增援")
	label(title_text if own else ("驿道拦截" if blocking else "发兵攻取"),290,153,31,PAPER)
	txt("%s     /     行程 %.1f 小时"%[life.routes.mode(path),t/10.0],1147,155,19,GOLD,2)
	var actors=war.officers(chosen_site)
	var team=formation.units
	btn(Rect2(521,128,278,46),("编队  ·  %d 将   U"%team.size() if team else "编队  ·  主副将与军师   U"),formation.open.bind(self),2,size_order>0,"",17)
	var route="  →  ".join(names)
	var width=600 if actors.size()>4 else 850
	var size=22
	while size>13 and body.get_string_size(route,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	txt(route,290,211,size,PAPER)
	rule(290,246,860)
	if actors.size()>4:
		var last=(actors.size()-1)/4
		btn(Rect2(906,189,80,40),"上页",func():order_page-=1,0,order_page>0,"",16)
		txt("%d / %d"%[order_page+1,last+1],1028,210,16,GOLD,1)
		btn(Rect2(1068,189,80,40),"下页",func():order_page+=1,0,order_page<last,"",16)
	var listed=actors.slice(order_page*4,(order_page+1)*4)
	for k in listed.size():
		var id=listed[k]
		var x=290+218*k
		var rect=Rect2(x,271,204,96)
		box(rect,Color("385541") if deploying(id) else PANEL,GOLD if deploying(id) else EDGE,2)
		portrait(War.HERO[id].portrait,x+7,278,82)
		label(War.HERO[id].name,x+101,301,22,PAPER)
		var position_in_team=team.map(func(u):return u.hero).find(id)
		txt("%s %d"%[War.Corps.ROLES[position_in_team],team[position_in_team].men] if position_in_team>=0 else "武力 %d"%War.HERO[id].force,x+101,339,16,GOLD)
		if id==war.governor(chosen_site):
			box(Rect2(x+7,333,82,27),Color(INK,0.92))
			txt("太守",x+48,347,15,GOLD,1)
		bind_hit(rect,select_hero.bind(id))
	label("出征兵力",290,414,22)
	btn(Rect2(475,389,62,52),"−",adjust.bind(-10,0),0,size_order>maxi(10,10*team.size()))
	txt(size_order,597,415,23,PAPER,1)
	btn(Rect2(655,389,62,52),"+",adjust.bind(10,0),0,size_order<max_size())
	for j in 3:
		btn(Rect2(753+135*j,389,125,52),["半数","75%","最多"][j],set_fraction.bind([0.5,0.75,1.0][j]),0,max_size()>0,"",17)
	if own:
		btn(Rect2(909,457,131,51),"急行 · 双粮" if urgent else "普通行军",func():urgent=not urgent,2 if urgent else 0,size_order>0,"",16)
		btn(Rect2(1052,457,94,51),"仅调将",officer_only,2,true,"",16)
	label("随军运粮",290,482,22)
	btn(Rect2(475,456,62,52),"−",adjust.bind(0,-10),0,cargo>0)
	txt(cargo,597,482,23,PAPER,1)
	btn(Rect2(655,456,62,52),"+",adjust.bind(0,10),0,size_order>0 and cargo+cost+10<=grain)
	txt("耗粮 %d / %d"%[cost,grain],753,482,16,GOLD)
	rule(290,540,860)
	var power=War.Corps.power(war,hero,size_order,team)
	var fatigue=war.s.campaign.fatigue[hero]
	txt("主将疲劳 %d → %d"%[fatigue,mini(100,fatigue+(22 if urgent else 10))],1148,523,15,GOLD,2)
	var guard=war.defense(destination)
	txt("出发后留守 %d 人     ·     粮余 %d"%[war.s.men[chosen_site]-size_order,grain-cargo-cost],290,584,19,PAPER)
	if deploying(war.governor(chosen_site)):
		var city=war.s.cities[chosen_site]
		var warning="离城后自动卸任太守"
		if city.kind>=0:
			var delay=War.People.duration(city.work,-1)-(city.due-war.s.tick)
			warning+="，工期延长 %.1f 小时"%(delay/10.0)
		txt(warning,1147,584,16,DANGER,2)
	elif not own:
		var joined=war.s.armies.filter(func(o):return not o.has("task") and o.side==war.s.player and o.men and o.path[-1]==destination and absi(war.remaining(o)-t)<=War.Corps.WINDOW)
		if joined:
			txt("可与%s军会战，下方只估算本队"%War.HERO[joined.front().hero].name,1147,584,16,GOLD,2)
	elif size_order>0:
		txt("枝江港接应，急援航时减至 65%，耗粮加倍" if war.routes.reception(path) else "急行军省时约四分之一，行军耗粮加倍",1147,584,16,GOLD,2)
	if own:
		if danger:
			var eta=danger[0].eta
			var relief=urgent and t>=eta and t-eta<=War.Corps.WINDOW
			var arrival="预计开战后 %.1f 秒增援"%(3.0+(t-eta)*0.5) if relief else margin_text(eta-t)
			txt("首支敌军 %.1f 小时后抵达    /    %s"%[eta/10.0,arrival],290,635,19,JADE if t<eta else (GOLD if relief else DANGER))
		else:
			txt("仅派武将赴任，驻军与存粮不变。" if size_order==0 else "抵达后合兵，携带的粮草存入目的地。",290,635,19,JADE)
	elif blocking:
		var enemy=blocking[0].order
		txt("迎击%s %d 人    /    战力 %d 对 %d    ·    胜后继续攻取%s"%[War.HERO[enemy.hero].name,enemy.men,power,war.column_power(enemy),SITES[destination][0]],290,635,19,DANGER)
	elif destination==War.Siege.SITE:
		var siege=war.siege_estimate(hero,size_order,cargo,team)
		var hint="待冲车" if siege.ram else "强攻（带 %d 粮可等冲车）"%War.Siege.RAM_COST
		if War.Campaign.hp(war)==0:hint="城门未修，直接接战"
		txt("按现有驻军估算   ·   %s%s   ·   城下损失 %d   ·   破城后战力 %d 对 %d"%[hint,"，敌抢修" if siege.repair else "",siege.loss,siege.power,guard],290,635,18,JADE if siege.power>guard else DANGER)
	elif destination==War.Battle.Pass.SITE:
		var estimate=war.gate_plan.forecast(war,hero,size_order,t,0,-1,-1,team)
		var result="预计破关，余 %d 人"%estimate.left if estimate.win else "预计受阻，敌余 %d 人"%estimate.enemy_left
		var line_text="战力 %d 对 %d   ·   守军 %d 人   ·   默认攻关%s   ·   我军损失 %d 人"%[power,estimate.power[1],estimate.defenders,result,estimate.loss]
		txt(line_text,290,635,19,JADE if estimate.win else DANGER)
		txt("计入能赶上的援兵，临阵指挥可改变战果",1147,666,16,DIM,2)
	else:
		txt("我方战力 %d   /   守方 %d     ·     %s"%[power,guard,"目前占优，抵达后可亲自指挥" if power>guard else "兵力不足，建议增兵"],290,635,19,JADE if power>guard else Color("ef9d76"))
	var from=R.forecast(war,chosen_site,-size_order,-cost-cargo,0,deploying(war.governor(chosen_site)))
	if cost+cargo<=grain:
		txt("留守  "+R.summary(from),290,666,16,DANGER if from.net<0 else DIM)
		if own:
			var to=R.forecast(war,destination,size_order,cargo,t)
			txt("抵达后  "+R.summary(to),1147,666,16,DANGER if to.debt or to.net<0 else JADE,2)
	btn(Rect2(291,691,204,60),"返回军情  Esc" if from_intel else "重选目标  Esc",back,0)
	btn(Rect2(509,691,236,60),"连续发令  ⇧ 回车",send.bind(true),2,cost+cargo<=grain,"",18)
	var order_text="下令并随军   /   回车"
	if actors.size()>4:
		order_text="派遣%s并随军   /   回车"%War.HERO[hero].name
	btn(Rect2(760,691,389,60),order_text if cost+cargo<=grain else "存粮不足",send,1,cost+cargo<=grain)

func officer_only():
	formation.reset()
	urgent=false
	size_order=0
	cargo=0

func adjust(n,g):
	size_order+=n
	if n: formation.resize(size_order)
	cargo+=g

func select_hero(id):
	if formation.units:
		for u in formation.units:
			if u.hero==id:
				u.hero=hero
		formation.units[0].hero=id
	hero=id

func march_status():
	var order=current_order(following)
	if order==null:
		for o in war.s.armies:
			if o.side==war.s.player:
				order=o
				break
	if order==null:
		return
	var a=order.path[order.leg]
	var b=order.path[order.leg+1]
	var rect=Rect2(26,105,365,91)
	box(rect,Color(INK,0.94),EDGE)
	var leader=L.freight_name(order)+" %d 粮"%order.cargo if order.get("task")=="convoy" else ("截粮轻骑" if order.has("task") else War.HERO[order.hero].name)
	txt("%s  ·  %s → %s"%[leader,SITES[a][0],SITES[b][0]],42,131,18,PAPER)
	var mode="急行" if order.get("urgent",false) else ("行船" if life.routes.afloat(a,b) else "行军")
	if order.has("task"):
		mode=("返程" if order.leg else "截粮") if order.task=="raid" else ("运粮船" if life.routes.afloat(a,b) else "粮车")
	txt("%s    余 %.1f 小时"%[mode,war.remaining(order)/10.0],42,166,16,GOLD)
	btn(Rect2(247,149,129,34),"看全景" if following>=0 else "跟随",follow.bind(order.id),2,true,"",15)
	var ratio=1.0-float(war.remaining(order))/war.travel_time(order)
	line(27,194,27+363*ratio,194,GOLD,3)

func confirmation():
	curtain(Rect2(383,227,674,446))
	var active=previous_panel not in ["lords","end"] and not (previous_panel in ["archive","campaign"] and command.previous in ["lords","end"])
	label("退出荆州风云？" if quitting else "返回主界面？",720,301,32,PAPER,1)
	if active:
		var warning="保存会覆盖上次的战局。放弃进度将保留上次的存档。" if FileAccess.file_exists(save_path) else "这局还没有保存。放弃进度后将无法继续本局。"
		if previous_panel=="battle" and war.pending:
			warning="此时保存将保留交战前的兵力，读档后重新布阵。"
		txt(warning,720,370,18,DIM,1)
		btn(Rect2(440,412,560,55),"保存并退出" if quitting else "保存并返回",finish_leave.bind(true),2)
		btn(Rect2(440,491,560,55),"不保存，退出游戏" if quitting else "放弃进度，返回主界面",finish_leave,1)
	else:
		btn(Rect2(440,412,560,55),"退出游戏",finish_leave,1)
	btn(Rect2(440,570,560,55),"取消  Esc",back)

func dialog_panel():
	curtain(Rect2(326,143,788,614))
	var x=378
	if panel=="log":
		label("前线军报",x,195,31)
		for k in mini(10,war.s.events.size()):
			txt(war.s.events[k],x,250+39*k,18,PAPER if k==0 else DIM)
		btn(Rect2(x,664,685,54),"返回战局",back)
	elif panel=="menu":
		label("荆州军帐",x,200,32,PAPER)
		txt("%s军    /    %s    /    据点 %d 处"%[War.LORD[war.s.player],war.date_text(),war.s.owners.count(war.s.player)],x,260,18,DIM)
		btn(Rect2(x,310,685,57),"继续战局",back,1)
		btn(Rect2(x,384,330,57),"保存进度",save_game,2)
		btn(Rect2(x+355,384,330,57),"玩法说明",func():panel="help")
		btn(Rect2(x,458,685,57),"保存并返回主界面",save_game.bind(true))
		btn(Rect2(x,532,685,57),"重选势力",confirm_leave.bind(false))
		btn(Rect2(x,637,330,57),"退出游戏",confirm_leave.bind(true),3)
		btn(Rect2(x+355,637,330,57),"存档管理   M",command.archive.bind(self),2)
	elif panel=="help":
		label("荆州用兵",x,197,31)
		var lines=["占领全部九处据点，等在途敌军全部退场即可获胜。","军令按 U 编队，最多三将，按 Shift + 回车连续发令。","地图按 U 查看军团，可分兵、合兵或在出发前改令。","驿道上相向的敌军会交战。战前可亲自指挥或快速结算。","按 I 建设据点。关隘建营寨、港口建水军营后可征兵。","同攻一地或急援守军，末段晚到两小时内仍可入阵。","按空格暂停，1 / 2 / 3 调速，F 全景，C 近观，H 隐藏。","按 J 查军情，派援军或驿道拦截。急行军消耗双倍行军粮。"]
		lines.append("城池按 R 招募人才或任命太守。太守离城将卸任。")
		lines.append("按 L 调粮、截粮或设补给计划。断粮时守军战力降低 25%。")
		for i in lines.size():
			txt(lines[i],x,253+i*41,18,PAPER)
		btn(Rect2(x,661,685,54),"返回军帐",back)
	else:
		label("一统荆州" if war.s.outcome>0 else "兵败荆州",720,273,48,GOLD,1)
		txt("%s军    /    %s"%[War.LORD[war.s.player],war.date_text()],720,363,22,PAPER,1)
		var c=war.s.campaign
		var f=war.s.player
		txt("交战 %d 场    获胜 %d 场    攻克 %d 次    伤愈 %d 人"%[c.battles[f],c.wins[f],c.captures[f],c.healed[f]],720,417,19,DIM,1)
		btn(Rect2(x,460,685,50),"查看征战史册",command.open.bind(self,2),2)
		btn(Rect2(x,532,685,57),"重选势力  Esc",choose_lord,1)
		btn(Rect2(x,611,685,57),"退出游戏",confirm_leave.bind(true))

func _draw():
	if panel=="battle":
		return
	if panel=="confirm" and combat!=null:
		draw_texture_rect(combat.stage.get_texture(),MAP,false)
		confirmation()
		if time<expires:
			txt(note,720,153,19,PAPER,1)
		return
	if panel=="tour":
		super()
		return
	hits.clear()
	if war==null:
		return
	life.lights(self)
	if not pins:
		if pointer.x>1200 and pointer.y<112:
			btn(Rect2(1271,28,137,46),"显示地名  H",toggle_labels,3,true,"",16)
		return
	if panel in ["archive","campaign"]:
		command.draw(self)
		if time<expires:txt(note,720,110,16,GOLD,1)
		return
	alerts=war.threats()
	if panel=="formation":
		formation.draw(self)
		return
	if panel=="armies":
		formation.draw_armies(self)
		return
	if panel=="city":
		council.draw(self)
		return
	if panel=="grain":
		grain_board.draw(self)
		return
	if view.distance>80 and panel=="target":
		for i in SITES.size():
			if reachable(i) and i in life.routes.links[chosen_site]:
				route_line([chosen_site,i],Color("ffda86"))
	if panel=="" and view.distance>60:
		for order in war.s.armies:
			if order.side==war.s.player:
				route_line(order.path.slice(order.leg),JADE if order.get("task")=="convoy" else Color("fae59b"))
		for alert in alerts:
			route_line(alert.path,Color("ff7356"))
	draw_sites()
	if panel=="lords" or (panel=="confirm" and previous_panel=="lords"):
		hits.clear()
		draw_lords()
	else:
		army_labels()
		header()
		if panel=="target":
			targets()
		else:
			footer()
			if panel=="":
				march_status()
				var count=formation.columns(war).size()
				btn(Rect2(27,622,225,45),"军团  ·  在途 %d   U"%count,formation.inspect_armies.bind(self),2 if count else 0,true,"",17)
				var camp=war.s.campaign
				var tag="战后整备   K"
				if chosen_site==War.Siege.SITE and camp.damage:
					tag="城门 %d / %d   K"%[War.Campaign.hp(war),War.Campaign.maximum(war)]
				elif camp.wounded[chosen_site]:
					tag="伤兵 %d   ·   整备 K"%camp.wounded[chosen_site]
				btn(Rect2(27,679,225,47),tag,command.open.bind(self),2,true,"",17)
				btn(Rect2(1080,679,325,47),command.mission(war.s) if camp.tutorial else "征战史册",command.open.bind(self,1 if camp.tutorial else 2),0,true,"",16)
				if alerts:
					var a=alerts.front()
					btn(Rect2(947,99,458,50),"%s告急    %s %d 人    %.1f 小时后抵达    J"%[SITES[a.at][0],War.HERO[a.order.hero].name,a.order.men,a.eta/10.0],open_intel,1,true,"",17)
				grain_warning()
				var msg=war.s.events.front()
				var width=body.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+44
				box(Rect2(720-width/2.0,688,width,39),Color(INK,0.9),Color(EDGE,0.6))
				txt(msg,720,708,16,PAPER,1)
			elif panel=="intel":
				intel()
			elif panel=="order":
				orders()
			elif panel!="confirm":
				dialog_panel()
	if panel=="confirm":
		confirmation()
	if time<expires:
		box(Rect2(431,95,578,43),INK,GOLD)
		txt(note,720,117,17,PAPER,1)

func open_plans():
	grain_board.open(self)
	grain_board.show_plans(war)

func grain_warning():
	var low=L.low_posts(war)
	var y=160 if alerts else 99
	var stopped=War.Plans.alert(war.s)
	if stopped>=0:
		var p=war.s.plans[stopped]
		btn(Rect2(982,y,423,45),"%s → %s 停运   ·   %s   查看计划"%[SITES[stopped][0],SITES[p.to][0],p.hold],open_plans,1,true,"",16)
		y+=55
	var urgent_supply=low and R.urgent(war,low.front())
	if urgent_supply:
		var i=low.front()
		var status="午夜将断粮" if not war.s.unfed[i] else "断粮 · 缺 %d 粮"%war.s.unfed[i]
		btn(Rect2(1040,y,365,45),"%s%s    调粮  L"%[SITES[i][0],status],grain_board.open.bind(self),1,true,"",17)
		y+=55
	for order in war.s.armies:
		if order.get("task")!="convoy":
			continue
		var intercept=L.options(war,war.s.player,order)
		var risk=order.side==war.s.player and L.raid_for(war,order.id)!=null
		if risk and stopped>=0 and war.s.plans[stopped].cart==order.id:
			continue
		if intercept or risk:
			var text="敌骑截粮" if risk else "可派骑截粮"
			btn(Rect2(1040,y,365,45),"%s   ·   %s军 %d 粮   L"%[text,War.SEAL[order.side],order.cargo],grain_board.open.bind(self,true,order.id),1 if risk else 2,true,"",16)
			return
	if low and not urgent_supply:
		var i=low.front()
		var cover=L.incoming(war,i)
		var msg="%s储粮低于建议 %d"%[SITES[i][0],L.shortage(war,i)]
		msg+="   在途 %d"%cover if cover else "   调拨粮草"
		btn(Rect2(1040,y,365,45),msg+"   L",grain_board.open.bind(self),0,true,"",16)

func margin_text(ticks):
	if ticks==0:
		return "同刻抵达，敌军先交战"
	return ("提前 %.1f 小时" if ticks>0 else "晚到 %.1f 小时")%(abs(ticks)/10.0)

func open_intel():
	pins=true
	dragging=0
	expires=0
	panel="intel"
	alerts=war.threats()
	var own=chosen_site if war.s.owners[chosen_site]==war.s.player else war.s.owners.find(war.s.player)
	select_front(alerts.front().at if alerts else own)

func select_front(at):
	port_plans=false
	intel_site=at
	threat_index=0
	timely_only=false

func locate_front():
	back()
	zoom_to(intel_site)

func mobilize(origin,at,rush):
	choose(origin)
	prepare(at)
	if panel!="order":
		return
	from_intel=true
	urgent=rush
	size_order=mini(size_order,war.affordable(life.routes.find(origin,at,war.s.owners),urgent))

func intel():
	curtain(Rect2(84,78,1272,744))
	label("前 线 军 情",124,126,32,PAPER)
	txt("%s    /    %s    ·    战局暂停"%[War.LORD[war.s.player],war.date_text()],350,129,18,GOLD)
	btn(Rect2(716,105,145,46),"粮道   L",grain_board.open.bind(self),0,true,"",17)
	btn(Rect2(875,105,235,46),"遇袭自动暂停   "+("开" if auto_pause else "关"),func():auto_pause=not auto_pause,2 if auto_pause else 0,true,"",17)
	btn(Rect2(1128,105,186,46),"返回地图   J",back,0,true,"",17)
	rule(123,174,1192)
	if intel_site<0:
		txt("暂无据点，等待在途部队夺回立足之地。",720,438,22,PAPER,1)
		return
	line(627,196,627,777,Color(EDGE,0.65))
	garrison_table()
	if port_plans:
		preload("res://jingzhou/harbour_board.gd").draw(self,war)
	else:
		front_detail()

func garrison_table():
	txt("据点",138,207,16,GOLD)
	txt("驻军",265,207,16,GOLD,1)
	txt("粮草",335,207,16,GOLD,1)
	txt("驻将",402,207,16,GOLD,1)
	txt("军情",529,207,16,GOLD,1)
	var sites=[]
	var first={}
	for a in alerts:
		if a.at not in first:
			first[a.at]=a
			sites.append(a.at)
	for i in SITES.size():
		if war.s.owners[i]==war.s.player and i not in sites:
			sites.append(i)
	for j in sites.size():
		var i=sites[j]
		var y=250+j*40
		var r=Rect2(122,y-19,475,38)
		var selected=i==intel_site
		var hover=r.has_point(pointer)
		box(r,Color("364943") if selected or hover else (PANEL if j%2==0 else INK),GOLD if selected else null)
		if i in first:
			box(Rect2(123,y-18,4,36),RED)
		txt(SITES[i][0],138,y,18,PAPER)
		txt(war.s.men[i],265,y,17,PAPER,1)
		txt(war.s.grain[i],335,y,17,DANGER if L.shortage(war,i)>0 else PAPER,1)
		txt(war.officers(i).size(),402,y,17,DIM,1)
		var border=life.routes.links[i].any(func(n):return war.s.owners[n]!=war.s.player)
		var status="边境" if border else "腹地"
		txt("%.1f 时后遇袭"%(first[i].eta/10.0) if i in first else status,529,y,16,DANGER if i in first else DIM,1)
		bind_hit(r,select_front.bind(i))
	var y=266+sites.size()*40
	rule(125,y,468)
	txt("荆州水陆形势",126,y+27,17,GOLD)
	txt("江运",453,y+27,15,Color("8acacb"))
	txt("驿道",535,y+27,15,GOLD)
	line(424,y+27,445,y+27,Color("8acacb"),3)
	line(506,y+27,527,y+27,GOLD,3)
	# Schematic positions keep the closely spaced river posts legible.
	var mid=(y+798)*0.5
	var scale=minf(2.0,(754-y)/130.0)
	var points=[]
	for p in [Vector2(150,-27),Vector2(206,-19),Vector2(270,-31),Vector2(328,-17),Vector2(385,0),Vector2(425,27),Vector2(493,35),Vector2(566,25),Vector2(495,-28)]:
		points.append(Vector2(p.x,mid+p.y*scale))
	for i in points.size():
		for n in life.routes.links[i]:
			if n>i:
				draw_line(points[i],points[n],Color("8acacb") if life.routes.afloat(i,n) else GOLD,2,true)
	for a in alerts:
		for j in range(1,a.path.size()):
			draw_line(points[a.path[j-1]],points[a.path[j]],DANGER,4,true)
	for i in points.size():
		var p=points[i]
		if intel_site==i:
			draw_arc(p,14,0,TAU,32,GOLD,1.5,true)
		draw_circle(p,9,DANGER if i in first else PAPER)
		draw_circle(p,7,War.COLOR[war.s.owners[i]])
		txt(SITES[i][0],p.x,p.y+(-25 if i in [0,2,4,7,8] else 25),15,PAPER if i in sites else DIM,1)
		if i in sites:
			bind_hit(Rect2(p-Vector2(20,20),Vector2(40,40)),select_front.bind(i))

func front_detail():
	var at=intel_site
	var incoming=alerts.filter(func(a):return a.at==at)
	label(SITES[at][0],661,214,29,PAPER)
	txt("防守 %d    /    驻将  %s"%[war.defense(at),stationed_names(at,2)],768,214,16,GOLD)
	if at!=War.Harbour.SITE or not incoming or war.intercept_target(incoming[threat_index])<0:
		btn(Rect2(1076,193,105,42),"内政  I",council.open.bind(self),0,true,"",16)
	btn(Rect2(1192,193,122,42),"定位",locate_front,0,true,"",17)
	var card=Rect2(662,256,652,128)
	if incoming:
		var a=incoming[threat_index]
		var order=a.order
		box(card,Color("3c2925"),Color("a46349"))
		portrait(War.HERO[order.hero].portrait,678,273,94)
		txt("%s军   %s率 %d 人来袭"%[War.SEAL[order.side],War.HERO[order.hero].name,order.men],793,284,21,PAPER)
		txt("自%s出发    ·    进攻战力 %d"%[SITES[order.path[0]][0],war.column_power(order)],793,319,16,DIM)
		txt("预计 %.1f 小时后抵达"%(a.eta/10.0),793,355,20,DANGER)
		var target_site=war.intercept_target(a)
		if at==War.Harbour.SITE:
			if target_site>=0:
				btn(Rect2(1076,193,105,42),"驿道拦截",mobilize.bind(at,target_site,false),0,true,"",16)
			btn(Rect2(1134,275,160,46),"港口接援",func():port_plans=true,1,true,"",17)
		else:
			btn(Rect2(1134,275,160,46),"驿道拦截" if not life.routes.afloat(a.path[-2],at) else "水路无法拦截",mobilize.bind(at,target_site,false),1,target_site>=0,"",16)
		if incoming.size()>1:
			btn(Rect2(1134,330,160,37),"下一支   %d / %d"%[threat_index+1,incoming.size()],func():threat_index=(threat_index+1)%incoming.size(),0,true,"",16)
		else:
			txt("共 1 支来军",1214,350,15,DIM,1)
	else:
		box(card,PANEL,EDGE)
		var border=[]
		for n in life.routes.links[at]:
			if war.s.owners[n]!=war.s.player:
				border.append("%s %d"%( [SITES[n][0],war.s.men[n]] ))
		label("暂无敌军来袭",685,298,24,JADE)
		txt("相邻敌军    "+"     ".join(border) if border else "相邻据点均在我方控制之下",685,345,17,PAPER)
	var eta=incoming.front().eta if incoming else -1
	var reinforcements=[]
	for o in war.s.armies:
		if (not o.has("task") or o.get("escort",false)) and o.side==war.s.player and o.path[-1]==at and o.men>0:
			reinforcements.append(o)
	reinforcements.sort_custom(func(a,b):return war.remaining(a)<war.remaining(b))
	var info="暂无在途援军"
	if reinforcements:
		var lead=reinforcements.front()
		info="%d 支援军在途    /    %s率 %d 人先至，尚需 %.1f 小时"%[reinforcements.size(),(L.freight_name(lead) if lead.has("task") else War.HERO[lead.hero].name),lead.men,war.remaining(lead)/10.0]
	txt(info,663,415,17,JADE if reinforcements else DIM)
	if war.facility(at).kind>=0:
		var city=war.facility(at)
		var ticks=city.due-war.s.tick
		var status="%s  余 %.1f 时"%[war.catalog(at)[city.kind].name,ticks/10.0]
		if city.kind==War.Works.WALL and eta>=0:
			status="城防完工后 %d"%war.defense(at,1) if ticks<=eta else "城防赶不上首战"
		txt(status,1314,415,16,GOLD,2)
	rule(662,444,652)
	label("调兵驰援",662,480,22,PAPER)
	txt("按首支敌军抵达时间比较" if incoming else "选择出发地与行军方式",793,481,16,DIM)
	if incoming:
		btn(Rect2(1134,461,180,39),"仅看可赶到  ✓" if timely_only else "仅看可赶到",func():timely_only=not timely_only,2 if timely_only else 0,true,"",16)
	var row=0
	var options=war.relief(at)
	for option in options:
		var y=536+row*56
		if timely_only and option.normal>=eta and (option.urgent>eta+War.Corps.WINDOW or not option.limit):
			continue
		var i=option.origin
		txt(SITES[i][0],662,y,18,PAPER)
		txt("驻 %d"%war.s.men[i],741,y,16,DIM)
		for rush in [false,true]:
			var t=option.urgent if rush else option.normal
			var ok=not rush or option.limit>0
			var text=("急行" if rush else "普通")+" %.1f 时"%(t/10.0)
			if not ok:
				text="急行粮草不足"
			elif eta>=0:
				text+=" · "+("早 %.1f 时"%((eta-t)/10.0) if t<eta else ("同刻后到" if t==eta else "晚 %.1f 时"%((t-eta)/10.0)))
			var can_join=rush and ok and eta>=0 and t>=eta and t<=eta+War.Corps.WINDOW
			if can_join:
				text="急行 %.1f 时 · 可入阵"%(t/10.0)
			btn(Rect2(828+int(rush)*249,y-22,237,44),text,mobilize.bind(i,at,rush),2 if t<eta or can_join else 0,ok and (not timely_only or t<eta or can_join),"",16)
		row+=1
	if not row:
		txt("没有能抢在敌军前到达的援军" if timely_only else "暂无有将、有粮且道路相通的援军",663,546,18,DIM)
	if incoming and row<=2 and (options or reinforcements):
		arrival_chart(incoming.front(),options,reinforcements)
	txt("直达枝江港的急援船用时 65%，陆路急行用时 75%，均耗双粮。" if at==War.Harbour.SITE else "急行军耗双倍行军粮，行程缩短约四分之一。途中交战可能影响抵达。",662,769,16,GOLD)


func arrival_chart(first,options,reinforcements):
	var bars=[[War.HERO[first.order.hero].name+"来袭",first.eta,DANGER]]
	if reinforcements:
		var lead=reinforcements.front()
		bars.append([(L.freight_name(lead) if lead.has("task") else War.HERO[lead.hero].name)+"在途",war.remaining(lead),JADE])
	elif options:
		var reserve=options.front()
		var site=SITES[reserve.origin][0]
		bars.append([site+"普通",reserve.normal,GOLD])
		if reserve.limit:
			bars.append([site+"急行",reserve.urgent,JADE])
	var longest=first.eta
	for entry in bars:
		longest=maxi(longest,entry[1])
	var top=748-37*bars.size()
	box(Rect2(662,top-9,652,37*bars.size()+5),DEEP)
	var mark=806+340.0*first.eta/longest
	line(mark,top-4,mark,737,Color(DANGER,0.6))
	for j in bars.size():
		var bar=bars[j]
		var y=top+12+37*j
		var x=806+340.0*bar[1]/longest
		txt(bar[0],682,y,16,bar[2])
		line(806,y,1146,y,PANEL,4)
		line(806,y,x,y,bar[2],4)
		diamond(x,y,5,bar[2])
		txt(war.date_text(bar[1]),1294,y,16,PAPER,2)
