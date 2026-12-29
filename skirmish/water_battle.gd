extends "res://canvas.gd"

signal resolved(report)
signal dismissed
signal compare
var trial=false
const War=preload("res://jingzhou/war.gd")
const N=War.Navy
const R=N.River
var sim
var stage=preload("res://skirmish/river_stage.gd").new()
var sounds=preload("res://skirmish/sound.gd").new()
var phase="deploy"
var rate=1
var hud=true
var rows=[]
var prev=""

func setup(war,portraits=[]):
	textures=portraits
	if not textures:load_portraits()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_fonts()
	sim=R.new(war.pending.duplicate(true))
	add_child(stage)
	stage.setup(sim)
	add_child(sounds)
	visibility_changed.connect(sync)
	clip_contents=true

func sync():
	sounds.freeze(not is_visible_in_tree() or phase in ["paused","retreat"])

func _process(dt):
	if not is_visible_in_tree():return
	pointer=get_local_mouse_position()
	skin_step(dt,phase,sounds,hud)
	stage.cinema.set_shader_parameter("opacity",float(Mix.cinema))
	climate.update(dt if phase in ["deploy","running"] else 0.,sounds,climate.hour,21.,true,true)
	sounds.environment(("rain" if climate.rain>.48 else "current") if phase in ["deploy","running"] else "",-27.)
	if phase=="running":
		var tick=sim.tick
		sim.advance(minf(dt,.18)*rate)
		for shot in sim.shots:
			if shot.tick>tick:
				sounds.play("steel" if shot.close else "arrows",-23)
			if tick<shot.due and shot.due<=sim.tick:sounds.cue("splash",-22)
		if sim.result:finish()
	if phase in ["running","deploy"]:time+=dt
	stage.update(dt if phase in ["running","deploy"] else 0.)
	queue_redraw()

func finish():
	phase="report"
	hud=true
	stage.near=false
	rows=N.consequences(sim.clash,sim.result)
	sounds.finish(sim.player==sim.result.winner)
	hits.clear()
	resolved.emit(sim.result)

func fast():
	if phase=="report" or phase=="retreat":return
	sim.auto_finish()
	finish()

func toggle():
	match phase:
		"report":dismissed.emit()
		"deploy":
			phase="running"
			sounds.start()
		"paused":phase="running"
		"running":phase="paused"
	sync()

func issue(k):
	if phase in ["retreat","report"] or (k>=6 and phase!="running"):return
	if sim.command(k):
		sounds.cue("fire" if k==6 else ("splash" if k==7 else "order"),-18)

func retreat():
	if phase=="report":return
	if phase=="retreat":phase=prev
	else:
		prev=phase
		phase="retreat"
	hud=true
	sync()

func surrender():
	if sim.command(8):finish()

func _input(e):
	if not is_visible_in_tree() or not e is InputEventKey or not e.pressed or e.echo:return
	if setting(e.keycode,sounds):return
	if phase=="report":
		if e.keycode in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER]:dismissed.emit()
	elif phase=="retreat":
		if e.keycode==KEY_ESCAPE:retreat()
	else:
		match e.keycode:
			KEY_SPACE,KEY_ENTER:toggle()
			KEY_Q:issue(0)
			KEY_W:issue(1)
			KEY_E:issue(2)
			KEY_1,KEY_2,KEY_3:issue(e.keycode-KEY_1+3)
			KEY_F:issue(6)
			KEY_R:issue(7)
			KEY_TAB:rate=3 if rate==1 else 1
			KEY_C:stage.near=not stage.near
			KEY_M:sounds.toggle()
			KEY_ESCAPE:retreat()
			KEY_H:hud=not hud
			_:return
	get_viewport().set_input_as_handled()

func _gui_input(e):
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		for j in range(hits.size()-1,-1,-1):
			if hits[j][0].has_point(e.position):
				press(hits[j][0],sounds)
				var action=hits[j][1]
				hits.clear()
				action.call()
				return

func project(p):
	return stage.lens.unproject_position(p)

