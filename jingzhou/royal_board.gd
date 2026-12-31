extends RefCounted

const D=preload("res://jingzhou/dominion.gd")
const L=D.COURT
const TABS=["州郡","国政","诸侯","名将"]
var layer=0
var tab=0
var site=0
var hero=-1
var peer=-1
var feedback=""
var page=0

func cycle(u):
	layer=(layer+1)%3
	u.overview.borders=true
	u.expires=0

func open(u,h=-1):
	var w=u.war
	if not w.wide:return
	u.panel="court"
	u.hits.clear()
	u.dragging=0
	u.pins=true
	site=u.chosen_site if u.chosen_site>=0 else maxi(0,D.capital(w,w.s.player))
	var list=u.ledger.roster(w,false)
	hero=h if h in list else (list.front() if list else -1)
	page=maxi(0,list.find(hero)/8)
	change(3 if h>=0 else 0)

func change(t):
	tab=t
	feedback=""
	peer=-1

func pick(i):
	site=i
	feedback=""

func jump(u):
	u.panel=""
	u.overview.region(u,site,true)

func issue(u,order,k=0):
	var w=u.war
	var a=w.s.player
	var ok=false
	var reason="条件不足，请检查资源、归属与驻防。"
	var text="已执行"
	match order:
		"road","town":
			ok=D.upgrade(w,a,site,order=="road")
			if ok:u.refresh_district(site)
			reason="须有足够钱粮与人口，缺粮据点不能扩建。"
		"policy","tax","research","aid","capital":
			ok=D.edict(w,a,order,k)
			if order=="capital":reason="迁都需 150 银，请选一座未受进攻的己方城市。"
			if order=="aid":reason="拨款需 50 银，且目标须与都城连通。"
		"manage":
			var count=D.delegate(w,site,k)
			ok=count>0
			text="已令郡内 %d 地%s"%[count,w.Economy.MODES[k]]
		"lock":ok=D.patrol(w,a,site,k)
		"job":
			ok=D.appoint(w,a,k,-1 if D.state(w,a).jobs[k]==hero else hero)
			reason="每人限任一职，改任前请先解任，出征将领无法新任命。"
		"train":ok=L.train(w,hero,k)
		"title":ok=L.confer(w,hero,a)
		"relic":
			ok=L.grant(w,hero)
			reason="宝物仅一件，须先由原主交还。"
		"oath":
			ok=L.swear(w,hero,peer)
			reason="须同地、双方未另结义、交情至少 20，地方需钱 40。"
	if ok:
		if order in ["train","title","relic","oath"]:text=w.HERO[hero].name+"  ·  "+w.s.court.heroes[hero].deeds[0]
		elif order!="manage":text=D.state(w,a).reports[0]
	feedback=text if ok else reason

func draw(u):
	var w=u.war
	var n=D.state(w,w.s.player)
	u.curtain(Rect2(60,55,1320,790))
	u.label("朝 堂",110,115,34,u.PAPER)
	u.txt(w.LORD[w.s.player]+"军     /     国库  %d 银"%n.silver,248,116,20,u.GOLD)
	for k in 4:
		u.btn(Rect2(550+156*k,91,142,48),TABS[k],change.bind(k),2 if k==tab else 0)
	u.btn(Rect2(1188,91,138,48),"返回  B",u.back)
	u.rule(110,159,1216)
	match tab:
		0:districts(u,w,n)
		1:policy(u,w,n)
		2:lords(u,w)
		3:officers(u,w,n)
	u.rule(110,756,1216)
	var hints=["全郡归一，物产钱粮加成翻倍。全郡委任时，内政最高的驻将会补任空缺太守。","每日收取通都据点税收的两成。欠俸者忠诚 −8，失都后自动改驻人口最多的据点。","进攻目标一般维持 6 至 12 日。都城遇袭、重创或断粮可促使诸侯改策。","每升两级或跨过军阶功勋门槛可得悟性。二阶绝学需等级 3，官职与爵位按日给俸。"]
	u.txt(feedback if feedback else hints[tab],111,792,18,u.JADE if feedback else u.DIM)
	u.txt(w.date_text(),1326,792,17,u.GOLD,2)

