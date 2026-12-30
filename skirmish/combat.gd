extends "res://canvas.gd"

signal resolved(result)
signal change_field(side,field)
const Briefing=preload("res://skirmish/briefing.gd")
var desk=preload("res://skirmish/field_desk.gd").new()
var planning=false
var swap=-1
signal dismissed
signal regroup
signal restart(side)
var training=false
const War=preload("res://jingzhou/war.gd")
const Battle=preload("res://skirmish/battle.gd")
const Stage=preload("res://skirmish/stage.gd")
const KIND=["城下决战","关前决战","港口争夺","驿道遭遇"]
const FULL=Rect2(0,0,1440,900)
var stage
var campaign
var sim
var instant
var phase="deploy"
var prior=""
var rate=1
var selected=-1
var turning=false
var dirty=true
var hud=true
var sounds=preload("res://skirmish/sound.gd").new()

func setup(war,portraits,panorama):
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_fonts()
	textures=portraits
	campaign=war
	sim=Battle.new(war.pending)
	instant=war.fast_result(sim)
	stage=Stage.new()
	add_child(stage)
	stage.setup(sim,panorama)
	add_child(sounds)
	visibility_changed.connect(sync_audio)
	clip_contents=true

func sync_audio():
	sounds.freeze(not is_visible_in_tree() or phase in ["paused","retreat"])

func _process(delta):
	if not is_visible_in_tree():
		return
	time+=delta
	pointer=get_local_mouse_position()
	skin_step(delta,phase,sounds,hud)
	stage.cinema.set_shader_parameter("opacity",float(Mix.cinema))
	climate.update(delta if phase in ["deploy","running"] else 0.,sounds,climate.hour,21.,false,true)
	sounds.environment(("rain" if climate.rain>.48 else "wind") if phase in ["deploy","running"] else "",-34.)
	if phase=="running":
		sim.advance(minf(0.2,delta)*rate)
		sounds.update(sim,stage.tracking)
		if sim.result:
			finish()
		dirty=true
	if dirty or stage.near:
		stage.update(delta)
		dirty=false
	queue_redraw()

func finish():
	if phase=="report":
		return
	phase="report"
	hud=true
	sounds.finish(sim.result.winner==sim.player)
	turning=false
	resolved.emit(sim.result)

func fast():
	if phase!="deploy":
		return
	planning=false
	sim.advance(Battle.LIMIT)
	dirty=true
	finish()

func plan():
	if phase!="deploy": return
	planning=not planning
	swap=-1
	hits.clear()

func refresh():
	if phase=="deploy":
		instant=campaign.fast_result(sim)
	dirty=true

func place(lane):
	if swap<0:
		swap=lane
		return
	if sim.exchange(swap,lane):
		stage.legion.exchange(swap,lane)
		refresh()
	swap=-1

func set_form(index):
	if sim.formation(index): refresh()

func cycle(lane):
	select(lane)
	command((sim.ranks[3*sim.player+lane].mode+1)%3)

func autonomy(lane):
	sim.delegate(lane)
	refresh()

func hook(lane):
	if sim.flank(lane): refresh()

func pursuit():
	var t=sim.tactics
	t.pursue[sim.player]=not t.pursue[sim.player]
	refresh()

func posture(attack):
	var s=sim.siege
	if phase!="deploy" or not s or (not training and attack!=(sim.player==0)): return
	if s.posture(not s.cover if attack else s.cover,s.focus if attack else not s.focus):
		refresh()

func select(lane):
	selected=lane
	stage.lane=lane

func command(mode):
	sim.order(selected,mode)
	sounds.cue("order",-20)
	refresh()

func toggle():
	planning=false
	if phase in ["deploy","paused"]:
		if phase=="deploy":
			sounds.start()
		phase="running"
		sync_audio()
	elif phase=="running":
		phase="paused"
		sync_audio()
	elif phase=="report":
		dismissed.emit()

func retreat():
	prior=phase
	phase="retreat"
	sync_audio()

func cancel_retreat():
	phase=prior
	sync_audio()

func give_up():
	sim.withdraw()
	finish()

func change_speed():
	rate=3 if rate==1 else 1

func use_skill():
	if phase in ["running","paused"] and sim.cast(sim.player,selected):
		dirty=true

func switch_army():
	restart.emit(1-sim.player)

