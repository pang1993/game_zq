extends RefCounted

const Region=preload("res://gorge/region.gd")
const SITES=Region.CATALOG
const HORSE=30
const ESCORT=40
const RAID_COST=8
const LIMIT=100

static func frontier(w,i):
	return w.routes.links[i].any(func(j):return w.hostile(w.s.owners[j],w.s.owners[i]))

static func reserve(w,i):
	var exits=w.routes.links[i].filter(func(n):return w.hostile(w.s.owners[n],w.s.owners[i]))
	if not exits:
		return maxi(20,ceili(w.s.men[i]*0.1))
	return maxi(40,ceili(w.s.men[i]*0.25))+(90 if exits.size()>1 else 0)

static func shortage(w,i):
	return maxi(0,reserve(w,i)-w.s.grain[i])+w.s.unfed[i]

static func low_posts(w):
	var posts=[]
	for i in w.s.owners.size():
		if w.s.owners[i]==w.s.player and shortage(w,i)>0:
			posts.append(i)
	posts.sort_custom(func(a,b):return priority(w,a)>priority(w,b))
	return posts

static func priority(w,i):
	var urgency=2 if w.s.unfed[i] else int(w.Rations.urgent(w,i))
	return urgency*100000+shortage(w,i)

static func incoming(w,at):
	var total=0
	for o in w.s.armies:
		if o.get("task")=="convoy" and o.get("recipient",o.side)==w.s.owners[at] and o.path[-1]==at:
			total+=o.cargo
	return total

static func route(w,a,b):
	if a<0 or b<0 or a>=w.s.owners.size() or b>=w.s.owners.size() or w.s.owners[a]!=w.s.owners[b]:
		return []
	if w.wide and w.s.court.locks:
		return w.routes.find(a,b,w.s.owners,[],func(i,j):return not w.routes.afloat(i,j) and (w.Dominion.closed(w,w.s.owners[a],i) or w.Dominion.closed(w,w.s.owners[a],j)))
	return w.routes.find(a,b,w.s.owners)

static func fee(w,path):
	var cost=ceili(w.routes.travel(path)/30.0)
	if SITES[path[0]][1]==Region.PORT:
		cost-=roundi(cost*w.Economy.bonus(w.s,path[0],3)/100.)
	return maxi(1,cost)

static func freight_name(o):
	if o.has("recipient"):return "盟粮"
	if o.get("escort",false):
		return "返航" if o.leg else "护粮船"
	return "粮队"

static func can_escort(routes,path):
	return path.size()==2 and routes.afloat(path[0],path[1]) and SITES[path[1]][1]==Region.PORT

static func reason(w,side,a,b,amount,escort=false):
	var path=route(w,a,b)
	if w.pending or w.s.outcome or not path or w.s.owners[a]!=side:
		return "没有连通的己方粮道"
	if w.s.armies.any(func(o):return o.get("task")=="convoy" and o.side==side and o.path[0]==a):
		return "此地已有粮队在途"
	if typeof(amount)!=TYPE_INT or amount<10 or amount>LIMIT or amount%10!=0 or w.s.grain[a]<amount:
		return "存粮不足"
	if escort:
		if not can_escort(w.routes,path):
			return "仅限水路直达己方港口"
		if w.capacity(a)<ESCORT:
			return "护船需 40 人，另留守 10 人"
		if w.s.grain[a]<amount+w.supply(path,ESCORT,true):
			return "存粮不足以支付护航军粮"
	if w.s.money[a]<fee(w,path):
		return "运费不足"
	return ""

static func send(w,side,a,b,amount,escort=false):
	if reason(w,side,a,b,amount,escort):
		return false
	var path=route(w,a,b)
	var cost=fee(w,path)
	w.s.grain[a]-=amount
	w.s.money[a]-=cost
	w.s.serial+=1
	w.s.armies.append({"task":"convoy","id":w.s.serial,"hero":-1,"side":side,"leg":0,
		"path":path,"elapsed":0,"men":0,"cargo":amount})
	if escort:
		var cost_grain=w.supply(path,ESCORT,true)
		w.s.men[a]-=ESCORT
		w.s.grain[a]-=cost_grain
		w.s.armies.back().men=ESCORT
		w.s.armies.back().escort=true
		w.log_event("%s军自%s派 %d 人护粮 %d 至%s，耗 %d 粮、%d 钱。"%[w.SEAL[side],SITES[a][0],ESCORT,amount,SITES[b][0],cost_grain,cost])
		return true
	w.log_event("%s军自%s发粮 %d 至%s，运费 %d 钱。"%[w.SEAL[side],SITES[a][0],amount,SITES[b][0],cost])
	return true

static func raid_for(w,id):
	for o in w.s.armies:
		if o.get("task")=="raid" and o.leg==0 and o.target==id:
			return o
	return null

