extends RefCounted

# Midnight ending day 3 closes spring. Calendar and prices depend only on the
# campaign clock, so previews and reloaded saves use the same weather.
const DAYS=3
const SEASONS=["春","夏","秋","冬"]
const SKY=["平年","丰年","旱情","水患","霜冻"]
const SPECIAL=["盐","药材","木料","柑橘","茶","漆器","鱼干","锦缎","稻米","药材","鱼干","酒","绢帛","铁器","麦","铁器","木料","药材","茶","木料","稻米","麦"]+preload("res://gorge/realm.gd").GOODS
const DUTIES=["务农","兴商","安民"]
const GOODS=["特产","军械","战马","船材"]
const TASKS=["巡防","扩建工坊","锻造军械","驯养战马","备办船材"]
const PRICE=[12,34,8,9,7]
const FOOD=[4,8,3,6,2]
const LIMIT=9

static func initial(n):
	var result=[]
	for i in n:
		result.append({"order":72,"duty":0,"shop":0,"bins":[2,0,0,0],"made":-1,"patrol":-1,
			"sent":-1,"trip":{},"records":[]})
	return result

static func valid(w,s):
	if s.province.size()!=w.count_sites:return false
	var template=initial(1)[0]
	for i in w.count_sites:
		var p=s.province[i]
		if typeof(p)!=TYPE_DICTIONARY:return false
		for k in template:
			if typeof(p.get(k))!=typeof(template[k]):return false
		if p.order<0 or p.order>100 or p.duty not in [0,1,2] or p.shop not in [0,1,2]:return false
		for stamp in [p.made,p.patrol,p.sent]:
			if stamp< -1 or stamp>s.tick/w.DAY:return false
		if p.bins.size()!=4 or p.bins.any(func(v):return typeof(v)!=TYPE_INT or v<0 or v>LIMIT):return false
		if p.records.size()>8 or p.records.any(func(v):return typeof(v)!=TYPE_STRING or v.length()>96):return false
		var t=p.trip
		if not t:continue
		for key in ["to","kind","due","price","side"]:
			if typeof(t.get(key))!=TYPE_INT:return false
		if t.to not in w.routes.links[i] or t.kind not in [0,1,2,3] or t.side!=s.owners[i] or s.owners[t.to]!=t.side:return false
		var start=t.due-w.routes.cart_ticks(i,t.to)
		if t.due<=s.tick or start>s.tick or start<80 or start/w.DAY!=p.sent:return false
		if (t.kind and t.price!=0) or (not t.kind and (t.price<3 or t.price>33)):return false
	for i in w.count_sites:
		for k in range(1,4):
			if space(w,i,k,s)<0:return false
	return true

static func record(w,i,line):
	var list=w.s.province[i].records
	list.push_front("%d日  "%(w.s.tick/w.DAY+1)+line)
	if list.size()>8:list.pop_back()

static func cycle(w):
	return w.s.tick/w.DAY/DAYS

static func weather(i,q):
	var roll=(i*7+q*13+q/4*3)%17
	if roll<3:return 1
	if roll<6:return [2,3,2,4][q%4]
	return 0

# The daily budget pays for orders. These figures are the separate seasonal
# receipts before daily taxes, upkeep and the next day's delegated orders.
static func estimate(w,i,q,farm=-1,trust=-1,order=-1):
	var p=w.s.province[i]
	var d=w.s.economy[i]
	if farm<0:farm=w.facility(i).levels[0]
	if trust<0:trust=d.trust
	if order<0:order=p.order
	var market=w.facility(i).levels[1]
	var sky=weather(i,q)
	var yield_rate=[100,150,45,55,65][sky]
	var safety=clampi(order+trust/3,35,110)
	var food=([7,11,24,3][q%4]+farm*8+int(p.duty==0)*6+int(d.sector==1)*5)*yield_rate*safety/10000
	var cash=w.Economy.taxes(4+market*6+int(p.duty==1)*8+int(d.sector==2)*4,trust)*safety/100
	var goods=1+int(market>0)+int(p.duty==1)+int(d.sector==2)
	if order<45:goods=maxi(0,goods-2)
	var security=clampi(order-5-6*int(sky>=2)-6*int(p.duty==1)+18*int(p.duty==2)-8*int(trust<60),0,100)
	var support=clampi(trust+4*int(p.duty==2)+2*int(sky==1)-4*int(sky>=2)-5*int(security<45),0,100)
	return {"sky":sky,"food":food,"cash":cash,"goods":clampi(goods,0,maxi(0,LIMIT-p.bins[0]-w.Commerce.incoming(w.s,i))),"order":security,"trust":support}

