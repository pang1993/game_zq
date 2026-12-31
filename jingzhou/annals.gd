extends RefCounted
const S=preload("res://jingzhou/incidents.gd")
const TABS=["议事","人物志","势力志","大事记"]
var previous=""
var tab=0
var hero=0
var page=0
var offset=0
var category=-1
var side=-1
var message=""
var history=false
var selecting=false
var confirm=-1

func open(u,index=0,h=-1):
	if not u.war.s.story:
		u.notice("本局未开启群英事件，可在选势力时按 Shift + T 开启。")
		return
	S.withdraw_stale(u.war)
	previous=u.panel
	u.panel="annals"
	u.pins=true
	u.dragging=0
	u.hits.clear()
	u.paused=true
	category=-1
	side=-1
	select(h if h>=0 else u.war.Realms.CAPTAINS[u.war.s.player])
	change(index)

func change(i):
	tab=i
	offset=0
	message=""
	confirm=-1
	history=false
	selecting=false

func select(h):
	change(1)
	hero=h
	page=h/5

func back(u):
	if confirm>=0:confirm=-1
	elif history or selecting:change(1)
	else:u.panel=previous

func resolve(u,k):
	var w=u.war
	var e=w.s.story.current
	if not e:return
	if e.id in [S.LOAN,S.RAID] and k==0 and confirm!=0:
		confirm=0
		return
	confirm=-1
	message=S.decide(w,k)
	if not message:message="当前无法执行，请核对归属与消耗。"
	else:
		u.paint_flags()
		u.life.update(0,w.s.tick%w.DAY/10.,w.s.armies)

func draw(u):
	var w=u.war
	u.curtain(Rect2(75,55,1290,790))
	u.label("荆 襄 纪 事",125,116,31,u.PAPER)
	for j in TABS.size():
		var text=TABS[j]+("  •" if j==0 and w.s.story.current else "")
		u.btn(Rect2(401+145*j,92,132,49),text,change.bind(j),2 if tab==j else 0)
	u.txt(w.date_text(),1143,116,16,u.DIM,2)
	u.btn(Rect2(1163,92,151,49),"返回  Esc",u.back)
	u.rule(125,167,1190)
	match tab:
		0:agenda(u,w)
		1:person(u,w)
		2:lords(u,w)
		3:timeline(u,w)

func agenda(u,w):
	var s=w.s
	var b=s.story
	var e=b.current
	if not e:
		u.label("已批复" if message else "暂无待议军情",720,332,33,u.PAPER,1)
		u.txt(message if message else "战局推进时，来投、盟约、战况与地方变化会带来新的议案。",720,415,21,u.GOLD,1)
		if b.loan:u.txt("江陵借期尚余 %.1f 时。盟约终止时提前归还。"%((b.loan-s.tick)/10.),720,492,19,u.DIM,1)
		u.btn(Rect2(436,591,265,58),"查看大事记",change.bind(3),2)
		u.btn(Rect2(739,591,265,58),"回到战局",u.back,1)
		return
	var i=e.at
	var h=e.h if e.h>=0 else w.Realms.CAPTAINS[s.player]
	var lines=S.details(w,e)
	var name=w.HERO[h].name
	u.box(Rect2(126,210,325,516),u.DEEP,u.EDGE)
	u.portrait(w.HERO[h].portrait,143,227,291)
	u.label(name,288,557,32,u.PAPER,1)
	u.txt(S.TYPES[S.TEMPER[h]]+"    ·    野心 "+str(S.AMBITION[h]),288,607,18,u.GOLD,1)
	u.btn(Rect2(174,648,229,48),"查看列传",select.bind(h),2)
	u.txt(("地方奏报" if e.id>=S.HIGH else "群英议事")+"     /     "+w.SITES[i][0],503,227,19,u.JADE)
	u.txt("尚余 %.1f 时"%((e.until-s.tick)/10.),1310,227,18,u.GOLD,2)
	u.label(S.TITLES[e.id],501,298,39,u.PAPER)
	u.txt(lines[0],503,362,19,u.PAPER)
	u.txt("当地    钱 %d      粮 %d      兵 %d      民心 %d"%[s.money[i],s.grain[i],s.men[i],s.economy[i].trust],503,413,18,u.DIM)
	for k in 2:
		var r=Rect2(502,465+k*126,810,108)
		var reason=S.reason(w,e,k)
		var lit=not reason and (r.has_point(u.pointer) or k==confirm)
		u.box(r,u.PANEL.lightened(.09) if lit else u.DEEP,u.GOLD if lit else u.EDGE)
		u.box(Rect2(r.position.x,r.position.y,6,108),u.JADE if k else u.RED)
		u.label(lines[1+k*2],533,r.position.y+33,24,u.DIM if reason else u.GOLD)
		u.txt(lines[2+k*2],534,r.position.y+76,17,u.DIM if reason else u.PAPER)
		u.txt(reason if reason else ("再次确认" if k==confirm else "选择  ›"),1282,r.position.y+42,18,u.DANGER if reason or k==confirm else u.JADE,2)
		if not reason:u.bind_hit(r,resolve.bind(u,k))
	var hint="逾期按第二项处理。" if e.id>=S.HIGH else "逾期放弃本次议案。"
	if confirm==0:hint="再次点击第一项确认执行，按 Esc 取消。"
	u.rule(126,757,1188)
	u.txt("战局暂停    ·    "+hint,127,791,17,u.DIM)
	u.txt("裁决会写入大事记",1313,791,17,u.GOLD,2)

