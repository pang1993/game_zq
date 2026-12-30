extends RefCounted
const N=preload("res://jingzhou/navy.gd")
const R=N.River
var at=-1
var offset=0
var link=0
var history=false
var note=""

func ports(w):
	if not w.s.navy:return []
	return w.s.navy.bases.keys().filter(func(i):return w.s.owners[i]==w.s.player)

func open(u):
	u.panel="navy"
	u.pins=true
	u.dragging=0
	u.hits.clear()
	history=false
	var list=ports(u.war)
	select(u.chosen_site if u.chosen_site in list else (-1 if not list else list[0]))
	offset=maxi(0,list.find(at))/8*8

func select(i):
	at=i
	link=0
	note=""

func locate(u):
	u.back()
	u.overview.region(u,at)

func dispatch(u,key,goal=-1):
	var w=u.war
	var side=w.s.player
	var ok=false
	match key:
		0,1,2:ok=N.assign(w,side,at,key,goal)
		3:ok=N.transfer(w,side,at,goal)
		4:
			ok=N.sortie(w,side,at)
			if ok and w.pending:
				u.begin_combat()
				return
		_:ok=N.build(w,side,at,key-5)
	note="已下令，回到地图后继续计时。" if ok else "未能下令，请检查船只、航路、驻军留粮和整备时间。"

func access(u,i):
	u.choose(i)
	open(u)

func lanes(u):
	var s=u.war.s
	for i in s.navy.bases:
		var f=s.navy.bases[i]
		if f.mode==N.BLOCK and N.ready(s,i):u.route_line([i,f.target],u.DANGER)

func markers(u):
	var s=u.war.s
	for i in s.navy.bases:
		var f=s.navy.bases[i]
		if f.mode!=N.BLOCK or not N.ready(s,i):continue
		var p
		for t in [.62,.45,.75,.32,.2,.83]:
			var point=u.life.routes.sample(i,f.target,t)
			if u.view.lens.is_position_behind(point):continue
			var spot=u.view.lens.unproject_position(point)
			if u.marker_rects.values().any(func(r):return r.grow(17).has_point(spot)):continue
			p=spot
			break
		if p==null:continue
		var mine=i if s.owners[i]==s.player else f.target
		if s.owners[mine]==s.player:
			u.bind_hit(Rect2(p-Vector2(16,16),Vector2(32,32)),access.bind(u,mine))
		u.draw_circle(p,16,u.INK)
		u.draw_arc(p,15,0,TAU,24,u.DANGER,2,true)
		u.txt("封",p.x,p.y,16,u.PAPER,1)
	for m in s.navy.moves:
		var at=u.life.routes.sample(m.origin,m.to,1.-float(m.due-s.tick)/u.life.routes.duration(m.origin,m.to))
		if u.view.lens.is_position_behind(at):continue
		var p=u.view.lens.unproject_position(at)
		u.diamond(p.x,p.y,14,u.GOLD)
		u.diamond(p.x,p.y,11,u.war.COLOR[m.side])

