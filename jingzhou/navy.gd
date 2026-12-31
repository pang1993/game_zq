extends RefCounted

const River=preload("res://skirmish/river.gd")
const ESCORT=0
const PATROL=1
const BLOCK=2
const DUTY=["护航","截击","封锁"]
const COST=[28,38,60]
const BUILD=[60,90,140]
const LIMIT=4

static func ship(k):
	return {"kind":k,"hp":River.HP[k]}

static func empty():
	return {"ships":[],"mode":ESCORT,"target":-1,"until":0,"ready":0,"job":-1,"due":0}

static func initial(routes,enabled):
	if not enabled:return {}
	var bases={}
	for i in routes.links.size():
		if not routes.links[i].any(func(j):return routes.afloat(i,j)):continue
		var f=empty()
		f.ships.append(ship(0))
		if routes.scenario.sites[i][1]==2:f.ships.append(ship(1))
		bases[i]=f
	return {"bases":bases,"moves":[],"history":[],"sortie":[]}

static func record(w,line):
	w.log_event(line)
	var h=w.s.navy.history
	h.push_front("%d日  %s"%[w.s.tick/w.DAY+1,line])
	if h.size()>24:h.pop_back()

static func owned(w,side,i):
	return w.s.navy and w.s.navy.bases.has(i) and w.s.owners[i]==side and not w.pending and not w.s.outcome

static func ready(s,i):
	if not s.navy or not s.navy.bases.has(i):return false
	var f=s.navy.bases[i]
	return f.ships.size()>0 and f.ready<=s.tick and f.job!=3

static func room(s,i):
	var f=s.navy.bases[i]
	var slots=LIMIT-f.ships.size()-int(f.job in [0,1,2])
	for m in s.navy.moves:
		if i in [m.to,m.origin]:slots-=1
	return slots

static func dock(w,i):
	return w.SITES[i][1]==w.Region.PORT

static func quote(w,i,k):
	var f=w.s.navy.bases[i]
	var discount=w.building_bonus(i,w.Works.SPECIAL) if dock(w,i) else 0
	var damage=0
	for h in f.ships:damage+=River.HP[h.kind]-h.hp
	var cost=COST[k] if k<3 else maxi(6,ceili(damage*.18))
	if k<3 and w.s.province[i].bins[3]:cost-=16
	var ticks=BUILD[k] if k<3 else 40
	var reason=""
	if f.due:reason="船坞忙碌"
	elif k==3 and (f.mode==BLOCK or f.ready>w.s.tick):reason="舰队未归"
	elif k==3 and not damage:reason="船体完好"
	elif k==2 and not dock(w,i):reason="楼船仅限港口"
	elif k!=3 and room(w.s,i)<=0:reason="泊位已满"
	elif w.s.money[i]<cost:reason="府钱不足"
	return {"money":cost,"ticks":ceili(ticks*(100-discount)/100.),"reason":reason}

static func build(w,side,i,k):
	if not owned(w,side,i) or k not in [0,1,2,3]:return false
	var terms=quote(w,i,k)
	if terms.reason:return false
	var f=w.s.navy.bases[i]
	if k<3:w.Province.consume(w,i,3,"造船省 16 钱")
	w.s.money[i]-=terms.money
	f.job=k
	f.due=w.s.tick+terms.ticks
	return true

static func stand_down(f):
	f.mode=ESCORT
	f.target=-1
	f.until=0

static func assign(w,side,i,mode,target=-1):
	if not owned(w,side,i) or mode not in [ESCORT,PATROL,BLOCK]:return false
	var f=w.s.navy.bases[i]
	if mode==BLOCK:
		if not ready(w.s,i) or not w.s.navy.bases.has(target) or not w.routes.afloat(i,target) or not w.hostile(side,w.s.owners[target]):return false
		if f.mode==BLOCK or w.s.grain[i]<12+w.Rations.upkeep(w.s.men[i]):return false
		w.s.grain[i]-=12
		f.target=target
		f.until=w.s.tick+2*w.DAY
		record(w,"%s军从%s封锁%s水面两日。"%[w.SEAL[side],w.SITES[i][0],w.SITES[target][0]])
	else:
		if f.mode==BLOCK:f.ready=maxi(f.ready,w.s.tick+40)
		stand_down(f)
	f.mode=mode
	return true

static func blocker(w,side,a,b,recipient=-1):
	if not w.s.navy:return -1
	for i in w.s.navy.bases:
		var f=w.s.navy.bases[i]
		if f.mode!=BLOCK or f.target not in [a,b] or not ready(w.s,i):continue
		if not w.hostile(side,w.s.owners[i]) or (recipient>=0 and not w.hostile(recipient,w.s.owners[i])):continue
		return i
	return -1

