extends RefCounted

const Dominion=preload("res://jingzhou/dominion.gd")
const Legends=Dominion.COURT
const Province=preload("res://jingzhou/province.gd")
const House=preload("res://jingzhou/house.gd")
const Operations=preload("res://jingzhou/operations.gd")
const Fronts=preload("res://jingzhou/fronts.gd")
const Story=preload("res://jingzhou/incidents.gd")
const Navy=preload("res://jingzhou/navy.gd")
const Diplomacy=preload("res://jingzhou/diplomacy.gd")
const Economy=preload("res://jingzhou/economy.gd")
const Careers=preload("res://jingzhou/careers.gd")
const Corps=preload("res://jingzhou/corps.gd")
const Strategy=preload("res://jingzhou/strategy.gd")
const Campaign=preload("res://jingzhou/campaign.gd")
const Battle=preload("res://skirmish/battle.gd")
const Siege=Battle.Siege
const Harbour=preload("res://jingzhou/harbour.gd")
const GatePlan=preload("res://jingzhou/gate_plan.gd")
const Plans=preload("res://jingzhou/plans.gd")
const Rations=preload("res://jingzhou/rations.gd")
const Logistics=preload("res://jingzhou/logistics.gd")
const Works=preload("res://jingzhou/works.gd")
const Region=preload("res://gorge/region.gd")
const SITES=Region.CATALOG
const Commerce=preload("res://jingzhou/commerce.gd")
const Realms=preload("res://jingzhou/realms.gd")
const LORD=Realms.LORD
const SEAL=Realms.SEAL
const COLOR=Realms.COLOR
const People=preload("res://jingzhou/personnel.gd")
const HERO=People.HERO
const SLOT="user://tianxia_030.dat"
const SAVE_VERSION=18
const DAY=240
const TICK=0.15
const RECRUIT=50
var routes
var s
var carry=0.0
var pending={}
var gate_plan=GatePlan.new()
var interactive=false

var scenario
var count_sites
var count_heroes
var wide=false

func _init(network,side=2,diplomatic=false,naval=false,living=false,n=Realms.BASE):
	routes=network
	wide=network.region.wide
	if wide:n=Realms.LORD.size()
	count_heroes=HERO.size() if wide else People.Cast.START
	scenario=Realms.layout(network.scenario,n)
	count_sites=scenario.sites.size()
	s={"ambition":false,"realms":Realms.roster(n),"foreign":[],"province":Province.initial(count_sites),"house":House.initial(),"version":SAVE_VERSION,"operations":{},"fronts":Fronts.initial(),"story":Story.initial(living),"navy":Navy.initial(routes,naval),"diplomacy":Diplomacy.initial(diplomatic,n),"scenario":scenario.id,"economy":Economy.initial(count_sites),"careers":Careers.initial(count_heroes),
		"posts":Works.initial(true,count_sites),"campaign":Campaign.initial(count_sites,count_heroes,n),
		"plans":{},"unfed":Campaign.zeros(count_sites),"factions":People.factions(count_heroes),
		"cities":Works.initial(false,count_sites),"player":side,"tick":80,"outcome":0,"serial":0,
		"armies":[],"events":[],"recruited":[]}
	for key in ["owners","men","people","grain","money","station"]:
		s[key]=scenario[key].duplicate()
	for faction in n:
		s.campaign.peak[faction]=s.owners.count(faction)
	for h in range(People.RETAINERS,count_heroes):
		s.station.append(People.FREE)
	Realms.deploy(self)
	s.court=Dominion.initial(self)
	if wide and living:
		for pair in Legends.KIN:Story.change(s,pair[0],pair[1],50)
	Realms.sample(s)
	if living:
		Story.add(self,0,side,scenario.home[side],LORD[side]+"起兵，领有 %d 地。"%s.owners.count(side))
		Story.seek(self)
	log_event("统领%s军，夺取全境 %d 处据点。"%[LORD[side],count_sites])

# Local battle exercises keep the full campaign terrain and road graph.
func drill_at(at):
	match at:
		4:
			s.station[0]=3
			s.station[6]=4
			s.men[3]=420
		8:
			s.owners[8]=2
			s.station[10]=8
			s.station[4]=5
			s.men[8]=230
			s.men[5]=430

func hostile(a,b):
	return a!=b and Diplomacy.status(s,a,b)==Diplomacy.WAR

func date_text(offset=0):
	var tick=s.tick+offset
	return "第 %d 日  %02d:%02d"%[tick/DAY+1,tick%DAY/10,tick%10*6]

func log_event(message):
	s.events.push_front("%d日  %s"%[s.tick/DAY+1,message])
	s.events.resize(mini(30,s.events.size()))

func officers(at):
	var result=[]
	for h in count_heroes:
		if s.station[h]==at:
			result.append(h)
	return result

func governor(i):
	return s.cities[i].governor if i in s.cities else -1

func birthplace(h):
	if h<20:return scenario.talent[h-People.RETAINERS]
	return HERO[h].home

func candidates(i):
	var result=[]
	for h in range(People.RETAINERS,count_heroes):
		if s.station[h]==People.FREE and birthplace(h)==i and (h<20 or h in s.house.found):
			result.append(h)
	return result

func hire_reason(i,h,side):
	if pending or s.outcome or i not in s.cities or s.owners[i]!=side or h not in candidates(i):
		return "无法录用"
	return "府钱不足" if s.money[i]<HERO[h].fee else ""

func hire(i,h,side):
	if hire_reason(i,h,side)!="":
		return false
	s.money[i]-=HERO[h].fee
	s.factions[h]=side
	s.station[h]=i
	if s.story and side==s.player:Story.withdraw_stale(self)
	Story.add(self,1,side,i,HERO[h].name+"受聘于"+SITES[i][0],h)
	Careers.note(self,h,"应聘于"+SITES[i][0])
	log_event("%s军在%s招募%s，耗钱 %d。"%[SEAL[side],SITES[i][0],HERO[h].name,HERO[h].fee])
	return true

func appoint_reason(i,h,side):
	if pending or s.outcome or i not in s.cities or s.owners[i]!=side:
		return "仅可任免己方城池"
	if h==-1:
		return "" if governor(i)>=0 else "太守空缺"
	if h not in officers(i) or s.factions[h]!=side:
		return "须在本城驻守"
	if h==governor(i):
		return "已任太守"
	return "今日已任命" if s.cities[i].appointed else ""

