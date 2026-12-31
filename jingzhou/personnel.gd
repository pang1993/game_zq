extends RefCounted

# The first twelve slots are the original retinues. Local candidates are
# scenario placements, not tied to a particular lord.
const RETAINERS=12
const FREE=-3
const FARM="屯田"
const TRADE="理财"
const BUILD="督造"
const DRILL="练兵"
const Cast=preload("res://jingzhou/retinues.gd")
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
	{"name":"诸葛亮","force":38,"guard":85,"politics":99,"trait":"屯田","portrait":19,"fee":94,"home":12},
	{"name":"黄忠","force":95,"guard":85,"politics":59,"trait":"练兵","portrait":30,"fee":92,"home":7},
	{"name":"马超","force":97,"guard":81,"politics":43,"trait":"练兵","portrait":12,"fee":93,"home":17},
	{"name":"徐庶","force":68,"guard":77,"politics":90,"trait":"督造","portrait":34,"fee":90,"home":14},
	{"name":"法正","force":42,"guard":69,"politics":94,"trait":"理财","portrait":13,"fee":92,"home":3},
	{"name":"马岱","force":85,"guard":79,"politics":57,"trait":"练兵","portrait":8,"fee":87,"home":17},
	{"name":"黄月英","force":49,"guard":82,"politics":91,"trait":"督造","portrait":34,"fee":90,"home":12},
	{"name":"关平","force":86,"guard":81,"politics":57,"trait":"练兵","portrait":21,"fee":88,"home":11},
	{"name":"廖化","force":79,"guard":83,"politics":65,"trait":"屯田","portrait":32,"fee":84,"home":8},
	{"name":"马谡","force":64,"guard":62,"politics":82,"trait":"督造","portrait":13,"fee":86,"home":11},
	{"name":"简雍","force":36,"guard":55,"politics":84,"trait":"理财","portrait":34,"fee":87,"home":3},
	{"name":"孙乾","force":35,"guard":58,"politics":86,"trait":"理财","portrait":13,"fee":88,"home":8},
	{"name":"孙策","force":95,"guard":80,"politics":72,"trait":"练兵","portrait":8,"fee":92,"home":7},
	{"name":"鲁肃","force":61,"guard":78,"politics":96,"trait":"理财","portrait":34,"fee":93,"home":7},
	{"name":"吕蒙","force":88,"guard":91,"politics":82,"trait":"督造","portrait":26,"fee":89,"home":5},
	{"name":"太史慈","force":94,"guard":83,"politics":57,"trait":"练兵","portrait":12,"fee":92,"home":5},
	{"name":"凌统","force":90,"guard":79,"politics":53,"trait":"练兵","portrait":21,"fee":90,"home":8},
	{"name":"周泰","force":92,"guard":90,"politics":42,"trait":"练兵","portrait":27,"fee":91,"home":7},
	{"name":"张昭","force":28,"guard":65,"politics":97,"trait":"理财","portrait":13,"fee":93,"home":5},
	{"name":"蒋钦","force":84,"guard":80,"politics":61,"trait":"屯田","portrait":28,"fee":87,"home":11},
	{"name":"徐盛","force":87,"guard":89,"politics":68,"trait":"督造","portrait":30,"fee":88,"home":8},
	{"name":"丁奉","force":88,"guard":83,"politics":53,"trait":"练兵","portrait":32,"fee":89,"home":5},
	{"name":"张辽","force":94,"guard":91,"politics":71,"trait":"练兵","portrait":32,"fee":92,"home":13},
	{"name":"许褚","force":96,"guard":86,"politics":31,"trait":"练兵","portrait":14,"fee":93,"home":15},
	{"name":"郭嘉","force":27,"guard":69,"politics":93,"trait":"理财","portrait":19,"fee":91,"home":15},
	{"name":"荀彧","force":26,"guard":71,"politics":99,"trait":"屯田","portrait":34,"fee":94,"home":14},
	{"name":"司马懿","force":62,"guard":95,"politics":96,"trait":"督造","portrait":13,"fee":93,"home":15},
	{"name":"夏侯渊","force":92,"guard":81,"politics":64,"trait":"练兵","portrait":4,"fee":91,"home":14},
	{"name":"张郃","force":90,"guard":88,"politics":69,"trait":"练兵","portrait":7,"fee":90,"home":13},
	{"name":"于禁","force":83,"guard":90,"politics":68,"trait":"督造","portrait":30,"fee":86,"home":13},
	{"name":"曹洪","force":86,"guard":80,"politics":54,"trait":"理财","portrait":28,"fee":88,"home":15},
	{"name":"庞德","force":94,"guard":86,"politics":52,"trait":"练兵","portrait":27,"fee":92,"home":17},
	{"name":"贾诩","force":31,"guard":81,"politics":95,"trait":"理财","portrait":13,"fee":92,"home":15},
	{"name":"吕布","force":100,"guard":77,"politics":24,"trait":"练兵","portrait":14,"fee":95,"home":8},
	{"name":"陈宫","force":55,"guard":78,"politics":87,"trait":"督造","portrait":19,"fee":88,"home":8},
	{"name":"华雄","force":93,"guard":76,"politics":36,"trait":"练兵","portrait":21,"fee":91,"home":3},
	{"name":"张任","force":87,"guard":91,"politics":65,"trait":"督造","portrait":30,"fee":88,"home":3},
	{"name":"严颜","force":88,"guard":90,"politics":62,"trait":"屯田","portrait":32,"fee":89,"home":17},
	{"name":"刘表","force":44,"guard":74,"politics":87,"trait":"理财","portrait":34,"fee":88,"home":12},
	{"name":"黄祖","force":80,"guard":82,"politics":59,"trait":"督造","portrait":28,"fee":85,"home":11},
]+Cast.EXTRA

static func factions(count):
	var result=[]
	for h in count:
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
	if data.factions.size()!=data.station.size():
		return false
	for h in data.station.size():
		var side=data.factions[h]
		if typeof(side)!=TYPE_INT or side< -1 or side>=data.realms.size():
			return false
		if h<RETAINERS and side<0:
			return false
		if (side==-1)!=(data.station[h]==FREE):
			return false
	for i in data.cities:
		var city=data.cities[i]
		var h=city.get("governor")
		if typeof(h)!=TYPE_INT or h< -1 or h>=data.station.size() or typeof(city.get("appointed"))!=TYPE_BOOL:
			return false
		if h>=0 and (data.station[h]!=i or data.factions[h]!=data.owners[i]):
			return false
		if city.kind>=0 and city.due-data.tick!=duration(city.work,h):
			return false
	return true