func follow_hero(detail=false):
	var officer=stage.legion.riders[sim.player]
	if officer!=null and officer.visible:
		if detail:
			stage.detail_camera()
		else:
			stage.hero_camera()
		dirty=true

func camera(close):
	if close:
		stage.close_camera()
	else:
		stage.reset_camera()
	dirty=true

func reserves():
	if sim.waves.slice(sim.joined).any(func(wave):return wave.side==sim.player):
		sim.reserve_lane=(sim.reserve_lane+2)%4-1
		refresh()

func _input(event):
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	var key=event.keycode
	if setting(key,sounds):return
	if desk.visible:
		if key in [KEY_ESCAPE,KEY_D]:desk.toggle(self)
		get_viewport().set_input_as_handled()
		return
	if key==KEY_D and phase in ["deploy","running","paused"]:
		desk.toggle(self)
	elif planning:
		match key:
			KEY_A,KEY_ESCAPE: plan()
			KEY_SPACE,KEY_ENTER: toggle()
			KEY_B:
				if training: switch_army()
	elif key==KEY_M:
		sounds.toggle()
	elif key==KEY_H and phase in ["deploy","running","paused"]:
		hud=not hud
		hits.clear()
	elif key==KEY_ESCAPE and not hud:
		hud=true
	elif training and key==KEY_B and phase in ["deploy","report"]:
		switch_army()
	elif training and phase=="deploy" and key==KEY_ESCAPE:
		dismissed.emit()
	elif phase=="retreat":
		if key==KEY_ESCAPE:
			cancel_retreat()
	elif phase=="report":
		if key in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:
			dismissed.emit()
	else:
		match key:
			KEY_SPACE,KEY_ENTER: toggle()
			KEY_ESCAPE:
				if phase!="deploy": toggle()
			KEY_0,KEY_1,KEY_2,KEY_3: select(key-KEY_1)
			KEY_Q,KEY_W,KEY_E: command([KEY_Q,KEY_W,KEY_E].find(key))
			KEY_R:
				if phase=="running": sim.drum()
			KEY_T: use_skill()
			KEY_V: rotate_line()
			KEY_B: reserves()
			KEY_A: plan()
			KEY_I:
				if selected>=0: autonomy(selected)
			KEY_P: pursuit()
			KEY_C: camera(true)
			KEY_G: follow_hero()
			KEY_Z: follow_hero(true)
			KEY_F: camera(false)
			KEY_TAB: change_speed()
	get_viewport().set_input_as_handled()

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
			pointer=event.position
			for j in range(hits.size()-1,-1,-1):
				if hits[j][0].has_point(event.position):
					press(hits[j][0],sounds)
					var action=hits[j][1]
					hits.clear()
					action.call()
					return
		if planning or desk.visible: return
		if event.button_index==MOUSE_BUTTON_RIGHT:
			turning=event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			var step=1.11 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else 0.9
			stage.zoom(pow(step,event.factor))
			dirty=true
	elif event is InputEventMouseMotion:
		if turning:
			var arc=PI if stage.detail else (1.22 if stage.near else 0.85)
			stage.turn=clampf(stage.turn-event.relative.x*0.004,-arc,arc)
			stage.angle=clampf(stage.angle+event.relative.y*0.15,5 if stage.tracking else 13,56)
			dirty=true
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hits.any(func(h):return h[0].has_point(event.position)) else Control.CURSOR_ARROW
	elif event is InputEventMagnifyGesture:
		stage.zoom(1.0/event.factor)
		dirty=true

func captain(side):
	var h=sim.clash.heroes[side]
	return War.HERO[h].name if h>=0 else "守备军"

