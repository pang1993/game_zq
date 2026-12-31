extends RefCounted

const DEFENSE_FACTOR=0.75
const HORIZON=30

static func upkeep(men):
	return ceili(men/10.0)

static func harvest(population):
	return population/230

static func growth(output):
	return maxi(4,output/2)

static func isolated(w,i):
	return w.wide and i not in w.Dominion.lines(w,w.s.owners[i])

static func demand(men,cut):
	var normal=upkeep(men)
	return normal+normal/2+3 if cut else normal

static func net(w,i):
	return w.income(i)[0]-demand(w.s.men[i],isolated(w,i))

# Predict from the current population and works. Other future orders and
# unprotected shipments are uncertain, so only include the order under review.
static func forecast(w,i,extra_men=0,change=0,delay=0,departing=false,drafted=0):
	var s=w.s
	var stock=s.grain[i]-s.unfed[i]
	var pop=s.people[i]-drafted
	var trust=s.economy[i].trust-(w.Economy.DRAFT if drafted else 0)
	var gain=w.catalog(i)[w.Works.FARM].gain+(8 if s.economy[i].sector==1 else 0)
	var base=w.income(i)[0]-harvest(s.people[i])
	if departing:
		base-=w.People.effects(w.governor(i)).grain+w.Careers.yield_bonus(w,w.governor(i))[0]
	var farm_level=w.facility(i).levels[0]
	var security=s.province[i].order
	var farm=0
	if w.facility(i).kind==w.Works.FARM:
		farm=s.tick+w.People.duration(w.facility(i).work,-1) if departing else w.facility(i).due
	var days=(s.tick%w.DAY+delay)/w.DAY
	var day=s.tick/w.DAY+1
	var cut=isolated(w,i)
	var cost=demand(s.men[i],cut)
	var plan={}
	# Midnight is settled before arrivals, including orders due at exactly 00:00.
	for d in days+HORIZON:
		if farm and farm<=(day+d-1)*w.DAY:
			base+=gain
			farm_level+=1
			farm=0
		var output=base+harvest(pop)
		if d==days:
			stock+=change
			cost=demand(s.men[i]+extra_men,cut)
			plan={"net":output-cost,"day":0,"stock":maxi(0,stock),"debt":maxi(0,-stock)}
			if stock<0:
				plan.day=day+d
				break
		if farm and farm<=(day+d)*w.DAY:
			output+=gain
		if (day+d)%w.Province.DAYS==0:
			var level=farm_level+int(farm>0 and farm<=(day+d)*w.DAY)
			var season=w.Province.estimate(w,i,(day+d)/w.Province.DAYS-1,level,trust,security)
			stock=maxi(0,stock)+season.food
			security=season.order
			trust=season.trust
		if d>=days and output>=cost:
			break
		stock=maxi(0,stock)+output-cost
		if d>=days and stock<0:
			plan.day=day+d+1
			break
		pop+=w.Economy.population(pop,output,trust,stock<0)
		trust=w.Economy.recovery(trust,stock<0)
	return plan

static func after_levy(w,i,terms):
	return forecast(w,i,terms[0],-terms[2],0,false,terms[0])

static func urgent(w,i):
	if w.s.unfed[i]:
		return true
	return w.s.grain[i]+net(w,i)<0 and forecast(w,i).day==w.s.tick/w.DAY+2

static func summary(plan):
	var status="可自给" if plan.net>=0 else "30 日内无虞"
	if plan.debt:
		status="断粮 · 缺 %d"%plan.debt
	elif plan.day:
		status="预计第 %d 日断粮"%plan.day
	return "每日净粮 %+d   %s"%[plan.net,status]

static func settle(w,i,production,cut=false):
	var s=w.s
	var was_short=s.unfed[i]>0
	var balance=s.grain[i]+production-demand(s.men[i],cut)
	s.grain[i]=maxi(0,balance)
	# Only today's ration matters. Never roll yesterday's debt into a new day.
	s.unfed[i]=maxi(0,-balance)
	if s.owners[i]!=s.player:
		return
	if balance<0 and not was_short:
		w.log_event("%s断粮，缺 %d 粮，守军战力降低 25%%。"%[w.SITES[i][0],-balance])
	elif balance>=0 and was_short:
		w.log_event("%s恢复供粮，守军战力恢复。"%w.SITES[i][0])

static func receive(w,i,amount):
	var paid=mini(amount,w.s.unfed[i])
	w.s.unfed[i]-=paid
	w.s.grain[i]+=amount-paid
	if paid and not w.s.unfed[i] and w.s.owners[i]==w.s.player:
		w.log_event("%s补足口粮，守军战力恢复。"%w.SITES[i][0])
	return amount-paid
