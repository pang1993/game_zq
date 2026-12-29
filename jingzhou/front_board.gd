extends RefCounted
const F=preload("res://jingzhou/fronts.gd")
# Spread out the two banks so even adjacent crossings have separate hit areas.
const NORTH=[
	Vector2(48,306),Vector2(127,316),Vector2(208,311),Vector2(286,314),
	Vector2(255,369),Vector2(336,375),Vector2(417,393),Vector2(503,379),
	Vector2(358,307),Vector2(438,288),Vector2(534,249),Vector2(437,218),
	Vector2(351,160),Vector2(433,135),Vector2(442,80),Vector2(422,27),
	Vector2(314,76),Vector2(137,100),Vector2(275,234),Vector2(535,173),
	Vector2(528,314),Vector2(529,81)]
const SOUTH=[
	Vector2(50,117),Vector2(135,115),Vector2(231,123),Vector2(292,194),
	Vector2(273,270),Vector2(356,297),Vector2(415,361),Vector2(513,285),Vector2(437,194)]
const HELP=[
	"点选敌地合围。按路程错时出发，途中仍会遭遇敌军。",
	"每小时查看军情，派最快能先到的部队驰援遇袭据点。",
	"每小时检查辖区存粮，调粮到低于留粮线的据点。"]
var index=0
var note=""
var journal=false
var page=0
var confirm=false

func open(u,k=-1):
	var w=u.war
	if w.pending or w.s.outcome:return
	u.paused=true
	u.pins=true
	u.dragging=0
	u.panel="fronts"
	u.hits.clear()
	if k<0:
		k=w.s.fronts.find_custom(func(z):return u.chosen_site in z.sites)
		if k<0:k=w.s.fronts.find_custom(func(z):return z.active)
	select(maxi(0,k))
	if w.s.fronts.all(func(z):return not z.sites and not z.log):
		suggest(w)

func select(k):
	index=k
	journal=false
	confirm=false
	page=0
	note=""

func back(u):
	if confirm:confirm=false
	elif journal:select(index)
	else:u.panel=""

func clear(w):
	var z=w.s.fronts[index]
	z.sites=[]
	z.chief=-1
	z.goal=-1
	note=""

func suggest(w):
	var z=w.s.fronts[index]
	var sites=[]
	for i in w.count_sites:
		if w.s.owners[i]==w.s.player and F.assigned(w,i,index)<0:sites.append(i)
	if not sites:
		note="请先从其他战区移出据点。"
		return
	z.sites=sites
	var targets=F.targets(w,z.sites)
	var goal=-1
	var best=INF
	for i in targets:
		var score=0
		for j in sites:
			if not w.officers(j):continue
			var path=w.routes.find(j,i,w.s.owners)
			score+=w.routes.travel(path) if path else 5000
		if score<best:
			best=score
			goal=i
	z.goal=goal
	z.chief=-1
	refresh(w,z)
	note="已划入空闲据点。可点图增减，确认后才发令。"

func refresh(w,z):
	var officers=F.choices(w,z)
	if z.chief not in officers:z.chief=officers[0] if officers else -1
	var targets=F.targets(w,z.sites)
	if z.goal not in targets:z.goal=targets[0] if targets else -1

func site(w,i):
	var z=w.s.fronts[index]
	note=""
	if z.active:return
	if w.s.owners[i]==w.s.player:
		var other=F.assigned(w,i,index)
		if other>=0:
			note="已属第%d战区，请先从原战区移出。"%(other+1)
			return
		if i in z.sites:z.sites.erase(i)
		else:z.sites.append(i)
		refresh(w,z)
	elif i in F.targets(w,z.sites):
		z.goal=i
		z.mode=F.ATTACK
	else:note="目标不可达或受盟约保护。"

func cycle(w,field):
	var z=w.s.fronts[index]
	var pool=F.choices(w,z) if field=="chief" else F.targets(w,z.sites)
	if pool:z[field]=pool[(pool.find(z[field])+1)%pool.size()]
	note=""

