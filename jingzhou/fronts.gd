extends RefCounted

# A schedule is an instruction to muster, not a second copy of an army.
# Only War.dispatch can spend grain, move an officer or allocate an order ID.
enum {ATTACK, DEFEND, SUPPLY}
const MODES=["合围","驰援","接济"]
const Corps=preload("res://jingzhou/corps.gd")
const COUNT=3
const MAX_COLUMNS=4

static func blank():
	return {"sites":[],"chief":-1,"goal":-1,"mode":ATTACK,"keep":70,"stock":40,"spacing":0,
		"active":false,"rows":[],"log":[],"next":0,"eta":0}

static func initial():
	return [blank(),blank(),blank()]

static func record(w,z,text,at=-1):
	var s=w.s
	var title="第%d战区 · "%(s.fronts.find(z)+1)
	z.log.push_front(w.date_text()+"   "+text)
	if z.log.size()>24:z.log.pop_back()
	w.log_event(title+text)
	w.Story.add(w,2,s.player,at,title+text,z.chief)

static func order(w,id):
	for o in w.s.armies:
		if o.id==id:return o
	return null

static func assigned(w,i,except):
	for j in COUNT:
		if except!=j and i in w.s.fronts[j].sites:return j
	return -1

static func choices(w,z):
	var all=[]
	for i in z.sites:
		if w.s.owners[i]==w.s.player:all.append_array(w.officers(i))
	all.sort_custom(func(a,b):return w.Careers.stat(w,a,"guard")>w.Careers.stat(w,b,"guard"))
	return all

static func targets(w,sites):
	var list=[]
	for i in w.count_sites:
		if not w.hostile(w.s.player,w.s.owners[i]):continue
		if sites.any(func(j):return not w.routes.find(j,i,w.s.owners).is_empty()):list.append(i)
	return list

static func problem(w,z):
	if w.pending or w.s.outcome:return "当前无法下令"
	if not z.sites:return "请先划入己方据点"
	for i in z.sites:
		if w.s.owners[i]!=w.s.player:return "辖区已变，请重新划分"
		if assigned(w,i,w.s.fronts.find(z))>=0:return "此据点已由其他战区管辖"
	if z.chief not in choices(w,z):return "须任命辖区内的驻将为都督"
	if z.mode==ATTACK and z.goal not in targets(w,z.sites):return "请选择可达的敌方据点"
	if z.mode!=ATTACK and z.sites.size()<2:return "委任至少需要两处据点"
	return ""

static func available(w,i):
	var list=w.officers(i).filter(func(h):return h!=w.governor(i) and not w.s.careers[h].wound)
	list.sort_custom(func(a,b):return w.Careers.stat(w,a,"force")>w.Careers.stat(w,b,"force"))
	return list

static func column(w,z,i,to,rush):
	var s=w.s
	if s.owners[i]!=s.player or s.unfed[i]:return {}
	var path=w.routes.find(i,to,s.owners)
	var team=available(w,i)
	if not path or not team:return {}
	if z.chief in team:
		team.erase(z.chief)
		team.push_front(z.chief)
	var n=mini((s.men[i]-z.keep)/10*10,w.Careers.limit(w,team[0],mini(3,team.size())))
	while n>=30 and s.grain[i]-w.supply(path,n,rush)<z.stock:n-=10
	if n<30:return {}
	var units=[]
	var count=mini(mini(3,team.size()),maxi(1,n/50))
	var share=n/(count+1)/10*10
	for j in count:
		var h=team[j]
		units.append(w.Corps.unit(h,n-(count-1)*share if not j else share,w.Careers.APT[h]))
	return {"at":i,"path":path,"men":n,"units":units,"cost":w.supply(path,n,rush),
		"duration":w.routes.travel(path,rush),"due":s.tick,"id":0}

static func limit(w,z):
	if z.chief<0:return 2
	var skill=w.Careers.stat(w,z.chief,"guard")
	return 4 if skill>=90 else (3 if skill>=80 else 2)

static func preview(w,z):
	var rows=[]
	if z.mode!=ATTACK or z.goal<0:return rows
	for i in z.sites:
		var row=column(w,z,i,z.goal,false)
		if row:rows.append(row)
	rows.sort_custom(func(a,b):return a.duration<b.duration if a.duration!=b.duration else a.men>b.men)
	rows=rows.slice(0,limit(w,z))
	rows.reverse()
	if rows:
		var eta=w.s.tick+rows[0].duration
		for j in rows.size():rows[j].due=eta-rows[j].duration+j*z.spacing
	return rows

