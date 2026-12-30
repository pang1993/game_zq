extends RefCounted

const M=preload("res://skirmish/maneuvers.gd")
const C=preload("res://canvas.gd")
const War=preload("res://jingzhou/war.gd")
const TERRAIN=[Color("405838"),Color("705938"),Color("234b39"),Color("225768"),Color("554945")]

static func draw(u):
	var sim=u.sim
	var t=sim.tactics
	var side=sim.player
	var form=t.forms[side]
	u.hits.clear()
	u.box(u.FULL,Color(0.018,0.04,0.04,0.59))
	u.frame(Rect2(103,99,1234,702))
	u.label("战 前 布 阵",146,152,31,C.PAPER)
	if sim.clash.has("exercise"):
		for i in 3:
			u.btn(Rect2(426+i*160,129,149,45),["江汉平原","南津关","当阳城下"][i],u.change_field.emit.bind(side,i),2 if sim.clash.exercise==i else 0,sim.clash.exercise!=i,"",18)
		u.btn(Rect2(922,129,146,45),"换边   B",u.switch_army,0,true,"",17)
	else:
		u.txt(sim.clash.title+"    /    "+("攻军" if side==0 else "守军"),416,152,20,C.GOLD)
	u.btn(Rect2(1096,129,197,45),"查看战场   A",u.plan,0,true,"",18)
	u.rule(146,192,1148)
	for i in 3:
		var x=146+388*i
		var box=Rect2(x,210,372,82)
		var chosen=form==i
		u.box(box,Color("234937") if chosen else C.PANEL,C.GOLD if chosen or box.has_point(u.pointer) else C.EDGE,2 if chosen else 1)
		u.bind_hit(box,u.set_form.bind(i))
		for j in 3:
			for k in 3:
				u.diamond(x+76-M.DEPTH[i][j]*2.55-k*10,251+(j-1)*17,4,C.JADE if chosen else C.GOLD)
		u.label(M.FORMS[i],x+82,235,21,C.GOLD)
		var note=M.GUIDE[i]
		if i==0 and sim.gate: note="关隘限宽，中军无阵形减伤"
		u.txt(note,x+82,267,15,C.PAPER)
	u.txt("点两路部队换位，兵种和兵力随将移动",146,324,17,C.GOLD)
	u.txt("点军令切换    /    自主会改令、施放将技",695,324,16,C.DIM,1)
	u.txt("对方阵形    "+M.FORMS[t.forms[1-side]],1294,324,17,C.GOLD,2)
	for lane in 3:
		var r=sim.ranks[3*side+lane]
		var foe=sim.ranks[3*(1-side)+lane]
		var y=348+lane*85
		var land=t.terrain[lane]
		u.box(Rect2(146,y,1148,78),C.DEEP)
		var slot=Rect2(146,y,284,78)
		u.box(slot,C.PANEL,C.GOLD if lane==u.swap or slot.has_point(u.pointer) else C.EDGE,2 if lane==u.swap else 1)
		u.bind_hit(slot,u.place.bind(lane))
		if r.hero>=0: u.portrait(War.HERO[r.hero].portrait,154,y+8,62)
		u.label(sim.WINGS[lane]+"   "+(War.HERO[r.hero].name if r.hero>=0 else "守备军"),230,y+23,20,C.PAPER)
		u.txt("%s  %d人    士气 %d"%[sim.TROOPS[r.troop],r.men,r.morale],230,y+54,16,C.DIM)
		u.btn(Rect2(446,y+15,101,48),sim.ORDERS[r.mode]+"  ›",u.cycle.bind(lane),0,true,"",17)
		u.btn(Rect2(556,y+15,101,48),"自主" if r.delegate else "亲控",u.autonomy.bind(lane),2 if r.delegate else 0,r.hero>=0 and r.men>0,"",17)
		u.btn(Rect2(667,y+15,105,48),"绕后" if r.hook else "正面",u.hook.bind(lane),1 if r.hook else 0,t.can_hook(r),"",17)
		u.box(Rect2(789,y+5,319,68),TERRAIN[land])
		var title=M.LAND[land]
		var note=M.GROUND[land]
		if sim.gate:
			title+="    ·    正面 "+str(sim.gate.width(lane))+" 人"
			if land==M.HEIGHT: note="守军据高地，齐射威力 +18%"
		u.txt(title,949,y+24,17,C.GOLD,1)
		u.txt(note,949,y+52,15,C.PAPER,1)
		u.txt(sim.TROOPS[foe.troop]+"    "+str(foe.men)+"人",1200,y+25,17,C.PAPER,1)
		u.txt(sim.ORDERS[foe.mode]+"    士气 %d"%foe.morale,1200,y+54,15,C.DIM,1)
	var pursue=t.pursue[side]
	u.btn(Rect2(146,620,170,46),"轻骑追击" if pursue else "收阵断后",u.pursuit,1 if pursue else 2,true,"",17)
	var hint="追击消耗 12 士气" if pursue else "枪盾坚守可掩护撤军"
	if sim.siege and sim.siege.initial_hp:
		var s=sim.siege
		u.btn(Rect2(331,620,148,46),"盾车掩护" if s.cover else "疾进攻门",u.posture.bind(true),2 if s.cover else 0,u.training or side==0,"",17)
		u.btn(Rect2(490,620,148,46),"集中放箭" if s.focus else "常规守备",u.posture.bind(false),1 if s.focus else 0,u.training or side==1,"",17)
		u.btn(Rect2(650,620,149,46),"霹雳车 −20粮" if s.stone else ("冲车 −20粮" if s.ram else "强攻"),u.choose_siege.bind(true),1 if s.ram else 0,(u.training or side==0) and s.cargo>=20,"",16)
		u.btn(Rect2(812,620,149,46),"抢修 −20粮" if s.repair else "不抢修",u.choose_siege.bind(false),2 if s.repair else 0,(u.training or side==1) and s.stock>=20,"",16)
		u.txt("盾车减箭伤，撞门更慢",1286,631,15,C.DIM,2)
		u.txt("集射增伤，门损 +5   /   每轮损失 %d"%s.volley,1286,656,15,C.DIM,2)
	else:
		u.txt(hint+"    ·    外翼轻骑点「正面」可改为绕后，狭道禁行",338,643,17,C.DIM)
	u.rule(146,688,1148)
	var result=u.instant
	u.label("推演胜" if result.winner==side else "推演败",146,731,25,C.JADE if result.winner==side else Color("ffab7b"))
	u.txt("我军余 %d    对方余 %d    /    %.1f 秒"%[result.left[side],result.left[1-side],result.elapsed],270,730,18,C.PAPER)
	var detail="按当前军令推演，不计临场操作"
	if sim.gate:
		detail+=("    ·    %.1f 秒破关"%result.breached if result.breached>=0 else "    ·    关门未破")
	if sim.siege:
		detail+="    ·    "+("%.1f 秒破门"%result.breached if result.breached>=0 else "城门未破")
	if u.swap>=0: detail="已选"+sim.WINGS[u.swap]+"，再选一路交换，点原位取消"
	u.txt(detail,146,765,16,C.DIM)
	u.btn(Rect2(834,711,212,59),"快速结算",u.fast,0,true,"",19)
	u.btn(Rect2(1063,711,231,59),"开战    空格",u.toggle,1,true,"",21)

