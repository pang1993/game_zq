extends RefCounted

# Gameplay districts follow the river basins. Each site belongs to one commandery.
# Province, commandery, county seats & their dependencies, staple, food, tax, wall.
const AREAS=[
	["益州","巴东",[52,0,1,2,3],"峡盐",2,5,6],
	["荆州","南郡",[7,4,5,6,8,9],"漆木",5,4,2],
	["荆州","襄阳",[12,10,11,13,18,20],"汉绢",4,6,3],
	["荆州","南阳",[15,14,19,21],"麦田",9,2,0],
	["荆州","长沙",[22,23,27,28],"稻作",12,1,0],
	["荆州","零桂",[24,25,26,29],"药材",6,4,3],
	["荆州","江夏",[30,31,32],"江渔",4,7,1],
	["扬州","豫章",[34,33],"茶园",6,5,0],
	["扬州","吴会",[37,36,38,39],"丝绸",3,9,0],
	["扬州","淮南",[42,35,40,41],"漕运",5,6,2],
	["徐州","下邳",[44,43],"淮盐",5,6,4],
	["益州","蜀郡",[45,46,47],"灌田",13,2,1],
	["益州","巴郡",[50,51,53],"蜀锦",6,6,1],
	["益州","汉中",[48,49,17,16],"山屯",3,2,10],
	["司隶","关中",[54,55],"铁冶",4,4,8],
	["司隶","河南",[56,57],"铜器",3,7,4],
	["豫州","颍川",[58,59,62],"沃野",10,3,1],
	["兖州","陈留",[61,60,63],"牧马",6,4,5]]
const POLICIES=["休养","商贸","强兵"]
const TAXES=["薄赋","常赋","重赋"]
const TECH=["水利","冶铁","转运","城垣"]
const EFFECT=["每地日产粮 +5","每次征兵 +10","出征耗粮 −15%","守城强度 +8%"]
const POSTS=["丞相","大将军","大司农"]
const BENEFIT=["外交评价提升","全军进攻 +5%","每日各地产粮 +4"]
const SIZE=["县城","郡城","大城"]
const COURT=preload("res://jingzhou/legends.gd")
const Plans=preload("res://jingzhou/grand_strategy.gd")

static func initial(w):
	if not w.wide:return {}
	var d={"index":[], "towns":[], "nations":[], "locks":{}, "heroes":COURT.initial(w)}
	for i in w.count_sites:
		var area=AREAS.find_custom(func(row):return i in row[2])
		assert(area>=0)
		d.index.append(area)
		var tier=0
		if i in w.s.cities:tier=3 if i in w.scenario.home else (2 if i==AREAS[area][2][0] else 1)
		d.towns.append({"tier":tier,"road":0})
	for a in w.s.realms.size():
		d.nations.append({"capital":w.scenario.home[a],"silver":180,"tax":1,"policy":[0,1,2,0,2,1][a],
			"jobs":[-1,-1,-1],"tech":[0,0,0,0],"research":-1,"due":0,"revenue":0,"salary":0,
			"mandate":Plans.initial(),"reports":[]})
	return d

static func state(w,a):
	return w.s.court.nations[a]

static func area(w,i):
	return AREAS[w.s.court.index[i]]

static func whole(w,i):
	var side=w.s.owners[i]
	for j in area(w,i)[2]:
		if w.s.owners[j]!=side:return false
	return true

static func capital(w,a):
	var at=state(w,a).capital
	if at>=0 and w.s.owners[at]==a:return at
	var best=-1
	for i in w.count_sites:
		if w.s.owners[i]!=a:continue
		if best<0 or w.s.people[i]>w.s.people[best]:best=i
	return best

static func note(w,a,text):
	var log=state(w,a).reports
	log.push_front("%d日  "%(w.s.tick/w.DAY+1)+text)
	if log.size()>16:log.pop_back()
	if a==w.s.player:w.log_event(text)

static func staffed(w,a,k):
	var h=state(w,a).jobs[k]
	return h>=0 and w.s.factions[h]==a and w.s.station[h]>=-1

static func adjust(w,i,food,tax):
	var s=w.s
	var a=s.owners[i]
	var n=state(w,a)
	var city=s.court.towns[i]
	var row=area(w,i)
	var region=2 if whole(w,i) else 1
	food+=row[4]*region+city.tier*3+5*n.tech[0]+4*int(staffed(w,a,2))
	tax+=row[5]*region+city.tier*4+city.road*2
	if n.policy==0:food+=6
	if n.policy==1:tax+=9
	if n.policy==2:food-=3
	tax=tax*[80,100,125][n.tax]/100
	return [maxi(0,food),tax]

static func strength(w,i):
	var d=w.s.court
	return area(w,i)[6]+d.towns[i].tier*3+8*state(w,w.s.owners[i]).tech[3]

static func ration_cost(w,path,amount):
	var n=state(w,w.s.owners[path[0]])
	var improved=0
	for k in path.size()-1:
		improved+=w.s.court.towns[path[k]].road
	var discount=15*n.tech[2]+improved*10/maxi(1,path.size()-1)
	return ceili(amount*(100-discount)*.01)