func appoint(i,h,side):
	if appoint_reason(i,h,side)!="":
		return false
	var city=s.cities[i]
	var old=city.governor
	city.governor=h
	if h>=0:
		city.appointed=true
		Story.add(self,1,side,i,HERO[h].name+"出任"+SITES[i][0]+"太守",h)
		Careers.note(self,h,"出任"+SITES[i][0]+"太守")
	if city.kind>=0:
		city.due=s.tick+People.duration(city.work,h)
	if side==s.player:
		var text="%s出任%s太守。"%[HERO[h].name,SITES[i][0]] if h>=0 else "%s卸任%s太守。"%[HERO[old].name,SITES[i][0]]
		log_event(text)
	return true

func build_ticks(i,kind):
	return People.duration(Works.quote(facility(i),kind).ticks*100,governor(i))

func computer_staff(side):
	for i in s.cities:
		if s.owners[i]!=side:
			continue
		var city=s.cities[i]
		if s.tick>=DAY*2:
			if (wide or s.operations) and not candidates(i) and s.money[i]>=175:House.search(self,i,side)
			for h in candidates(i):
				if s.money[i]>=HERO[h].fee+60 and hire(i,h,side):
					break
		if city.appointed:
			continue
		var choice=city.governor
		for h in officers(i):
			if choice<0 or Careers.stat(self,h,"politics")>Careers.stat(self,choice,"politics"):
				choice=h
		if choice!=city.governor:
			appoint(i,choice,side)

func facility(i):
	return s.cities[i] if i in s.cities else s.posts[i]

func catalog(i):
	return Works.CATALOG[SITES[i][1]]

func building_bonus(i,kind):
	return facility(i).levels[kind]*catalog(i)[kind].gain

func build_reason(i,kind,side):
	if pending or s.outcome or i<0 or i>=count_sites or s.owners[i]!=side or kind<0 or kind>=catalog(i).size():
		return "仅可建设己方据点"
	var city=facility(i)
	if city.kind>=0:
		return "已有工程在建"
	if city.levels[kind]>=Works.MAX_LEVEL:
		return "已至最高级"
	var cost=Works.quote(city,kind)
	if s.money[i]<cost.money or s.grain[i]<cost.grain:
		return "钱粮不足"
	return ""

func build(i,kind,side):
	if build_reason(i,kind,side)!="":
		return false
	var city=facility(i)
	var cost=Works.quote(city,kind)
	s.money[i]-=cost.money
	s.grain[i]-=cost.grain
	city.kind=kind
	city.work=cost.ticks*100
	city.due=s.tick+build_ticks(i,kind)
	if side==s.player:
		log_event("%s兴建%s，预计%s完工。"%[SITES[i][0],catalog(i)[kind].name,date_text(city.due-s.tick)])
	return true

func finish_works():
	for i in count_sites:
		var city=facility(i)
		if city.kind<0:
			continue
		city.work=maxi(0,city.work-100-People.effects(city.governor).speed)
		if city.work>0:
			continue
		var kind=city.kind
		city.levels[kind]+=1
		Careers.earn(self,city.governor,40,30,"督建"+SITES[i][0]+catalog(i)[kind].name)
		city.kind=-1
		city.due=0
		if s.owners[i]==s.player:
			log_event("%s%s完工，升至 %d 级。"%[SITES[i][0],catalog(i)[kind].name,city.levels[kind]])

# Keep one levy and marching provisions in reserve. AI pays the same prices.
func computer_build(i,side):
	if facility(i).kind>=0 or (i in s.posts and s.tick<2*DAY):
		return
	var frontier=routes.links[i].any(func(j):return hostile(side,s.owners[j]))
	var priorities=[Works.WALL,Works.BARRACKS,Works.MARKET,Works.FARM] if frontier else [Works.MARKET,Works.FARM,Works.BARRACKS,Works.WALL]
	if i in s.posts:
		priorities.append(Works.SPECIAL)
	if s.grain[i]<100 or Rations.net(self,i)<0:
		priorities.push_front(Works.FARM)
	for kind in priorities:
		var cost=Works.quote(facility(i),kind)
		if s.money[i]>=cost.money+(40 if i in s.cities else 18) and s.grain[i]>=cost.grain+(60 if i in s.cities else 30) and build(i,kind,side):
			return

func income(i):
	var kind=SITES[i][1]
	# Grain from surrounding villages, taxes from households and harbour trade.
	var pop=s.people[i]
	var food=6+Rations.harvest(pop)+[10,2,4][kind]+building_bonus(i,Works.FARM)
	var local=scenario.bonuses.get(i,{})
	food+=local.get("food",0)
	var tax=4+int(pop/240)+[6,0,14][kind]+building_bonus(i,Works.MARKET)
	tax+=local.get("tax",0)
	var bonus=People.effects(governor(i))
	var growth=Careers.yield_bonus(self,governor(i))
	var output=[food+bonus.grain+growth[0]+Economy.bonus(s,i,1),Economy.taxes(tax+Economy.bonus(s,i,2),s.economy[i].trust)+bonus.money+growth[1]]
	return Dominion.adjust(self,i,output[0],output[1]) if wide else output

func levy(i):
	var terms=base_levy(i)
	if terms and wide:
		var n=Dominion.state(self,s.owners[i])
		terms[0]+=10*(n.tech[1]+int(n.policy==2))
	if terms and s.province[i].bins[1]:terms[1]-=12
	return terms

func base_levy(i):
	if SITES[i][1]==Region.CITY:
		var boost=[10,0,-5][s.campaign.level] if s.operations and s.owners[i]==s.player else 0
		return [RECRUIT+boost+scenario.bonuses.get(i,{}).get("recruits",0)+Economy.bonus(s,i,3)+building_bonus(i,Works.BARRACKS)+People.effects(governor(i)).troops,40,12+4*s.cities[i].levels[Works.BARRACKS]]
	var trained=building_bonus(i,Works.BARRACKS)
	if trained:
		return [trained,18,6*facility(i).levels[Works.BARRACKS]]
	# A faction isolated from every city can still muster a small militia.
	for j in count_sites:
		if s.owners[i]==s.owners[j] and SITES[j][1]==Region.CITY:
			return []
	return [20,18,6]

