extends "res://gorge/atlas.gd"

const War=preload("res://jingzhou/war.gd")
const GUIDE=["据秭归守峡口，顺江争南津关","扼守夷陵，先取当阳或防守峡口","自江陵出发，经当阳进军夷陵"]
const RATE=[1,2,4]
var war
var panel="lords"
var destination=-1
var hero=-1
var size_order=0
var cargo=0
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
	route_index=0
	time=0.0
	chosen_site=0
	view.show_routes=false
	for i in SITES.size():
		view.flags[i].set_shader_parameter("tint",Panorama.SHADES[SITES[i][1]])
	reset_view()

func paint_flags():
	for i in SITES.size():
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

func begin(side):
	war=War.new(life.routes,side)
	resume_map(War.HOME[side])

func resume_map(index):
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

func restore_game():
	var saved=War.new(life.routes)
	saved.interactive=true
	if not saved.restore(save_path):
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
func practice(side=0):
	if panel!="lords" and not drilling:
		return
	if combat!=null:
		combat.hide()
		combat.queue_free()
		combat=null
	war=War.new(life.routes,side)
	war.interactive=true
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
		combat.restart.connect(practice,CONNECT_ONE_SHOT)
	else:
		combat.resolved.connect(war.complete_battle,CONNECT_ONE_SHOT)
	combat.dismissed.connect(return_from_combat,CONNECT_ONE_SHOT)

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
		war.advance(elapsed)
		if war.pending:
			begin_combat()
			return
		if tracked!=null:
			# A captured stop can end a march before its planned destination.
			follow_target=tracked.path[tracked.leg+1]
		if war.s.outcome!=0:
			panel="end"
			pins=true
			following=-1
			paused=true
		paint_flags()
	if following>=0:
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
		"end": choose_lord()
		"order": panel="target"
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
	elif panel=="lords" and event.keycode==KEY_B:
		practice()
	elif panel=="lords" and event.keycode==KEY_P:
		open_tour()
	elif panel=="lords" and event.keycode in [KEY_1,KEY_2,KEY_3]:
		begin(event.keycode-KEY_1)
	elif panel=="order" and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		send()
	elif can_move():
		match event.keycode:
			KEY_F: reset_view()
			KEY_C: zoom_to(chosen_site)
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
	hero=war.officers(chosen_site)[0]
	cargo=0
	set_fraction(0.75)
	panel="order"
	expires=0

func max_size():
	return maxi(0,int((war.s.men[chosen_site]-10)/10)*10)

func set_fraction(f):
	size_order=clampi(roundi(max_size()*f/10.0)*10,10,max_size()) if max_size()>0 else 0

func send():
	if war.dispatch(war.s.player,chosen_site,destination,hero,size_order,cargo):
		panel=""
		paused=false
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
		txt("%s  %s  %s"%[War.SEAL[order.side],War.HERO[order.hero].name,str(order.men) if order.men else "赴任"],c.x,c.y,16,PAPER,1)
		marker_rects[-order.id]=rect
		bind_hit(rect,follow.bind(order.id))

func draw_lords():
	box(Rect2(0,0,1440,85),Color(INK,0.97))
	line(0,84,1440,84,GOLD,2)
	label("荆 州 风 云",42,42,37,PAPER)
	line(285,18,285,66)
	txt("三方争衡    /    夺取沿江九处据点",316,43,20,GOLD)
	var has_save=FileAccess.file_exists(save_path)
	btn(Rect2(759 if has_save else 1008,19,189,46),"峡江巡游  P",open_tour,0,true,"",17)
	if has_save:
		btn(Rect2(967,19,231,46),"继续战局",restore_game,2,true,"",18)
	btn(Rect2(1216,19,190,46),"退出游戏  Esc",back,3,true,"",17)
	box(Rect2(0,658,1440,242),Color(INK,0.967))
	line(0,658,1440,658,GOLD,2)
	label("择 主 开 局",45,692,25)
	txt("点击势力或按 1 / 2 / 3 开局    ·    交战时可亲自指挥或快速结算",245,692,17,DIM)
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
	btn(Rect2(884,18,118,45),"全景  F",reset_view,0,true,"",16)
	btn(Rect2(1014,18,119,45),"隐去  H",toggle_labels,0,true,"",16)
	btn(Rect2(1145,18,114,45),"军报",func():panel="log",0,panel=="","",17)
	btn(Rect2(1270,18,143,45),"军帐  Esc" if panel=="" else "取消  Esc",back,0,true,"",17)