func location(u,h):
	var w=u.war
	var at=w.s.station[h]
	if at==S.DEAD:return "已故"
	if at==S.EXILED:return "流放中"
	if at==w.People.FREE and h>=20 and h not in w.s.house.found:return "行踪未明"
	if at>=0 and not w.known(at):return "驻地未明"
	if at==w.People.FREE:return "在野 · "+w.SITES[w.birthplace(h)][0]
	return u.ledger.station(w,h)

func flip(n):
	offset+=n

func pages(u,total,limit,x,y):
	u.btn(Rect2(x,y,71,42),"上一页",flip.bind(-limit),0,offset>0,"",16)
	u.txt("%d / %d"%[1+offset/limit,maxi(1,ceili(float(total)/limit))],x+123,y+21,17,u.DIM,1)
	u.btn(Rect2(x+175,y,71,42),"下一页",flip.bind(limit),0,offset+limit<total,"",16)

func mentor(w,k):
	if S.teach(w,hero,k):
		change(1)
		message="师承已定，门生随军获胜时额外获得 10 经验。"

func subpage(past):
	selecting=not past and not selecting
	history=past and not history
	offset=0
	message=""

func person(u,w):
	var s=w.s
	for j in 5:
		var h=page*5+j
		var rect=Rect2(124,197+j*102,306,90)
		u.box(rect,Color("314c40") if h==hero else u.DEEP,u.GOLD if h==hero else u.EDGE)
		u.bind_hit(rect,select.bind(h))
		u.portrait(w.HERO[h].portrait,135,206+j*102,72)
		u.label(w.HERO[h].name,224,225+j*102,23,u.PAPER)
		u.txt(location(u,h),224,259+j*102,16,u.DIM)
		if s.factions[h]>=0:u.txt(w.SEAL[s.factions[h]],404,226+j*102,17,u.GOLD,2)
	u.btn(Rect2(125,740,89,48),"上页",select.bind((page-1)*5),0,page>0)
	u.txt("%d / %d"%[page+1,w.count_heroes/5],277,764,18,u.DIM,1)
	u.btn(Rect2(342,740,89,48),"下页",select.bind((page+1)*5),0,page<w.count_heroes/5-1)
	u.line(461,198,461,792)
	var c=s.careers[hero]
	u.portrait(w.HERO[hero].portrait,494,202,175)
	u.label(w.HERO[hero].name,697,231,32,u.PAPER)
	u.txt("%s    ·    野心 %d    ·    忠诚 %d"%[S.TYPES[S.TEMPER[hero]],S.AMBITION[hero],c.loyalty],1310,231,18,u.GOLD,2)
	u.txt(S.biography(w,hero),697,290,17,u.PAPER)
	u.txt("战功 %d     参战 %d     胜 %d     负 %d"%[c.merit,c.battles,c.wins,c.battles-c.wins],697,348,18,u.JADE)
	u.rule(494,403,818)
	u.label("个人履历" if history else ("择师" if selecting else "人物关系"),496,449,24)
	u.btn(Rect2(921,425,179,46),"返回关系" if history else "个人履历",subpage.bind(true),2)
	u.btn(Rect2(1112,425,198,46),"返回关系" if selecting else "拜师  25 钱",subpage.bind(false),0,selecting or (w.Careers.local(w,hero,s.player) and not s.story.teachers.has(hero) and not s.outcome))
	if history:
		if s.operations and s.factions[hero]!=s.player and (s.station[hero]<0 or not w.known(s.station[hero])):
			u.txt("未取得此将的行军情报。",495,513,17,u.DIM)
			return
		for j in mini(5,c.history.size()-offset):u.txt(c.history[j+offset],495,513+44*j,17,u.PAPER)
		if not c.history:u.txt("尚无个人履历",494,545,18,u.DIM)
		pages(u,c.history.size(),5,1064,747)
		return
	var list=[]
	for k in w.count_heroes:
		if k==hero:continue
		if selecting:
			if s.station[k]==s.station[hero]:list.append(k)
		elif S.link(s,hero,k) or s.story.teachers.get(hero)==k or s.story.teachers.get(k)==hero or S.ROOTS.has(S.key(hero,k)):list.append(k)
	list.sort_custom(func(a,b):return absi(S.link(s,hero,a))>absi(S.link(s,hero,b)))
	for j in mini(3,list.size()-offset):
		var k=list[j+offset]
		var y=490+j*77
		u.box(Rect2(494,y,816,68),u.DEEP,u.EDGE)
		u.portrait(w.HERO[k].portrait,501,y+6,56)
		u.label(w.HERO[k].name,574,y+34,21,u.PAPER)
		u.txt(S.relation(s,hero,k),716,y+34,18,u.GOLD)
		var score=S.link(s,hero,k)
		u.txt("亲密 %+d"%score,840,y+34,18,u.JADE if score>=0 else u.DANGER)
		var why=S.mentor_reason(w,hero,k) if selecting else ""
		var action=mentor.bind(w,k) if selecting else select.bind(k)
		u.btn(Rect2(1104,y+12,185,44),why if why else ("确认拜师" if selecting else "查看列传"),action,2,not why,"",17)
	if not list:u.txt("请先调另一名本军武将到同一驻地。" if selecting else "可通过同军作战或拜师结交武将。",495,543,18,u.DIM)
	var hint="亲密 35 / 70，编队战力 +3% / +6%。仇敌 −5%。"
	if selecting:hint="同地驻将可拜师。亲密 +40，门生胜仗经验 +10。"
	u.txt(message if message else hint,495,768,16,u.DIM)
	pages(u,list.size(),3,1064,747)

