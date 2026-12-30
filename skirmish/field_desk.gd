extends RefCounted

const War=preload("res://jingzhou/war.gd")
const Art=preload("res://skirmish/armour.gd")
const AREA=Rect2(112,207,778,469)
var visible=false
var focus=0
var mode=0
var hint=""

func toggle(u):
	visible=not visible
	u.hits.clear()
	u.planning=false
	if u.phase=="running":u.toggle()
	focus=3*u.sim.player+u.sim.focus_lane(u.sim.player,u.selected)
	mode=0 if u.phase=="deploy" and not u.sim.gate and not u.sim.siege else 1
	hint=""

func exercise_relief(u):
	var s=u.sim
	if not u.training or u.phase!="deploy" or s.clash.get("exercise",-1)!=0:return
	if s.waves:
		s.waves=[]
		s.field.detached=false
	else:
		s.waves=[
			{"id":1,"hero":35,"name":"太史慈","side":0,"time":3.,"men":160,"troop":2,"power":186,"lines":[]},
			{"id":2,"hero":42,"name":"张辽","side":1,"time":5.,"men":180,"troop":2,"power":211,"lines":[]}]
		s.field.detached=true
	u.refresh()

func change(u,k):
	var s=u.sim
	match k:
		0:s.field.duel=(s.field.duel+1)%4
		1:s.field.detached=not s.field.detached
		2:s.field.landing=(s.field.landing+1)%3
		3:s.ranks[focus].concealed=not s.ranks[focus].get("concealed",false)
		4:
			s.siege.bombard(not s.siege.stone)
		5:
			var r=s.ranks[focus]
			r.erase("waypoint")
			r.erase("aim")
			r.concealed=false
			r.erase("guard_dir")
			r.hook=0
			r.delegate=false
	hint=""
	u.refresh()

func choose(u,id):
	var s=u.sim
	var r=s.ranks[id]
	if r.side==s.player:
		focus=id
		u.select(r.lane)
		hint="已选 "+name_of(s,r)
	elif not (s.gate and s.gate.hp) and not (s.siege and s.siege.hp):
		var own=s.ranks[focus]
		own.erase("waypoint")
		own.aim=id
		own.delegate=false
		own.hook=0
		hint="锁定 "+name_of(s,r)
		u.refresh()
	else:hint="须先破门"

func name_of(s,r):
	return (War.HERO[r.hero].name if r.hero>=0 else "守军")+" · "+("援军" if r.has("column") else s.WINGS[r.lane])

func point(pos):
	return AREA.get_center()+pos*Vector2(18.,15.)

func plot(u):
	var s=u.sim
	var pos=(u.pointer-AREA.get_center())/Vector2(18.,15.)
	var r=s.ranks[focus]
	hint=""
	if (s.gate and s.gate.hp) or (s.siege and s.siege.hp):
		hint="须先破门"
		return
	if mode==0:
		if s.field.deploy(s,r.lane,pos):r.concealed=false
		else:hint="限左侧阵地，距友军至少四格"
	elif mode==1:
		if not s.field.direct(s,focus,pos):hint="须待破门或将技结束"
		else:
			r.erase("aim")
			r.concealed=false
	elif pos.distance_to(r.position)>.1:
		r.facing=r.position.direction_to(pos)
		r.mode=s.BRACE
		r.delegate=false
		r.hook=0
		r.erase("waypoint")
		r.erase("aim")
		r.guard_dir=r.facing
	u.refresh()