func recruit_reason(i):
	var limits=levy(i)
	if pending or s.outcome!=0 or not limits:
		return "需建"+catalog(i)[Works.BARRACKS].name
	if s.unfed[i]:
		return "断粮，暂停征兵"
	if s.economy[i].trust<35:return "民心不足 35"
	if i in s.recruited:
		return "今日已征"
	if s.money[i]<limits[1] or s.grain[i]<limits[2] or s.people[i]<240+limits[0]:
		return "钱粮或人口不足"
	return ""

func recruit(i,side):
	if s.owners[i]!=side or recruit_reason(i)!="":
		return false
	var limits=levy(i)
	Province.consume(self,i,1,"征兵省 12 钱")
	s.money[i]-=limits[1]
	s.grain[i]-=limits[2]
	s.people[i]-=limits[0]
	s.economy[i].trust-=Economy.DRAFT
	s.men[i]+=limits[0]
	s.recruited.append(i)
	if side==s.player:s.campaign["mustered"]=true
	if known(i):log_event("%s征兵 %d 人。"%[SITES[i][0],limits[0]])
	return true

func supply(path,men,urgent=false):
	var cost=ceili(men*(0.022+routes.travel(path)*0.00048))*(2 if urgent else 1)
	if path.size()>1 and SITES[path[0]][1]==Region.PORT and routes.afloat(path[0],path[1]):
		cost-=cost*building_bonus(path[0],Works.SPECIAL)/100
	if s.operations and s.owners[path[0]]==s.player:
		cost=roundi(cost*[.8,1.,1.15][s.campaign.level])
	return Dominion.ration_cost(self,path,cost) if wide and path else cost

func capacity(at):
	return maxi(0,int((s.men[at]-10)/10)*10)

# Limit a suggested order by both the garrison reserve and grain on hand.
func affordable(path,urgent=false,reinforcements=0):
	var at=path[0]
	var low=0
	var high=(capacity(at)+reinforcements)/10
	while low<high:
		var mid=(low+high+1)/2
		if supply(path,mid*10,urgent)<=s.grain[at]:
			low=mid
		else:
			high=mid-1
	return low*10

# An intermediate post can fall while the column is on the move.
# Forecast the first actual contact, even on a former friendly route.
func known(i):
	return Operations.known(self,i)

func strength(i):
	return str(s.men[i]) if known(i) else "？"

func seen_armies():
	if not s.operations:return s.armies
	return s.armies.filter(func(o):return Operations.visible(self,o))

func threats(side=-1):
	if side<0:
		side=s.player
	var result=[]
	for order in s.armies:
		if side==s.player and not Operations.visible(self,order):continue
		if not hostile(side,order.side) or order.men==0 or order.has("task"):
			continue
		var eta=-order.elapsed
		for k in range(order.leg+1,order.path.size()):
			var at=order.path[k]
			eta+=routes.leg_duration(order) if k==order.leg+1 else routes.duration(order.path[k-1],at,order.get("urgent",false))
			if s.owners[at]==order.side:
				continue
			if s.owners[at]==side:
				result.append({"order":order,"at":at,"eta":eta,"path":order.path.slice(order.leg,k+1)})
			break
	result.sort_custom(func(a,b):return a.eta<b.eta if a.eta!=b.eta else a.order.id<b.order.id)
	return result

func relief(at):
	var result=[]
	if s.owners[at]!=s.player:
		return result
	for i in count_sites:
		if i==at or s.owners[i]!=s.player or capacity(i)==0 or not officers(i):
			continue
		var path=routes.find(i,at,s.owners)
		if not path or not affordable(path):
			continue
		result.append({"origin":i,"normal":routes.travel(path),"urgent":routes.travel(path,true),
			"limit":affordable(path,true)})
	result.sort_custom(func(a,b):return a.normal<b.normal)
	return result

func intercept_target(alert):
	if alert.path.size()!=2 or routes.afloat(alert.path[0],alert.at):
		return -1
	var origin=alert.path[0]
	var path=routes.find(alert.at,origin,s.owners)
	if s.owners[origin]==s.player or path!=[alert.at,origin] or not officers(alert.at) or not affordable(path):
		return -1
	return origin

func attack(h,men):
	return roundi(men*(0.82+Careers.stat(self,h,"force")*0.0046)*readiness(h))

func readiness(h):
	var march=10 if h>=0 and s.station[h]>=0 else 0
	var command=1.05 if wide and s.factions[h]>=0 and Dominion.staffed(self,s.factions[h],1) else 1.
	return (1.0-Campaign.penalty(self,h,march)/100.0)*Careers.fitness(self,h)*command

func stronger_guard(h,current):
	if h<0:
		return current
	if current<0 or guard_score(h)>guard_score(current):
		return h
	# Stationed officers are read in roster order when guard ratings tie.
	if guard_score(h)==guard_score(current):
		return mini(h,current)
	return current

func guard_score(h):
	return Careers.stat(self,h,"guard")*Careers.fitness(self,h)

func guard_at(at):
	var guard=-1
	for h in officers(at):
		guard=stronger_guard(h,guard)
	return guard

func defense(at,extra_wall=0):
	return defense_for(at,s.men[at],guard_at(at),extra_wall)

func defense_for(at,men,guard,extra_wall=0,hungry=null):
	if hungry==null:
		hungry=s.unfed[at]>0
	var bonus=Careers.stat(self,guard,"guard")*.001 if guard>=0 else 0.
	if guard>=0:bonus=(1.+bonus)*Careers.fitness(self,guard)-1.
	var wall=building_bonus(at,Works.WALL)+extra_wall*catalog(at)[Works.WALL].gain
	if wide:wall+=Dominion.strength(self,at)
	wall+=scenario.bonuses.get(at,{}).get("wall",0)
	if SITES[at][1]==Region.PASS:wall+=Economy.bonus(s,at,3)
	var readiness=Rations.DEFENSE_FACTOR if hungry else 1.0
	return roundi(readiness*(1.0-Campaign.penalty(self,guard)/100.0)*men*([1.09,1.29,1.0][SITES[at][1]]+bonus)*(1.0+wall/100.0))

func column_power(o):
	return Corps.power(self,o.hero,o.men,o.get("units",[]))