func footer():
	var i=chosen_site
	var s=war.s
	var side=s.owners[i]
	var own=side==s.player
	var list=war.officers(i)
	var names=[]
	for id in list:
		names.append(War.HERO[id].name)
	var yields=war.income(i)
	box(Rect2(0,746,1440,154),Color(INK,0.98))
	line(0,746,1440,746,GOLD,2)
	box(Rect2(26,771,49,49),War.COLOR[side],GOLD)
	label(War.SEAL[side],51,795,29,PAPER,1)
	label(SITES[i][0],94,794,32,PAPER)
	txt("%s   /   驻军 %d"%( [KIND_FULL[SITES[i][1]],s.men[i]] ),27,851,18,GOLD)
	line(258,770,258,875)
	txt("人口  %d      钱  %d     粮  %d"%[s.people[i],s.money[i],s.grain[i]],285,780,19,PAPER)
	txt("每日    粮 +%d    钱 +%d       防守 %d"%[yields[0],yields[1],war.defense(i)],285,821,17,GOLD)
	txt("驻将    "+("  ".join(names) if names else "无"),285,862,16,DIM)
	line(709,770,709,875)
	btn(Rect2(734,771,139,52),"近观  C",zoom_to.bind(i))
	var reason=war.recruit_reason(i)
	var terms=war.levy(i)
	btn(Rect2(884,771,224,52),"征兵  +%d"%terms[0] if reason=="" else reason,recruit,2,own and reason=="","",17)
	btn(Rect2(1119,771,287,52),("选择进军目标" if max_size()>0 else "调将回防") if own else "返回己方据点",target if own else home,1,not own or (not list.is_empty() and (max_size()>0 or s.owners.count(side)>1)),"",19)
	var hint="征兵消耗 40 钱、12 粮。选择进军目标后可派将。"
	if not own:
		hint="敌方据点。请从己方驻有武将的据点出发。"
	elif list.is_empty():
		hint="无驻将，可从其他据点调兵进驻。"
	elif s.men[i]<20:
		hint="兵少时可单独调将。若仅剩关港，可招募 20 名乡勇。"
	elif SITES[i][1]!=Region.CITY:
		hint="招募乡勇消耗 18 钱、6 粮。" if terms else "关隘有防御加成，港口贸易收入更高。"
	txt(hint,735,861,16,DIM)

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
		btn(rect,"%s  %d时"%[SITES[i][0],ceili(life.routes.travel(path)/10.0)],prepare.bind(i),2 if war.s.owners[i]==war.s.player else 1,true,"",17)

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
	var t=life.routes.travel(path)
	var cost=war.supply(path,size_order)
	var grain=war.s.grain[chosen_site]
	label(("调将赴任" if size_order==0 else "调兵增援") if own else "发兵攻取",290,153,31,PAPER)
	txt("%s     /     约 %d 小时"%[life.routes.mode(path),ceili(t/10.0)],1147,155,19,GOLD,2)
	txt("  →  ".join(names),290,211,22,PAPER)
	rule(290,246,860)
	var actors=war.officers(chosen_site)
	for k in actors.size():
		var id=actors[k]
		var x=290+218*k
		var rect=Rect2(x,271,204,96)
		box(rect,Color("385541") if id==hero else PANEL,GOLD if id==hero else EDGE,2)
		portrait(War.HERO[id].portrait,x+7,278,82)
		label(War.HERO[id].name,x+101,301,22,PAPER)
		txt("武力 %d"%War.HERO[id].force,x+101,339,16,GOLD)
		bind_hit(rect,select_hero.bind(id))
	label("出征兵力",290,414,22)
	btn(Rect2(475,389,62,52),"−",adjust.bind(-10,0),0,size_order>10)
	txt(size_order,597,415,23,PAPER,1)
	btn(Rect2(655,389,62,52),"+",adjust.bind(10,0),0,size_order<max_size())
	for j in 3:
		btn(Rect2(753+135*j,389,125,52),["半数","75%","最多"][j],set_fraction.bind([0.5,0.75,1.0][j]),0,max_size()>0,"",17)
	if own:
		btn(Rect2(1052,457,94,51),"仅调将",officer_only,2,true,"",16)
	label("随军运粮",290,482,22)
	btn(Rect2(475,456,62,52),"−",adjust.bind(0,-10),0,cargo>0)
	txt(cargo,597,482,23,PAPER,1)
	btn(Rect2(655,456,62,52),"+",adjust.bind(0,10),0,size_order>0 and cargo+cost+10<=grain)
	txt("行军耗粮 %d    /    存粮 %d"%[cost,grain],754,482,18,GOLD)
	rule(290,540,860)
	var power=war.attack(hero,size_order)
	var guard=war.defense(destination)
	txt("出发后留守 %d 人     ·     粮余 %d"%[war.s.men[chosen_site]-size_order,grain-cargo-cost],290,584,19,PAPER)
	if own:
		txt("仅派武将赴任，驻军与存粮不变。" if size_order==0 else "抵达后合兵，携带的粮草存入目的地。",290,635,19,JADE)
	else:
		txt("我方战力 %d   /   守方 %d     ·     %s"%[power,guard,"目前占优，抵达后可亲自指挥" if power>guard else "兵力不足，建议增兵"],290,635,19,JADE if power>guard else Color("ef9d76"))
	btn(Rect2(291,691,323,60),"重选目标  Esc",back,0)
	btn(Rect2(636,691,513,60),"下令并随军   /   回车" if cost+cargo<=grain else "存粮不足",send,1,cost+cargo<=grain)

