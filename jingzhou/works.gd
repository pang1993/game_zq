extends RefCounted

# Construction shares the campaign's tenths-of-an-hour clock.
const Region=preload("res://gorge/region.gd")
enum { FARM, MARKET, BARRACKS, WALL, SPECIAL }
const TYPES=[
	{"name":"农田","money":50,"grain":12,"ticks":120,"gain":22},
	{"name":"市场","money":60,"grain":18,"ticks":140,"gain":18},
	{"name":"兵营","money":70,"grain":32,"ticks":160,"gain":20},
	{"name":"城防","money":80,"grain":28,"ticks":100,"gain":15},
]
const PASS=[
	{"name":"屯田","money":24,"grain":6,"ticks":88,"gain":12},
	{"name":"军市","money":28,"grain":8,"ticks":100,"gain":10},
	{"name":"营寨","money":30,"grain":12,"ticks":108,"gain":20},
	{"name":"箭楼","money":30,"grain":10,"ticks":76,"gain":18},
	{"name":"医帐","money":26,"grain":12,"ticks":90,"gain":12},
]
const PORT=[
	{"name":"粮仓","money":30,"grain":8,"ticks":90,"gain":16},
	{"name":"商埠","money":36,"grain":12,"ticks":108,"gain":22},
	{"name":"水军营","money":44,"grain":16,"ticks":130,"gain":25},
	{"name":"水寨","money":42,"grain":12,"ticks":92,"gain":12},
	{"name":"船坞","money":40,"grain":10,"ticks":100,"gain":15},
]
const CATALOG=[TYPES,PASS,PORT]
const MAX_LEVEL=2

static func initial(posts=false,n=Region.Scenarios.BASE.owners.size()):
	var cities={}
	for i in n:
		var type=Region.CATALOG[i][1]
		if posts and type!=Region.CITY:
			cities[i]={"type":type,"levels":[0,0,0,0,0],"kind":-1,"due":0,"work":0,"governor":-1,"appointed":false}
		elif not posts and type==Region.CITY:
			cities[i]={"levels":[0,0,0,0],"kind":-1,"due":0,"work":0,"governor":-1,"appointed":false}
	return cities

static func quote(city,kind):
	var spec=CATALOG[city.get("type",Region.CITY)][kind]
	var level=city.levels[kind]+1
	return {"level":level,"money":spec.money*level,"grain":spec.grain*level,"ticks":spec.ticks*level}

static func progress(city):
	if city.kind==-1:
		return 0.0
	return 1.0-float(city.work)/(quote(city,city.kind).ticks*100)

static func valid(cities,tick,posts=false,n=Region.Scenarios.BASE.owners.size()):
	var expected=initial(posts,n)
	if typeof(cities)!=TYPE_DICTIONARY or cities.size()!=expected.size():
		return false
	for i in expected:
		var c=cities.get(i)
		if typeof(c)!=TYPE_DICTIONARY or typeof(c.get("levels"))!=TYPE_ARRAY or c.levels.size()!=expected[i].levels.size():
			return false
		if typeof(c.get("type",Region.CITY))!=TYPE_INT or c.get("type",Region.CITY)!=Region.CATALOG[i][1]:
			return false
		if posts and (c.get("governor")!=-1 or c.get("appointed")!=false):
			return false
		for level in c.levels:
			if typeof(level)!=TYPE_INT or level<0 or level>MAX_LEVEL:
				return false
		if typeof(c.get("kind"))!=TYPE_INT or typeof(c.get("due"))!=TYPE_INT or typeof(c.get("work"))!=TYPE_INT:
			return false
		if c.kind==-1:
			if c.due!=0 or c.work!=0:
				return false
		elif c.kind<0 or c.kind>=c.levels.size() or c.levels[c.kind]>=MAX_LEVEL:
			return false
		elif posts and c.due!=tick+ceili(c.work/100.0):
			return false
		elif c.due<=tick or c.work<1 or c.work>quote(c,c.kind).ticks*100:
			return false
	return true
