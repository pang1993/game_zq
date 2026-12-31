extends RefCounted

# Characters keep stable indices even if their faction changes. -2 is
# reserved for displaced officers who can still return with their lord.
const EXILED=-5
const DEAD=-6
const N=150 # Save-file stride for relationship keys.
const TYPES=["重义","果敢","审慎","善谋"]
const TEMPER=[0,0,1,2,3,1,2,0,2,3,1,0,3,2,3,1,2,0,3,1,3,0,1,3,3,0,3,0,0,3,2,2,1,2,2,0,1,0,2,0,2,1,1,0,3,0,2,1,2,2,1,0,3,1,3,1,0,0,2,2,
	3,2,1,2,3,2,3,2,2,1,1,3,3,2,0,1,0,0,0,1,1,3,3,2,1,2,0,2,3,3,3,3,2,0,2,3,1,2,0,1,1,2,3,2,3,3,3,3,3,3,0,0,3,3,1,1,2,0,0,0,0,0,1,0,1,1,1,3,0,0,0,0,0,0,1,3,3,2,0,3,3,0,0,0,0,0,0,3,3,0]
const AMBITION=[72,94,63,51,87,60,55,48,68,99,73,40,54,50,83,86,57,61,89,95,88,62,92,57,90,50,65,49,53,88,46,43,96,75,85,69,77,46,71,62,58,68,75,39,82,61,99,78,71,65,63,52,70,99,80,83,54,47,78,61,
	80,77,86,74,74,81,73,76,70,75,71,68,67,76,77,73,56,76,65,83,78,83,70,76,76,76,63,76,66,65,71,67,75,64,67,78,67,76,76,71,72,77,79,80,64,64,71,65,87,76,64,57,64,68,68,67,68,71,68,65,63,57,68,65,74,74,74,76,56,65,59,60,60,66,70,65,70,73,65,65,69,63,62,65,62,63,57,59,75,62]
const STYLE=["仁厚 · 重民心与招贤","持重 · 守江港、重商粮","进取 · 重兵力与攻势"]
const CATEGORIES=["大事","人事","征战","邦交","地方"]
const ROOTS={1:["结义",80],2:["结义",88],152:["结义",80],153:["知遇",65],605:["同袍",54],756:["同袍",57],1209:["亲族",75],1360:["亲族",70],1361:["知遇",68],17:["故交",48],
	27:["亲族",86],170:["知遇",85],632:["挚友",90],633:["同袍",68],1393:["知遇",72],1394:["知遇",80],1547:["亲族",74],
	2286:["宿怨",-48],3026:["夫妻",90],3023:["故交",68],3325:["亲族",80],8004:["同袍",54],51:["宿敌",-38]}
const LIVES=[
	"重诺守义，与刘备、张飞结义。擅长率部突阵。",
	"以仁望聚众，重视民生与故旧。关羽、张飞是结义兄弟。",
	"临阵敢战，性情刚烈。与关羽同军时彼此照应。",
	"谨慎沉着，受刘备知遇。适宜率骑驰援。",
	"长于谋划与水军指挥，和黄盖有协同作战的默契。",
	"勇于先登，擅长火攻。与周瑜、程普并肩效力。",
	"久经江上战事，擅守备与整军。与黄盖是旧部同袍。",
	"熟悉舟师与弓马，长于驻守江岸。",
	"善守险要，是曹操的宗亲。能在危局中稳住军心。",
	"善用兵，重才干，凭借宗族与亲随巩固北方。",
	"骁勇刚决，曹氏亲族，适合领军攻坚。",
	"勇力过人，忠于知遇之恩，擅长掩护中军。",
	"熟悉荆襄民情，适宜筹粮理财。",
	"重诺守土，善于经营江防和固守城池。",
	"善察时机，长于谋略、营建与江岸防务。",
	"果敢好胜，善领水军突袭。久不得志时易有去意。",
	"擅理政务、调度军粮，适合治理后方。",
	"治军严整，与关羽有故交，分属两军时各守其职。",
	"善出奇谋，适合担任军师，以谋略弥补正面不足。",
	"敢于冒险，渴望独当一面。长期不得晋任易失忠心。",
	"统筹粮运，擅以严整军阵支援诸营。",
	"老将善射，擅从高地压制敌军。",
	"善率轻骑突击，志在独领一军。",
	"通晓行军布阵，重视故友。",
	"善于筹划奇袭，擅长经营钱粮。",
	"熟悉骑军夜行，可领侧翼奇袭。",
	"精于器械，适合主持营建与守城。",
	"身先士卒，常在中军护卫主帅。",
	"临危不乱，善收拢败卒。",
	"好论兵法，宜由老将带领。",
	"擅通使节，能安抚部众。",
	"熟悉乡里，长于招贤和筹资。",
	"好率锐卒先登，重视同袍。",
	"善筹军资，能维系各营士气。",
	"善于渡江袭营，也能固守港埠。",
	"弓马娴熟，擅率轻骑破阵。",
	"敢领前锋，和甘宁旧有嫌隙。",
	"重诺轻生，擅以近卫稳住阵脚。",
	"擅长经营城邑和稳定后方。",
	"善领舟师，擅从江岸掩护渡军。",
	"善于设置营垒，虚实相间。",
	"率短兵突入，善打近战。",
	"善乘敌阵未定突击。",
	"勇力出众，适宜拱卫中军。",
	"长于判断敌势和集中兵力。",
	"善荐人才，能经营持久战。",
	"持重善守，渴望独当一面。",
	"擅长快速驰援和长途奔袭。",
	"善因地制宜调度骑军。",
	"军纪严明，擅长驻防。",
	"擅率亲骑解围。",
	"轻生重义，勇于迎击强敌。",
	"善谋退路，长于离间敌将。",
	"武艺绝伦，难以久居人下。",
	"善用奇策，可辅佐勇将。",
	"擅在关前叫阵，勇于先登。",
	"熟悉山道，善用伏弩。",
	"临危不惧，擅守山城。",
	"善用地方名望稳定军心。",
	"善用水寨守卫江面。"
]