# Draw fire in small clusters of hard pixels, keeping the crew readable.
func blaze(point,seed):
	var px=4 if stage.near else 3
	var base=point.snapped(Vector2.ONE*px)
	var frame=floori(time*10)+seed
	for i in 9:
		var rise=(frame+i*5)%23
		var offset=Vector2(roundi(sin(i*2.4)*4)-rise/3,-rise)
		var size=px*(1+i%3)
		draw_rect(Rect2(base+offset*px,Vector2.ONE*size),Color("392836",.52*(1.-rise/23.)))
	for i in 6:
		var x=i*2-5
		var high=7+(frame*3+i*5)%7-absi(x)/2
		for y in high:
			var lean=roundi(sin(frame+i*.7+y*.35)-.22*y)
			var off=Vector2(x+lean,-y)
			var shade=Color("ffdf68") if y<high/3 else (Color("ff892d") if y<high-2 else Color("c83c21"))
			draw_rect(Rect2(base+off*px,Vector2(2*px,px)),shade)
		var spark=Vector2(x-high/3,-high-3-(i+frame)%4)
		draw_rect(Rect2(base+spark*px,Vector2.ONE*px),Color("ffe59b"))

func effects():
	for shot in sim.shots:
		var a=stage.point(shot.side,shot.source)
		var b=stage.point(1-shot.side,shot.target)
		var d=sim.tick-shot.due
		if d>=0:
			var p=project(b)
			if not Mix.reduced and d<8:
				var water=project(stage.point(1-shot.side,shot.target,0))
				for j in 14:
					var angle=Vector2.from_angle(j*TAU/14.)
					var off=angle*Vector2(6,1.7)*(d+2)
					off.y-=sin(PI*d/8.)*(6+j%4*4)
					draw_rect(Rect2((water+off).snapped(Vector2(3,3)),Vector2(6,3)),Color("c8fffa",.88-d*.1))
			for k in 11:
				var angle=Vector2.from_angle(k*2.4)
				var spot=(p+angle*(d+1)*(2.+k%3)).snapped(Vector2(3,3))
				draw_rect(Rect2(spot,Vector2(5,5)),Color(Color("ffbf58") if shot.flame else PAPER,maxf(0,1.-d/10.)))
		elif not shot.close:
			for j in 6:
				var t=clampf(1.+(d-.29*j)/7.,0.,1.)
				var p=a.lerp(b,t)+Vector3(0,sin(t*PI)*(2.45+.24*j),.21*(j-3))
				var dir=(project(p+(b-a)*.02+Vector3.UP*.21*cos(t*PI))-project(p)).normalized()
				var tip=project(p)
				for i in 8:
					var spot=(tip-dir*i*2.8).snapped(Vector2(3,3))
					var color=Color("ff8b26") if shot.flame else INK
					draw_rect(Rect2(spot,Vector2(3,3)),color if i else Color("fff4b5"))
				if shot.flame:draw_rect(Rect2(tip-Vector2(3,3),Vector2(6,6)),Color("fff7bf"))
	for side in 2:
		for k in range(sim.hulls[side].size()-1,-1,-1):
			var h=sim.hulls[side][k]
			if not h.hp:
				var age=sim.tick-h.sunk
				if age<18 and not Mix.reduced:
					var center=project(stage.point(side,k,0)+Vector3.UP*minf(4.,age*.28))
					for n in 22:
						var angle=Vector2.from_angle(n*2.4)
						var off=angle*Vector2(7.,2.8)*(age+2)
						off.y-=sin(age*PI/18.)*float(8+n%6*5)
						draw_rect(Rect2((center+off).snapped(Vector2(3,3)),Vector2(9,3)),Color(PAPER if n%3 else Color("854631"),1.-age/18.))
				continue
			if h.burn>sim.tick:
				var offset=project(stage.point(side,k,.9)+Vector3(-.75 if side==0 else .75,0,0))
				blaze(offset,k+side*2)
				if h.hp*2<h.maxhp:blaze(offset+Vector2(36,-7),k+7)
			if not hud:continue
			var boxpos=project(stage.point(side,k,0))+Vector2(-47,15)
			if h.lane==0 and sim.hulls[side].size()>1:
				var shift=minf(49.,maxf(0.,absf(boxpos.x+47-720.)-54.))
				boxpos.x+=shift if side==0 else -shift
			boxpos.y=minf(boxpos.y,684.)
			var col=War.COLOR[sim.clash.sides[side]]
			var focused=side!=sim.player and sim.focus[sim.player]==h.lane
			var tag=Rect2(boxpos,Vector2(94,32))
			var selectable=side!=sim.player and phase in ["deploy","running","paused"]
			var target=Rect2(project(stage.point(side,k,0))-Vector2(73,78),Vector2(146,90)).merge(tag)
			if selectable:
				bind_hit(target,issue.bind(3+h.lane),"取消集火" if focused else "集火"+["北路","中路","南路"][h.lane])
			box(tag,Color(INK,.91),GOLD if focused or (selectable and target.has_point(pointer)) else col,2)
			if focused:
				var dx=0 if Mix.reduced else roundi(3*sin(6*time))
				for j in 4:
					draw_rect(Rect2(boxpos+Vector2(-16+dx+j*3,6+j*3),Vector2(3,21-6*j)),GOLD)
			txt(R.NAMES[h.kind]+" "+str(h.hp),boxpos.x+47,boxpos.y+14,15,PAPER,1)
			box(Rect2(boxpos+Vector2(2,27),Vector2(90.*h.hp/R.HP[h.kind],4)),JADE if h.hp>30 else RED)

