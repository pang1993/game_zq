extends RefCounted

const STYLES=["安民固本","控江经商","据城并进","积谷守境","轻骑奔袭","重兵压境"]
const MODES=["休养","守土","拓境","决战"]
const SPAN=[10,9,8,12,6,8]
const CAUTION=[35,25,20,50,5,15]

static func initial():
	return {"mode":2,"goal":-1,"until":0,"loss":0,"strain":0,"peace":0,"last":0}

static func council(w,a):
	var s=w.s
	var g=w.Dominion
	var n=g.state(w,a)
	var p=n.mandate
	var at=g.capital(w,a)
	var day=s.tick/w.DAY
	var losses=maxi(0,s.campaign.losses[a]-p.loss)
	p.strain=mini(100,p.strain*2/3+losses/6)
	p.loss=s.campaign.losses[a]
	var network=g.lines(w,a)
	var unsafe=0
	var poor=0
	var goal=-1
	var top=-INF
	var power=w.Diplomacy.power(w,a)
	var strongest=-1
	var pressure=0
	for i in w.count_sites:
		if s.owners[i]!=a:continue
		if s.unfed[i] or s.grain[i]<w.Rations.demand(s.men[i],i not in network):poor+=1
		if w.exposed(a,i):unsafe+=1
		for j in w.routes.links[i]:
			var b=s.owners[j]
			if not w.hostile(a,b):continue
			var threat=s.men[j]-s.men[i]
			if threat>pressure:
				strongest=b
				pressure=threat
			var score=-threat-w.routes.duration(i,j)*.35
			for k in g.area(w,j)[2]:
				if s.owners[k]==a:score+=35
			if j in w.scenario.home:score+=90
			if w.SITES[j][1]==w.Region.PASS:score+=45
			if a==1 and w.routes.afloat(i,j):score+=110
			if a==2 and j in s.cities:score+=70
			if a==4:score-=s.men[j]*.55
			if a==5:score+=w.routes.links[j].filter(func(k):return s.owners[k]==a).size()*55
			if score>top:
				top=score
				goal=j
	var rest=poor*3>=s.owners.count(a) or p.strain>85-CAUTION[a]/2
	var emergency=w.exposed(a,at) or unsafe>=2
	if rest or emergency or p.until<=s.tick or p.goal<0 or not w.hostile(a,s.owners[p.goal]):
		var mode=0 if rest else (1 if emergency or goal<0 else (3 if top>155 or a==4 else 2))
		if mode!=p.mode or p.goal!=goal:
			g.note(w,a,MODES[mode]+(" · "+w.SITES[goal][0] if goal>=0 else ""))
		p.mode=mode
		p.goal=goal
		p.until=s.tick+w.DAY*([2,2,SPAN[a],SPAN[a]][mode])
	if p.mode<=1 and not emergency and not rest and p.until>s.tick+2*w.DAY:p.until=s.tick+2*w.DAY
	n.policy=0 if p.mode==0 else (1 if a==1 else (2 if p.mode==3 else int(a==5)))
	n.tax=0 if rest else (2 if n.silver<40 else 1)
	if n.research<0 and n.silver>=150:
		for k in 4:
			if g.edict(w,a,"research",([0,2,1,3,1,3][a]+k)%4):break
	if not day%3:
		var list=[]
		for h in w.count_heroes:
			if s.factions[h]==a and s.station[h]>=0 and h not in n.jobs:list.append(h)
		if not s.court.heroes.any(func(r):return r.relic==a):
			var stat=["force","force","wit","guard","force","charm"][a]
			var candidates=list.filter(func(h):return s.court.heroes[h].relic<0)
			candidates.sort_custom(func(h,k):return w.Careers.stat(w,h,stat)>w.Careers.stat(w,k,stat))
			if candidates:w.Legends.grant(w,candidates.front(),a)
		for k in 3:
			if n.jobs[k]!=-1 or not list:continue
			var key=["charm","force","politics"][k]
			list.sort_custom(func(x,y):return w.Careers.stat(w,x,key)>w.Careers.stat(w,y,key))
			g.appoint(w,a,k,list.pop_front())
		for i in w.count_sites:
			if s.owners[i]!=a:continue
			if w.SITES[i][1]==w.Region.PASS and not rest:
				for j in w.routes.links[i]:
					if g.patrol(w,a,i,j):break
			if s.money[i]>320 and s.grain[i]>160:g.upgrade(w,a,i,needs_road(w,i))
	if s.diplomacy.enabled and strongest>=0 and p.peace<=s.tick and (rest or pressure>230 or w.Diplomacy.power(w,strongest)>power*2):
		var d=w.Diplomacy
		if strongest==s.player:
			var pair=d.pair(s,a,strongest)
			if d.inbox(s)<0 and pair.invite<=s.tick and not d.proposal(w,a,strongest,d.TRUCE).reason:
				pair.sender=a
				pair.deadline=s.tick+w.DAY
				pair.invite=s.tick+5*w.DAY
				d.record(w,w.LORD[a]+"因边境吃紧遣使求和。")
		else:d.act(w,a,strongest,d.TRUCE)
		p.peace=s.tick+5*w.DAY
		if p.goal>=0 and not w.hostile(a,s.owners[p.goal]):
			p.goal=-1
			p.until=s.tick

static func needs_road(w,i):
	return i not in w.s.cities or w.s.court.towns[i].tier>=3

static func can_attack(w,a):
	var p=w.Dominion.state(w,a).mandate
	return p.mode>=2 and w.s.tick>=p.last+[90,80,74,120,58,74][a]

static func worth(w,a,at,to,men,margin):
	var n=w.Dominion.state(w,a)
	var p=n.mandate
	var cost=w.supply([at,to],men)
	if w.s.grain[at]-cost<w.Rations.upkeep(w.s.men[at]-men):return false
	if p.goal==to:return margin>=0
	return margin>CAUTION[a]+p.strain/3+cost/2
