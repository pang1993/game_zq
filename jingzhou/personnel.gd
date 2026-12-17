extends RefCounted

# The first twelve slots are the original retinues. Local candidates are
# scenario placements, not tied to a particular lord.
const RETAINERS=12
const FREE=-3
const FARM="屯田"
const TRADE="理财"
const BUILD="督造"
const DRILL="练兵"
const HERO=[
	{"name":"关羽","portrait":3,"force":98,"guard":85,"politics":63,"trait":DRILL},
	{"name":"刘备","portrait":2,"force":75,"guard":74,"politics":84,"trait":FARM},
	{"name":"张飞","portrait":0,"force":97,"guard":82,"politics":28,"trait":DRILL},
	{"name":"赵云","portrait":12,"force":96,"guard":89,"politics":68,"trait":BUILD},
	{"name":"周瑜","portrait":25,"force":78,"guard":72,"politics":88,"trait":TRADE},
	{"name":"黄盖","portrait":27,"force":88,"guard":85,"politics":59,"trait":DRILL},
	{"name":"程普","portrait":26,"force":84,"guard":85,"politics":76,"trait":BUILD},
	{"name":"韩当","portrait":28,"force":83,"guard":78,"politics":55,"trait":FARM},
	{"name":"曹仁","portrait":7,"force":85,"guard":94,"politics":67,"trait":BUILD},
	{"name":"曹操","portrait":6,"force":77,"guard":75,"politics":94,"trait":FARM},
	{"name":"夏侯惇","portrait":4,"force":91,"guard":84,"politics":72,"trait":BUILD},
	{"name":"典韦","portrait":14,"force":97,"guard":83,"politics":24,"trait":DRILL},
	{"name":"马良","portrait":34,"force":29,"guard":61,"politics":92,"trait":TRADE,"home":3,"fee":65},
	{"name":"文聘","portrait":30,"force":84,"guard":90,"politics":65,"trait":DRILL,"home":3,"fee":70},
	{"name":"陆逊","portrait":15,"force":69,"guard":88,"politics":95,"trait":BUILD,"home":5,"fee":85},
	{"name":"甘宁","portrait":8,"force":94,"guard":78,"politics":41,"trait":DRILL,"home":5,"fee":75},
	{"name":"蒋琬","portrait":13,"force":42,"guard":66,"politics":96,"trait":TRADE,"home":7,"fee":70},
	{"name":"徐晃","portrait":32,"force":91,"guard":89,"politics":54,"trait":DRILL,"home":7,"fee":80},
	{"name":"庞统","portrait":19,"force":36,"guard":68,"politics":91,"trait":BUILD,"home":8,"fee":70},
	{"name":"魏延","portrait":21,"force":93,"guard":86,"politics":52,"trait":FARM,"home":8,"fee":75},
]

static func factions():
	var result=[]
	for h in HERO.size():
		result.append(h/4 if h<RETAINERS else -1)
	return result

static func effects(h):
	if h<0:
		return {"grain":0,"money":0,"speed":0,"troops":0}
	var hero=HERO[h]
	var p=hero.politics
	return {"grain":p/10+(8 if hero.trait==FARM else 0),
		"money":p/15+(8 if hero.trait==TRADE else 0),
		"speed":p/5+(20 if hero.trait==BUILD else 0),
		"troops":10 if hero.trait==DRILL else 0}

# Store remaining work in hundredths of a normal tick. Reappointments never
# round off the progress earned under the outgoing governor.
static func duration(work,h):
	var speed=100+effects(h).speed
	return (work+speed-1)/speed

static func valid(data):
	if data.factions.size()!=HERO.size() or data.station.size()!=HERO.size():
		return false
	for h in HERO.size():
		var side=data.factions[h]
		if typeof(side)!=TYPE_INT or side< -1 or side>2:
			return false
		if h<RETAINERS and side!=h/4:
			return false
		if (side==-1)!=(data.station[h]==FREE):
			return false
	for i in data.cities:
		var city=data.cities[i]
		var h=city.get("governor")
		if typeof(h)!=TYPE_INT or h< -1 or h>=HERO.size() or typeof(city.get("appointed"))!=TYPE_BOOL:
			return false
		if h>=0 and (data.station[h]!=i or data.factions[h]!=data.owners[i]):
			return false
		if city.kind>=0 and city.due-data.tick!=duration(city.work,h):
			return false
	return true