func station_column(o,at):
	for id in Corps.heroes(o):
		s.station[id]=at

func march_fatigue(h,urgent,mounted):
	return maxi(0,(22 if urgent else 10)-House.mount(s,h)-(6 if mounted else 0))

func transit(side,owner):
	return side==owner or (Diplomacy.status(s,side,owner)==Diplomacy.ALLY and Diplomacy.pair(s,side,owner).access)

func march_path(a,b):
	if a<0 or a>=count_sites:return []
	var side=s.owners[a]
	var allowed=[]
	for other in s.realms.size():
		if other!=side and transit(side,other):allowed.append(other)
	return routes.find(a,b,s.owners,allowed)

func dispatch(side,a,b,h,men,cargo=0,urgent=false,units=[]):
	if pending or s.outcome!=0 or a<0 or a>=count_sites or s.owners[a]!=side or h not in officers(a):
		return false
	var path=march_path(a,b)
	if path.is_empty() or Diplomacy.status(s,side,s.owners[b]) or cargo<0 or (urgent and (men==0 or s.owners[b]!=side)):
		return false
	if men==0:
		if s.owners[b]!=side or cargo!=0:
			return false
	elif men<10 or men>s.men[a]-10 or men%10!=0:
		return false
	var cost=supply(path,men,urgent)
	if s.grain[a]<cost+cargo:
		return false
	if typeof(units)!=TYPE_ARRAY or (units and not Corps.valid(units,h,men,true)):
		return false
	if men>Careers.limit(self,h,units.size()):return false
	var team=units.map(func(u):return u.hero) if units else [h]
	for id in team:
		if id not in officers(a) or s.factions[id]!=side:
			return false
	if governor(a) in team:
		appoint(a,-1,side)
	s.serial+=1
	s.grain[a]-=cost+cargo
	s.men[a]-=men
	var mounted=men>0 and Province.consume(self,a,2,"行军疲劳少 6")
	for id in team:
		s.station[id]=-1
		Careers.note(self,id,SITES[a][0]+"出发，赴"+SITES[b][0])
		s.campaign.fatigue[id]=mini(100,s.campaign.fatigue[id]+march_fatigue(id,urgent,mounted))
	s.campaign.orders[side]+=1
	if wide and s.owners[b]!=side:Dominion.state(self,side).mandate.last=s.tick
	s.campaign.rest[a]=0
	s.armies.append({"id":s.serial,"side":side,"path":path,"leg":0,"elapsed":0,
		"hero":h,"men":men,"cargo":cargo,"urgent":urgent})
	if units:
		s.armies.back().units=units.duplicate(true)
	if urgent and routes.reception(path):
		s.armies.back().relay=true
	var action="率 %d 人"%men if men else "奉调"
	if Operations.visible(self,s.armies.back()):
		log_event("%s%s从%s%s%s。"%[HERO[h].name,action,SITES[a][0],"驰援" if urgent else "前往",SITES[b][0]])
	return true

func travel_time(order,start=0):
	if order.get("escort",false):
		var outbound=routes.express(order.path.slice(0,2)) if start==0 else 0
		return outbound+(routes.duration(order.path[1],order.path[0]) if order.leg==1 else 0)
	if order.get("task")=="convoy":
		return routes.convoy_time(order.path.slice(start))
	if order.get("task")=="raid":
		return (order.approach if start==0 else 0)+routes.duration(order.path[1],order.path[2],true)
	return routes.travel(order.path.slice(start),order.get("urgent",false),order.get("relay",false))

func remaining(order):
	return travel_time(order,order.leg)-order.elapsed

func progress(order):
	return (order.elapsed+carry/TICK)/routes.leg_duration(order)

func shelter(side,at):
	var choice=-2
	var shortest=INF
	for i in count_sites:
		if s.owners[i]!=side:
			continue
		var distance=routes.region.centers[i].distance_squared_to(routes.region.centers[at])
		if distance<shortest:
			choice=i
			shortest=distance
	return choice

func settle(order,b):
	var side=order.side
	var h=order.hero
	var previous=s.owners[b]
	var name=HERO[h].name
	var place=SITES[b][0]
	if order.men==0:
		s.station[h]=b if previous==side else shelter(side,b)
		log_event("%s抵达%s任职。"%[name,place] if previous==side else "%s途中遇敌，调任中止。"%name)
		return
	if previous==side:
		s.men[b]+=order.men
		if order.urgent:Operations.lift(self,b,Operations.RING,order.men)
		Operations.lift(self,b,Operations.CUT,order.cargo)
		Rations.receive(self,b,order.cargo)
		station_column(order,b)
		if known(b):log_event("%s进驻%s，增兵 %d，运粮 %d。"%[name,place,order.men,order.cargo])
		return

func retreat_order(order,b,men):
	var at=shelter(order.side,b)
	station_column(order,at)
	if at>=0:
		s.men[at]+=men
	s.armies.erase(order)

func auto_repair():
	var b=Siege.SITE
	return Campaign.hp(self)>0 and s.cities[b].levels[Works.WALL]>0 and not s.unfed[b] and s.grain[b]>=Siege.REPAIR_COST+Rations.upkeep(s.men[b])

# Use current defenders and stores for the march estimate. Reassess at contact.
func siege_estimate(h,men,cargo,units=[]):
	var b=Siege.SITE
	var model=Siege.new({"damage":s.campaign.damage,"wall":s.cities[b].levels[Works.WALL],"order":{"cargo":cargo},
		"stock":s.grain[b],"hungry":s.unfed[b]>0,"men":[men,s.men[b]],
		"ram":Campaign.hp(self)>0 and cargo>=Siege.RAM_COST,"repair":auto_repair()})
	var power=project_power(h,men,units,model.project(men))
	return {"loss":model.casualties,"power":power,"ram":model.ram,"repair":model.repaired}

func project_power(h,men,units,left):
	if not units:
		return attack(h,left)
	return roundi(float(Corps.power(self,h,men,units))*left/men)

