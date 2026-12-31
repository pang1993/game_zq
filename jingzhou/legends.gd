extends RefCounted

const TITLES=["白身","关内侯","乡侯","县侯"]
const MINIMUM=[0,40,120,260]
const BRANCHES=[["破阵","武力 +4","骁勇","武力再 +6"],["固守","守备 +4","统军","带兵上限 +200"],["经世","智谋 +6","抚民","魅力 +8，内政 +6"]]
const RELICS=[["青龙偃月刀","武力 +8"],["古锭刀","武力 +6，守备 +3"],["孟德新书","智谋 +9"],["的卢","守备 +8"],["赤兔","武力 +5，带兵 +100"],["传国印","魅力 +10"]]
const STATS=["武力","统御","内政","智谋","魅力"]
const KEYS=["force","guard","politics","wit","charm"]
# Explicit values for prominent figures, base aptitudes for other officers.
const GIFTS={0:[78,94],1:[80,99],2:[35,74],3:[79,93],4:[97,96],8:[70,81],9:[96,96],14:[96,90],18:[98,83],20:[100,94],22:[57,87],33:[94,92],42:[82,86],44:[99,83],45:[97,96],46:[99,90],52:[98,82],53:[32,74],54:[93,75],58:[82,87],60:[89,95],61:[73,92]}
const KIN=[[0,69],[2,70],[9,95],[32,60],[60,79],[60,80],[79,80],[27,69],[20,82],[14,81],[36,93],[9,96],[9,110],[95,96],[95,110],[96,110],[45,104],[107,109],[61,117],[61,118],[117,118],[127,128],[58,141],[139,140],[26,147]]
const LIVES={
	60:"承父兄基业，重水军与商路，善于用人。",
	61:"倚重门望，喜以重兵压境，谋取中原。",
	62:"文武兼备，擅率精锐越险深入敌境。",
	63:"长于山地列阵，善在退路上安置伏兵。",
	71:"性情宽和，常为诸将调解争执。",
	79:"勇于先登，擅在江岸突袭敌军。",
	80:"好武，临事果断，善以轻骑驰援。",
	81:"擅长经营江防，能持久抵御强敌。",
	82:"善于调和诸方，以信义取人。",
	95:"才思敏捷，善于收揽文士。",
	104:"擅以奇谋破敌，临阵多设伏兵。",
	108:"精于屯田，熟悉险道与奇袭。",
	109:"善谋而有大志，重视兵粮调度。",
	112:"刚直敢谏，主张持久消耗强敌。",
	113:"善筹军粮，谋定后动。",
	124:"严于治军，善率精兵攻坚。",
	127:"重视农事与水利，擅守淮泗要冲。",
	137:"熟悉荆州水道，善领舟师。"}

static func initial(w):
	var list=[]
	for h in w.count_heroes:
		list.append({"title":0,"path":[0,0,0],"relic":-1,"oath":-1,"deeds":[]})
	return list

static func talent(w,h,key):
	var r=w.HERO[h]
	var p=w.s.court.heroes[h]
	var index=0 if key=="wit" else 1
	var value=GIFTS.get(h,[(2*r.politics+r.guard)/3,(r.politics+r.force+r.guard)/3])[index]
	if index==0:return value+6*int(p.path[2]>=1)+9*int(p.relic==2)
	return value+8*int(p.path[2]>=2)+10*int(p.relic==5)+p.title*2

static func bonus(w,h,k):
	var p=w.s.court.heroes[h]
	match k:
		0:return [0,4,10][p.path[0]]+[8,6,0,0,5,0,0][p.relic if p.relic>=0 else 6]
		1:return 4*int(p.path[1]>0)+8*int(p.relic==3)+3*int(p.relic==1)
	return 6*int(p.path[2]==2)

static func salary(w,h):
	var a=w.s.factions[h]
	return 2*w.s.court.heroes[h].title+4*int(h in w.Dominion.state(w,a).jobs)

static func record(w,h,text):
	var list=w.s.court.heroes[h].deeds
	list.push_front("第%d日　%s"%[w.s.tick/w.DAY+1,text])
	if list.size()>12:list.pop_back()
	w.Careers.note(w,h,text)

static func available(w,h):
	var p=w.s.court.heroes[h]
	return 1+(w.Careers.level(w.s.careers[h])-1)/2+rank_points(w.s.careers[h].merit)-p.path[0]-p.path[1]-p.path[2]