func army_header(side):
	var left=side==sim.player
	var id=sim.clash.sides[side]
	var hero=sim.clash.heroes[side]
	var x=27 if left else 1331
	var base=128 if left else 883
	var dye=War.COLOR[id]
	if hero>=0:
		portrait(War.HERO[hero].portrait,x,15,82)
	else:
		box(Rect2(x,15,82,82),dye,GOLD)
		label(War.SEAL[id],x+41,56,36,PAPER,1)
	box(Rect2(base,18,44,32),dye,EDGE)
	label(War.SEAL[id],base+22,34,20,PAPER,1)
	label(captain(side),base+56,34,24,PAPER)
	var men=sim.result.left[side] if sim.result else sim.strength(side,true)
	txt(("余兵 %d / %d" if sim.result else "在阵 %d / %d")%[men,sim.clash.men[side]],base+429,34,18,GOLD,2)
	strength_bar(base,left,men,sim.clash.men[side],dye)
	txt(["攻方","守方"][side] if sim.clash.other==null else "野战",base,86,16,DIM)
	var choice=selected if left else -1
	var ability=Battle.SKILLS[sim.skill(side,choice)][0]
	var cooldown=ceili(sim.ready_at(side,choice)-sim.clock)
	if sim.commander(side,choice)!=hero:
		ability=War.HERO[sim.commander(side,choice)].name+" · "+ability
	if cooldown>0: ability+="  %d 秒"%cooldown
	if hero>=0:
		txt(ability,base+65,86,16,JADE if cooldown<=0 else DIM)
	var hungry=side==1 and sim.clash.get("hungry",false)
	txt(("断粮  " if hungry else "")+"战力  %d"%sim.clash.power[side],base+429,86,16,GOLD if hungry else DIM,2)

func overlay_ground():
	if stage.near or stage.tracking: return
	var lens=stage.lens
	var t=sim.tactics
	for lane in 3:
		var p=lens.unproject_position(Vector3(0,0.18,(lane-1)*9.2))
		var land=t.terrain[lane]
		if not Rect2(50,218,1340,492).has_point(p): continue
		var x=p.x+(95 if sim.gate or sim.siege else 0)
		box(Rect2(x-43,p.y-16,86,32),Color(Briefing.TERRAIN[land],0.92),EDGE)
		txt(t.LAND[land],x,p.y,16,PAPER,1)
		var r=sim.ranks[3*sim.player+lane]
		if r.hook:
			var points=PackedVector2Array()
			for q in [r.position,Vector2(-5,(lane-1)*13.5),Vector2(17.5,(lane-1)*13.5),Vector2(17.5,lane-1),sim.ranks[3*(1-sim.player)+1].position]:
				points.append(lens.unproject_position(Vector3(q.x,0.25,q.y)))
			for i in points.size()-1:
				draw_dashed_line(points[i],points[i+1],GOLD,2.5,9)
			var end=points[-1]
			var vector=points[-2].direction_to(end)*18
			poly([end,end-vector.rotated(0.43),end-vector.rotated(-0.43)],GOLD)

# Reserve the status strip as well as the text. When a second column arrives
# in the same lane, keep both badges tappable even at the viewport edge.
func badge_slot(p,used):
	var center=p.clamp(Vector2(94,219),Vector2(1346,717))
	for dx in [0.,172.,-172.]:
		for j in 15:
			var dy=float((j+1)/2)*74.*(-1 if j%2 else 1)
			var q=center+Vector2(dx,dy)
			if q.x<94 or q.x>1346 or q.y<219 or q.y>717:continue
			var rect=Rect2(q-Vector2(85,49),Vector2(170,73))
			if used.any(func(t):return t.intersects(rect)):continue
			used.append(rect)
			return q
	return center