func meet(order,b,other=null):
	var opposite=s.owners[b] if other==null else other.side
	var guard=guard_at(b) if other==null else other.hero
	var here=order.path[order.leg]
	var site=SITES[b][0]
	var title=site+"之战" if other==null else SITES[here][0]+" · "+site
	pending={"order":order,"other":other,"at":b,"title":title,
		"kind":SITES[b][1] if other==null else 3,
		"terrain":scenario.terrain[b] if other==null else scenario.field,
		"hungry":other==null and s.unfed[b]>0,
		"sides":[order.side,opposite],"heroes":[order.hero,guard],
		"men":[order.men,s.men[b] if other==null else other.men],
		"power":[column_power(order),defense(b) if other==null else column_power(other)],
		"player":0 if order.side==s.player else 1}
	pending.lines=[Corps.lines(self,order.get("units",[])),Corps.lines(self,other.get("units",[])) if other!=null else []]
	pending.teams=[Corps.heroes(order),Corps.heroes(other) if other!=null else [guard]]
	pending.waves=Corps.waves(self,order,b) if other==null else []
	pending.morale=[100-Campaign.penalty(self,order.hero),100-Campaign.penalty(self,guard)-(15 if pending.hungry else 0)]
	if other==null and b==Siege.SITE:
		pending.damage=s.campaign.damage
		pending.wall=s.cities[b].levels[Works.WALL]
		pending.stock=s.grain[b]
		pending.ram=Campaign.hp(self)>0 and order.cargo>=Siege.RAM_COST and (not interactive or s.player!=order.side)
		pending.repair=auto_repair() and (not interactive or s.player!=opposite)
	Operations.prepare(self)
	Battle.Field.prepare(self,pending)
	if interactive and s.player in pending.sides:
		return
	apply_battle(strategic_result())

static func gate_result(clash):
	# Same default assault for player preview, AI planning and quick resolution.
	var data=clash.duplicate()
	data.player=0
	var fight=Battle.new(data)
	fight.advance(Battle.LIMIT)
	return fight.result

# Player battles resolve the deployed ranks. A fresh call uses default orders.
func fast_result(plan=null):
	if pending.get("naval",false):return Navy.River.quick(pending)
	if plan is Battle:
		return plan.predict()
	var fight=Battle.new(pending)
	if plan:
		fight.siege.select(plan.ram,plan.repair)
		if plan.stone:fight.siege.bombard(true)
		fight.siege.posture(plan.cover,plan.focus)
	fight.advance(Battle.LIMIT)
	return fight.result

# Abstract encounters without a field commander. Also used by scripted
# campaign openings that need reproducible strategic garrisons.
func strategic_result(plan=null):
	if pending.get("naval",false):return Navy.River.quick(pending)
	if Battle.Pass.applies(pending) or pending.get("waves",[]):
		var data=pending.duplicate()
		if plan:
			data.ram=plan.ram
			data.repair=plan.repair
		return gate_result(data)
	var army=pending.men.duplicate()
	var power=pending.power.duplicate()
	var siege
	if pending.has("wall"):
		siege=Siege.new(pending)
		if plan:
			siege.select(plan.ram,plan.repair)
		army[0]=siege.project(army[0])
		power[0]=project_power(pending.heroes[0],pending.men[0],pending.order.get("units",[]),army[0])
	var win=0 if power[0]>power[1] else 1
	var loss=1-win
	var left=army.duplicate()
	var ratio=0.68 if win==0 else 0.67
	left[win]=maxi(1,army[win]-roundi(ratio*power[loss]*army[win]/power[win]))
	left[loss]=0 if loss==1 and pending.other==null else floori(army[loss]*0.25)
	var result={"winner":win,"left":left}
	if siege:
		siege.record(result)
	return result

func apply_battle(result):
	var clash=pending
	Operations.settle(self,clash)
	Battle.Field.settle(self,clash,result)
	pending={}
	var order=clash.order
	var b=clash.at
	var left=result.left
	var h=order.hero
	var place=SITES[b][0]
	var victor=result.winner
	if clash.has("wall"):
		if result.get("ram",false) or result.get("stone",false):
			order.cargo-=Siege.RAM_COST
		if result.get("repaired",false):
			s.grain[b]-=Siege.REPAIR_COST
		var breach="%.1f 秒破城"%result.breached if result.get("breached",-1)>=0 else "城门未破"
		log_event("当阳%s%s，%s，城下损失 %d 人。"%["霹雳车" if result.get("stone",false) else ("冲车攻城" if result.get("ram",false) else "强攻"),"，守军抢修" if result.get("repaired",false) else "",breach,result.get("siege_loss",0)])
	if clash.other!=null:
		var victor_order=order if victor==0 else clash.other
		var loser=clash.other if victor==0 else order
		Corps.survivors(victor_order,left[victor],result.get("survivors",[{},{}])[victor])
		victor_order.cargo+=loser.cargo
		retreat_order(loser,loser.path[loser.leg],left[1-victor])
		Campaign.record(self,clash,result)
		log_event("%s在驿道击退%s，余兵 %d 人继续行军。"%[HERO[victor_order.hero].name,HERO[loser.hero].name,victor_order.men])
		return
	# Only columns already on the field take part in this settlement.
	var joining=[]
	for wave in clash.waves.slice(0,result.get("joined",0)):
		var reinforcements=s.armies.filter(func(o):return o.id==wave.id).front()
		clash.men[wave.side]+=wave.men
		clash.teams[wave.side].append_array(Corps.heroes(reinforcements))
		if wave.side==0:
			joining.append(reinforcements)
		else:
			station_column(reinforcements,b)
			Operations.lift(self,b,Operations.RING,reinforcements.men)
			Operations.lift(self,b,Operations.CUT,reinforcements.cargo)
		order.cargo+=reinforcements.cargo
		s.armies.erase(reinforcements)
		log_event("%s率 %d 人加入%s会战。"%[wave.name,wave.men,place])
	if victor==0:
		s.unfed[b]=0
	Rations.receive(self,b,order.cargo)
	if victor==0:
		var displaced=officers(b)
		# Finished improvements stay with the city. Interrupted work is lost.
		var site=facility(b)
		site.kind=-1
		site.due=0
		site.work=0
		site.governor=-1
		site.appointed=false
		Economy.capture(self,b)
		Province.capture(self,b)
		s.owners[b]=order.side
		if s.navy and b in s.navy.bases:
			s.navy.bases[b]=Navy.empty()
			Navy.reconcile(self)
		s.men[b]=left[0]
		station_column(order,b)
		s.armies.erase(order)
		var at=shelter(clash.sides[1],b)
		for id in displaced:
			s.station[id]=at
		if at>=0:
			s.men[at]+=left[1]
		for id in count_heroes:
			if s.factions[id]==order.side and s.station[id]==-2:
				s.station[id]=b
		log_event("%s攻克%s，余兵 %d。"%[HERO[h].name,place,s.men[b]])
	else:
		s.men[b]=left[1]
		retreat_order(order,b,left[0])
		log_event("%s攻%s失利，守军余 %d 人。"%[HERO[h].name,place,s.men[b]])

	for ally in joining:
		station_column(ally,b if victor==0 else shelter(ally.side,b))
	Campaign.record(self,clash,result)