func districts(u,w,n):
	var s=w.s
	var a=s.player
	var r=D.area(w,site)
	var net=D.lines(w,a)
	u.label("州 郡 志",110,198,24)
	u.txt("本军所据  /  全郡",548,198,16,u.DIM,2)
	for k in D.AREAS.size():
		var row=D.AREAS[k]
		var owned=row[2].filter(func(i):return s.owners[i]==a)
		var city=owned.front() if owned else row[2][0]
		var t="%s · %s   %d/%d"%[row[0],row[1],owned.size(),row[2].size()]
		u.btn(Rect2(110+k%2*225,231+k/2*57,214,47),t,pick.bind(city),2 if row==r else (0 if owned else 3),true,row[3],17)
	u.label(r[0]+"  /  "+r[1]+"郡",592,197,25,u.PAPER)
	u.txt("%s   粮 +%d   钱 +%d   城防 +%d%%"%[r[3],r[4],r[5],r[6]],1326,197,18,u.GOLD,2)
	for k in r[2].size():
		var i=r[2][k]
		var text=w.SITES[i][0]+"  ·  "+w.LORD[s.owners[i]]
		u.btn(Rect2(592+k%3*248,231+k/3*54,237,44),text,pick.bind(i),2 if i==site else 0,true,"",17)
	var own=s.owners[site]==a
	var t=s.court.towns[site]
	var city=D.SIZE[t.tier-1] if t.tier else ("关隘" if w.SITES[site][1]==w.Region.PASS else "港口")
	var status="封锁中" if D.closed(w,s.owners[site],site) else ("都城" if site==D.capital(w,s.owners[site]) else ("通都" if site in net else ("孤立" if own else "他军")))
	var g=w.governor(site)
	u.box(Rect2(592,356,733,170),u.DEEP,u.EDGE)
	u.label(w.SITES[site][0]+"  ·  "+city,615,388,23,u.PAPER)
	u.txt(status+"   /   "+("全郡一统" if D.whole(w,site) else "郡内分治"),884,389,17,u.JADE)
	u.btn(Rect2(1170,369,136,39),"前往据点",jump.bind(u),0,true,"",16)
	u.txt("钱 %d      粮 %d      兵 %d      民 %d      民心 %d      治安 %d"%[s.money[site],s.grain[site],s.men[site],s.people[site],s.economy[site].trust,s.province[site].order],615,438,18)
	var gov=("太守 "+(w.HERO[g].name if g>=0 else "空缺")) if t.tier else "附属据点"
	u.txt("%s      %s      驿站 %d/2      日产粮 %d    税 %d"%[gov,w.Economy.MODES[s.economy[site].mode],t.road,w.income(site)[0],w.income(site)[1]],615,487,18,u.DIM)
	if own:
		var cost=80*t.tier
		u.btn(Rect2(592,545,175,46),"扩城 %d 钱"%cost if t.tier<3 and t.tier else ("大城" if t.tier else "不可扩城"),issue.bind(u,"town"),0,t.tier in [1,2],"另需粮 %d，人口 %d"%( [cost/3,t.tier*2400]),17)
		u.btn(Rect2(777,545,175,46),"修驿 55 钱",issue.bind(u,"road"),0,t.road<2,"另需粮 18，每级途经出征粮耗减一成，日税 +2",17)
		u.btn(Rect2(962,545,175,46),"拨银 50",issue.bind(u,"aid",site),0,true,"",17)
		u.btn(Rect2(1147,545,178,46),"迁都 150 银",issue.bind(u,"capital",site),0,t.tier>0 and site!=n.capital,"",17)
	if own and w.SITES[site][1]==w.Region.PASS:
		u.txt("驻军 80，耗粮 25",592,628,17,u.DIM)
		var targets=w.routes.links[site].filter(func(j):return w.hostile(a,s.owners[j]) and not w.routes.afloat(site,j))
		for k in targets.size():
			var i=targets[k]
			var width=542/targets.size()
			u.btn(Rect2(782+k*width,607,width-6,41),"封"+w.SITES[i][0],issue.bind(u,"lock",i),1,true,"封锁敌地陆运两日",16)
		if not targets:u.txt("陆路无邻敌",811,628,17)
	else:
		u.txt("通都据点可上缴、受拨。孤立每日多耗半份军粮及 3 粮，民心 −3。",592,628,17,u.DIM)
	u.txt("全郡委任",592,707,18,u.GOLD)
	for k in 4:
		u.btn(Rect2(718+k*155,683,142,47),w.Economy.MODES[k],issue.bind(u,"manage",k),0,r[2].any(func(i):return s.owners[i]==a),"仅本军所辖",17)

