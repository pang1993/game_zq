extends RefCounted

# Directed entries keep upstream/downstream timing and mirrored geometry
# independent of the numeric order of the two endpoints.
var scenario
var waterways={}
var ferries={}
var curves={}
const ZHIJIANG=6
var region
var links=[]
var lengths={}
var slope={}

static func offline(wide=false):
	var terrain=preload("res://gorge/region.gd").new(wide)
	terrain.build(null)
	preload("res://gorge/outskirts.gd").new().place(null,terrain)
	return terrain

func _init(data):
	region=data
	scenario=data.scenario
	for i in scenario.sites.size():links.append([])
	for pair in scenario.water:
		var a=pair[0]
		var b=pair[1]
		waterways[Vector2i(a,b)]=true
		waterways[Vector2i(b,a)]=false
		connect_sites(a,b,absf(region.station[b]-region.station[a]))
	for pair in scenario.ferry:
		var a=pair[0]
		var b=pair[1]
		var mid=region.stream(a).sample_baked((region.station[a]+region.station[b])*.5)
		ferries[Vector2i(a,b)]=Vector2(mid.x,mid.z)
		ferries[Vector2i(b,a)]=Vector2(mid.x,mid.z)
		connect_sites(a,b,region.approaches[a].distance_to(region.approaches[b]))
	for key in region.tracks:
		var curve=region.tracks[key]
		curves[key]=[curve,false]
		curves[Vector2i(key.y,key.x)]=[curve,true]
		connect_sites(key.x,key.y,curve.get_baked_length())

func connect_sites(a,b,km):
	if region.wide and not afloat(a,b):
		var climb=0.
		var curve=curves[Vector2i(a,b)][0]
		var last=curve.sample_baked(0).y
		for k in range(1,13):
			var height=curve.sample_baked(k*km/12.).y
			climb+=absf(height-last)
			last=height
		var penalty=mini(65,roundi(climb*2))+12*int(1 in [scenario.sites[a][1],scenario.sites[b][1]])
		slope[Vector2i(a,b)]=penalty
		slope[Vector2i(b,a)]=penalty
	links[a].append(b)
	links[b].append(a)
	lengths[Vector2i(a,b)]=km
	lengths[Vector2i(b,a)]=km

func afloat(a,b):
	return Vector2i(a,b) in waterways or Vector2i(a,b) in ferries

# Campaign clock uses tenths of an hour. Allow time to muster at each stop.
func duration(a,b,urgent=false):
	var key=Vector2i(a,b)
	var speed=(6.7 if waterways[key] else 5.1) if key in waterways else (3.6 if key in ferries else 4.7)
	var ticks=13+slope.get(key,0)+ceili(10.0*lengths[Vector2i(a,b)]/speed)
	return ceili(ticks*0.75) if urgent else ticks

func cart_ticks(a,b):
	var ticks=duration(a,b)
	return ticks if afloat(a,b) else ceili(ticks*1.25)

func max_cart_ticks():
	var longest=0
	for key in lengths:
		longest=maxi(longest,cart_ticks(key.x,key.y))
	return longest

func convoy_time(path):
	var ticks=0
	for k in range(1,path.size()):
		ticks+=cart_ticks(path[k-1],path[k])
	return ticks

# The port can meet direct relief boats outside the harbour. Store the
# choice on departure, so an old urgent order keeps its original ETA.
func reception(path):
	return path.size()==2 and path[1]==ZHIJIANG and afloat(path[0],path[1])

func express(path):
	return ceili(duration(path[0],path[1])*.65) if reception(path) else duration(path[0],path[1],true)

func leg_duration(order):
	if order.get("escort",false):
		return express(order.path) if order.leg==0 else duration(order.path[1],order.path[0])
	if order.get("relay",false):
		return express(order.path)
	if order.get("task")=="convoy":
		return cart_ticks(order.path[order.leg],order.path[order.leg+1])
	if order.get("task")=="raid":
		return order.approach if order.leg==0 else duration(order.path[1],order.path[2],true)
	return duration(order.path[order.leg],order.path[order.leg+1],order.get("urgent",false))

# Relative progress matters when one column is on a forced march.
func crossed(first,second):
	var t1=leg_duration(first)
	var t2=leg_duration(second)
	return first.elapsed*t2+second.elapsed*t1>=t1*t2

func on_board(a,b,t):
	var key=Vector2i(a,b)
	if key not in ferries:return key in waterways
	var pos=sample(a,b,t)
	return region.water_distance(Vector2(pos.x,pos.z))<2.7

func sample(a,b,ratio):
	var t=clampf(ratio,0,1)
	var key=Vector2i(a,b)
	if key in ferries:
		var point=region.approaches[a].lerp(ferries[key],2*t) if t<.5 else ferries[key].lerp(region.approaches[b],2*t-1)
		return Vector3(point.x,region.ground(point),point.y)
	if key in waterways:
		return region.stream(a).sample_baked(lerpf(region.station[a],region.station[b],t))
	var curve=curves[key][0]
	var p=curve.sample_baked(curve.get_baked_length()*(1.0-t if curves[key][1] else t))
	p.y=region.ground(Vector2(p.x,p.z))
	return p

# Only friendly strongholds or expressly permitted allies allow transit. A hostile site may be the
# destination, but cannot be bypassed by issuing a longer order.
func find(a,b,owner,allowed=[],avoid=null):
	if a==b or a<0 or b<0 or a>=links.size() or b>=links.size():
		return []
	var cost={a:0}
	var previous={}
	var open=[a]
	while not open.is_empty():
		open.sort_custom(func(x,y): return cost[x]<cost[y])
		var v=open.pop_front()
		if v==b:
			var path=[b]
			while path[0]!=a:
				path.push_front(previous[path[0]])
			return path
		for n in links[v]:
			if avoid!=null and avoid.call(v,n):continue
			if n!=b and owner[n]!=owner[a] and owner[n] not in allowed:
				continue
			var next=cost[v]+duration(v,n)
			if next<cost.get(n,INF):
				cost[n]=next
				previous[n]=v
				if n not in open:
					open.append(n)
	return []

func travel(path,urgent=false,allow_reception=true):
	if urgent and allow_reception and reception(path):
		return express(path)
	var total=0
	for j in range(1,path.size()):
		total+=duration(path[j-1],path[j],urgent)
	return total

func mode(path):
	var land=false
	var water=false
	for j in range(1,path.size()):
		land=land or not afloat(path[j-1],path[j])
		water=water or afloat(path[j-1],path[j])
	if path.size()==2 and Vector2i(path[0],path[1]) in ferries:return "渡河"
	return ("水陆联运" if water else "驿道") if land else "江运"
