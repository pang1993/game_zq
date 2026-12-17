extends RefCounted

# Construction shares the campaign's tenths-of-an-hour clock.
const Region=preload("res://gorge/region.gd")
enum { FARM, MARKET, BARRACKS, WALL }
const TYPES=[
	{"name":"农田","money":50,"grain":12,"ticks":120,"gain":22},
	{"name":"市场","money":60,"grain":18,"ticks":140,"gain":18},
	{"name":"兵营","money":70,"grain":32,"ticks":160,"gain":20},
	{"name":"城防","money":80,"grain":28,"ticks":100,"gain":15},
]
const MAX_LEVEL=2

static func initial():
	var cities={}
	for i in Region.SITES.size():
		if Region.SITES[i][1]==Region.CITY:
			cities[i]={"levels":[0,0,0,0],"kind":-1,"due":0,"work":0,"governor":-1,"appointed":false}
	return cities

static func quote(city,kind):
	var spec=TYPES[kind]
	var level=city.levels[kind]+1
	return {"level":level,"money":spec.money*level,"grain":spec.grain*level,"ticks":spec.ticks*level}

static func progress(city):
	if city.kind==-1:
		return 0.0
	return 1.0-float(city.work)/(quote(city,city.kind).ticks*100)

static func valid(cities,tick):
	var expected=initial()
	if typeof(cities)!=TYPE_DICTIONARY or cities.size()!=expected.size():
		return false
	for i in expected:
		var c=cities.get(i)
		if typeof(c)!=TYPE_DICTIONARY or typeof(c.get("levels"))!=TYPE_ARRAY or c.levels.size()!=TYPES.size():
			return false
		for level in c.levels:
			if typeof(level)!=TYPE_INT or level<0 or level>MAX_LEVEL:
				return false
		if typeof(c.get("kind"))!=TYPE_INT or typeof(c.get("due"))!=TYPE_INT or typeof(c.get("work"))!=TYPE_INT:
			return false
		if c.kind==-1:
			if c.due!=0 or c.work!=0:
				return false
		elif c.kind<0 or c.kind>=TYPES.size() or c.levels[c.kind]>=MAX_LEVEL:
			return false
		elif c.due<=tick or c.work<1 or c.work>quote(c,c.kind).ticks*100:
			return false
	return true