static func review(u):
	var s=u.sim
	var t=s.tactics
	var side=s.player
	var r=s.result
	u.frame(Rect2(313,727,814,142))
	u.label("战 局 复 盘",353,759,20,C.GOLD)
	u.txt("%s   对   %s     /     %.1f 秒    ·    %s"%[M.FORMS[t.forms[side]],M.FORMS[t.forms[1-side]],s.clock,r.reason],1083,759,17,C.PAPER,2)
	var stats="我军侧击 %d   背袭 %d   追击战果 %d   自主决策 %d   撤离损失 %d"%[t.flanks[side],t.rear[side],t.chased[side],t.directed[side],t.route_loss[side]]
	u.txt(stats,353,799,17,C.PAPER)
	var factor="伤害修正    进攻 %+d    防护 %+d"%[roundi(t.advantage[side]),roundi(t.relief[side])]
	var line=M.LAND[t.terrain[0]]+"  /  "+M.LAND[t.terrain[1]]+"  /  "+M.LAND[t.terrain[2]]
	if s.siege:
		line=("盾车掩护" if s.siege.cover else "疾进攻门")+"    ·    "+("集中放箭" if s.siege.focus else "常规守备")
	u.txt(factor,353,834,16,C.JADE)
	if r.has("duel"):line="单挑 · "+War.HERO[s.generals[r.duel.winner]].name+"胜  败方士气 −%d"%r.duel.shock
	u.txt(line,1083,834,16,C.DIM,2)