func draw(u):
	var w=u.war
	var s=w.s
	var list=ports(w)
	u.curtain(Rect2(78,63,1284,776))
	u.label("水 军 都 督 府",124,121,31,u.PAPER)
	u.txt(w.date_text()+"    ·    战局暂停",435,124,17,u.DIM)
	u.btn(Rect2(947,96,181,48),"返回调度" if history else "水战纪事",func():history=not history,2)
	u.btn(Rect2(1147,96,165,48),"返回  W",u.back)
	u.rule(123,170,1192)
	if not s.navy:
		u.label("本局未启用水战，开新战役时可以开启。",130,300,25,u.PAPER)
		return
	if history:
		if not s.navy.history:u.txt("暂无水军军报",130,230,20,u.DIM)
		for j in s.navy.history.size():
			u.txt(s.navy.history[j],130+600*(j/12),215+51*(j%12),17,u.PAPER if j else u.GOLD)
		return
	if not list:
		u.txt("当前没有沿水据点。",130,261)
		return
	u.label("沿岸驻地",124,213,23)
	if list.size()>8:
		u.btn(Rect2(323,191,52,42),"‹",func():offset-=8,0,offset>0)
		u.btn(Rect2(392,191,52,42),"›",func():offset+=8,0,offset+8<list.size())
	for j in mini(8,list.size()-offset):
		var i=list[offset+j]
		var f=s.navy.bases[i]
		var alarm=N.blocker(w,s.player,i,i)>=0
		var status="被封锁" if alarm else N.DUTY[f.mode]
		u.btn(Rect2(120,251+j*62,331,53),"%s    %d 艘    %s"%[w.SITES[i][0],f.ships.size(),status],select.bind(i),2 if i==at else (1 if alarm else 0),true,"",18)
	u.line(479,191,479,798,u.EDGE)
	var fleet=s.navy.bases[at]
	u.label(w.SITES[at][0]+"水师",516,217,28,u.PAPER)
	u.txt("钱 %d    粮 %d    空泊位 %d"%[s.money[at],s.grain[at],N.room(s,at)],823,218,18,u.GOLD)
	u.btn(Rect2(1166,193,143,44),"定位",locate.bind(u),0,true,"",17)
	for j in 4:
		var x=515+j*202
		u.box(Rect2(x,262,189,83),u.PANEL,u.EDGE)
		if j<fleet.ships.size():
			var ship=fleet.ships[j]
			u.label(R.NAMES[ship.kind],x+13,292,21,u.PAPER)
			u.txt("%d / %d"%[ship.hp,R.HP[ship.kind]],x+175,292,16,u.GOLD,2)
			u.box(Rect2(x+14,316,160,8),u.DEEP)
			u.box(Rect2(x+14,316,160.*ship.hp/R.HP[ship.kind],8),u.JADE)
		else:u.txt("空泊位",x+95,302,17,u.DIM,1)
	for k in 4:
		var q=N.quote(w,at,k)
		var name="全队修船" if k==3 else "造"+R.NAMES[k]
		u.btn(Rect2(515+202*k,361,189,47),name+"  %d 钱"%q.money,dispatch.bind(u,5+k),0,not q.reason,q.reason if q.reason else "%.1f 时完成"%(q.ticks/10.),16)
	var status="艨艟善冲撞，斗舰善齐射。港口可造楼船，升级船坞可缩短工期。"
	if s.province[at].bins[3]:status="船材库存 %d 批，造船自动用一批。报价已减 16 钱，修船不用船材。"%s.province[at].bins[3]
	if fleet.job>=0:status=("修船" if fleet.job==3 else "建造"+R.NAMES[fleet.job])+"    还需 %.1f 时"%((fleet.due-s.tick)/10.)
	if fleet.ready>s.tick:status="战后整备    还需 %.1f 时"%((fleet.ready-s.tick)/10.)
	u.txt(status,516,438,17,u.DIM)
	u.rule(516,469,791)
	var links=w.routes.links[at].filter(func(j):return w.routes.afloat(at,j))
	link=posmod(link,links.size())
	var target=links[link]
	var ally=s.owners[target]==s.player
	var lock=N.blocker(w,s.player,at,at)
	var tagged=fleet.mode==N.BLOCK
	u.label("水面军令",516,508,23)
	u.txt("相邻水域",813,507,16,u.DIM)
	u.btn(Rect2(906,485,50,44),"‹",func():link-=1)
	u.txt(w.SEAL[s.owners[target]]+" · "+w.SITES[target][0],1104,507,20,u.PAPER,1)
	u.btn(Rect2(1258,485,50,44),"›",func():link+=1)
	for k in 3:
		var can=k!=2 or (w.hostile(s.player,s.owners[target]) and N.ready(s,at) and not tagged and s.grain[at]>=12+w.Rations.upkeep(s.men[at]))
		u.btn(Rect2(515+202*k,554,189,48),["随船护航","截击来敌","封锁  12 粮"][k],dispatch.bind(u,k,target),2 if k==fleet.mode else 0,can,"",17)
	u.btn(Rect2(1121,554,189,48),"调船  6 粮",dispatch.bind(u,3,target),0,ally and not tagged and N.ready(s,at) and s.grain[at]>=6 and N.room(s,target)>0 and N.blocker(w,s.player,at,target)<0)
	u.txt("护航随本段友军船队出战。截击迎战驶向此地的敌军。调船将末舰转往己方邻地。",516,641,16,u.PAPER)
	var block="封锁敌方相邻据点两日，拦截进出该地的敌船。提前撤回需整备 4 时。"
	if tagged:block="正在封锁%s，剩余 %.1f 时。改派护航或截击即可撤回。"%[w.SITES[fleet.target][0],(fleet.until-s.tick)/10.]
	if tagged and not N.ready(s,at):block="舰队整备中，整备结束后恢复封锁。"
	if lock>=0:block="水路被%s舰队封锁。"%w.SITES[lock][0]
	u.txt(block,516,687,17,u.GOLD)
	if lock>=0:u.btn(Rect2(1065,663,244,46),"出击解围  8 粮",dispatch.bind(u,4),1,N.ready(s,at) and not tagged and s.grain[at]>=8)
	u.rule(515,730,795)
	var message=note
	for m in s.navy.moves:
		if at in [m.origin,m.to]:message="%s → %s    %s还需 %.1f 时"%[w.SITES[m.origin][0],w.SITES[m.to][0],R.NAMES[m.ship.kind],(m.due-s.tick)/10.]
	u.txt(message if message else "地图红线标记封锁，菱形标记调船。",516,775,17,u.GOLD)
	if u.tooltip:u.txt(u.tooltip,449,775,16,u.GOLD,2)