static func closed(w,side,i):
	if not w.wide or i not in w.s.court.locks:return false
	var lock=w.s.court.locks[i]
	return lock.until>w.s.tick and lock.side==w.s.owners[lock.gate] and w.s.owners[i]==side and w.hostile(lock.side,side)

static func patrol(w,a,gate,i):
	var s=w.s
	if gate not in s.posts or w.SITES[gate][1]!=w.Region.PASS or s.owners[gate]!=a or i not in w.routes.links[gate] or w.routes.afloat(gate,i):return false
	if not w.hostile(a,s.owners[i]) or s.men[gate]<80 or s.grain[gate]<25 or s.unfed[gate] or closed(w,s.owners[i],i):return false
	if s.court.locks.values().any(func(row):return row.gate==gate and row.until>s.tick):return false
	s.grain[gate]-=25
	s.court.locks[i]={"gate":gate,"side":a,"until":s.tick+2*w.DAY}
	note(w,a,w.SITES[gate][0]+"封锁"+w.SITES[i][0]+"陆运两日")
	if s.owners[i]==s.player:w.log_event(w.SITES[i][0]+"陆运遭封锁，夺关或议和可解。")
	return true

static func blocked(w,a,i,j):
	if w.routes.afloat(i,j):return w.Navy.blocker(w,a,i,j)>=0
	return closed(w,a,i) or closed(w,a,j)

# A breadth-first tree represents access, never a free transfer. Actual cargo
# still uses the dispatch queue, storage, road tolls and encounter rules.
static func lines(w,a):
	var hub=capital(w,a)
	if hub<0:return {}
	var queue=[hub]
	var seen={hub:-1}
	for i in queue:
		for j in w.routes.links[i]:
			if j in seen or w.s.owners[j]!=a or blocked(w,a,i,j):continue
			seen[j]=i
			queue.append(j)
	return seen

static func upgrade(w,a,i,road):
	var s=w.s
	if i not in range(w.count_sites) or s.owners[i]!=a or s.unfed[i]:return false
	var t=s.court.towns[i]
	var cost=55 if road else 80*t.tier
	if road and t.road>=2:return false
	if not road and (not t.tier or t.tier>=3 or s.people[i]<2400*t.tier):return false
	if s.money[i]<cost or s.grain[i]<cost/3:return false
	s.money[i]-=cost
	s.grain[i]-=cost/3
	if road:t.road+=1
	else:t.tier+=1
	note(w,a,w.SITES[i][0]+("整修水陆驿站" if road else "扩建为"+SIZE[t.tier-1]))
	return true

static func delegate(w,i,mode):
	var s=w.s
	if i not in range(w.count_sites) or mode not in range(4):return 0
	var count=0
	for j in area(w,i)[2]:
		if s.owners[j]!=s.player:continue
		if mode and j in s.cities and w.governor(j)<0:
			var list=w.officers(j)
			if list:
				list.sort_custom(func(h,k):return w.Careers.stat(w,h,"politics")>w.Careers.stat(w,k,"politics"))
				w.appoint(j,list[0],s.player)
		var d=s.economy[j]
		if w.Economy.configure(w,j,s.player,mode,d.budget,d.cash,d.stock):count+=1
	return count

static func edict(w,a,key,k):
	var s=w.s
	if w.pending or s.outcome or a not in s.owners:return false
	var n=state(w,a)
	if key in ["tax","policy"]:
		if k not in range(3) or n[key]==k:return false
		n[key]=k
		note(w,a,"施行"+(TAXES[k] if key=="tax" else POLICIES[k]))
		return true
	if key=="research":
		if k not in range(4) or n.research>=0 or n.tech[k] or n.silver<100:return false
		n.research=k
		n.due=s.tick+3*w.DAY
		n.silver-=100
		note(w,a,"开研"+TECH[k]+"，耗银 100")
		return true
	if k not in range(w.count_sites) or s.owners[k]!=a:return false
	if key=="capital":
		if n.silver<150 or k not in s.cities or k==capital(w,a) or w.exposed(a,k):return false
		n.capital=k
		n.silver-=150
		note(w,a,"迁都"+w.SITES[k][0]+"，耗银 150")
	elif key=="aid":
		if n.silver<50 or k not in lines(w,a):return false
		s.money[k]+=50
		n.silver-=50
		note(w,a,"拨银 50 至"+w.SITES[k][0])
	else:return false
	return true

static func appoint(w,a,k,h):
	var n=state(w,a)
	if k not in range(3) or w.pending or w.s.outcome:return false
	if h==-1:
		if n.jobs[k]<0:return false
	elif h in n.jobs or not w.Careers.local(w,h,a):return false
	n.jobs[k]=h
	note(w,a,POSTS[k]+("解任" if h<0 else "由"+w.HERO[h].name+"出任"))
	return true