static func train(w,h,k):
	if k not in range(3) or not w.Careers.local(w,h,w.s.player):return false
	var p=w.s.court.heroes[h]
	if available(w,h)<=0 or p.path[k]>=2:return false
	if p.path[k]==1 and w.Careers.level(w.s.careers[h])<3:return false
	record(w,h,"习得"+BRANCHES[k][p.path[k]*2])
	p.path[k]+=1
	return true

static func confer(w,h,a):
	if not w.Careers.local(w,h,a):return false
	var p=w.s.court.heroes[h]
	var n=w.Dominion.state(w,a)
	var c=w.s.careers[h]
	if p.title>=3 or c.merit<MINIMUM[p.title+1] or n.silver<40:return false
	n.silver-=40
	p.title+=1
	c.loyalty=mini(100,c.loyalty+10)
	record(w,h,"受封"+TITLES[p.title])
	return true

static func grant(w,h,a=-1):
	var s=w.s
	if a<0:a=s.player
	if not w.Careers.local(w,h,a):return false
	var p=s.court.heroes[h]
	if p.relic>=0:
		record(w,h,"归还"+RELICS[p.relic][0])
		p.relic=-1
		return true
	for r in s.court.heroes:
		if r.relic==a:return false
	p.relic=a
	record(w,h,"获赐"+RELICS[a][0])
	return true

static func swear(w,h,k):
	var s=w.s
	if not s.story or h==k or not w.Careers.local(w,h,s.player) or not w.Careers.local(w,k,s.player):return false
	var people=s.court.heroes
	if s.station[h]!=s.station[k] or people[h].oath>=0 or people[k].oath>=0 or s.money[s.station[h]]<40 or w.Story.link(s,h,k)<20:return false
	s.money[s.station[h]]-=40
	for j in [h,k]:
		var other=k if j==h else h
		people[j].oath=other
		record(w,j,"与"+w.HERO[other].name+"结义")
	w.Story.change(s,h,k,55)
	return true

static func daily(w):
	var s=w.s
	for h in w.count_heroes:
		var i=s.station[h]
		var p=s.court.heroes[h]
		if i<0:
			if i in [w.Story.DEAD,w.Story.EXILED]:p.relic=-1
			continue
		var a=s.owners[i]
		if s.story and p.oath>=0 and s.station[p.oath]==i:w.Story.loyalty(s,h,2)
		if a!=s.player and w.Dominion.state(w,a).silver>=140:confer(w,h,a)
		if a!=s.player and available(w,h)>0:
			var r=w.HERO[h]
			var k=2 if r.politics>=maxi(r.force,r.guard) else int(r.guard>r.force)
			for j in 3:
				var b=(k+j)%3
				if p.path[b]==0 or (p.path[b]==1 and w.Careers.level(s.careers[h])>=3):
					p.path[b]+=1
					break

static func valid(s):
	var people=s.court.heroes
	if typeof(people)!=TYPE_ARRAY or people.size()!=s.station.size():return false
	var used=[]
	for h in people.size():
		var p=people[h]
		if typeof(p)!=TYPE_DICTIONARY:return false
		for k in ["title","oath","relic"]:
			if typeof(p.get(k))!=TYPE_INT:return false
		if p.title not in range(4) or s.careers[h].merit<MINIMUM[p.title] or p.oath not in range(-1,people.size()) or p.oath==h:return false
		if p.relic not in range(-1,6) or p.relic in used:return false
		if p.relic>=0:used.append(p.relic)
		if typeof(p.get("path"))!=TYPE_ARRAY or p.path.size()!=3:return false
		var count=0
		for t in p.path:
			if typeof(t)!=TYPE_INT or t<0 or t>2 or (t==2 and s.careers[h].xp<200):return false
			count+=t
		if count>1+mini(9,s.careers[h].xp/100)/2+rank_points(s.careers[h].merit):return false
		if typeof(p.get("deeds"))!=TYPE_ARRAY or p.deeds.size()>12 or p.deeds.any(func(d):return typeof(d)!=TYPE_STRING or d.length()>128):return false
	for h in people.size():
		var other=people[h].oath
		if other>=0 and (not s.story or people[other].oath!=h):return false
	return true

static func rank_points(merit):
	return int(merit>=60)+int(merit>=160)+int(merit>=320)