static func transfer(w,side,i,j):
	if not owned(w,side,i) or not owned(w,side,j) or not w.routes.afloat(i,j):return false
	var f=w.s.navy.bases[i]
	if not ready(w.s,i) or f.mode==BLOCK or room(w.s,j)<=0 or w.s.grain[i]<6 or blocker(w,side,i,j)>=0:return false
	w.s.grain[i]-=6
	w.s.navy.moves.append({"origin":i,"to":j,"side":side,"ship":f.ships.pop_back(),"due":w.s.tick+w.routes.duration(i,j)})
	return true

static func reconcile(w):
	if not w.s.navy:return
	for i in w.s.navy.bases:
		var f=w.s.navy.bases[i]
		if f.mode==BLOCK and (f.until<=w.s.tick or not w.hostile(w.s.owners[i],w.s.owners[f.target])):
			record(w,w.SITES[f.target][0]+"水面封锁解除。")
			stand_down(f)

static func advance(w):
	var s=w.s
	if not s.navy:return
	reconcile(w)
	for i in s.navy.bases:
		var f=s.navy.bases[i]
		if f.due and f.due<=s.tick:
			if f.job==3:
				for h in f.ships:h.hp=River.HP[h.kind]
			else:f.ships.append(ship(f.job))
			var name="修缮完毕" if f.job==3 else River.NAMES[f.job]+"下水"
			record(w,w.SITES[i][0]+" · "+name)
			f.job=-1
			f.due=0
	for m in s.navy.moves.duplicate():
		if m.due>s.tick:continue
		var dest=m.to if s.owners[m.to]==m.side and blocker(w,m.side,m.origin,m.to)<0 else m.origin
		if s.owners[dest]==m.side:
			s.navy.bases[dest].ships.append(m.ship)
			record(w,River.NAMES[m.ship.kind]+"调至"+w.SITES[dest][0]+"。")
		else:record(w,"船队失去泊地，撤离战区。")
		s.navy.moves.erase(m)

static func enemy(w,o):
	var a=o.path[o.leg]
	var b=o.path[o.leg+1]
	if not w.routes.afloat(a,b):return -1
	var i=blocker(w,o.side,a,b,o.get("recipient",-1))
	if i>=0:return i
	if ready(w.s,b) and w.s.navy.bases[b].mode==PATROL and w.hostile(o.side,w.s.owners[b]) and o.get("recipient",-1)!=w.s.owners[b]:return b
	return -1

static func escort(w,o):
	for i in [o.path[o.leg],o.path[o.leg+1]]:
		if w.s.owners[i]!=o.side and w.s.owners[i]!=o.get("recipient",-1):continue
		if ready(w.s,i) and w.s.navy.bases[i].mode==ESCORT:return i
	return -1

static func warning(w,path):
	if not w.s.navy:return ""
	for j in range(path.size()-1):
		var a=path[j]
		var b=path[j+1]
		if not w.routes.afloat(a,b):continue
		var order={"side":w.s.player,"path":path,"leg":j}
		var foe=enemy(w,order)
		if foe<0:continue
		var guard=escort(w,order)
		var cover="暂无舰队护航" if guard<0 else "%s可派 %d 艘护航"%[w.SITES[guard][0],w.s.navy.bases[guard].ships.size()]
		return "%s至%s可能遭%s水军截击，%s。"%[w.SITES[a][0],w.SITES[b][0],w.SITES[foe][0],cover]
	return ""

static func group(w,base,o):
	var fleet=[]
	if base>=0:fleet=w.s.navy.bases[base].ships.duplicate(true)
	if o!=null:
		if o.get("task")=="convoy":
			if o.men:fleet.append(ship(1))
			fleet.append(ship(4))
		else:
			for k in clampi(ceili(o.men/140.),1,3):fleet.append(ship(3))
	return fleet

static func admiral(w,i,o):
	var h=o.hero if o!=null else -1
	if h<0 and i>=0:h=w.guard_at(i)
	return h