static func reason(w,z,row):
	var s=w.s
	var i=row.at
	if s.owners[i]!=s.player:return "出发地失守"
	if not w.hostile(s.player,s.owners[z.goal]):return "目标已非敌军"
	if w.routes.find(i,z.goal,s.owners)!=row.path:return "行军路线已变"
	if s.men[i]-row.men<z.keep:return "留守兵不足"
	if s.unfed[i] or s.grain[i]-w.supply(row.path,row.men)<z.stock:return "留粮不足"
	var team=available(w,i)
	for unit in row.units:
		if unit.hero not in team:return "将领另有任用或负伤"
	return ""

static func start(w,k):
	var z=w.s.fronts[k]
	if z.active or problem(w,z):return false
	z.rows=preview(w,z)
	if z.mode==ATTACK and not z.rows:return false
	z.active=true
	z.next=w.s.tick
	z.eta=z.rows[0].due+z.rows[0].duration if z.rows else 0
	var mission="合围%s，%d 路参战"%[w.SITES[z.goal][0],z.rows.size()] if z.rows else "受命"+MODES[z.mode]
	record(w,z,w.HERO[z.chief].name+mission,z.goal if z.rows else -1)
	update(w,z)
	return true

static func end(w,z,text):
	z.active=false
	z.rows=[]
	z.eta=0
	record(w,z,text)

# Manual overrides detach the order. No subsequent automation may recall it.
static func detach(w,id):
	for z in w.s.fronts:
		for row in z.rows:
			if row.id==id:
				z.rows.erase(row)
				record(w,z,w.HERO[row.units[0].hero].name+"所部交由主公接管")
				if not z.rows:end(w,z,"合围军令结束")
				return

static func stop(w,k,recall):
	var z=w.s.fronts[k]
	if not z.active or w.pending or w.s.outcome:return false
	var back=0
	var manual=0
	for row in z.rows:
		var o=order(w,row.id)
		if o==null or o.get("returning",false) or o.path[-1]!=z.goal:continue
		if recall and w.Corps.recall(w,o):back+=1
		else:manual+=1
	end(w,z,"撤令 · %d 路回撤，%d 路转为手动"%[back,manual] if z.rows else "停止委任，在途军令继续执行")
	return true

static func attack(w,z):
	var s=w.s
	if not w.hostile(s.player,s.owners[z.goal]):
		end(w,z,"已占领"+w.SITES[z.goal][0] if s.owners[z.goal]==s.player else "外交变化，停止合围")
		return
	for row in z.rows.duplicate():
		if row.id:
			var o=order(w,row.id)
			if o==null or o.get("returning",false) or o.path[-1]!=z.goal:
				z.rows.erase(row)
				continue
			for i in o.path.slice(o.leg+1,-1):
				if s.owners[i]!=s.player:
					var back=w.Corps.recall(w,o)
					z.rows.erase(row)
					record(w,z,"中途失地，"+w.HERO[o.hero].name+("回撤" if back else "转由主公接管"))
					break
			continue
		var why=reason(w,z,row)
		if why:
			z.rows.erase(row)
			record(w,z,w.SITES[row.at][0]+why+"，取消此路",row.at)
			continue
		if s.tick<row.due:continue
		var h=row.units[0].hero
		if w.dispatch(s.player,row.at,z.goal,h,row.men,0,false,row.units):
			row.id=s.serial
			record(w,z,"%s自%s率 %d 人出发"%[w.HERO[h].name,w.SITES[row.at][0],row.men],row.at)
		else:
			z.rows.erase(row)
			record(w,z,"无法发兵，取消"+w.SITES[row.at][0]+"一路")
	if not z.rows:end(w,z,"本次合围结束")

static func protect(w,z,threats):
	var s=w.s
	for t in threats:
		if t.at not in z.sites:continue
		if s.armies.any(func(o):return o.side==s.player and o.get("urgent",false) and o.path[-1]==t.at):continue
		var best={}
		for i in z.sites:
			if i==t.at or threats.any(func(a):return a.at==i):continue
			var row=column(w,z,i,t.at,true)
			if row and row.duration<t.eta and (not best or best.duration>row.duration):best=row
		if not best:continue
		var h=best.units[0].hero
		if w.dispatch(s.player,best.at,t.at,h,best.men,0,true,best.units):
			record(w,z,"%s率 %d 人驰援%s"%[w.HERO[h].name,best.men,w.SITES[t.at][0]],t.at)
			return

static func resupply(w,z,threats):
	var s=w.s
	for dest in z.sites:
		if s.grain[dest]>=z.stock or s.armies.any(func(o):return o.side==s.player and o.cargo and o.path[-1]==dest):continue
		for i in z.sites:
			if i==dest or i in s.plans or threats.any(func(t):return t.at==i):continue
			var amount=mini(10*(w.Careers.stat(w,z.chief,"politics")/20+2),(s.grain[i]-z.stock)/10*10)
			amount=mini(amount,ceili((z.stock-s.grain[dest])/10.)*10)
			if amount>=10 and w.Logistics.send(w,s.player,i,dest,amount):
				record(w,z,"%s向%s发粮 %d"%[w.SITES[i][0],w.SITES[dest][0],amount],dest)
				return