func badges():
	if stage.tracking:
		return
	var used=[]
	if sim.field.duel_result and sim.clock<3.6:used.append(Rect2(481,220,478,177))
	if sim.joined<sim.waves.size():used.append(Rect2(490,159,640,80))
	for i in sim.ranks.size():
		var r=sim.ranks[i]
		var own=r.side==sim.player
		var age=sim.clock-r.hit
		if age<1.03 and r.last_loss>0:
			var at=Vector3(r.position.x,1.96+age*2.3,r.position.y)
			if not stage.lens.is_position_behind(at):
				var point=stage.lens.unproject_position(at)
				var dx=-25 if own else 25
				if point.y>140 and point.y<721:
					txt("−%d"%r.last_loss,point.x+dx+1,point.y+2,21,INK,1)
					txt("−%d"%r.last_loss,point.x+dx,point.y,21,Color("ffcf7f"),1)
		if r.routed:
			continue
		var p=stage.legion.flags[i].position
		if stage.lens.is_position_behind(p):
			continue
		var screen=stage.lens.unproject_position(p+Vector3.UP*1.6)
		var x=screen.x+(-95 if own else 115)
		var y=screen.y-7
		if i>=6 and not stage.near:
			screen=screen.clamp(Vector2(12,171),Vector2(1428,726))
		elif screen.x<0 or screen.x>1440 or y<111 or y>745:
			continue
		x=clampf(x,92,1348)
		y=clampf(y,226 if sim.siege and phase=="deploy" else (207 if sim.gate and 290<x and x<1150 else 158),717)
		if sim.ranks.size()>6 or sim.field.duel_result:
			var slot=badge_slot(Vector2(x,y),used)
			x=slot.x
			y=slot.y
		var rect=Rect2(x-81,y-21,162,42)
		var chosen=own and (selected==-1 or selected==r.lane)
		var dye=War.COLOR[sim.clash.sides[r.side]]
		var hit=clampf(1.0-(sim.clock-r.hit)*3.0,0,1)
		var deep=dye.darkened(0.53).lerp(RED,hit*0.67)
		draw_line(Vector2(x,y),screen,Color(GOLD,0.86),1.4,true)
		box(rect,Color(deep,0.95),GOLD if chosen else Color(INK,0.7),2 if chosen else 1)
		var status=Battle.TROOPS[r.troop]
		var urgent=r.morale<30 or sim.clock<r.recover
		if sim.active(r): status=Battle.SKILLS[r.skill][0]+"  %.1fs"%(r.until-sim.clock)
		elif sim.clock<r.recover: status="整队"
		elif urgent: status="危急"
		if r.delegate and not urgent and not sim.active(r):
			status="自主指挥"
		if sim.active(r) or urgent or r.delegate:
			box(Rect2(x-81,y-47,162,26),RED if urgent or not own else Color("286754"),GOLD)
			txt(status,x,y-34,16,PAPER,1)
		var wing=War.HERO[r.hero].name if r.hero>=0 and (i>=6 or sim.clash.get("lines",[[],[]])[r.side]) else Battle.WINGS[r.lane]
		txt(wing+" "+Battle.TROOPS[r.troop],x-76,y-2,14,PAPER)
		txt(("迂回" if r.hook in [1,2,3] else ("合击" if r.hook==4 else Battle.ORDERS[r.mode])),x+5,y-2,15,GOLD)
		txt(sim.deployed(r),x+70,y-2,16,PAPER,2)
		if sim.gate and r.reserve and not sim.active(r) and not urgent and not r.delegate:
			box(Rect2(x-81,y-45,106,24),Color(INK,0.94),EDGE)
			txt("预备 %d"%r.reserve,x-28,y-33,15,GOLD,1)
		line(x-79,y+18,x-79+158*r.morale/100.0,y+18,JADE if own else Color("ee8d6a"),3)
		if own:
			bind_hit(rect,select.bind(r.lane))
			bind_hit(Rect2(screen-Vector2(42,29),Vector2(84,58)),select.bind(r.lane))

func rotate_line():
	if phase in ["running","paused"] and sim.rotate(selected)>0:
		dirty=true

func choose_siege(engine):
	if phase!="deploy" or (not training and engine!=(sim.player==0)):
		return
	var s=sim.siege
	if engine and s.stone:s.bombard(false)
	if s.select(not s.ram if engine else s.ram,s.repair if engine else not s.repair):
		sim.ranks[1].position.x=-sim.ranks[1].facing.x*(14.8 if s.ram else 10.0)
		instant=campaign.fast_result(sim)
		dirty=true
		queue_redraw()