static func set_duty(w,i,side,k):
	if not w.Economy.local(w,i,side) or k not in [0,1,2]:return false
	w.s.province[i].duty=k
	return true

static func safe(w,i,j):
	return w.s.owners[i]==w.s.owners[j] and (not w.routes.afloat(i,j) or w.Navy.blocker(w,w.s.owners[i],i,j)<0)

static func migrate(w):
	var s=w.s
	var moves=[]
	for i in w.count_sites:
		var p=s.province[i]
		if p.order>=45 and s.economy[i].trust>=50 and not s.unfed[i]:continue
		var best=-1
		var score=0
		for j in w.routes.links[i]:
			if not safe(w,i,j) or s.unfed[j] or s.grain[j]<20 or s.province[j].order<60 or s.economy[j].trust<60:continue
			var value=s.province[j].order+s.economy[j].trust
			if value>score:
				score=value
				best=j
		var n=mini(s.people[i]-240,clampi(s.people[i]/50,10,120))
		if best>=0 and n>0:moves.append([i,best,n])
	for move in moves:
		var a=move[0]
		var b=move[1]
		s.people[a]-=move[2]
		s.people[b]+=move[2]
		record(w,a,"%d 人迁往%s"%[move[2],w.SITES[b][0]])
		record(w,b,"%s迁入 %d 人"%[w.SITES[a][0],move[2]])

static func harvest(w):
	var s=w.s
	if s.tick%(DAYS*w.DAY)!=0:return
	var q=cycle(w)-1
	var totals=[0,0]
	var risks=[]
	for i in w.count_sites:
		var p=s.province[i]
		var r=estimate(w,i,q)
		s.money[i]+=r.cash
		s.grain[i]+=r.food
		p.order=r.order
		p.bins[0]+=r.goods
		s.economy[i].trust=r.trust
		record(w,i,"%s季%s  钱 +%d  粮 +%d  %s +%d  治安 %d"%[SEASONS[q%4],SKY[r.sky],r.cash,r.food,SPECIAL[i],r.goods,p.order])
		if s.owners[i]==s.player:
			totals[0]+=r.cash
			totals[1]+=r.food
			if r.sky>=2 or p.order<45:risks.append(w.SITES[i][0]+(SKY[r.sky] if r.sky>=2 else "治安低"))
	migrate(w)
	w.log_event("%s季入库 %d 钱 %d 粮  "%[SEASONS[q%4],totals[0],totals[1]]+"、".join(risks.slice(0,3)))

# Each outbound military shipment reserves one slot at its destination.
# A second sender or a local workshop cannot fill that slot in the meantime.
static func space(w,i,k,s):
	var free=LIMIT-s.province[i].bins[k]
	for j in w.routes.links[i]:
		var trip=s.province[j].trip
		if trip.get("to")==i and trip.kind==k:free-=1
	return free

static func quote(w,i,k):
	var p=w.s.province[i]
	var factor=p.shop+1 if k==1 else 1
	var cost=PRICE[k]*factor
	var food=FOOD[k]*factor
	var n=mini(p.shop,space(w,i,k-1,w.s)) if k>=2 else 0
	var why=""
	if k==0 and p.order==100:why="治安已满"
	elif k==0 and p.patrol==w.s.tick/w.DAY:why="今日已巡"
	elif k==1 and p.shop==2:why="工坊已满级"
	elif k>=2 and not p.shop:why="需建工坊"
	elif k>=2 and not n:why="已满仓"
	elif k>=2 and not p.bins[0]:why="缺特产"
	elif k and p.made==w.s.tick/w.DAY:why="今日已动工"
	elif w.s.unfed[i]:why="断粮停办"
	elif w.s.money[i]<cost or w.s.grain[i]<food:why="钱粮不足"
	return {"cost":cost,"food":food,"n":n,"why":why}

static func work(w,i,side,k):
	if not w.Economy.local(w,i,side) or k not in [0,1,2,3,4]:return false
	var t=quote(w,i,k)
	if t.why:return false
	var p=w.s.province[i]
	w.s.money[i]-=t.cost
	w.s.grain[i]-=t.food
	if k==0:
		p.patrol=w.s.tick/w.DAY
		p.order=mini(100,p.order+20)
	else:
		p.made=w.s.tick/w.DAY
		if k==1:p.shop+=1
		else:
			p.bins[0]-=1
			p.bins[k-1]+=t.n
	record(w,i,TASKS[k]+(" ×%d  耗%s 1"%[t.n,SPECIAL[i]] if k>=2 else "")+"  −%d 钱  −%d 粮"%[t.cost,t.food])
	return true