static func maintain(w):
	var s=w.s
	for i in s.court.locks.keys():
		if not closed(w,s.owners[i],i):s.court.locks.erase(i)
	for a in s.realms.size():
		var n=state(w,a)
		if n.research>=0 and n.due<=s.tick:
			n.tech[n.research]=1
			note(w,a,TECH[n.research]+"研成")
			n.research=-1
			n.due=0
		if n.capital<0 or s.owners[n.capital]!=a:
			n.capital=capital(w,a)
			if n.capital>=0:note(w,a,"改驻"+w.SITES[n.capital][0])
		for k in 3:
			if n.jobs[k]>=0 and not staffed(w,a,k):n.jobs[k]=-1

static func settle(w,i,connected):
	var s=w.s
	var n=state(w,s.owners[i])
	var delta=[3,0,-4][n.tax]+int(n.policy==0)
	if connected:
		var share=mini(s.money[i],w.income(i)[1]/5)
		n.revenue+=share
		s.money[i]-=share
	else:
		delta-=3
	var d=s.economy[i]
	d.trust=clampi(d.trust+delta,0,100)

static func daily(w):
	var s=w.s
	for a in s.realms.size():
		if a not in s.owners:continue
		var n=state(w,a)
		var network=lines(w,a)
		n.revenue=0
		n.salary=0
		var isolated=0
		for i in w.count_sites:
			if s.owners[i]!=a:continue
			settle(w,i,i in network)
			if i not in network:isolated+=1
		n.silver+=n.revenue
		for h in w.count_heroes:
			if s.factions[h]!=a or s.station[h]<-1:continue
			var cost=COURT.salary(w,h)
			if cost==0:continue
			if n.silver>=cost:
				n.silver-=cost
				n.salary+=cost
			else:s.careers[h].loyalty=maxi(0,s.careers[h].loyalty-8)
		note(w,a,"上缴 %d  俸禄 %d  孤立 %d 地"%[n.revenue,n.salary,isolated])
		if a!=s.player:Plans.council(w,a)
	COURT.daily(w)

static func scalar(row,key,lo,hi):
	return typeof(row.get(key))==TYPE_INT and row[key]>=lo and row[key]<=hi

static func valid(w,s):
	var d=s.court
	if not w.wide:return d.is_empty()
	if not d.has_all(["index","towns","nations","locks","heroes"]) or typeof(d.index)!=TYPE_ARRAY or d.index.size()!=w.count_sites:return false
	for i in w.count_sites:
		if typeof(d.index[i])!=TYPE_INT or d.index[i] not in range(AREAS.size()) or i not in AREAS[d.index[i]][2]:return false
	if typeof(d.towns)!=TYPE_ARRAY or d.towns.size()!=w.count_sites or typeof(d.locks)!=TYPE_DICTIONARY:return false
	for i in w.count_sites:
		var t=d.towns[i]
		if typeof(t)!=TYPE_DICTIONARY or not scalar(t,"tier",int(i in s.cities),3 if i in s.cities else 0) or not scalar(t,"road",0,2):return false
	for i in d.locks:
		var row=d.locks[i]
		if typeof(row)!=TYPE_DICTIONARY or typeof(i)!=TYPE_INT or i not in range(w.count_sites):return false
		if not scalar(row,"gate",0,w.count_sites-1) or row.gate not in w.routes.links[i] or w.SITES[row.gate][1]!=w.Region.PASS or w.routes.afloat(row.gate,i):return false
		if not scalar(row,"side",0,5) or not scalar(row,"until",0,s.tick+2*w.DAY):return false
	if typeof(d.nations)!=TYPE_ARRAY or d.nations.size()!=s.realms.size():return false
	for n in d.nations:
		if typeof(n)!=TYPE_DICTIONARY or not scalar(n,"capital",-1,w.count_sites-1):return false
		for key in ["silver","salary","revenue"]:
			if not scalar(n,key,0,100000000):return false
		for key in ["tax","policy"]:
			if not scalar(n,key,0,2):return false
		if typeof(n.get("jobs"))!=TYPE_ARRAY or n.jobs.size()!=3 or typeof(n.get("tech"))!=TYPE_ARRAY or n.tech.size()!=4:return false
		for h in n.jobs:
			if typeof(h)!=TYPE_INT or h not in range(-1,w.count_heroes) or (h>=0 and n.jobs.count(h)!=1):return false
		if n.tech.any(func(v):return typeof(v)!=TYPE_INT or v not in [0,1]):return false
		if not scalar(n,"research",-1,3) or not scalar(n,"due",0,s.tick+3*w.DAY):return false
		if n.research<0 and n.due!=0:return false
		if n.research>=0 and (n.due<=s.tick or n.tech[n.research]):return false
		if typeof(n.get("reports"))!=TYPE_ARRAY or n.reports.size()>16 or n.reports.any(func(v):return typeof(v)!=TYPE_STRING or v.length()>128):return false
		var p=n.get("mandate")
		if typeof(p)!=TYPE_DICTIONARY or not scalar(p,"mode",0,3) or not scalar(p,"goal",-1,w.count_sites-1) or not scalar(p,"strain",0,100):return false
		if not scalar(p,"until",0,s.tick+12*w.DAY) or not scalar(p,"peace",0,s.tick+5*w.DAY) or not scalar(p,"last",0,s.tick) or not scalar(p,"loss",0,100000000):return false
	return COURT.valid(s)