func _draw():
	tooltip=""
	hits.clear()
	stage_image(stage.get_texture())
	climate.draw(self)
	effects()
	if not hud:return
	battle_trim()
	for side in 2:
		var left=side==sim.player
		var f=sim.clash.sides[side]
		var h=sim.clash.heroes[side]
		var x=27 if left else 1331
		var base=128 if left else 883
		var dye=War.COLOR[f]
		if h>=0:portrait(War.HERO[h].portrait,x,15,82)
		else:
			box(Rect2(x,15,82,82),dye.darkened(.4),GOLD)
			label("水军",x+41,56,25,PAPER,1)
			gild(Rect2(x,15,82,82))
		box(Rect2(base,18,44,32),dye,EDGE)
		label(War.SEAL[f],base+22,34,20,PAPER,1)
		label(War.HERO[h].name if h>=0 else War.LORD[f]+"军",base+56,34,24,PAPER)
		var hp=sim.strength(side)
		var maximum=0
		for hull in sim.hulls[side]:maximum+=hull.maxhp
		txt("船体 %d / %d"%[hp,maximum],base+429,34,18,GOLD,2)
		strength_bar(base,left,hp,maximum,dye)
		txt("我方" if left else "敌方",base,86,16,DIM)
		txt(R.FORM[sim.modes[side]],base+81,86,16,JADE)
	label(sim.clash.title+"水战",720,33,27,PAPER,1)
	var state={"deploy":"布阵","running":"交锋","paused":"暂停","report":"战报","retreat":"撤离"}[phase]
	var flow="横渡江面" if sim.clash.down<0 else War.SEAL[sim.clash.sides[sim.clash.down]]+"军顺流"
	txt("%s  ·  %02d 秒    /    %s"%[state,ceili((R.LIMIT-sim.tick)*.1),flow],720,71,17,GOLD,1)
	if phase=="report":
		report()
		return
	if phase=="retreat":
		frame(Rect2(418,302,604,250))
		label("撤出水战？",720,354,28,PAPER,1)
		txt("船队败退，所载粮草丢失，已受船损保留。",720,412,18,GOLD,1)
		btn(Rect2(465,458,232,52),"继续指挥",retreat,2)
		btn(Rect2(742,458,232,52),"确认撤离",surrender,1)
		return
	var me=sim.player
	if phase=="deploy":
		var o=sim.clash.orders[me]
		var brief="阻截来船，守住水路"
		if o!=null:
			if o.has("task"):brief="护送 %d 粮至%s，突围后按船损扣粮"%[o.cargo,sim.clash.title.get_slice(" · ",1 if me==0 else 0)]
			else:brief="掩护 %d 人渡江，胜后按余兵登陆"%o.men
		elif sim.clash.orders[1-me]==null:brief="击败封锁舰队，恢复通航"
		box(Rect2(442,115,556,45),Color(INK,.94),EDGE)
		txt(brief,720,137,18,PAPER,1)
		if trial:btn(Rect2(1147,116,253,45),"对照 · 撤去护航" if sim.hulls[me].size()>1 else "对照 · 加派护航",compare.emit,2,true,"",17)
	box(Rect2(0,722,1440,178),Color(INK,.97))
	line(0,722,1440,722,GOLD,2)
	for k in 3:
		btn(Rect2(24+k*168,742,156,46),R.FORM[k]+["  Q","  W","  E"][k],issue.bind(k),2 if sim.modes[me]==k else 0,true,"",17)
		btn(Rect2(24+k*168,803,156,43),["北路  1","中路  2","南路  3"][k],issue.bind(3+k),1 if sim.focus[me]==k else 0,true,"",17)
	for k in 2:
		var cd=maxi(0,ceili(([sim.fire_ready,sim.repair_ready][k][me]-sim.tick)/10.))
		btn(Rect2(554+k*163,742,151,46),["火矢","灭火抢修"][k]+(" %d 秒"%cd if cd else ["  F","  R"][k]),issue.bind(k+6),1 if not k else 2,phase=="running" and cd==0,"",17)
	btn(Rect2(554,803,151,43),"近观  C" if not stage.near else "全景  C",func():stage.near=not stage.near,0,true,"",17)
	btn(Rect2(717,803,151,43),"%d 倍速  Tab"%rate,func():rate=4-rate,0,true,"",17)
	btn(Rect2(930,742,210,51),("开战" if phase=="deploy" else ("暂停" if phase=="running" else "继续"))+"   空格",toggle,1)
	btn(Rect2(1158,742,242,51),"委任结算",fast,2)
	btn(Rect2(930,806,210,40),"音效  M  "+("开" if sounds.enabled else "关"),sounds.toggle,0,true,"",16)
	btn(Rect2(1158,806,242,40),"撤离  Esc",retreat,0,true,"",16)
	txt(["齐射宜远攻，接舷后伤害降低","艨艟抢近撞击，逼敌接舷","收帆减伤，抵挡火矢引燃"][sim.modes[me]]+"    ·    点击敌船集火该路，再点取消",25,873,16,DIM)
	txt(sim.note if sim.note else "时间结束时，剩余船体较多的一方获胜",1398,873,16,GOLD,2)