func policy(u,w,n):
	var hub=D.capital(w,w.s.player)
	u.label("都城  ·  "+(w.SITES[hub][0] if hub>=0 else "流离"),110,200,25,u.PAPER)
	u.txt("上日收入  +%d 银       实付俸禄  −%d 银"%( [n.revenue,n.salary]),800,200,18,u.JADE,2)
	for j in 2:
		var key=["tax","policy"][j]
		var y=243+j*98
		u.label(["赋税","国策"][j],110,y+24,21)
		for k in 3:
			var name=[D.TAXES,D.POLICIES][j][k]
			u.btn(Rect2(217+k*198,y,187,47),name,issue.bind(u,key,k),2 if n[key]==k else 0)
			u.txt([["税率 80%，民心 +3","常额征收","税率 125%，民心 −4"],["粮 +6，民心 +1","日税 +9","粮 −3，征兵 +10"]][j][k],310+k*198,y+69,15,u.DIM,1)
	u.rule(110,444,690)
	u.label("技 艺",110,480,23)
	u.txt("每项 100 银  /  三日研成",800,480,17,u.DIM,2)
	for k in 4:
		var x=110+k%2*353
		var y=514+k/2*111
		var status="已成" if n.tech[k] else ("尚需 %d 时"%ceili((n.due-w.s.tick)/10.) if n.research==k else "研习")
		u.btn(Rect2(x,y,337,48),D.TECH[k]+"     ·     "+status,issue.bind(u,"research",k),2 if n.tech[k] or n.research==k else 0,n.research<0 and not n.tech[k],"",18)
		u.txt(D.EFFECT[k],x+169,y+75,17,u.DIM,1)
	u.box(Rect2(849,186,477,543),u.DEEP,u.EDGE)
	u.label("朝 议 录",877,221,23)
	if not n.reports:u.txt("待首日结算或颁行政令",877,281,18,u.DIM)
	for k in mini(11,n.reports.size()):u.txt(n.reports[k],877,274+k*40,17,u.PAPER if k<3 else u.DIM)

func lords(u,w):
	var s=w.s
	var cols=[133,293,484,643,808,971,1117,1251]
	var labels=["诸侯","偏好","都城","方略","目标","余日","战损压力","通都"]
	for k in cols.size():u.txt(labels[k],cols[k],199,18,u.GOLD)
	for a in s.realms.size():
		var y=235+a*83
		var hub=D.capital(w,a)
		var p=D.state(w,a).mandate
		var ai=a!=s.player and p.until>0 and hub>=0
		var plan=D.Plans.MODES[p.mode] if ai else ("亲政" if a==s.player else "待议")
		var row=[w.LORD[a],D.Plans.STYLES[a],w.SITES[hub][0] if hub>=0 else "失地",plan if hub>=0 else "失势",w.SITES[p.goal][0] if ai and p.goal>=0 else "—",str(maxi(0,ceili((p.until-s.tick)/float(w.DAY)))) if ai else "—",str(p.strain) if ai else "—","%d/%d"%[D.lines(w,a).size(),s.owners.count(a)]]
		u.box(Rect2(110,y,1216,71),u.DEEP if a!=s.player else u.PANEL)
		u.box(Rect2(110,y,6,71),w.COLOR[a])
		for k in row.size():u.txt(row[k],cols[k],y+35,19,u.JADE if k in [3,4] else u.PAPER)

func select(h):
	hero=h
	peer=-1
	feedback=""

func turn(list,delta):
	page+=delta
	select(list[page*8])

