extends RefCounted

const People=preload("res://jingzhou/personnel.gd")
const CAPTIVE=-4
static func ruler(s,h):
	if s.scenario==preload("res://gorge/realm.gd").ID and h in [60,61]:return true
	return h>=0 and h in preload("res://jingzhou/realms.gd").RULERS.slice(0,s.realms.size())
const RANKS=["部曲将","校尉","中郎将","偏将军"]
const LIMITS=[600,800,1100,1500]
const MERIT=[0,60,160,320]
const PATHS=["武勇","统御","治政"]
const APT=[1,1,2,2,0,1,1,2,1,2,2,1,0,1,0,2,0,1,0,2,0,0,2,0,0,2,0,3,3,0,0,0,2,0,1,2,2,3,0,0,1,3,2,3,0,0,1,2,2,1,2,3,0,2,0,2,0,1,1,0,
	1,2,2,1,0,1,0,2,3,2,3,0,1,3,0,1,3,2,0,2,0,1,0,3,1,3,2,2,0,0,1,0,3,3,3,1,2,1,2,2,3,0,1,2,0,0,0,1,2,0,3,0,0,1,2,2,1,2,0,3,0,0,0,3,3,2,2,0,1,2,3,1,0,3,2,0,1,1,3,0,1,0,1,2,3,1,3,0,1,0]
const PASSIVES=["先登","坚阵","善骑","筹粮"]
const TALENT=[0,3,0,2,3,0,1,2,1,3,2,1,3,1,3,2,3,0,3,0,3,0,2,3,3,2,1,1,1,3,3,3,0,3,1,2,0,1,3,0,1,0,2,1,3,3,1,2,2,1,0,0,3,2,3,0,1,1,3,1,
	3,2,2,1,3,1,3,2,1,2,0,3,3,1,1,1,1,2,1,2,0,3,3,1,0,0,2,2,3,3,3,3,1,0,0,3,2,1,2,2,0,1,3,2,3,3,3,3,3,3,1,1,3,3,2,2,1,2,0,0,1,1,0,1,1,2,2,3,1,2,0,0,0,1,2,3,3,1,1,3,3,1,1,2,1,1,0,3,3,1]
const PERKS=["胜仗多获 10 战功","二级起守备额外 +4","领轻骑时额外 +3%","二级起任太守日产粮 +4"]

static func initial(count=People.Cast.START):
	var all=[]
	for h in count:
		all.append({"xp":0,"merit":0,"rank":0,"study":[0,0,0],"loyalty":90 if h<12 else 75,
			"wound":0,"rewarded":-1,"jail":-1,"held":0,"battles":0,"wins":0,"history":[],"defected":false})
	return all

static func level(c):
	return 1+mini(9,c.xp/100)

static func points(c):
	return level(c)-1-c.study[0]-c.study[1]-c.study[2]

static func valid(s,day):
	if s.careers.size()!=s.station.size():return false
	var template=initial()[0]
	for h in s.careers.size():
		var c=s.careers[h]
		if typeof(c)!=TYPE_DICTIONARY:return false
		for key in template:
			if typeof(c.get(key))!=typeof(template[key]):return false
			if typeof(c[key])==TYPE_INT and (c[key]<(-1 if key in ["rewarded","jail"] else 0) or c[key]>100000000):return false
		if c.rank>=RANKS.size() or c.loyalty>100 or c.wins>c.battles or c.merit<MERIT[c.rank]:return false
		if c.study.size()!=3 or c.study.any(func(n):return typeof(n)!=TYPE_INT or n<0 or n>9) or points(c)<0:return false
		if c.history.size()>16 or c.history.any(func(t):return typeof(t)!=TYPE_STRING or t.length()>128):return false
		if c.wound and (c.wound<=s.tick or c.wound>s.tick+day):return false
		if c.rewarded>s.tick/day or (c.jail>=0)!=(s.station[h]==CAPTIVE):return false
		if c.jail>=0:
			if c.held<=s.tick-4*day or c.jail>=s.owners.size() or s.owners[c.jail]==s.factions[h] or s.factions[h]<0 or c.held>s.tick or not c.held or ruler(s,h):return false
		elif c.held:return false
		if h<People.RETAINERS and s.factions[h]!=h/4 and (not c.defected or ruler(s,h) or s.factions[h]<0):return false
	return true