func adjust(z,field,delta):
	z[field]+=delta
	note=""

func mode(z,k):
	z.mode=k
	note=""

func start(u):
	var issued=F.start(u.war,index)
	if issued:u.issue_seal(u.field_sound)
	note="军令已下，按 X 返回地图，空格推进时间。" if issued else "未能发令，请核对辖区与兵粮。"

func stop(w,recall):
	if recall and not confirm:
		confirm=true
		return
	confirm=false
	if F.stop(w,index,recall):note=w.s.fronts[index].log[0]

func manual(u,row):
	var w=u.war
	var z=w.s.fronts[index]
	if row.id:
		F.detach(w,row.id)
		u.formation.inspect_armies(u,row.id)
	else:
		z.rows.erase(row)
		F.record(w,z,w.SITES[row.at][0]+"取消发兵，兵粮留在原地")
		if not z.rows:F.end(w,z,"军令结束")
		note="此路已撤令，其他各路的时间不变。"

func positions(u):
	return NORTH if u.view.region.north else SOUTH

func chart(u,w,z,rows):
	var base=Vector2(83,213)
	var pts=positions(u)
	u.box(Rect2(83,209,579,432),u.DEEP,u.EDGE)
	for j in 10:
		u.line(112+j*58,210,112+j*58,640,Color(u.DIM,.045))
	for j in 7:u.line(84,248+j*58,661,248+j*58,Color(u.DIM,.045))
	for i in w.count_sites:
		for j in w.routes.links[i]:
			if j<i:continue
			var water=w.routes.afloat(i,j)
			u.draw_line(base+pts[i],base+pts[j],Color("38657b") if water else Color("615543"),4 if water else 2,true)
	for row in rows:
		for j in range(1,row.path.size()):
			var a=base+pts[row.path[j-1]]
			var b=base+pts[row.path[j]]
			var dir=(b-a).normalized()
			var mid=a.lerp(b,.5)
			var wing=dir.orthogonal()*6
			u.draw_line(a,b,u.GOLD,2.5,true)
			u.poly([mid+dir*8,mid-dir*4+wing,mid-dir*4-wing],u.GOLD)
	for i in w.count_sites:
		var p=base+pts[i]
		var r=Rect2(p-Vector2(34,17),Vector2(68,34))
		var own=w.s.owners[i]==w.s.player
		var chosen=i in z.sites
		var enemy=z.mode==F.ATTACK and i==z.goal
		var color=w.COLOR[w.s.owners[i]]
		if enemy or chosen:u.box(r.grow(4),Color.TRANSPARENT,u.GOLD if enemy else u.JADE,2)
		u.box(r,color.darkened(.2 if chosen or enemy else .61),u.GOLD if r.has_point(u.pointer) else color)
		u.txt(w.SITES[i][0],p.x,p.y,16,u.PAPER if chosen or enemy or not own else u.DIM,1)
		if not z.active:u.bind_hit(r,site.bind(w,i))
	var hint="青框为辖地   ·   金框为目标   ·   蓝线为水路"
	for i in w.count_sites:
		var d=u.pointer-base-pts[i]
		if absf(d.x)<35 and absf(d.y)<18:
			var team=w.officers(i).map(func(h):return w.HERO[h].name)
			hint="%s  ·  %s军    兵 %d    粮 %d    %s"%[w.SITES[i][0],w.SEAL[w.s.owners[i]],w.s.men[i],w.s.grain[i],"、".join(team.slice(0,3)) if team else "无驻将"]
			if not w.known(i):hint=w.SITES[i][0]+"   ·   敌情未明，按 S 进入军议侦察"
	u.txt(hint,84,669,16,u.GOLD)
	u.txt("执行中，接管或撤令后可重新划分。" if z.active else "点击己方据点加入或移出，点敌方据点设为目标。",84,707,17,u.DIM)