static func consume(w,i,k,label):
	var p=w.s.province[i]
	if not p.bins[k]:return false
	p.bins[k]-=1
	record(w,i,label+"  "+GOODS[k]+" −1")
	return true

static func offer(w,i,j,k):
	var s=w.s
	var p=s.province[i]
	var price=0
	var fee=3 if w.routes.afloat(i,j) else 4
	var why=""
	if s.owners[i]!=s.owners[j]:why="非己方"
	elif not safe(w,i,j):why="遭封锁"
	elif p.trip or w.Commerce.busy(s,i):why="商队在途"
	elif p.sent==s.tick/w.DAY:why="今日已发"
	elif p.order<40:why="需治安 40"
	elif not p.bins[k]:why="库存不足"
	elif s.money[i]<fee or s.grain[i]<2 or s.unfed[i]:why="钱粮不足"
	elif k and not space(w,j,k,s):why="当地满仓"
	if not k:
		price=10+((j+cycle(w))%4)*3+int(SPECIAL[j]!=SPECIAL[i])*4+3*w.facility(j).levels[1]+2*w.facility(i).levels[1]
		price=price*mini(100,30+mini(p.order,s.province[j].order))/100
	return {"to":j,"price":price,"cost":fee,"food":2,"why":why,"ticks":w.routes.cart_ticks(i,j)}

static func send(w,i,j,side,k):
	if not w.Economy.local(w,i,side) or j not in w.routes.links[i] or k not in [0,1,2,3]:return false
	var t=offer(w,i,j,k)
	if t.why:return false
	var p=w.s.province[i]
	p.bins[k]-=1
	p.sent=w.s.tick/w.DAY
	p.trip={"side":side,"to":j,"kind":k,"due":w.s.tick+t.ticks,"price":t.price}
	w.s.money[i]-=t.cost
	w.s.grain[i]-=t.food
	record(w,i,"发往%s  %s −1  运费 −%d 钱 −2 粮"%[w.SITES[j][0],GOODS[k],t.cost])
	return true

static func advance(w):
	var s=w.s
	for i in w.count_sites:
		var p=s.province[i]
		var t=p.trip
		if not t:continue
		var j=t.to
		if not safe(w,i,j) or s.owners[i]!=t.side:
			record(w,i,"商路中断，损失一批"+GOODS[t.kind])
		elif t.due>s.tick:continue
		elif not t.kind:
			s.money[i]+=t.price
			record(w,i,"售往%s  %s  回款 +%d 钱"%[w.SITES[j][0],SPECIAL[i],t.price])
		else:
			s.province[j].bins[t.kind]+=1
			record(w,j,"%s运入 %s +1"%[w.SITES[i][0],GOODS[t.kind]])
			record(w,i,"运抵%s  %s ×1"%[w.SITES[j][0],GOODS[t.kind]])
		p.trip={}

static func capture(w,i):
	var p=w.s.province[i]
	p.duty=0
	p.order=maxi(0,p.order-20)
	p.records.clear()
	p.trip={}
	for j in w.routes.links[i]:
		if w.s.province[j].trip.get("to")==i:
			w.s.province[j].trip={}
			record(w,j,"目的地失守，商队损失")

# Shared by a governor's one daily purchase and the AI's surplus budget.
static func manage(w,i,mode,funds,food):
	var s=w.s
	var side=s.owners[i]
	var p=s.province[i]
	var k=-1
	if p.order<50:k=0
	elif mode==2 and p.bins[0]:
		var best={}
		for j in w.routes.links[i]:
			if s.owners[j]!=side:continue
			var t=offer(w,i,j,0)
			if t.why or t.cost>funds or t.food>food:continue
			if not best or t.price-t.cost>best.price-best.cost:best=t
		if best and send(w,i,best.to,side,0):return "售往"+w.SITES[best.to][0]
	elif mode==3:
		if not p.shop:k=1
		elif p.bins[0]:
			if s.navy and i in s.navy.bases and not p.bins[3] and w.Navy.dock(w,i):k=4
			elif not p.bins[1]:k=2
			elif not p.bins[2]:k=3
	if k>=0:
		var t=quote(w,i,k)
		if funds>=t.cost and food>=t.food and work(w,i,side,k):return TASKS[k]
	return ""

static func computer(w,i):
	var s=w.s
	if not cycle(w) or s.owners[i]==s.player or s.unfed[i]:return
	var p=s.province[i]
	var front=w.Logistics.frontier(w,i)
	p.duty=2 if p.order<60 else (0 if w.Rations.net(w,i)<0 or front else 1)
	manage(w,i,3 if front else 2,mini(80,s.money[i]-60),s.grain[i]-40)