static func update(w,z):
	var s=w.s
	if not z.active:return
	if z.mode==ATTACK:
		if s.factions[z.chief]!=s.player or s.station[z.chief]<-1:
			end(w,z,"都督失联，停止调兵。在途各路由主公接管")
			return
		attack(w,z)
		return
	if z.chief<0 or s.factions[z.chief]!=s.player or s.station[z.chief]<-1 or (s.station[z.chief]>=0 and s.station[z.chief] not in z.sites) or z.sites.size()<2:
		end(w,z,"都督离任或辖区不足，委任中止")
		return
	if s.tick<z.next or s.station[z.chief]<0:return
	z.next=s.tick+10
	var threats=w.threats()
	if z.mode==DEFEND:protect(w,z,threats)
	else:resupply(w,z,threats)

static func advance(w):
	var s=w.s
	if w.pending:return
	for z in s.fronts:
		for i in z.sites.duplicate():
			if s.owners[i]!=s.player:
				z.sites.erase(i)
				record(w,z,w.SITES[i][0]+"已移出辖区",i)
		if s.outcome:
			if z.active:end(w,z,"战役结束")
		else:update(w,z)

static func report(w,b,r):
	if b.other!=null or w.s.player not in b.sides:return
	for z in w.s.fronts:
		if not z.active or z.mode!=ATTACK or z.goal!=b.at:continue
		var joined=[b.order.id]
		for wave in b.waves.slice(0,r.get("joined",0)):joined.append(wave.id)
		var n=z.rows.filter(func(row):return row.id in joined).size()
		if n:record(w,z,"%s会战 · %d 路参战，%s，余兵 %d"%[w.SITES[b.at][0],n,"胜" if r.winner==0 else "败",r.left[0]],b.at)

static func valid(s,routes):
	if s.fronts.size()!=COUNT:return false
	var used=[]
	var assigned_ids=[]
	var template=blank()
	var size=s.owners.size()
	for z in s.fronts:
		if typeof(z)!=TYPE_DICTIONARY:return false
		for key in template:
			if typeof(z.get(key))!=typeof(template[key]):return false
		if z.spacing not in [0,6] or z.mode not in [0,1,2] or z.chief< -1 or z.chief>=s.station.size() or z.goal< -1 or z.goal>=size:return false
		if z.keep<10 or z.keep>500 or z.stock<0 or z.stock>300 or z.next<0 or z.next>s.tick+10:return false
		if z.log.size()>24 or z.log.any(func(t):return typeof(t)!=TYPE_STRING or t.length()>128):return false
		for i in z.sites:
			if typeof(i)!=TYPE_INT or i<0 or i>=size or i in used:return false
			used.append(i)
		if (z.active and z.mode==ATTACK)!=(z.rows.size()>0) or z.rows.size()>MAX_COLUMNS:return false
		if z.active and z.chief<0:return false
		if z.keep%10 or z.stock%10:return false
		if not z.rows and z.eta!=0:return false
		if z.rows and (z.goal<0 or z.eta<80 or z.eta>s.tick+10000):return false
		var origins=[]
		for row in z.rows:
			if typeof(row)!=TYPE_DICTIONARY:return false
			for key in ["at","men","cost","duration","due","id"]:
				if typeof(row.get(key))!=TYPE_INT:return false
			if row.at<0 or row.at>=size or row.at in origins or row.id<0 or row.id>s.serial or row.cost<0 or row.cost>10000:return false
			origins.append(row.at)
			if typeof(row.get("path"))!=TYPE_ARRAY or row.path.size()<2 or row.path.size()>size or row.path.front()!=row.at or row.path.back()!=z.goal:return false
			var last=-1
			for i in row.path:
				if typeof(i)!=TYPE_INT or i<0 or i>=size or (last>=0 and i not in routes.links[last]):return false
				last=i
			var delay=row.due+row.duration-z.eta
			if row.duration!=routes.travel(row.path) or delay not in ([0,6,12,18] if z.spacing else [0]) or row.due<80:return false
			if typeof(row.get("units"))!=TYPE_ARRAY or not row.units or typeof(row.units[0])!=TYPE_DICTIONARY:return false
			if not Corps.valid(row.units,row.units[0].get("hero"),row.men,true) or row.men>1900:return false
			for unit in row.units:
				if unit.hero<0 or unit.hero>=s.station.size():return false
			if not row.id and row.at not in z.sites:return false
			if row.id:
				if row.id in assigned_ids:return false
				assigned_ids.append(row.id)
				for o in s.armies:
					if o.id==row.id and (o.side!=s.player or o.has("task") or o.hero!=row.units[0].hero):return false
	return true