func lords(u,w):
	var s=w.s
	for a in range(offset,mini(offset+3,s.realms.size())):
		var x=124+402*(a-offset)
		var count=s.owners.count(a)
		u.box(Rect2(x,210,384,502),u.DEEP,u.EDGE)
		u.box(Rect2(x+1,211,382,90),w.COLOR[a].darkened(.4))
		u.label(w.LORD[a],x+27,256,30,u.PAPER)
		u.txt("本军" if a==s.player else ("失地" if not count else "诸侯"),x+354,256,18,u.GOLD,2)
		u.txt(S.STYLE[a] if a<S.STYLE.size() else w.Realms.STYLE[a],x+25,341,18,u.GOLD)
		var c=s.campaign
		var items=[["领地",count],["鼎盛",c.peak[a]],["攻克",c.captures[a]],["陆战胜场",c.wins[a]],["战损",c.losses[a]]]
		for j in items.size():
			u.txt(items[j][0],x+28,399+j*47,18,u.DIM)
			u.txt(items[j][1],x+350,399+j*47,20,u.PAPER,2)
		u.btn(Rect2(x+26,630,333,53),"查看兴衰",filter_lord.bind(a),2)
	pages(u,s.realms.size(),3,1064,747)
	u.txt("大事记按日期倒序排列，记录领地易手、人物去留与政令。",127,780,18,u.DIM)

func filter_lord(a):
	change(3)
	side=a
	category=-1

func filter_kind(k):
	offset=0
	category=k

func timeline(u,w):
	var records=w.s.story.log.filter(func(row):return (side<0 or row[2] in [side,-1]) and (category<0 or row[1]==category))
	u.btn(Rect2(126,197,152,46),"全部势力" if side<0 else w.LORD[side]+"军",filter_lord.bind((side+2)%(w.s.realms.size()+1)-1),2)
	for j in 6:
		u.btn(Rect2(304+j*169,197,155,46),"全部" if j==0 else S.CATEGORIES[j-1],filter_kind.bind(j-1),2 if category==j-1 else 0)
	if not records:u.txt("此类暂无记录",720,457,21,u.DIM,1)
	for j in mini(8,records.size()-offset):
		var row=records[j+offset]
		var y=290+j*55
		var color=u.GOLD if row[1]==0 else u.PAPER
		if j%2==0:u.box(Rect2(126,y-25,1184,50),u.DEEP)
		u.txt(w.date_text(row[0]-w.s.tick),138,y,16,u.DIM)
		u.txt(S.CATEGORIES[row[1]],299,y,16,u.JADE)
		u.txt(w.SITES[row[3]][0] if row[3]>=0 else "各地",369,y,16,u.GOLD)
		u.txt(row[4],467,y,15 if row[4].length()>42 else 17,color)
	u.rule(126,721,1186)
	u.txt("共 %d 条    ·    保留最近 400 条"%records.size(),127,770,17,u.DIM)
	pages(u,records.size(),8,1063,749)