func siege_orders():
	var s=sim.siege
	if phase=="deploy":
		box(Rect2(118,124,1204,75),Color(INK,0.96),EDGE)
		var can_ram=s.hp>0 and s.cargo>=War.Siege.RAM_COST
		var can_fix=s.hp>0 and s.stock>=War.Siege.REPAIR_COST
		var attack="待冲车  ·  20 粮" if s.ram else "立即强攻"
		var defend="抢修  ·  20 粮" if s.repair else "常规守城"
		var own_attack=training or sim.player==0
		var own_defense=training or sim.player==1
		if own_attack and not can_ram:
			attack="强攻 · 缺随军粮"
		if own_defense and not can_fix:
			defend="守城 · 缺粮"
		if s.stone:attack="霹雳车 · 20 粮"
		elif s.cover: attack="盾车 + 冲车" if s.ram else "盾车掩护"
		if s.focus: defend="集射 + 抢修" if s.repair else "集中放箭"
		if not s.initial_hp:
			attack="直接接战"
			defend="城门已破"
		btn(Rect2(134,137,222,49),"攻  /  "+attack,choose_siege.bind(true),1 if s.ram else 0,own_attack and can_ram,"",17)
		btn(Rect2(370,137,220,49),"守  /  "+defend,choose_siege.bind(false),2 if s.repair else 0,own_defense and can_fix,"",17)
		var breach="未破城" if instant.wall_hp else "%.0f 秒破城"%instant.breached
		if not s.initial_hp: breach="城门已破"
		var win=instant.winner
		txt("快算    %s    ·    破城前攻方损失 %d    ·    %s余 %d 人"%[breach,instant.siege_loss,["攻方胜，","守方胜，"][win],instant.left[win]],615,148,19,GOLD)
		var control="演武可切换双方军令" if training else "点击切换我方军令"
		txt(control+("   /   霹雳车远攻，箭伤减半   ·   抢修 +40" if s.stone else "   /   冲车等 10 秒，破坏翻倍   ·   抢修 +40   ·   各耗 20 粮"),615,177,16,DIM)
	elif s.hp:
		var state="冲车组装中  %d 秒"%ceili(War.Siege.ASSEMBLY-sim.clock) if s.ram and sim.clock<War.Siege.ASSEMBLY else ("冲车撞门" if s.ram else "强攻城门")
		if s.stone:state="霹雳车投石"
		if s.cover: state="盾车掩护  "+state
		var guard="集中放箭" if s.focus else "常规箭击"
		if s.repair: guard+="  已抢修" if s.repaired else "  待抢修"
		brief("%s   ·   %s   ·   城下已损失 %d 人"%[state,guard,s.casualties],GOLD)

func siege_report():
	var r=sim.result
	var breach="未破城，剩余耐久 %d"%r.wall_hp if r.wall_hp else "%.1f 秒破城"%r.breached
	var repair="守军抢修 −20 粮" if r.repaired else "守军未抢修"
	var attack="直接接战" if not sim.siege.initial_hp else ("冲车 −20 粮" if r.ram else "强攻")
	if r.get("stone",false):attack="霹雳车 −20 粮"
	txt("城防 %d 级    ·    %s    ·    %s"%[sim.siege.level,attack,repair],720,444,20,GOLD,1)
	txt("%s    /    破城前攻军损失 %d 人（已计入总损失）"%[breach,r.siege_loss],720,492,18,PAPER,1)
	var retreat=campaign.shelter(sim.clash.sides[1-r.winner],War.Siege.SITE)
	var follow="胜方驻守当阳，败方已无据点可退" if retreat<0 else "胜方驻守当阳，败方余兵退往"+War.SITES[retreat][0]
	if training:
		follow="演武可换边重试，钱粮与兵力不计入战局"
	elif not r.left[1-r.winner]:
		follow="胜方驻守当阳，败方无余兵"
	txt(follow,720,550,17,DIM,1)

func gate_status():
	var g=sim.siege if sim.siege else sim.gate
	var state={"deploy":"布阵","running":"交锋","paused":"暂停","report":"历时","retreat":"暂停"}[phase]
	var seconds=sim.clock if phase=="report" else Battle.LIMIT-sim.clock
	if sim.siege:
		state="城防 %d 级   ·   "%g.level+state
	txt("%s    %02d 秒"%[state,ceili(seconds)],720,58,15,GOLD,1)
	if g.hp:
		txt(("城门 %d" if sim.siege else "关门 %d")%g.hp,575,85,17,PAPER)
		box(Rect2(658,80,206,11),PANEL,EDGE)
		box(Rect2(659,81,204.0*g.hp/(g.maximum if sim.siege else 100),9),Color("e9b269") if g.hp>35 else RED)
	else:
		txt("城门已破    ·    三路展开" if g.breached==0 else "%.1f 秒破门    ·    三路展开"%g.breached,720,86,17,JADE,1)