func officers(u,w,n):
	var s=w.s
	var list=u.ledger.roster(w,false)
	if not list:
		u.txt("暂无在籍将领",720,439,25,u.PAPER,1)
		return
	for k in mini(8,list.size()-page*8):
		var h=list[page*8+k]
		var y=182+k*61
		u.btn(Rect2(110,y,272,53),w.HERO[h].name+"   ·   "+u.ledger.station(w,h),select.bind(h),2 if h==hero else 0,true,"",17)
	u.btn(Rect2(110,683,85,44),"上页",turn.bind(list,-1),0,page>0,"",16)
	u.txt("%d / %d"%[page+1,ceili(list.size()/8.)],246,705,17,u.DIM,1)
	u.btn(Rect2(297,683,85,44),"下页",turn.bind(list,1),0,page*8+8<list.size(),"",16)
	var p=s.court.heroes[hero]
	var c=s.careers[hero]
	var local=w.Careers.local(w,hero,s.player)
	var talent=w.Careers.TALENT[hero]
	u.portrait(w.HERO[hero].portrait,419,182,148)
	u.label(w.HERO[hero].name,599,206,27,u.PAPER)
	u.txt("等级 %d    功勋 %d    忠诚 %d    日俸 %d 银"%[w.Careers.level(c),c.merit,c.loyalty,L.salary(w,hero)],785,205,17,u.GOLD)
	u.txt("%s  ·  %s    /    %s  ·  %s    /    %s"%[L.TITLES[p.title],w.Careers.RANKS[c.rank],w.Story.TYPES[w.Story.TEMPER[hero]],w.Careers.PASSIVES[talent],w.Careers.PERKS[talent]],599,248,17,u.DIM)
	for k in 5:
		var x=601+k*147
		var value=w.Careers.stat(w,hero,L.KEYS[k])
		u.txt(L.STATS[k],x,294,17)
		u.label(str(value),x+113,294,22,u.JADE,2)
		u.box(Rect2(x,318,113,4),u.PANEL)
		u.box(Rect2(x,318,mini(113,value),4),u.JADE)
	u.label("悟性  %d"%L.available(w,hero),419,370,20)
	for k in 3:
		var t=p.path[k]
		var title=L.BRANCHES[k][mini(1,t)*2]+"   %d/2"%t
		var enabled=local and L.available(w,hero)>0 and t<2 and (t==0 or w.Careers.level(c)>=3)
		u.btn(Rect2(563+k*258,349,246,43),title,issue.bind(u,"train",k),2 if t else 0,enabled,L.BRANCHES[k][mini(1,t)*2+1],17)
		u.txt(L.BRANCHES[k][mini(1,t)*2+1],686+k*258,413,16,u.DIM,1)
	u.label("朝 职",419,461,20)
	for k in 3:
		var h=n.jobs[k]
		var name="解任" if h==hero else (w.HERO[h].name if h>=0 else "空缺")
		u.btn(Rect2(563+k*258,439,246,43),D.POSTS[k]+" · "+name,issue.bind(u,"job",k),2 if h==hero else 0,local or h==hero,D.BENEFIT[k]+"，日俸 4 银",17)
	u.label("封 赏",419,530,20)
	var title="进爵 "+L.TITLES[p.title+1]+"  需功勋 %d"%L.MINIMUM[p.title+1] if p.title<3 else "爵至县侯"
	u.btn(Rect2(563,507,298,45),title,issue.bind(u,"title"),0,local and p.title<3,"耗银 40，忠诚 +10，日俸 +2",16)
	var relic=p.relic if p.relic>=0 else s.player
	var owner=s.court.heroes.find_custom(func(person):return person.relic==relic)
	var detail=" · "+w.HERO[owner].name if owner>=0 and owner!=hero else " · "+L.RELICS[relic][1]
	u.btn(Rect2(874,507,450,45),("归还" if p.relic>=0 else "赐予")+L.RELICS[relic][0]+detail,issue.bind(u,"relic"),0,local and (owner<0 or owner==hero),"",17)
	u.label("情 义",419,597,20)
	var others=list.filter(func(k):return k!=hero and s.station[k]==s.station[hero] and local)
	if p.oath>=0:u.txt("义亲  ·  "+w.HERO[p.oath].name,563,597,18,u.JADE)
	elif others and s.story:
		if peer not in others:peer=others[0]
		u.btn(Rect2(563,574,270,45),"换选  ·  %s   交情 %d"%[w.HERO[peer].name,w.Story.link(s,hero,peer)],func():peer=others[(others.find(peer)+1)%others.size()],0,true,"点击轮换同地武将",16)
		u.btn(Rect2(846,574,145,45),"结义 40 钱",issue.bind(u,"oath"),0,true,"须交情 20，同驻每日忠诚 +2",16)
	else:u.txt("暂无同地将领" if s.story else "群英事件未开启",563,597,17,u.DIM)
	u.btn(Rect2(1005,574,152,45),"人物志",u.annals.open.bind(u,1,hero),0,not s.story.is_empty(),"传记、师徒与关系",17)
	u.btn(Rect2(1170,574,154,45),"武将册",u.ledger.open.bind(u,hero),0,true,"装备、奖赏与军阶",17)
	u.rule(419,642,905)
	u.txt(w.Story.biography(w,hero),419,672,17,u.GOLD)
	u.txt(p.deeds[0] if p.deeds else "尚无新事迹",419,713,17,u.DIM)