func complete_battle(result):
	if pending.get("naval",false):
		if not Navy.River.verify(pending,result):return false
		var sortie=not s.navy.sortie.is_empty()
		Navy.apply(self,result)
		if not sortie:finish_tick()
		return true
	if not pending or result.get("winner") not in [0,1] or result.get("left",[]).size()!=2:
		return false
	if pending.has("wall"):
		if result.get("stone",false) and result.get("ram",false):return false
		if (result.get("ram",false) or result.get("stone",false)) and pending.order.cargo<Siege.RAM_COST:
			return false
		if result.get("repaired",false) and (pending.hungry or s.grain[pending.at]<Siege.REPAIR_COST):
			return false
	if result.get("duel",{}):
		if not pending.has("contest") or typeof(result.duel)!=TYPE_DICTIONARY or result.duel.get("winner") not in [0,1]:return false
	var joined=result.get("joined",0)
	if typeof(joined)!=TYPE_INT or joined<0 or joined>pending.waves.size():
		return false
	var limit=pending.men.duplicate()
	for wave in pending.waves.slice(0,joined):
		limit[wave.side]+=wave.men
	for i in 2:
		var count=result.left[i]
		if typeof(count)!=TYPE_INT or count<int(result.winner==i) or count>limit[i]:
			return false
	apply_battle(result)
	finish_tick()
	return true

# Each order moves once before resolving contacts. Resuming a battle processes
# the remaining orders in the same tick, without charging an extra hour.
func resolve():
	Navy.resolve(self)
	if pending:return
	for order in s.armies.duplicate():
		if not order in s.armies or order.men==0 or order.has("task"):
			continue
		var a=order.path[order.leg]
		var b=order.path[order.leg+1]
		if routes.afloat(a,b):
			continue
		for other in s.armies.duplicate():
			if not hostile(order.side,other.side) or other.men==0 or other.has("task"):
				continue
			if other.path[other.leg]!=b or other.path[other.leg+1]!=a:
				continue
			if not routes.crossed(order,other):
				continue
			meet(order,b,other)
			if pending:
				return
			if order not in s.armies:
				break
	Logistics.road_contacts(self)
	for order in s.armies.duplicate():
		if order not in s.armies:
			continue
		var b=order.path[order.leg+1]
		if order.elapsed<routes.leg_duration(order):
			continue
		if order.has("task"):
			Logistics.arrive(self,order,b)
		elif order.leg+2<order.path.size() and transit(order.side,s.owners[b]):
			order.leg+=1
			order.erase("cleared")
			order.elapsed=0
		elif order.men>0 and s.owners[b]!=order.side:
			if not hostile(order.side,s.owners[b]):
				var base=shelter(order.side,b)
				if base>=0:Rations.receive(self,base,order.cargo)
				retreat_order(order,b,order.men)
				log_event("%s遇友军，遵约撤回。"%HERO[order.hero].name)
				continue
			meet(order,b)
			if pending:
				return
		else:
			settle(order,b)
			s.armies.erase(order)
	Diplomacy.Terms.extinction(self)
	check_outcome()
	Operations.update(self)

func check_outcome():
	if s.realms[s.player].lord<0 and s.owners.all(func(a):return Realms.root(s,a)==s.player) and not s.armies.any(func(o): return Realms.root(s,o.side)!=s.player and not o.has("task")):
		s.outcome=1
	elif s.player not in s.owners and not s.armies.any(func(o): return o.side==s.player and not o.has("task")):
		s.outcome=-1

func daily():
	s.recruited.clear()
	for i in s.cities:
		s.cities[i].appointed=false
	Province.harvest(self)
	var network={}
	if wide:
		for a in s.realms.size():network.merge(Dominion.lines(self,a))
	for i in count_sites:
		settle_local(i,wide and i not in network)
		Province.computer(self,i)

func settle_local(i,cut=false):
	var yields=income(i)
	Rations.settle(self,i,yields[0],cut)
	s.money[i]+=yields[1]
	return Economy.settle(self,i,yields,cut)

# Project the selected holding only. Freeze marches, combat and transfers.
func outlook(i,plan):
	var trial=get_script().new(routes,s.player,false,false,false,s.realms.size())
	trial.s=s.duplicate(true)
	var data=trial.s
	data.tick=(s.tick/DAY+1)*DAY
	data.recruited.clear()
	for j in count_sites:
		var project=trial.facility(j)
		if project.kind<0:continue
		if project.due<=data.tick:project.work=1
		else:project.work+=100+People.effects(project.governor).speed
	trial.finish_works()
	Province.advance(trial)
	# Account for all legs due by the next midnight, without issuing new orders.
	while data.foreign.any(func(t):return t.due<=data.tick):
		Commerce.advance(trial)
	Province.harvest(trial)
	Economy.configure(trial,i,s.player,plan.mode,plan.budget,plan.cash,plan.stock)
	var reserve=data.grain[i]-s.grain[i]
	var receipts=data.money[i]-s.money[i]
	if wide:Dominion.maintain(trial)
	var result=trial.settle_local(i,Rations.isolated(trial,i))
	if wide:
		Dominion.settle(trial,i,i in Dominion.lines(trial,s.player))
		result.money=data.money[i]
		result.grain=data.grain[i]
		result.trust=data.economy[i].trust
	result.extra_food=reserve
	result.extra_money=receipts
	return result

func committed(side,at):
	return s.armies.any(func(o):return not o.has("task") and o.side==side and o.path[-1]==at)

func exposed(side,at):
	return s.armies.any(func(o):return not o.has("task") and hostile(side,o.side) and o.men>0 and o.path.slice(o.leg+1).has(at))