func controls():
	var t=sim.tactics
	if phase=="deploy":
		btn(Rect2(20,207 if sim.siege else 121,202,49),"布阵   ·   "+t.FORMS[t.forms[sim.player]]+"  A",plan,1,true,"",17)
	else:
		btn(Rect2(20,121,156,42),"追击   P" if t.pursue[sim.player] else "收阵   P",pursuit,2 if t.pursue[sim.player] else 0,true,"",17)
		if selected>=0:
			var wing=sim.ranks[3*sim.player+selected]
			btn(Rect2(188,121,159,42),"自主   I" if wing.delegate else "亲控   I",autonomy.bind(selected),2 if wing.delegate else 0,not wing.routed and wing.hero>=0,"",17)
	box(Rect2(0,747,1440,153),Color(INK,0.985))
	line(0,747,1440,747,GOLD,2)
	for i in 4:
		var r=sim.ranks[sim.player*3+maxi(i-1,0)]
		var name="全军" if i==0 else (Battle.WINGS[i-1] if not r.routed else "溃退")
		btn(Rect2(24+i*107,770,99,51),name+" "+str(i),select.bind(i-1),2 if selected==i-1 else 0,i==0 or not r.routed,"",17)
	for i in 3:
		var chosen=true
		for r in sim.ranks:
			if r.side==sim.player and not r.routed and selected in [-1,r.lane] and r.mode!=i:
				chosen=false
		btn(Rect2(465+i*119,770,111,51),Battle.ORDERS[i]+"  "+["Q","W","E"][i],command.bind(i),1 if chosen else 0,true,"",18)
	var cd=ceili(sim.drum_ready-sim.clock)
	var drum="擂鼓  R" if cd<=0 else ("振奋中" if sim.clock<sim.drum_until else "擂鼓 %d秒"%cd)
	btn(Rect2(831,770,129,51),drum,sim.drum,2,phase=="running" and cd<=0 and not (sim.siege and sim.siege.hp),"",17)
	btn(Rect2(975,770,98,51),"%d 倍"%rate,change_speed,0,true,"",17)
	btn(Rect2(1084,770,177,51),{"deploy":"开战","running":"暂停","paused":"继续"}[phase]+"  空格",toggle,1,true,"",19)
	btn(Rect2(1272,770,144,51),"快速结算" if phase=="deploy" else "撤军",fast if phase=="deploy" else retreat,0,true,"",17)
	var lane=sim.focus_lane(sim.player,selected)
	var ability=Battle.SKILLS[sim.skill(sim.player,selected)]
	var reason=sim.blocked(sim.player,selected)
	var available=reason=="" and phase in ["running","paused"]
	var caption=ability[0] if reason=="" else reason
	btn(Rect2(25,837,204,47),caption+"   T",use_skill,2,available,"",18)
	var hint=Battle.WINGS[lane]+"  ·  "+ability[1]
	if sim.siege and sim.siege.hp:
		hint="阵令在破城后执行，届时可擂鼓、施放将技"
	if sim.gate and sim.gate.hp and lane==1:
		hint="中军突击破门，齐射压制守军" if sim.player==0 else "中军坚守减缓破门，铁壁阻挡突阵"
	var chosen_rank=sim.ranks[3*sim.player+lane]
	var target=sim.pick_target(chosen_rank)
	if available and sim.skill(sim.player,selected) in [Battle.GUAN,Battle.ZHAO] and target>=0:
		var foe=sim.ranks[target]
		if foe.mode==Battle.BRACE:
			hint=Battle.WINGS[lane]+"  ·  敌军坚守，可先用齐射消耗"
		elif foe.mode==Battle.VOLLEY:
			hint=Battle.WINGS[lane]+"  ·  敌军正在齐射，突阵良机"
	if Rect2(831,770,129,51).has_point(pointer):
		hint="擂鼓    ·    恢复 19 点士气，提升全军伤害 6 秒"
	elif phase=="deploy" and Rect2(1272,770,144,51).has_point(pointer):
		hint="按当前布阵和军令完整推演，含援军与自主指挥"
	elif stage.tracking:
		hint="%s · %s    G 远近    Z 细看    H 隐藏界面"%[captain(sim.player),stage.legion.riders[sim.player].WEAPONS[sim.clash.heroes[sim.player]%20]]
	elif stage.near:
		hint="选择一路跟随，滚轮缩放，右键旋转，H 隐藏界面。"
	if sim.gate and Rect2(674,839,217,43).has_point(pointer) and phase!="deploy":
		hint="补满前排并提振士气，冷却 8 秒，半数时自动补位"
	txt(hint,246,860,16,DIM)
	if training and phase=="deploy":
		btn(Rect2(674,839,217,43),"换边演武   B",switch_army,0,true,"",17)
	elif sim.gate:
		var n=sim.replacements(selected)
		var status="轮换 +%d   V"%n if n else "无需补位   V"
		if selected>=0:
			var cd_left=ceili(chosen_rank.exchange+Battle.Pass.ROTATION-sim.clock)
			if not chosen_rank.reserve:
				status="本翼无预备兵"
			elif cd_left>0:
				status="轮换 %d 秒"%cd_left
		btn(Rect2(674,839,217,43),status,rotate_line,2,n>0 and phase!="deploy","",17)
	else:
		txt("突击  ›  齐射  ›  坚守  ›  突击",888,860,16,GOLD,2)
	if phase=="deploy":
		var tip="演武  ·  关羽 180 对 程普 140    /    空格开战    Esc 返回" if training else "1 / 2 / 3  选择一路    ·    T  施放将技    ·    空格开战"
		if sim.clash.has("exercise"):
			tip="三将演武    ·    A 调整部署与战场    ·    空格开战"
		elif sim.gate:
			tip="三路限员 36 / 48 / 28   ·   "+("中军突击破门" if sim.player==0 else "中军坚守护门")+"   ·   V 轮换   ·   空格开战"
			if training:
				tip="南津关演武   ·   "+tip
		if not sim.siege:
			brief(tip,GOLD)
	elif not sim.events.is_empty() and sim.clock-sim.events.back().time<2.75:
		var e=sim.events.back()
		brief(e.text,JADE if e.side==sim.player else Color("ffab7b"))
	btn(Rect2(908,839,115,43),"音效  M" if sounds.enabled else "静音  M",sounds.toggle,0 if sounds.enabled else 3,true,"",16)
	var general=stage.legion.riders[sim.player]
	var shot="跟拍" if stage.portrait else ("特写" if stage.tracking else "主将")
	btn(Rect2(1034,839,120,43),shot+"  G",follow_hero,2 if stage.tracking else 0,general!=null and general.visible,"",16)
	btn(Rect2(1165,839,120,43),"近观  C",camera.bind(true),0,true,"",16)
	btn(Rect2(1296,839,120,43),"全景  F",camera.bind(false),0,true,"",16)