static func biography(w,h):
	if h<LIVES.size():return LIVES[h]
	if h in w.Legends.LIVES:return w.Legends.LIVES[h]
	return "善领%s，临阵可用「%s」，治地方长于%s。"%[w.Battle.TROOPS[w.Careers.APT[h]],w.Battle.SKILLS[h][0],w.HERO[h].trait]

static func initial(enabled):
	if not enabled:return {}
	var ties={}
	for key in ROOTS:ties[key]=ROOTS[key][1]
	return {"ties":ties,"teachers":{},"exiles":{},"log":[],"seen":[],"current":{},
		"next":80,"loan":0,"cycle":0,"last":-1,"defeat":0}

static func key(a,b):
	return mini(a,b)*N+maxi(a,b)

static func link(s,a,b):
	return s.story.ties.get(key(a,b),0) if s.story and a!=b and a>=0 and b>=0 else 0

static func relation(s,a,b):
	var score=link(s,a,b)
	if score<=-30:return "仇敌"
	if s.story.teachers.get(a)==b:return "恩师"
	if s.story.teachers.get(b)==a:return "门生"
	if s.court:
		if s.court.heroes[a].oath==b:return "结义"
		if [mini(a,b),maxi(a,b)] in preload("res://jingzhou/legends.gd").KIN:return "亲族"
	if ROOTS.has(key(a,b)):return ROOTS[key(a,b)][0]
	return "挚友" if score>=60 else ("同袍" if score>=20 else ("不睦" if score<0 else "相识"))

static func change(s,a,b,n):
	if a<0 or b<0 or a==b:return
	s.story.ties[key(a,b)]=clampi(link(s,a,b)+n,-100,100)

static func loyalty(s,h,n):
	s.careers[h].loyalty=clampi(s.careers[h].loyalty+n,0,100)

static func add(w,category,side,at,text,h=-1,k=-1):
	if not w.s.story:return
	var log=w.s.story.log
	log.push_front([w.s.tick,category,side,at,text,h,k])
	if log.size()>400:log.pop_back()

static func note(w,h,text):
	w.Careers.note(w,h,text)
	add(w,1,w.s.factions[h],w.s.station[h] if w.s.station[h]>=0 else -1,w.HERO[h].name+" · "+text,h)

static func cohesion(s,units):
	if not s.story:return 0
	var value=0
	for i in units.size():
		if units[i].men<=0:continue
		for j in i:
			if units[j].men<=0:continue
			var score=link(s,units[i].hero,units[j].hero)
			value+=6 if score>=70 else (3 if score>=35 else (-5 if score<=-30 else 0))
	return clampi(value,-10,12)

static func battle(w,b,r):
	var s=w.s
	if w.wide:
		for j in 2:
			for h in b.teams[j]:
				if h>=0:w.Legends.record(w,h,("胜于" if j==r.winner else "败于")+w.SITES[b.at][0])
	if not s.story:return
	var side=b.sides[r.winner]
	var lost=b.sides[1-r.winner]
	var taken=b.other==null and r.winner==0
	var text="%s军%s%s，%s军余兵 %d。"%[w.SEAL[side],"攻取" if taken else "战胜于",w.SITES[b.at][0],w.SEAL[lost],r.left[1-r.winner]]
	add(w,2,side,b.at,text,b.heroes[0],b.heroes[1])
	for j in 2:
		for h in b.teams[j]:
			if h<0:continue
			for k in b.teams[j]:
				if k>h:change(s,h,k,9 if j==r.winner else 3)
			if j!=r.winner:
				if h==0:s.story.defeat=s.tick
				var rival=b.heroes[r.winner]
				if rival>=0:change(s,h,rival,-16)
			elif s.story.teachers.has(h):
				var mentor=s.story.teachers[h]
				if s.station[mentor]>=0 and s.factions[h]==s.factions[mentor]:
					w.Careers.earn(w,h,10,0,"受恩师指点，经验 +10")
	if taken:
		add(w,0,side,b.at,"%s军辖地增至 %d 处，%s军剩余 %d 处。"%[w.SEAL[side],s.owners.count(side),w.SEAL[lost],s.owners.count(lost)])
		if lost not in s.owners:add(w,0,lost,b.at,w.LORD[lost]+"失去最后一处据点。")