func counter(u,z,field,title,x,step,low,high):
	var val=z[field]
	u.txt(title,x,321,18,u.DIM)
	u.btn(Rect2(x+57,302,42,39),"−",adjust.bind(z,field,-step),0,not z.active and val>low)
	u.label(val,x+137,322,22,u.PAPER,1)
	u.btn(Rect2(x+176,302,42,39),"+",adjust.bind(z,field,step),0,not z.active and val<high)

func draw(u):
	var w=u.war
	var s=w.s
	var z=s.fronts[index]
	var rows=z.rows if z.active else F.preview(w,z)
	u.curtain(Rect2(43,40,1354,823))
	u.label("战 区 军 令",85,98,32,u.PAPER)
	for k in F.COUNT:
		var area=s.fronts[k]
		var name=["第一战区","第二战区","第三战区"][k]
		u.btn(Rect2(330+k*181,74,168,47),name+("  •" if area.active else ""),select.bind(k),2 if k==index else 0)
	u.btn(Rect2(904,74,142,47),"返回军令" if journal else "战区军报",toggle_log,0)
	u.txt(w.date_text(),1190,98,16,u.DIM,2)
	u.btn(Rect2(1210,74,141,47),"回图   X",u.back)
	u.rule(84,142,1268)
	if journal:
		logbook(u,z)
		return
	u.label("辖区形势",84,177,24)
	u.txt("辖地 %d 处"%z.sites.size(),246,177,17,u.DIM)
	u.btn(Rect2(366,157,116,39),"清空辖地",clear.bind(w),0,not z.active and z.sites.size()>0,"",17)
	u.btn(Rect2(493,157,169,39),"划入空闲据点",suggest.bind(w),0,not z.active,"",17)
	chart(u,w,z,rows)
	u.line(691,166,691,721,u.EDGE)
	var h=z.chief
	if h>=0:
		u.portrait(w.HERO[h].portrait,720,164,110)
		u.label("都督   "+w.HERO[h].name,854,189,25,u.PAPER)
		u.txt("守备 %d    可调 %d 路"%[w.Careers.stat(w,h,"guard"),F.limit(w,z)],854,235,17,u.GOLD)
	else:u.label("尚未任命都督",747,211,24,u.DIM)
	u.btn(Rect2(1162,168,188,44),"改任都督   ›",cycle.bind(w,"chief"),0,not z.active and F.choices(w,z).size()>0)
	var goal=w.SITES[z.goal][0] if z.goal>=0 else "待选"
	u.btn(Rect2(1162,225,188,44),"目标   "+goal+"   ›" if z.mode==0 else "辖内调度",cycle.bind(w,"goal"),0,not z.active and z.mode==0)
	counter(u,z,"keep","留兵",721,10,10,500)
	counter(u,z,"stock","留粮",970,10,0,300)
	u.btn(Rect2(1213,302,137,39),"梯次入场" if z.spacing else "同时抵达",adjust.bind(z,"spacing",-6 if z.spacing else 6),0,not z.active and z.mode==0,"",17)
	for k in 3:
		u.btn(Rect2(720+214*k,367,202,45),F.MODES[k]+("  ·  执行中" if z.active and z.mode==k else ""),mode.bind(z,k),2 if z.mode==k else 0,not z.active or z.mode==k)
	u.txt(HELP[z.mode],721,443,17,u.DIM)
	if z.mode==F.ATTACK:roster(u,w,z,rows)
	else:delegate(u,w,z)
	u.rule(84,740,1268)
	var why=F.problem(w,z) if not z.active else ""
	if not z.active and z.mode==0 and not rows and not why:why="暂无兵力可用，请调整留守或检查驻将、粮道。"
	var hint=note if note else (why if why else (z.log.front() if z.log else "每地预留兵粮，太守、伤将不出征。"))
	if why and not note.begins_with("已属"):hint=why
	if confirm:hint="取消待发各路，途中部队尽量原路回撤。已付行粮不退。"
	u.txt(hint,85,790,17,u.DANGER if confirm or why else u.JADE)
	if z.active:
		if z.mode==0:
			u.btn(Rect2(924,764,193,54),"取消" if confirm else "全部接管",cancel if confirm else stop.bind(w,false),2)
			u.btn(Rect2(1131,764,219,54),"确认撤军" if confirm else "撤令并召回",stop.bind(w,true),1)
		else:u.btn(Rect2(1120,764,230,54),"停止委任",stop.bind(w,false),1)
	else:
		u.btn(Rect2(1090,763,260,56),"下令合围" if z.mode==0 else "委任"+F.MODES[z.mode],start.bind(u),1,not why)