static func prepare(w,a,b,first,second,o=null,other=null):
	var col=[o,other]
	var fleets=[]
	var sides=[]
	var heroes=[]
	var defaults=[]
	var bonus=[]
	var bases=[first,second]
	for j in 2:
		var base=bases[j]
		var h=admiral(w,base,col[j])
		var ships=group(w,base,col[j])
		fleets.append(ships)
		sides.append(col[j].side if col[j]!=null else w.s.owners[base])
		heroes.append(h)
		defaults.append(1 if ships[0].kind==0 and ships.size()==1 else 0)
		var skill=0 if h<0 else int(w.Careers.stat(w,h,"force")/8)+(12 if h in [0,4,5,7,14,15] else 0)
		bonus.append(100+skill+(5*w.facility(base).levels[2] if base>=0 and dock(w,base) else 0))
	var player=sides.find(w.s.player)
	if player<0 and o!=null and o.get("recipient",-1)==w.s.player:player=0
	w.pending={"naval":true,"at":b,"origin":a,"title":w.SITES[a][0]+" · "+w.SITES[b][0],
		"fleets":fleets,"sides":sides,"bases":bases,"heroes":heroes,"defaults":defaults,"bonus":bonus,
		"player":maxi(0,player),"orders":col,"down":-1 if Vector2i(a,b) in w.routes.ferries else (0 if w.routes.waterways[Vector2i(a,b)] else 1)}
	if not w.interactive or player<0:apply(w,River.quick(w.pending))

static func sortie(w,side,i):
	if not owned(w,side,i) or not ready(w.s,i) or w.s.navy.bases[i].mode==BLOCK:return false
	var j=blocker(w,side,i,i)
	if j<0 or w.s.grain[i]<8:return false
	w.s.grain[i]-=8
	w.s.navy.sortie=[i,j]
	prepare(w,i,j,i,j)
	return true

static func eligible(w,o):
	if not o.men and not o.has("task"):return false
	return o.get("task")!="raid" and not o.get("returning",false) and o.get("cleared",-1)!=o.leg and w.routes.afloat(o.path[o.leg],o.path[o.leg+1])

static func resolve(w):
	if not w.s.navy:return
	if w.s.navy.sortie:
		var pair=w.s.navy.sortie
		prepare(w,pair[0],pair[1],pair[0],pair[1])
		return
	for o in w.s.armies.duplicate():
		if o not in w.s.armies or not eligible(w,o):continue
		var a=o.path[o.leg]
		var b=o.path[o.leg+1]
		# Hostile transports meeting midstream take priority over patrols.
		for rival in w.s.armies:
			if not w.hostile(o.side,rival.side) or not eligible(w,rival):continue
			if o.has("task") and rival.has("task"):continue
			if o.get("recipient",-1)==rival.side or rival.get("recipient",-1)==o.side:continue
			if rival.path[rival.leg]!=b or rival.path[rival.leg+1]!=a or not w.routes.crossed(o,rival):continue
			prepare(w,a,b,escort(w,o),escort(w,rival),o,rival)
			break
		if w.pending:return
		if o not in w.s.armies or not eligible(w,o):continue
		if o.elapsed*2<w.routes.leg_duration(o):continue
		var guard=enemy(w,o)
		if guard>=0:
			prepare(w,a,b,escort(w,o),guard,o)
			if w.pending:return

static func consequences(data,r):
	var rows=[]
	for side in 2:
		var before=0
		var after=0
		for h in data.fleets[side]:before+=h.hp
		for n in r.hulls[side]:after+=n
		var o=data.orders[side]
		var win=r.winner==side
		var ratio=float(after)/before
		var fraction=(.74+.26*ratio) if win else (.62 if r.retreat else .24+.32*ratio)
		var men=maxi(1,roundi(o.men*fraction)) if o!=null and o.men else 0
		var cargo=0
		if o!=null and win:
			cargo=floori(o.cargo*(.6+.4*ratio))
			if o.has("task"):cargo=maxi(10,roundi(cargo/10.)*10)
		rows.append({"men":men,"cargo":cargo,"hp":after,"damage":before-after})
	return rows

static func apply(w,r):
	var data=w.pending
	var s=w.s
	var rows=consequences(data,r)
	w.Operations.Book.naval(s,data,r,rows)
	w.pending={}
	s.navy.sortie=[]
	for side in 2:
		var i=data.bases[side]
		var row=rows[side]
		var win=r.winner==side
		if i>=0:
			var f=s.navy.bases[i]
			for k in range(f.ships.size()-1,-1,-1):
				f.ships[k].hp=r.hulls[side][k]
				if not f.ships[k].hp:f.ships.remove_at(k)
			if not win or not f.ships:stand_down(f)
			f.ready=s.tick+(40 if win else 100)
		var o=data.orders[side]
		if o==null:continue
		var before=o.cargo
		if win:
			o.cleared=o.leg
			o.cargo=row.cargo
			if o.has("task"):o.men=row.men
			else:w.Corps.survivors(o,row.men,{})
		else:
			var base=data.bases[r.winner]
			if base<0:base=w.shelter(data.sides[r.winner],data.at)
			if base>=0:w.Rations.receive(w,base,before/2)
			if o.has("task"):
				w.Plans.delivered(w,o,true)
				var home=w.shelter(o.side,o.path[o.leg])
				if home>=0:s.men[home]+=row.men
				s.armies.erase(o)
			else:w.retreat_order(o,o.path[o.leg],row.men)
		var outcome="续航" if win else "退回"
		record(w,"%s军%s，余兵 %d、粮 %d。"%[w.SEAL[o.side],outcome,row.men,row.cargo])
	var summary="%s水战，%s军胜。"%[data.title,w.SEAL[data.sides[r.winner]]]
	record(w,summary)
	w.Story.add(w,2,data.sides[r.winner],data.at,summary,data.heroes[0],data.heroes[1])