static func note(w,h,text):
	var log=w.s.careers[h].history
	log.push_front(w.date_text()+"   "+text)
	if log.size()>16:log.pop_back()

static func earn(w,h,xp,merit,text):
	if h<0:return
	var c=w.s.careers[h]
	var old=level(c)
	c.xp+=xp
	c.merit+=merit
	if text:note(w,h,text)
	if level(c)>old:
		note(w,h,"升至 %d 级，可研习一项专长"%level(c))
		if w.s.factions[h]==w.s.player:w.log_event("%s升至 %d 级，可在将册中研习。"%[w.HERO[h].name,level(c)])

static func stat(w,h,key):
	if w.wide and key in ["wit","charm"]:return w.Legends.talent(w,h,key)
	var c=w.s.careers[h]
	var index=["force","guard","politics"].find(key)
	var gain=level(c)-1+c.study[index]*3
	if index==1 and TALENT[h]==1 and level(c)>1:gain+=4
	if w.wide:gain+=w.Legends.bonus(w,h,index)
	return w.HERO[h][key]+gain+w.House.bonus(w.s,h,index)

static func yield_bonus(w,h):
	if h<0:return [0,0]
	var c=w.s.careers[h]
	var bonus=c.study[2]*3+level(c)-1
	return [bonus+(4 if w.House.equipped(w.s,h,5) else 0)+(4 if TALENT[h]==3 and level(c)>1 else 0),bonus]

static func fitness(w,h):
	var c=w.s.careers[h]
	return (0.85 if c.wound else 1.)*(0.9 if c.loyalty<60 else 1.)

static func affinity(h,troop):
	return (4 if APT[h]==troop else 0)+(3 if TALENT[h]==2 and troop==2 else 0)

static func limit(w,h,count=1):
	var cap=LIMITS[w.s.careers[h].rank]+200*maxi(0,count-1)
	if w.wide:
		var p=w.s.court.heroes[h]
		cap+=200*int(p.path[1]==2)+100*int(p.relic==4)
	return cap

static func local(w,h,side):
	if h<0 or h>=w.count_heroes or w.pending or w.s.outcome:return false
	var i=w.s.station[h]
	return i>=0 and w.s.factions[h]==side and w.s.owners[i]==side

static func partners(w,h,side):
	if not local(w,h,side):return []
	var a=w.s.station[h]
	if w.governor(a)==h:return []
	var result=[]
	for other in w.count_heroes:
		if not local(w,other,side):continue
		var b=w.s.station[other]
		if a!=b and w.governor(b)!=other and w.routes.find(a,b,w.s.owners) and w.routes.find(b,a,w.s.owners):
			result.append(other)
	return result

static func rotate(w,h,other,side):
	if other not in partners(w,h,side):return false
	var a=w.s.station[h]
	var b=w.s.station[other]
	# Both routes and officers have been checked. Neither march spends supplies.
	return w.dispatch(side,a,b,h,0) and w.dispatch(side,b,a,other,0)

static func train(w,h,k,side):
	if not local(w,h,side) or k not in [0,1,2] or points(w.s.careers[h])<=0:return false
	w.s.careers[h].study[k]+=1
	note(w,h,"研习"+PATHS[k])
	return true

static func promote(w,h,side):
	if not local(w,h,side):return false
	var c=w.s.careers[h]
	if c.rank+1>=MERIT.size() or c.merit<MERIT[c.rank+1]:return false
	c.rank+=1
	c.loyalty=mini(100,c.loyalty+5)
	w.Story.note(w,h,"晋任"+RANKS[c.rank])
	return true

static func reward(w,h,side):
	if not local(w,h,side):return false
	var c=w.s.careers[h]
	var i=w.s.station[h]
	if c.rewarded==w.s.tick/w.DAY or c.loyalty>=100 or w.s.money[i]<20:return false
	w.s.money[i]-=20
	c.rewarded=w.s.tick/w.DAY
	c.loyalty=mini(100,c.loyalty+12)
	w.Story.note(w,h,"受赏 20 钱")
	return true

static func held_by(w,h,side):
	return h>=0 and h<w.count_heroes and w.s.careers[h].jail>=0 and w.s.owners[w.s.careers[h].jail]==side