# Return true if this council already used its logistics action on a raid.
func computer(side):
	Careers.council(self,side)
	var goal=Strategy.prepare(self,side)
	if s.operations and s.operations.rest[side]>s.tick:
		Strategy.regional(self,side)
		return false
	var reinforced=Strategy.regional(self,side)
	if not reinforced:reinforced=Strategy.redeploy(self,side)
	var offensive=not wide or Dominion.Plans.can_attack(self,side)
	if offensive and Harbour.computer(self,side):
		return false
	var best={}
	var score=-INF
	for i in count_sites:
		if s.owners[i]!=side:
			continue
		var terms=levy(i)
		if s.tick>=2*DAY:Economy.computer(self,i,side)
		if s.men[i]<360 and terms:
			var after=Rations.after_levy(self,i,terms)
			if after.stock>=maxi(0,-after.net)*2:
				recruit(i,side)
		computer_build(i,side)
		var available=officers(i)
		if available.is_empty() or s.men[i]<80 or s.campaign.rest[i]:
			continue
		var h=available[1] if available.size()>1 and available[0]==governor(i) else available[0]
		if s.tick>=2*DAY:
			h=Strategy.commander(self,i,side)
		var fraction=0.70
		if s.tick>=2*DAY:
			fraction=Realms.FRACTION[side]+(s.campaign.level-1)*0.04
		if s.realms.size()>Realms.BASE and s.realms[side].plan in ["保粮","救援"]:fraction*=.78
		var count=mini(Careers.limit(self,h),floori(s.men[i]*fraction/10)*10)
		if (i in [GatePlan.SITE,Harbour.SITE] or s.tick>=DAY*2 or (s.operations and s.campaign.level==2)) and exposed(side,i):
			continue
		for j in routes.links[i]:
			if Diplomacy.status(s,side,s.owners[j]) or committed(side,j):
				continue
			if j in [GatePlan.SITE,Harbour.SITE] and s.owners[j]==side and exposed(side,j):
				# Use the timed relief checks for threatened gates and ports.
				continue
			if not offensive and s.owners[j]!=side:continue
			if j==GatePlan.SITE and s.owners[j]!=side:
				var plan=gate_plan.assault(self,side,i,h)
				if plan and plan.score>score:
					score=plan.score
					best=plan
				continue
			var value=0.0
			var cargo=0
			if s.owners[j]!=side:
				var team=Strategy.formation(self,i,h,count)
				value=Corps.power(self,h,count,team)-defense(j)
				if j==Siege.SITE:
					value=siege_estimate(h,count,0,team).power-defense(j)
					if value<=0 and s.grain[i]>=supply([i,j],count)+Siege.RAM_COST:
						cargo=Siege.RAM_COST
						value=siege_estimate(h,count,cargo,team).power-defense(j)
					if value<=0:
						continue
				if value<0:
					continue
				if wide and not Dominion.Plans.worth(self,side,i,j,count,value):continue
				value+=120+Strategy.score(self,side,i,j)
			elif s.men[j]<s.men[i]*0.45 and routes.links[j].any(func(k): return s.owners[k]!=side) and not routes.links[i].any(func(k):return hostile(side,s.owners[k])):
				value=30
			else:
				continue
			if value>score and supply([i,j],count)<=s.grain[i]:
				score=value
				best={"from":i,"to":j,"hero":h,"men":count,"cargo":cargo,"kind":"march"}
	# An immediate winning offensive takes precedence over reserve movements.
	if score<120 and s.owners[GatePlan.SITE]==side and gate_plan.relieve(self,side):
		return false
	if offensive and score<120 and s.tick>=DAY*2 and Strategy.converge(self,side,goal):
		return false
	if best:
		if best.kind=="raid":
			return Logistics.raid(self,side,best.from,best.id)
		var team=Strategy.formation(self,best.from,best.hero,best.men) if best.kind=="march" and s.owners[best.to]!=side else []
		if dispatch(side,best.from,best.to,best.hero,best.men,best.get("cargo",0),false,team):
			if best.kind=="march" and s.owners[best.to]!=side and s.tick>=2*DAY and not reinforced:
				if not Strategy.flank(self,side,best):
					Strategy.support(self,side,best.from,best.to)
			if best.kind=="muster":
				log_event("%s军在%s集结，准备攻打南津关。"%[SEAL[side],SITES[best.to][0]])
			elif best.kind=="attack":
				log_event("%s军进攻南津关，中军将先破门。"%SEAL[side])
		return false
	if offensive and s.tick>=2*DAY and Strategy.muster(self,side,goal):
		return false
	# Move a reserve officer to an unattended garrison, including after a
	# successful attack has left all commanders on the same front.
	for j in count_sites:
		if s.owners[j]!=side or officers(j) or s.men[j]<120:
			continue
		if committed(side,j) or (j in [GatePlan.SITE,Harbour.SITE] and exposed(side,j)):
			continue
		for i in count_sites:
			if s.owners[i]!=side or not officers(i):
				continue
			if officers(i).size()>1 or s.men[i]<40:
				if dispatch(side,i,j,officers(i)[-1],0):
					return false
	return false

func step():
	if pending or s.outcome!=0:
		return
	s.tick+=1
	Diplomacy.advance(self)
	if s.diplomacy.enabled and s.tick%10==0:Diplomacy.Terms.maintain(self)
	Navy.advance(self)
	Province.advance(self)
	Commerce.advance(self)
	# Buildings finished at midnight or enemy arrival count immediately.
	finish_works()
	if wide and (s.tick%10==0 or s.court.nations.any(func(n):return n.due==s.tick)):Dominion.maintain(self)
	if s.tick%DAY==0:
		daily()
		if wide:Dominion.daily(self)
		Realms.sample(s)
		if not s.operations and (s.diplomacy.enabled or s.realms.size()>Realms.BASE):Realms.council(self)
	Careers.advance(self)
	Campaign.advance(self)
	for order in s.armies:
		order.elapsed+=1
	finish_tick()