func brief(message,color):
	var w=maxf(320,body.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+66)
	box(Rect2(720-w/2,122,w,37),Color(INK,0.93),EDGE)
	txt(message,720,141,18,color,1)

func report():
	box(FULL,Color(0.018,0.032,0.03,0.58))
	scroll(Rect2(313,132,814,586))
	var victory=sim.result.winner==sim.player
	label("此 战 告 捷" if victory else "兵 败 退 守",720,185,38,GOLD,1)
	var win=sim.result.winner
	var action=["攻占","守住"][win]+War.SITES[sim.clash.at][0]
	if sim.clash.other!=null: action="赢得遭遇战"
	var outcome="演武结束  ·  结果不计入战局" if training else War.LORD[sim.clash.sides[win]]+"军"+action
	txt("%s    /    %s"%[sim.result.reason,outcome],720,236,19,PAPER,1)
	rule(358,270,724)
	for i in 2:
		var side=sim.player if i==0 else 1-sim.player
		var left=sim.result.left[side]
		var y=330+39*i
		label(("我军   " if i==0 else "对方   ")+captain(side),366,y,21,PAPER)
		txt("损失  %d"%(sim.clash.men[side]-left),905,y,19,DIM,2)
		txt("余兵  %d"%left,1071,y,19,GOLD,2)
	for lane in 3:
		var x=555+lane*93
		txt(Battle.WINGS[lane]+"损失",x,294,15,DIM,1)
		for j in 2:
			var r=sim.ranks[3*(sim.player if j==0 else 1-sim.player)+lane]
			txt(r.start-r.men,x,330+j*39,17,JADE if j==0 else Color("ffab7b"),1)
	rule(358,394,724)
	if sim.siege:
		siege_report()
	else:
		txt(sim.first_break if sim.first_break else "尚无一路溃退",365,427,18,GOLD)
		var note="各翼损失已含撤离损失" if sim.result.reason=="主动撤军" else "近期军情"
		if sim.gate:
			note="我方补入 %d    对方补入 %d"%[sim.gate.committed[sim.player],sim.gate.committed[1-sim.player]]
		txt(note,1073,427,15,DIM,2)
		var log=sim.special_log
		var limit=4 if training else 3
		for i in mini(limit,log.size()):
			txt(log[maxi(0,log.size()-limit)+i],367,468+33*i,18,PAPER)
		if log.is_empty():
			txt("双方均未施放将技",367,478,18,DIM)
		if training and sim.gate and sim.player==0 and not sim.clash.has("exercise") and log.size()<4:
			var text="等敌方中军改为齐射，再按 T 突阵"
			if sim.ranks[4].shock>0: text="趁敌方齐射时突阵，已成功打乱中军"
			txt(text,367,578,17,JADE)
	if training:
		btn(Rect2(361,626,216,56),"再战一次",func(): restart.emit(sim.player),2)
		btn(Rect2(601,626,238,56),"换边演武  B",switch_army)
		btn(Rect2(865,626,215,56),"返回  /  空格",toggle,1)
	else:
		if sim.result.has("casualties"):
			var loss=sim.result.casualties[sim.player]
			var line_text="阵亡 %d   伤兵 %d   溃散 %d"%loss
			var credit=sim.result.get("credit",["",""])[sim.player]
			if credit:line_text+="    战功 "+credit
			if sim.result.has("captured"):line_text+="    "+sim.result.captured+"被俘"
			txt(line_text,720,597,15,GOLD,1)
		btn(Rect2(358,626,420,60),"返回大地图    /    空格",toggle,1)
		btn(Rect2(795,626,286,60),"战后处置",func():regroup.emit(),2,not campaign.pending and not campaign.s.outcome)