static func threshold(w,h,side):
	var s=w.s
	if not s.story:return 65
	var n=65+[ -7,3,-2,0 ][TEMPER[h]]+(AMBITION[h]-60)/10
	for k in s.station.size():
		if k==h or s.station[k]<0:continue
		if link(s,h,k)>=60:
			if s.factions[k]==side:n+=8
			elif s.factions[k]==s.factions[h]:n-=6
		elif link(s,h,k)<=-30 and s.factions[k]==side:n-=8
	return clampi(n,40,82)

static func mentor_reason(w,h,k):
	var s=w.s
	if h==k or not w.Careers.local(w,h,s.player) or not w.Careers.local(w,k,s.player):return "须为本军驻将"
	if s.station[h]!=s.station[k]:return "须驻同地"
	if s.story.teachers.has(h):return "已有恩师"
	var p=k
	while s.story.teachers.has(p):
		p=s.story.teachers[p]
		if p==h:return "师承冲突"
	if link(s,h,k)<0:return "关系不睦"
	if s.money[s.station[h]]<25:return "府钱不足"
	return ""

static func teach(w,h,k):
	if not w.s.story or w.pending or w.s.outcome or mentor_reason(w,h,k):return false
	var s=w.s
	s.money[s.station[h]]-=25
	s.story.teachers[h]=k
	change(s,h,k,40)
	note(w,h,"拜"+w.HERO[k].name+"为师，亲密 +40")
	note(w,k,"收"+w.HERO[h].name+"为徒")
	return true

static func sentence(w,h,death):
	var s=w.s
	if not s.story or w.pending or s.outcome or w.Careers.ruler(s,h) or not w.Careers.held_by(w,h,s.player):return false
	var c=s.careers[h]
	var at=c.jail
	c.jail=-1
	c.held=0
	s.station[h]=DEAD if death else EXILED
	if not death:s.story.exiles[h]=s.tick+2*w.DAY
	if s.diplomacy.enabled:
		s.diplomacy.honor[s.player]=maxi(-100,s.diplomacy.honor[s.player]-(18 if death else 3))
		w.Diplomacy.trust(w.Diplomacy.pair(s,s.player,s.factions[h]),-30 if death else -6)
	if death:
		for k in s.station.size():
			if link(s,k,h)<35 or s.station[k]<0:continue
			loyalty(s,k,-12 if s.factions[k]==s.player else 6)
			note(w,k,"故友"+w.HERO[h].name+"被处决，忠诚变化")
			for lord in w.officers(at):
				change(s,k,lord,-60)
	var text="%s军在%s%s%s。"%[w.SEAL[s.player],w.SITES[at][0],"处决" if death else "流放",w.HERO[h].name]
	w.Careers.note(w,h,text)
	add(w,1,s.player,at,text,h)
	w.log_event(text)
	return true

static func refuge(w,h,avoid):
	var s=w.s
	var best=-1
	var score=-10000
	for k in s.station.size():
		if s.station[k]<0 or s.factions[k]==avoid:continue
		var value=link(s,h,k)*10+s.economy[s.station[k]].trust
		if w.wide:
			var realm=s.factions[k]
			var n=w.Dominion.state(w,realm)
			value+=s.owners.count(realm)*2+mini(30,n.silver/15)
			if w.Dominion.staffed(w,realm,0):value+=w.Careers.stat(w,n.jobs[0],"charm")/3
		if value>score:
			score=value
			best=s.station[k]
	return best

static func relocate(w,h,dest):
	var s=w.s
	var c=s.careers[h]
	s.station[h]=dest
	s.factions[h]=s.owners[dest]
	c.defected=true
	c.loyalty=55
	c.rank=0
	var text="投奔%s，驻守%s"%[w.LORD[s.factions[h]],w.SITES[dest][0]]
	note(w,h,text)
	w.log_event(w.HERO[h].name+text)

static func return_exiles(w):
	var s=w.s
	for h in s.story.exiles.keys():
		if s.story.exiles[h]>s.tick:continue
		var dest=refuge(w,h,s.player)
		s.story.exiles.erase(h)
		if dest>=0:relocate(w,h,dest)
		else:s.station[h]=-2

static func household(w):
	var s=w.s
	for h in s.station.size():
		if w.Careers.ruler(s,h):continue
		var side=s.factions[h]
		if s.station[h]==-2 and side not in s.owners and not s.armies.any(func(o):return o.side==side and not o.has("task")):
			var dest=refuge(w,h,side)
			if dest>=0:relocate(w,h,dest)
		if s.station[h]<0:continue
		var c=s.careers[h]
		if AMBITION[h]>=80 and c.rank<3 and c.merit>=w.Careers.MERIT[c.rank+1]:loyalty(s,h,-3)
		if c.loyalty<25 and w.governor(s.station[h])!=h:
			var dest=refuge(w,h,side)
			if dest>=0:relocate(w,h,dest)