func cancel():
	confirm=false

func roster(u,w,z,rows):
	var total=0
	for row in rows:
		var moving=F.order(w,row.id)
		total+=moving.men if moving!=null else row.men
	var eta=z.eta if z.active else (rows[0].due+rows[0].duration if rows else 0)
	var text="%d 路   %d 人"%[rows.size(),total]
	if eta:text+="     /     先头抵达  "+w.date_text(eta-w.s.tick)
	u.label(text,722,484,20,u.GOLD)
	for j in rows.size():
		var row=rows[j]
		var r=Rect2(720,510+j*54,630,48)
		var o=F.order(w,row.id)
		var when=w.date_text(row.due-w.s.tick).replace("第 ","").replace(" 日  ","日 ")
		u.box(r,u.PANEL if j%2==0 else u.DEEP,u.EDGE)
		u.txt(w.SITES[row.at][0]+"  "+w.HERO[row.units[0].hero].name,731,r.position.y+24,17,u.PAPER)
		u.txt("%d 兵   %d 粮"%[o.men if o!=null else row.men,row.cost],878,r.position.y+24,16,u.DIM)
		u.txt("余 %.1f 时"%(w.remaining(o)/10.) if o!=null else when+" 发",1052,r.position.y+24,16,u.JADE if o!=null else u.PAPER)
		if z.active:u.btn(Rect2(1242,r.position.y+5,97,38),"接管" if row.id else "取消",manual.bind(u,row),0,not row.id or o!=null,"",16)
		else:u.txt("行 %.1f 时"%(row.duration/10.),1337,r.position.y+24,16,u.GOLD,2)
	if not rows:
		u.txt("每地至少出兵 30 人，太守和伤将留守。",722,568,18,u.PAPER)
		u.txt("请检查出发地与目标之间的道路和盟约。",722,611,17,u.DIM)

func delegate(u,w,z):
	u.label("都督军令",722,500,22,u.PAPER)
	var lines=["优先调遣未受威胁且能先于敌军抵达的驻军。","遇袭时自动急行，不重复增援同一处据点。","留兵与留粮为每处出发地的底线。"] if z.mode==1 else ["按留粮线补给，运费从发粮地扣除。","跳过已有粮运计划或受威胁的发粮地。","每次调拨上限受都督内政影响。"]
	for i in lines.size():u.txt(lines[i],723,552+i*48,18,u.DIM)
	if z.active:u.txt("委任中   ·   每小时巡查一次",722,700,18,u.JADE)

func toggle_log():
	journal=not journal
	page=0
	confirm=false

func logbook(u,z):
	u.label("战区军报",125,202,28,u.PAPER)
	if not z.log:u.txt("本战区暂无军报",720,392,23,u.DIM,1)
	for j in mini(8,z.log.size()-page*8):
		u.box(Rect2(124,250+57*j,1185,52),u.DEEP if j%2 else u.PANEL)
		u.txt(z.log[page*8+j],153,276+57*j,20,u.PAPER)
	u.btn(Rect2(1003,762,142,49),"上一页",func():page-=1,0,page>0)
	u.btn(Rect2(1159,762,143,49),"下一页",func():page+=1,0,z.log.size()>(page+1)*8)