func report():
	scroll(Rect2(326,181,788,536))
	var win=sim.result.winner
	label("水战告捷" if win==sim.player else "水战失利",720,242,35,PAPER,1)
	txt("交锋 %.1f 秒    /    %s军取胜"%[sim.tick*.1,War.SEAL[sim.clash.sides[win]]],720,298,18,GOLD,1)
	for i in 2:
		var y=366+i*103
		var o=sim.clash.orders[i]
		box(Rect2(380,y-31,680,89),PANEL,EDGE)
		label(War.LORD[sim.clash.sides[i]],405,y+10,22,PAPER)
		txt("余耐久 %d    船损 %d"%[rows[i].hp,rows[i].damage],540,y,19,GOLD)
		var detail="战船尽失" if not rows[i].hp else ("整备 4 时" if win==i else "整备 10 时")
		if o!=null:
			detail="续航" if win==i else "败退"
			if o.men:detail+="    兵 %d → %d"%[o.men,rows[i].men]
			if o.cargo:detail+="    粮 %d → %d"%[o.cargo,rows[i].cargo]
		txt(detail,540,y+33,17,DIM)
	var order=sim.clash.orders[win]
	var detail="胜方舰队整备 4 时，败方需 10 时。"
	if order!=null:
		if order.has("task"):detail="粮船突围，余粮 %d 继续运往目的地。"%rows[win].cargo
		else:detail="胜军继续行军，抵达敌地后还需打赢岸战。"
	elif sim.clash.orders[1-win]!=null:detail="来船已击退，所载粮草损失，半数缴归胜方。"
	txt(detail,720,574,17,GOLD,1)
	btn(Rect2(535,615,370,58),"返回战局    空格",toggle,2)