func finish_tick():
	resolve()
	if pending:return
	Story.advance(self)
	Fronts.advance(self)
	Operations.advance(self)
	if s.outcome!=0:
		return
	for side in s.realms.size():
		if side!=s.player and s.tick>=Strategy.start(self,side) and (s.tick-Strategy.start(self,side))%Strategy.interval(self)==0:
			Navy.computer(self,side)
			var raiding=computer(side)
			computer_staff(side)
			if not raiding:
				Logistics.computer(self,side)
	Plans.update(self)

func advance(seconds,watch=false):
	carry+=seconds
	# Repeated subtraction of 0.15 can leave a whole tick just below the threshold.
	while not pending and carry+1e-9>=TICK and s.outcome==0:
		carry=maxf(0.0,carry-TICK)
		var serial=s.serial
		var score=s.operations.get("result",0)
		step()
		if s.operations and s.operations.result!=score:
			carry=0.
			break
		if watch and s.serial!=serial and threats().any(func(a):return a.order.id>serial):
			carry=0.0
			return true
	if pending or s.outcome!=0:
		carry=0.0
	return false

func save(path=SLOT):
	var tmp=path+".tmp"
	var file=FileAccess.open(tmp,FileAccess.WRITE)
	if file==null:
		return false
	# A tactical save restores the exact contact, before orders are issued.
	var data=s.duplicate()
	if pending:
		data["in_contact"]=true
	file.store_var(data)
	var written=file.get_error()==OK
	file.close()
	return written and DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(path))==OK

func restore(path=SLOT):
	var file=FileAccess.open(path,FileAccess.READ)
	if file==null:
		return false
	var data=file.get_var()
	file.close()
	return load_state(data)

func load_state(data):
	if not valid_save(data):
		return false
	s=data
	scenario=Realms.layout(routes.scenario,s.realms.size())
	pending={}
	carry=0.0
	if s.erase("in_contact"):
		finish_tick()
	return true

func valid_save(data):
	if typeof(data)!=TYPE_DICTIONARY or data.get("version")!=SAVE_VERSION or data.get("scenario")!=scenario.id or not data.has_all(s.keys()):
		return false
	for key in s:
		if typeof(data[key])!=typeof(s[key]):
			return false
	if wide and data.realms.size()!=Realms.LORD.size():return false
	if not Realms.valid(data) or (data.operations and (data.realms.size()!=Realms.BASE or data.ambition)):return false
	if not Works.valid(data.cities,data.tick,false,count_sites) or not Works.valid(data.posts,data.tick,true,count_sites):
		return false
	for key in ["owners","men","grain","money","people","station","unfed"]:
		if data[key].size()!=s[key].size():
			return false
		for n in data[key]:
			if typeof(n)!=TYPE_INT or (n<0 and key!="station"):
				return false
	for i in count_sites:
		if data.unfed[i] and data.grain[i]:
			return false
	if not Campaign.valid(data,count_heroes) or not People.valid(data) or not Careers.valid(data,DAY):
		return false
	if data.player not in range(data.realms.size()) or data.outcome not in [-1,0,1] or data.tick<80:
		return false
	if not Dominion.valid(self,data):return false
	if not Story.valid(data,DAY) or not Navy.valid(data,routes) or not Economy.valid(data,DAY) or not Diplomacy.valid(data,DAY):return false
	if not Commerce.valid(data,routes) or not Province.valid(self,data) or not House.valid(data) or not Operations.valid(data,routes.links):return false
	if data.events.is_empty() or data.events.any(func(e):return typeof(e)!=TYPE_STRING):
		return false
	if data.owners.max()>=data.realms.size() or data.men.min()<1:
		return false
	var marching={}
	var previous=[]
	var serial=0
	for o in data.armies:
		if typeof(o)!=TYPE_DICTIONARY or typeof(o.get("path"))!=TYPE_ARRAY:
			return false
		for key in ["id","side","men","cargo","leg","elapsed"]:
			if typeof(o.get(key))!=TYPE_INT or o[key]<0:
				return false
		if o.side>=data.realms.size() or o.id<=serial or o.id>data.serial or typeof(o.get("hero"))!=TYPE_INT:
			return false
		if o.leg>=o.path.size()-1:
			return false
		for k in o.path.size():
			var at=o.path[k]
			if typeof(at)!=TYPE_INT or at<0 or at>=count_sites:
				return false
			if k>0 and at not in routes.links[o.path[k-1]]:
				return false
		if typeof(o.get("urgent",false))!=TYPE_BOOL or (o.get("urgent",false) and o.men==0):
			return false
		if o.has("returning") and (typeof(o.returning)!=TYPE_BOOL or not o.returning or o.has("task") or o.path.size()!=2 or not o.men or o.get("urgent",false)):
			return false
		if o.has("relay") and (typeof(o.relay)!=TYPE_BOOL or not o.relay or o.has("task") or not o.get("urgent",false) or not routes.reception(o.path)):
			return false
		if o.has("cleared") and (not data.navy or o.get("returning",false) or o.get("task")=="raid" or typeof(o.cleared)!=TYPE_INT or o.cleared!=o.leg or not routes.afloat(o.path[o.leg],o.path[o.leg+1])):return false
		if o.has("recipient") and (not data.diplomacy.enabled or typeof(o.recipient)!=TYPE_INT or o.recipient not in range(data.realms.size()) or o.side==o.recipient or o.get("task")!="convoy" or o.has("escort") or o.path.size()!=2 or o.cargo>Diplomacy.LOAD or (o.cargo<Diplomacy.LOAD and not o.has("cleared"))):return false
		if o.has("escort") and (o.get("task")!="convoy" or typeof(o.escort)!=TYPE_BOOL or not o.escort):
			return false
		if o.has("task"):
			if o.has("units") or not Logistics.valid(o,routes,previous):
				return false
		else:
			if o.has("units") and not Corps.valid(o.units,o.hero,o.men):
				return false
			for id in Corps.heroes(o):
				if id<0 or id>=count_heroes or o.side!=data.factions[id] or id in marching:
					return false
				marching[id]=o.id
		serial=o.id
		previous.append(o)
		if o.elapsed>=routes.leg_duration(o)+int(data.get("in_contact")==true):
			return false
	for h in count_heroes:
		var at=data.station[h]
		if at<Story.DEAD or at>=count_sites or (at==-1)!=(h in marching):
			return false
		if at>=0 and data.owners[at]!=data.factions[h]:
			return false
	return Fronts.valid(data,routes) and Plans.valid(data,routes,DAY)