static func release_officer(w,h):
	var c=w.s.careers[h]
	w.s.station[h]=w.shelter(w.s.factions[h],c.jail)
	c.jail=-1
	c.held=0
	w.Story.note(w,h,"获释归队")
	w.log_event(w.HERO[h].name+"获释。")

static func dispose(w,h,side,recruit):
	if w.pending or w.s.outcome or not held_by(w,h,side):return false
	if not recruit:
		release_officer(w,h)
		return true
	var c=w.s.careers[h]
	if c.loyalty>w.Story.threshold(w,h,side) or w.s.money[c.jail]<40:return false
	w.s.money[c.jail]-=40
	w.s.station[h]=c.jail
	w.s.factions[h]=side
	c.defected=true
	c.loyalty=55
	c.rank=0
	c.jail=-1
	c.held=0
	w.Story.note(w,h,"归降"+w.LORD[side]+"军")
	w.log_event(w.HERO[h].name+"归降"+w.LORD[side]+"军。")
	return true

static func battle(w,b,r):
	var taken=b.other==null and r.winner==0
	var at=b.at
	var site=w.SITES[at][0]+("驿道" if b.other!=null else "")
	var summaries=[]
	for k in 2:
		var won=k==r.winner
		var credit=[]
		for h in b.teams[k]:
			if h<0:continue
			var c=w.s.careers[h]
			c.battles+=1
			c.wins+=int(won)
			var merit=(50+int(taken)*20+int(TALENT[h]==0)*10) if won else 10
			c.loyalty=clampi(c.loyalty+(3 if won else -8),0,100)
			if not won and (w.s.campaign.fatigue[h]>=55 or r.left[k]*5<b.men[k]):
				c.wound=w.s.tick+w.DAY
			earn(w,h,75 if won else 35,merit,"%s%s   战功 +%d%s"%[site,"胜" if won else "败",merit," · 负伤" if c.wound else ""])
			credit.append(w.HERO[h].name+" +"+str(merit))
		summaries.append("  ".join(credit.slice(0,3))+(" 等%d将"%credit.size() if credit.size()>3 else ""))
	r.credit=summaries
	if not taken:return
	for h in w.count_heroes:
		if w.s.careers[h].jail==at:release_officer(w,h)
	var guard=b.heroes[1]
	if guard<0 or ruler(w.s,guard) or r.left[1]*4>b.men[1]:return
	var c=w.s.careers[guard]
	c.jail=at
	c.held=w.s.tick
	w.s.station[guard]=CAPTIVE
	c.loyalty=maxi(0,c.loyalty-7)
	w.Story.note(w,guard,"兵败被俘于"+site)
	r.captured=w.HERO[guard].name
	w.log_event("%s守将%s被俘。"%[site,r.captured])

static func advance(w):
	var s=w.s
	for h in s.careers.size():
		var c=s.careers[h]
		var at=s.station[h]
		if c.wound and (s.tick>=c.wound or (at>=0 and s.campaign.rest[at]==s.tick)):
			c.wound=0
			note(w,h,"伤愈")
		if c.jail>=0:
			var dt=s.tick-c.held
			if dt>=4*w.DAY:release_officer(w,h)
			elif dt%w.DAY==0:c.loyalty=maxi(0,c.loyalty-12)
		elif at>=0 and s.tick%w.DAY==0:
			if s.unfed[at]:c.loyalty=maxi(0,c.loyalty-5)
			if w.governor(at)==h:earn(w,h,15,10,"")

static func council(w,side):
	for h in w.count_heroes:
		var c=w.s.careers[h]
		if held_by(w,h,side):
			if c.loyalty<=w.Story.threshold(w,h,side) and w.s.money[c.jail]>=85:dispose(w,h,side,true)
			elif w.s.tick-c.held>=3*w.DAY:dispose(w,h,side,false)
		if not local(w,h,side):continue
		promote(w,h,side)
		var hero=w.HERO[h]
		var path=2 if hero.politics>=maxi(hero.force,hero.guard) else int(hero.guard>hero.force)
		if points(c)>0:train(w,h,path,side)
		if c.loyalty<60 and w.s.money[w.s.station[h]]>=65:reward(w,h,side)