func _draw():
	tooltip=""
	if not stage:
		return
	hits.clear()
	stage_image(stage.get_texture())
	climate.draw(self)
	if not hud:
		return
	battle_trim()
	army_header(sim.player)
	army_header(1-sim.player)
	var fort=sim.gate or sim.siege
	label(sim.clash.title,720,26 if fort else 37,25 if fort else 27,PAPER,1)
	var state={"deploy":"布阵","running":"交锋","paused":"暂停","report":"战报","retreat":"暂停"}[phase]
	if fort:
		gate_status()
	else:
		txt("%s   ·   %s   %02d 秒"%[KIND[sim.clash.kind],state,ceili(sim.clock if phase=="report" else Battle.LIMIT-sim.clock)],720,80,16,GOLD,1)
	if desk.visible:
		desk.draw(self)
	elif planning:
		Briefing.draw(self)
	elif phase=="report":
		report()
		Briefing.review(self)
	elif phase=="retreat":
		box(FULL,Color(0,0,0,0.48))
		frame(Rect2(422,288,596,325))
		label("下令撤军？",720,362,31,PAPER,1)
		txt("本战判负，撤离再损失约 %d%% 余兵。"%roundi((1-sim.withdraw_rate())*100),720,425,19,DIM,1)
		btn(Rect2(467,492,242,59),"继续交战  Esc",cancel_retreat,2)
		btn(Rect2(731,492,242,59),"确认撤军",give_up,1)
	else:
		if phase=="deploy": overlay_ground()
		badges()
		if sim.joined<sim.waves.size():
			var wave=sim.waves[sim.joined]
			var eta=ceili(wave.time-sim.clock)
			var y=218 if sim.siege and phase=="deploy" else 181
			box(Rect2(498,y-17,444,34),Color(INK,0.95),GOLD)
			txt("会战 %d/%d  ·  %s%s率 %d 人   /   %d 秒后入阵"%[sim.joined+1,sim.waves.size(),"我军" if wave.side==sim.player else "敌军",wave.name,wave.men,eta],720,y,17,GOLD,1)
			if sim.waves.slice(sim.joined).any(func(incoming):return incoming.side==sim.player):
				var choice="原阵增援" if sim.reserve_lane<0 else "六成援"+Battle.WINGS[sim.reserve_lane]
				btn(Rect2(952,y-18,174,37),choice+"   B",reserves,2,true,"切换后续援军的主援方向",16)
		controls()
		if campaign and campaign.s.campaign.get("guided",false) and campaign.s.campaign.tutorial and not campaign.s.campaign.battles[campaign.s.player]:
			box(Rect2(345,662,750,44),Color(INK,.95),GOLD)
			txt("首战    点开战后选择一路，突击克齐射，坚守克突击，齐射克坚守。" if phase=="deploy" else "点中军后按将技。士气低时击鼓，也可暂停后分路下令。",720,684,18,GOLD,1)
		if sim.siege:
			siege_orders()
		btn(Rect2(1212,207 if sim.siege and phase=="deploy" else 121,206,46),"临阵指挥   D",desk.toggle.bind(self),2,true,"",17)
		desk.duel_scene(self)