func draw(u):
	var s=u.sim
	var f=s.field
	var r=s.ranks[focus]
	var before=u.phase=="deploy"
	u.box(u.FULL,Color(0,0,0,.49))
	u.frame(Rect2(63,74,1314,752))
	u.label("临 阵 指 挥",111,137,30,u.PAPER)
	u.txt("布阵中" if before else "已暂停    ·    返回战场后继续",369,139,18,u.GOLD)
	u.btn(Rect2(1123,112,204,51),"返回战场  D",toggle.bind(u),2)
	u.rule(111,183,1216)
	u.box(AREA,u.DEEP,u.EDGE)
	for lane in 3:
		var y=207+lane*156
		var land=s.tactics.terrain[lane]
		u.box(Rect2(113,y+1,776,155),u.Briefing.TERRAIN[land].darkened(.46))
		u.txt(s.Maneuvers.LAND[land],501,y+23,16,u.DIM,1)
	for j in range(-10,11):u.line(501+j*36,209,501+j*36,674,Color(u.GOLD,.1 if j else .55))
	for j in range(-7,8):u.line(114,441+j*30,888,441+j*30,Color(u.GOLD,.1))
	if mode==0:u.box(Rect2(177,246,252,390),Color(u.JADE,.1),u.JADE)
	u.bind_hit(AREA,plot.bind(u))
	for i in s.ranks.size():
		var unit=s.ranks[i]
		if unit.routed:continue
		var p=point(unit.position).clamp(AREA.position+Vector2(49,25),AREA.end-Vector2(49,25))
		var color=War.COLOR[s.clash.sides[unit.side]].lightened(.18)
		if unit.has("waypoint"):
			u.draw_dashed_line(p,point(unit.waypoint),u.GOLD,2.,8.)
			u.diamond(point(unit.waypoint).x,point(unit.waypoint).y,7,u.GOLD)
		elif unit.has("aim"):u.draw_dashed_line(p,point(s.ranks[unit.aim].position),u.RED,2.,8.)
		var rect=Rect2(p-Vector2(47,23),Vector2(94,46))
		var dir=unit.facing
		u.box(rect,color.darkened(.48),u.GOLD if focus==i else color,3 if focus==i else 1)
		u.txt(("援" if i>=6 else "")+s.TROOPS[unit.troop]+" "+str(unit.men),p.x,p.y,15,u.PAPER,1)
		var tip=p+dir*Vector2(60,37)
		u.poly([tip,tip-dir.rotated(.55)*14,tip-dir.rotated(-.55)*14],u.GOLD if focus==i else u.PAPER)
		u.bind_hit(rect,choose.bind(u,i))
	u.label(name_of(s,r),922,225,23,u.PAPER)
	u.txt("士气 %d"%r.morale,1325,225,18,u.JADE,2)
	for k in 3:
		var enable=(before and not s.siege and not s.gate) if k==0 else not ((s.siege and s.siege.hp) or (s.gate and s.gate.hp))
		u.btn(Rect2(922+137*k,265,129,45),["部署","行进","朝向"][k],func():mode=k;hint="",2 if mode==k else 0,enable)
	u.txt(hint if hint else ["点左侧阵地调整起点","点地面行军，点敌军锁定目标","指定朝向，正面减伤，背面易破"][mode],924,340,16,u.GOLD)
	var wood=s.tactics.ground(r)==s.Maneuvers.WOOD
	if r.has("column"):
		var why=s.blocked(r.side,r.lane,r)
		u.btn(Rect2(922,369,195,46),why if why else "将技 · "+s.SKILLS[r.hero][0],s.cast.bind(r.side,r.lane,r),2,not why,"",17)
	else:
		u.btn(Rect2(922,369,195,46),"取消伏击" if r.get("concealed",false) else "林间伏击",change.bind(u,3),2,before and wood,"首击伤害 +65%，削敌士气 8",17)
	u.btn(Rect2(1130,369,195,46),"解除指令",change.bind(u,5),0,true,"",17)
	u.rule(922,437,402)
	u.btn(Rect2(922,461,191,47),"单挑 · "+f.CHOICES[f.duel],change.bind(u,0),1,before and s.clash.has("contest"),"",17)
	if s.clash.has("contest"):
		var forces=s.clash.contest
		u.txt("武 %d 对 %d"%[forces[s.player],forces[1-s.player]]+("  宿敌" if s.clash.get("rival",false) else ""),1325,484,17,u.GOLD,2)
	else:u.txt("敌我须有主将",1325,484,17,u.DIM,2)
	u.txt("抢攻克诱招，诱招克格挡，格挡克抢攻",923,539,16,u.PAPER)
	u.txt("相克武力 +16，败方士气 −14，宿敌 −24",923,572,16,u.DIM)
	u.btn(Rect2(922,608,193,48),"援军 · 分军" if f.detached else "援军 · 合流",change.bind(u,1),2,before and not s.gate and not s.siege and not s.waves.is_empty(),"开阔地援军可独立入阵",17)
	if u.training and s.clash.get("exercise",-1)==0:
		u.btn(Rect2(1129,608,196,48),"撤去援军" if s.waves else "加入两路援军",exercise_relief.bind(u),1,before,"",17)
	elif s.siege:
		u.btn(Rect2(1129,608,196,48),"收起霹雳车" if s.siege.stone else "霹雳车 20 粮",change.bind(u,4),1,before and s.siege.hp>0 and s.siege.cargo>=20 and (u.training or s.player==0),"远攻每 5 秒破门 32，箭伤减半",17)
	elif s.clash.get("landing",false):
		u.btn(Rect2(1129,608,196,48),["常规登陆","列盾登陆","抢滩突击"][f.landing],change.bind(u,2),1,before and s.player==0)
	u.rule(112,699,1214)
	u.txt("先选己方军旗，再点空地或目标。枪盾拒骑，骑破刀盾，刀盾压弓，弓射枪阵。",113,731,17,u.PAPER)
	var help="林地可设伏。分军时，援军独立受击，可点选行军，跟随所属一路改变战法。"
	if s.siege:help="霹雳车架设 8 秒，每 5 秒破门 32，箭伤减半。与冲车互斥。"
	elif s.clash.get("landing",false):help="列盾晚出手、前 6 秒减伤 44%。抢滩消耗 8 士气、前 6 秒增伤 38%。"
	u.txt(help,113,773,16,u.DIM)
	u.txt("推演余兵 %d / %d"%[u.instant.left[s.player],u.instant.left[1-s.player]] if before else "战斗暂停",1323,754,18,u.GOLD,2)

func duel_scene(u):
	var s=u.sim
	var d=s.field.duel_result
	if not d or s.clock>3.6:return
	var t=s.clock
	var sheet=Art.Patterns.texture("captains","pixel")
	u.box(Rect2(481,220,478,177),Color(u.INK,.92),u.GOLD,2)
	for side in 2:
		var sign_x=1 if side==s.player else -1
		var delta=lerpf(163.,49.,smoothstep(0.,1.25,t))
		if side!=d.winner:delta+=92*smoothstep(1.6,2.5,t)
		var pose=1+int(t*10)%8 if t<1.25 else (9+int(t*8)%3 if t<1.85 else (12 if side==d.winner else 13))
		var h=s.generals[side]
		u.draw_set_transform(Vector2(720-sign_x*delta,299),0,Vector2(sign_x,1))
		u.draw_texture_rect_region(sheet,Rect2(-80,-65,160,130),Rect2(pose*128,(h%20)*104,128,104))
		u.draw_set_transform(Vector2.ZERO)
	var line=fight_text(s,d) if t<1.65 else War.HERO[s.generals[d.winner]].name+"胜  ·  败方士气 −%d"%d.shock
	u.txt(line,720,371,19,u.GOLD,1)

func fight_text(s,d):
	return War.HERO[s.generals[s.player]].name+" "+s.field.CHOICES[d.ours]+"    对    "+War.HERO[s.generals[1-s.player]].name+" "+s.field.CHOICES[d.theirs]