# Only a neighbouring post on a connecting land road can send riders.
# The riders time their approach to meet the target outside the next post.
static func options(w,side,convoy):
	var choices=[]
	if w.pending or w.s.outcome or convoy.get("task")!="convoy" or not w.hostile(side,convoy.side) or not w.hostile(side,convoy.get("recipient",convoy.side)) or raid_for(w,convoy.id)!=null:
		return choices
	var a=convoy.path[convoy.leg]
	var b=convoy.path[convoy.leg+1]
	if w.routes.afloat(a,b):
		return choices
	var eta=w.routes.leg_duration(convoy)-convoy.elapsed
	for i in w.routes.links[b]:
		if w.routes.afloat(i,b) or w.s.owners[i]!=side or w.s.men[i]<HORSE+10 or w.s.grain[i]<RAID_COST:
			continue
		var ticks=w.routes.duration(i,b,true)
		if ticks<=eta:
			choices.append({"at":i,"margin":eta-ticks,"eta":eta,"post":b})
	choices.sort_custom(func(x,y):return x.margin>y.margin)
	return choices

static func raid(w,side,origin,id):
	for convoy in w.s.armies:
		if convoy.id!=id:
			continue
		for choice in options(w,side,convoy):
			if choice.at!=origin:
				continue
			w.s.men[origin]-=HORSE
			w.s.grain[origin]-=RAID_COST
			w.s.serial+=1
			w.s.armies.append({"task":"raid","id":w.s.serial,"hero":-1,"side":side,"leg":0,
				"path":[origin,choice.post,origin],"target":id,"approach":choice.eta,
				"elapsed":0,"men":HORSE,"cargo":0})
			w.log_event("%s军自%s派出 %d 骑，在%s外截粮。"%[w.SEAL[side],SITES[origin][0],HORSE,SITES[choice.post][0]])
			return true
	return false

static func road_contacts(w):
	for cart in w.s.armies.duplicate():
		if cart.get("task")!="convoy":
			continue
		var a=cart.path[cart.leg]
		var b=cart.path[cart.leg+1]
		if w.routes.afloat(a,b):
			continue
		for army in w.s.armies:
			if not w.hostile(army.side,cart.side) or not w.hostile(army.side,cart.get("recipient",cart.side)) or army.men==0 or army.has("task"):
				continue
			if army.path[army.leg]==b and army.path[army.leg+1]==a and w.routes.crossed(cart,army):
				army.cargo+=cart.cargo
				w.log_event("%s在驿道截获%s军 %d 粮，随军携带。"%[w.HERO[army.hero].name,w.SEAL[cart.side],cart.cargo])
				w.Plans.delivered(w,cart,true)
				w.s.armies.erase(cart)
				break

static func arrive(w,o,b):
	var s=w.s
	if o.get("escort",false):
		# A lost port turns the whole convoy around. It stays on the map
		# until it has completed the upriver or downriver return leg.
		if o.leg==0 and s.owners[b]!=o.side:
			o.erase("cleared")
			o.path.append(o.path[0])
			o.leg=1
			o.elapsed=0
			w.log_event("%s易主，护粮船携 %d 粮原路返航。"%[SITES[b][0],o.cargo])
			return
		var base=b if s.owners[b]==o.side else w.shelter(o.side,b)
		if base>=0:
			s.men[base]+=o.men
			w.Operations.lift(w,base,w.Operations.CUT,o.cargo)
			var stored=w.Rations.receive(w,base,o.cargo)
			w.log_event("护粮船%s%s，增兵 %d，送达 %d 粮，入库 %d。"%["返回" if o.leg else "抵达",SITES[base][0],o.men,o.cargo,stored])
		else:
			w.log_event("%s军护粮船无处可归，部队解散。"%w.SEAL[o.side])
	elif o.task=="convoy":
		var ambush=raid_for(w,o.id)
		if ambush!=null and w.hostile(ambush.side,o.side) and w.hostile(ambush.side,o.get("recipient",o.side)):
			# Commit the turn immediately, even if a battle pauses this tick.
			ambush.cargo=o.cargo
			ambush.leg=1
			ambush.elapsed=0
			w.log_event("%s军在%s截获%s军 %d 粮，正在运回。"%[w.SEAL[ambush.side],SITES[b][0],w.SEAL[o.side],o.cargo])
		elif o.has("recipient"):
			if s.owners[b]==o.recipient and w.Diplomacy.status(s,o.side,o.recipient)==w.Diplomacy.ALLY:
				w.Rations.receive(w,b,o.cargo)
				w.Diplomacy.trust(w.Diplomacy.pair(s,o.side,o.recipient),8)
				w.Diplomacy.record(w,"%s军援粮 %d 送达%s。"%[w.SEAL[o.side],o.cargo,SITES[b][0]])
			else:
				var home=w.shelter(o.side,o.path[0])
				if home>=0:w.Rations.receive(w,home,o.cargo)
				w.Diplomacy.record(w,"盟约或归属有变，%s援粮撤回。"%SITES[b][0])
		elif s.owners[b]!=o.side and not w.hostile(s.owners[b],o.side):
			var home=w.shelter(o.side,b)
			if home>=0:w.Rations.receive(w,home,o.cargo)
			w.log_event("粮道经友军领地，粮队撤回。")
		elif s.owners[b]!=o.side:
			w.Rations.receive(w,b,o.cargo)
			w.log_event("%s已易主，%s军粮队的 %d 粮被守军缴获。"%[SITES[b][0],w.SEAL[o.side],o.cargo])
		elif w.wide and not w.routes.afloat(o.path[o.leg],b) and w.Dominion.closed(w,o.side,b):
			w.Rations.receive(w,b,o.cargo/2)
			w.log_event(SITES[b][0]+"遇关隘截粮，损失一半。")
		elif o.leg+2<o.path.size():
			o.leg+=1
			o.erase("cleared")
			o.elapsed=0
			return
		else:
			w.Operations.lift(w,b,w.Operations.CUT,o.cargo)
			var stored=w.Rations.receive(w,b,o.cargo)
			w.log_event("%s粮队抵达%s，送达 %d，入库 %d。"%[SITES[o.path[0]][0],SITES[b][0],o.cargo,stored])
		w.Plans.delivered(w,o,ambush!=null or s.owners[b]!=o.side)
	elif o.leg==0:
		# The target was dispatched first. A field army may have taken its load.
		o.leg=1
		o.elapsed=0
		if not o.cargo:
			w.log_event("%s军截粮扑空，轻骑返程。"%w.SEAL[o.side])
		return
	else:
		var base=b if s.owners[b]==o.side else w.shelter(o.side,b)
		if base>=0:
			s.men[base]+=o.men
			w.Operations.lift(w,base,w.Operations.CUT,o.cargo)
			var stored=w.Rations.receive(w,base,o.cargo)
			w.log_event("轻骑返回%s，归队 %d 人，入库 %d 粮。"%[SITES[base][0],o.men,stored])
		else:
			w.log_event("%s军轻骑无处可归，部队解散。"%w.SEAL[o.side])
	s.armies.erase(o)