static func computer(w,side):
	var s=w.s
	if not s.navy or s.tick<2*w.DAY:return
	for i in s.navy.bases:
		if s.owners[i]!=side:continue
		var f=s.navy.bases[i]
		if not f.due and s.money[i]>=65 and s.grain[i]>w.Rations.upkeep(s.men[i])+16:
			if not build(w,side,i,3) and f.ships.size()<2:
				build(w,side,i,2 if dock(w,i) and s.money[i]>=100 else (1 if f.ships else 0))
		if not ready(s,i) or f.mode==BLOCK:continue
		var danger=blocker(w,side,i,i)
		if danger>=0 and f.ships.size()>=s.navy.bases[danger].ships.size():
			# AI sorties are never silently resolved against the player.
			if s.owners[danger]!=s.player and sortie(w,side,i):return
		var defend=w.threats(side).any(func(t):return t.at==i)
		assign(w,side,i,PATROL if defend else ESCORT)
		if defend or s.campaign.level==0 or f.ships.size()<2:continue
		for j in w.routes.links[i]:
			if not w.routes.afloat(i,j) or not w.hostile(side,s.owners[j]):continue
			if w.committed(side,j):continue
			if assign(w,side,i,BLOCK,j):break

static func valid_ship(h):
	return typeof(h)==TYPE_DICTIONARY and typeof(h.get("kind"))==TYPE_INT and h.kind in [0,1,2] and typeof(h.get("hp"))==TYPE_INT and h.hp>0 and h.hp<=River.HP[h.kind]

static func valid(s,routes):
	var n=s.navy
	if not n:return true
	for key in ["moves","history","sortie"]:
		if typeof(n.get(key))!=TYPE_ARRAY:return false
	if typeof(n.get("bases"))!=TYPE_DICTIONARY or n.history.size()>24 or n.moves.size()>s.owners.size()*LIMIT:return false
	for row in n.history:
		if typeof(row)!=TYPE_STRING or row.length()>160:return false
	var expected=initial(routes,true).bases
	if expected.size()!=n.bases.size():return false
	for i in expected:
		var f=n.bases.get(i)
		if typeof(f)!=TYPE_DICTIONARY or typeof(f.get("ships"))!=TYPE_ARRAY or f.ships.size()>LIMIT:return false
		for k in ["ready","mode","target","until","job","due"]:
			if typeof(f.get(k))!=TYPE_INT:return false
		for h in f.ships:
			if not valid_ship(h):return false
		if f.mode not in [ESCORT,PATROL,BLOCK] or f.ready<0 or f.ready>s.tick+100:return false
		if f.mode==BLOCK:
			if not expected.has(f.target) or not routes.afloat(i,f.target) or f.until<=s.tick or f.until>s.tick+480 or not f.ships or f.job==3:return false
		elif f.target!=-1 or f.until:return false
		if f.job==-1:
			if f.due:return false
		elif f.job not in [0,1,2,3] or f.due<=s.tick or f.due>s.tick+140:return false
	for m in n.moves:
		if typeof(m)!=TYPE_DICTIONARY or not valid_ship(m.get("ship")):return false
		for k in ["to","origin","side","due"]:
			if typeof(m.get(k))!=TYPE_INT:return false
		if m.side not in range(s.realms.size()) or not expected.has(m.origin) or not expected.has(m.to) or not routes.afloat(m.origin,m.to) or m.due<=s.tick or m.due>s.tick+routes.duration(m.origin,m.to):return false
	for i in n.bases:
		if room(s,i)<0:return false
	if n.sortie:
		if n.sortie.size()!=2 or not s.get("in_contact",false):return false
		for i in n.sortie:
			if typeof(i)!=TYPE_INT or not ready(s,i):return false
		var base=n.bases[n.sortie[1]]
		if base.mode!=BLOCK or base.target!=n.sortie[0]:return false
	return true
