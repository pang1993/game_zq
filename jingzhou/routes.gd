extends RefCounted

# The seven consecutive river reaches follow the surveyed polyline.
# Three post roads meet at Dangyang, site 8.
const ZHIJIANG=6
var region
var links=[]
var lengths={}

func _init(data):
	region=data
	for i in 9:
		links.append([])
	for i in 7:
		connect_sites(i,i+1,region.station[i+1]-region.station[i])
	for i in region.roads:
		connect_sites(8,i,region.roads[i].get_baked_length())

func connect_sites(a,b,km):
	links[a].append(b)
	links[b].append(a)
	lengths[Vector2i(a,b)]=km
	lengths[Vector2i(b,a)]=km

func afloat(a,b):
	return a!=8 and b!=8

# Campaign clock uses tenths of an hour. Allow time to muster at each stop.
func duration(a,b,urgent=false):
	var speed=(6.7 if a<b else 5.1) if afloat(a,b) else 4.7
	var ticks=13+ceili(10.0*lengths[Vector2i(a,b)]/speed)
	return ceili(ticks*0.75) if urgent else ticks

func cart_ticks(a,b):
	var ticks=duration(a,b)
	return ticks if afloat(a,b) else ceili(ticks*1.25)

func max_cart_ticks():
	var longest=0
	for i in links[8]:
		longest=maxi(longest,cart_ticks(i,8))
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

func sample(a,b,ratio):
	var t=clampf(ratio,0,1)
	if afloat(a,b):
		return region.river.sample_baked(lerpf(region.station[a],region.station[b],t))
	var curve=region.roads[b if a==8 else a]
	var p=curve.sample_baked(curve.get_baked_length()*(t if a==8 else 1.0-t))
	p.y=region.ground(Vector2(p.x,p.z))
	return p

# Only friendly strongholds allow transit. A hostile site may be the
# destination, but cannot be bypassed by issuing a longer order.
func find(a,b,owner):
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
			if n!=b and owner[n]!=owner[a]:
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
	var land=8 in path
	var water=false
	for j in range(1,path.size()):
		water=water or afloat(path[j-1],path[j])
	return ("水陆联运" if water else "驿道") if land else "江运"
