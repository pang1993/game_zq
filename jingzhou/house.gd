extends RefCounted

# Purchased at the officer's post. Items follow their bearer through capture
# and defection. Each category has one slot and may be put away and re-equipped.
const ITEMS=[
	["精钢刀","武力 +6",50],["破阵戟","武力 +10",95],
	["青骢马","出征疲劳 −4",45],["乌骓","出征疲劳 −8",85],
	["兵法残卷","守备 +7",55],["治要","内政 +8，任太守日产粮 +4",65]]
const SEARCH=15
const SPY=25

static func initial():
	return {"found":[],"searched":{},"spy":{},"gear":{},"stock":{}}

static func upgrade(w,d):
	if typeof(d)!=TYPE_DICTIONARY:return false
	if d.has("house"):return true
	d.house=initial()
	for key in ["station","factions","careers"]:
		if typeof(d.get(key))!=TYPE_ARRAY:return false
	if typeof(d.get("campaign"))!=TYPE_DICTIONARY or typeof(d.campaign.get("fatigue"))!=TYPE_ARRAY:return false
	var defaults=w.Careers.initial()
	var places=w.Campaign.zeros(w.HERO.size())
	places.fill(w.People.FREE)
	for pair in [[d.station,places],[d.factions,w.People.factions()],[d.careers,defaults],[d.campaign.fatigue,w.Campaign.zeros(w.HERO.size())]]:
		if pair[0].size()!=20:continue
		# Defaults for free officers do not depend on the current campaign.
		pair[0].append_array(pair[1].slice(20))
	# The old sparse matrix used a stride of 20. Preserve changed relationships.
	if typeof(d.get("story"))==TYPE_DICTIONARY and d.story:
		if typeof(d.story.get("ties"))!=TYPE_DICTIONARY:return false
		var ties=w.Story.initial(true).ties
		for key in d.story.ties:
			if typeof(key)!=TYPE_INT or key<0 or key>=400 or key/20>=key%20:return false
			ties[w.Story.key(key/20,key%20)]=d.story.ties[key]
		d.story.ties=ties
	return true

static func valid(s):
	var b=s.house
	for k in initial():
		if typeof(b.get(k))!=typeof(initial()[k]):return false
	for h in b.found:
		if typeof(h)!=TYPE_INT or h<20 or h>=s.station.size() or b.found.count(h)!=1:return false
	for k in ["searched","spy","gear","stock"]:
		for i in b[k]:
			if typeof(i)!=TYPE_INT or i<0 or i>=(s.owners.size() if k=="searched" else s.station.size()):return false
			var v=b[k][i]
			if typeof(v)!=TYPE_INT or v<0:return false
			if k in ["searched","spy"] and v>s.tick/240:return false
			if k in ["gear","stock"] and v>=1<<ITEMS.size():return false
			if k=="gear":
				if v & ~b.stock.get(i,0):return false
				for n in 3:
					if ((v>>(2*n))&3)==3:return false
	return true

static func equipped(s,h,item):
	return (s.house.gear.get(h,0)&(1<<item))!=0

static func price(s,h,item):
	return 0 if s.house.stock.get(h,0)&(1<<item) else ITEMS[item][2]

static func equip(w,h,item):
	var s=w.s
	if item not in range(ITEMS.size()) or not w.Careers.local(w,h,s.player):return false
	var i=s.station[h]
	var cost=price(s,h,item)
	if s.money[i]<cost:return false
	s.money[i]-=cost
	var b=s.house
	var flag=1<<item
	var take=not equipped(s,h,item)
	b.stock[h]=b.stock.get(h,0)|flag
	b.gear[h]=(b.gear.get(h,0)&~(3<<(item/2*2)))|(flag if take else 0)
	w.Story.note(w,h,("装备" if take else "卸下")+ITEMS[item][0])
	return true

static func bonus(s,h,k):
	match k:
		0:return 10 if equipped(s,h,1) else (6 if equipped(s,h,0) else 0)
		1:return 7 if equipped(s,h,4) else 0
		2:return 8 if equipped(s,h,5) else 0
	return 0

static func mount(s,h):
	return 8 if equipped(s,h,3) else (4 if equipped(s,h,2) else 0)

static func undiscovered(w,i):
	for h in range(20,w.HERO.size()):
		if w.birthplace(h)==i and h not in w.s.house.found and w.s.station[h]==w.People.FREE:return h
	return -1

static func search(w,i,side):
	var s=w.s
	if w.pending or s.outcome or i not in s.cities or s.owners[i]!=side or s.house.searched.get(i,-1)==s.tick/w.DAY or s.money[i]<SEARCH:return -1
	var h=undiscovered(w,i)
	if h<0:return -1
	s.money[i]-=SEARCH
	s.house.searched[i]=s.tick/w.DAY
	s.house.found.append(h)
	var line=w.SITES[i][0]+"访得"+w.HERO[h].name
	w.Story.add(w,1,side,i,line,h)
	if side==s.player:w.log_event(line+"，可在人才页延请。")
	return h

static func targets(w,h):
	var s=w.s
	var list=[]
	if not w.Careers.local(w,h,s.player):return list
	for i in w.routes.links[s.station[h]]:
		if not w.known(i) or not w.hostile(s.player,s.owners[i]):continue
		for k in w.officers(i):
			if k not in w.Careers.LORDS and k!=w.governor(i):list.append(k)
	return list

static func damage(w,h,k):
	return clampi(5+w.Careers.stat(w,h,"politics")/12+(w.Story.AMBITION[k]-50)/10+w.Story.link(w.s,h,k)/15,3,25)

static func intrigue(w,h,k):
	var s=w.s
	if k not in targets(w,h) or s.house.spy.get(k,-1)==s.tick/w.DAY:return false
	var i=s.station[h]
	if s.money[i]<SPY:return false
	s.money[i]-=SPY
	s.house.spy[k]=s.tick/w.DAY
	var amount=damage(w,h,k)
	w.Story.loyalty(s,k,-amount)
	w.Story.note(w,k,"受离间，忠诚 −%d"%amount)
	if s.careers[k].loyalty<35:
		w.Story.relocate(w,k,i)
		if s.story:w.Story.withdraw_stale(w)
	return true