func officer_only():
	size_order=0
	cargo=0

func adjust(n,g):
	size_order+=n
	cargo+=g

func select_hero(id):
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
	txt("%s  ·  %s → %s"%[War.HERO[order.hero].name,SITES[a][0],SITES[b][0]],42,131,18,PAPER)
	txt("%s    余 %d 小时"%["行船" if life.routes.afloat(a,b) else "行军",ceili(war.remaining(order)/10.0)],42,166,16,GOLD)
	btn(Rect2(247,149,129,34),"看全景" if following>=0 else "随军",follow.bind(order.id),2,true,"",15)
	var ratio=1.0-float(war.remaining(order))/life.routes.travel(order.path)
	line(27,194,27+363*ratio,194,GOLD,3)

func confirmation():
	curtain(Rect2(383,227,674,446))
	var active=previous_panel not in ["lords","end"]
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
		btn(Rect2(x,637,685,57),"退出游戏",confirm_leave.bind(true),3)
	elif panel=="help":
		label("荆州用兵",x,197,31)
		var lines=["占领全部九处据点，等在途敌军全部退场即可获胜。","从己方据点选目标、武将和兵力，前往友城可仅调将。","可途经己方据点。途中据点失守，部队就地交战。","驿道上相向的敌军会交战。战前可亲自指挥或快速结算。","各城每天可征兵一次。失去所有城池后，关港可募乡勇。","船队顺流较快。随军运粮遇战败会被敌军缴获。","按空格暂停，1 / 2 / 3 调速，F 全景，C 近观，H 隐藏。","点击军队名牌跟随，拖动地图可脱离跟随。"]
		for i in lines.size():
			txt(lines[i],x,263+i*45,18,PAPER)
		btn(Rect2(x,661,685,54),"返回军帐",back)
	else:
		label("一统荆州" if war.s.outcome>0 else "兵败荆州",720,273,48,GOLD,1)
		txt("%s军    /    %s"%[War.LORD[war.s.player],war.date_text()],720,363,22,PAPER,1)
		txt(war.s.events.front(),720,426,19,DIM,1)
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
	if view.distance>80 and panel=="target":
		for i in SITES.size():
			if reachable(i) and i in life.routes.links[chosen_site]:
				route_line([chosen_site,i],Color("ffda86"))
	if panel=="" and view.distance>60:
		for order in war.s.armies:
			if order.side==war.s.player:
				route_line(order.path.slice(order.leg),Color("fae59b"))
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
				var msg=war.s.events.front()
				var width=body.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+44
				box(Rect2(720-width/2.0,688,width,39),Color(INK,0.9),Color(EDGE,0.6))
				txt(msg,720,708,16,PAPER,1)
			elif panel=="order":
				orders()
			elif panel!="confirm":
				dialog_panel()
	if panel=="confirm":
		confirmation()
	if time<expires:
		box(Rect2(431,95,578,43),INK,GOLD)
		txt(note,720,117,17,PAPER,1)