static func computer(w,side):
	var s=w.s
	for o in s.armies:
		if o.get("task")!="convoy" or o.side==side or o.cargo<60:
			continue
		for choice in options(w,side,o):
			if s.men[choice.at]>=120 and s.grain[choice.at]>=reserve(w,choice.at)+RAID_COST:
				if raid(w,side,choice.at,o.id):
					return
	var posts=range(w.s.owners.size()).filter(func(i):return s.owners[i]==side and (frontier(w,i) or w.Rations.urgent(w,i)))
	posts.sort_custom(func(a,b):return priority(w,a)>priority(w,b))
	for b in posts:
		var need=shortage(w,b)-incoming(w,b)
		if need<=0:
			continue
		for a in w.s.owners.size():
			if s.owners[a]!=side or a==b or s.money[a]<20:
				continue
			var keep=maxi(reserve(w,a),-2*w.Rations.net(w,a))
			var amount=mini(maxi(40,ceili(need/10.0)*10),mini(LIMIT,(s.grain[a]-keep)/10*10))
			if amount>=10 and send(w,side,a,b,amount):
				return

static func valid(o,routes,orders):
	if o.hero!=-1 or o.get("urgent",false)!=false:
		return false
	if o.task=="convoy":
		if o.cargo<10 or o.cargo>LIMIT or o.cargo%10!=0:
			return false
		if o.get("escort",false):
			return (o.men==ESCORT or (0<o.men and o.men<ESCORT and (o.has("cleared") or o.leg==1))) and can_escort(routes,o.path.slice(0,2)) and (o.path.size()==2 or (o.path.size()==3 and o.path[0]==o.path[2] and o.leg==1))
		return o.men==0
	if o.task!="raid" or o.men!=HORSE or o.path.size()!=3 or o.path[0]!=o.path[2] or routes.afloat(o.path[0],o.path[1]):
		return false
	if typeof(o.get("approach"))!=TYPE_INT or o.approach<routes.duration(o.path[0],o.path[1],true) or o.approach>routes.max_cart_ticks():
		return false
	if typeof(o.get("target"))!=TYPE_INT or o.target<=0 or o.target>=o.id or o.cargo>LIMIT or o.cargo%10!=0:
		return false
	if o.leg==1:
		return true
	if o.cargo!=0:
		return false
	for earlier in orders:
		if earlier.get("task")=="raid" and earlier.leg==0 and earlier.target==o.target:
			return false
		if earlier.id==o.target:
			if earlier.get("task")!="convoy" or earlier.side==o.side or earlier.path[earlier.leg+1]!=o.path[1] or routes.afloat(earlier.path[earlier.leg],o.path[1]):
				return false
			if routes.leg_duration(earlier)-earlier.elapsed!=o.approach-o.elapsed:
				return false
	return true
