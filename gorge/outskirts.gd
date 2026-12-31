extends "res://gorge/settlement.gd"

# Paint both road layers onto the ground material so they follow every
# triangle of the relief, even on steep slopes. The texture covers the
# inhabited strip only. Red holds local lanes and green the optional routes.
var EXTENT=Vector2(400,374)
var SCALE=8
var midpoint=Vector2(48,-108)
var SIZE=Vector2i(EXTENT*SCALE)
var roads=PackedByteArray()
var region
var reserved={}
var rng=RandomNumberGenerator.new()

func occupied(p):
	return reserved.has(Vector2i((p*1.5).floor()))

func reserve(p,radius):
	var center=Vector2i((p*1.5).floor())
	for x in range(-radius,radius+1):
		for y in range(-radius,radius+1):
			reserved[center+Vector2i(x,y)]=true

func surface(p,offset=0.0):
	return Vector3(p.x,region.ground(p)+offset,p.y)

func path(start,finish,width,bend,fade=false,route=false,track=null):
	var delta=finish-start
	var side=delta.normalized().orthogonal()
	var count=maxi(1,ceili(delta.length()*SCALE))
	var r=width*SCALE*0.63
	for j in count+1:
		var t=float(j)/count
		var p=start+delta*t+side*(sin(PI*t)*sin(t*4.7)*bend)
		if not route and region.water_distance(p)<2.09:
			break
		if track!=null and (j%5==0 or j==count):
			track.add_point(surface(p))
		reserve(p,1)
		var strength=1.0-smoothstep(0.51,1.0,t) if fade else 1.0
		var pixel=(p-midpoint+EXTENT*0.5)*SCALE-Vector2.ONE*0.5
		for z in range(maxi(0,floori(pixel.y-r)),mini(SIZE.y,ceili(pixel.y+r)+1)):
			for x in range(maxi(0,floori(pixel.x-r)),mini(SIZE.x,ceili(pixel.x+r)+1)):
				var idx=(z*SIZE.x+x)*2+int(route)
				var v=clampf(1.0-pixel.distance_to(Vector2(x,z))/r,0,1)
				roads[idx]=maxi(roads[idx],roundi(255*v*strength))

func landing(at,direction):
	var side=direction.orthogonal()
	var angle=atan2(direction.x,direction.y)
	for j in 16:
		var p=at+direction*(0.119*j-0.345)
		var h=maxf(region.ground(p)+0.026,0.135)
		box(Vector3(p.x,h,p.y),Vector3(0.72,0.072,0.116),Color("945e32") if j%3 else Color("ac7b46"),angle)
		if j%5==0:
			for s in [-1,1]:
				var foot=p+side*0.307*s
				box(Vector3(foot.x,0.082,foot.y),Vector3(0.071,0.44,0.071),TIMBER,angle)
	# A shallow skiff tied up parallel to the planks.
	var q=at+side*0.681+direction*0.85
	var p=Vector3(q.x,0.072,q.y)
	box(p,Vector3(0.32,0.158,1.06),TIMBER,angle)
	box(p+Vector3.UP*0.079,Vector3(0.254,0.024,0.968),Color("c69456"),angle)
	var stem=Vector3(direction.x,0,direction.y)
	for s in [-1,1]:
		var end=p+stem*0.53*s
		var right=Vector3(side.x,0,side.y)*0.16
		var tip=end+stem*0.317*s+Vector3.UP*0.217
		tri(end+Vector3.UP*0.079+right,end+Vector3.UP*0.079-right,tip,Color("be8544"))
		for d in [-1,1]:
			tri(end+Vector3.UP*0.079+right*d,end-Vector3.UP*0.078,tip,TIMBER)

func hamlet(at):
	var group=[]
	for z in [-0.61,0.61]:
		for x in [-1.09,0,1.09]:
			var q=at+Vector2(x,z)+Vector2(rng.randf_range(-0.12,0.12),rng.randf_range(-0.11,0.11))
			if occupied(q) or region.water_distance(q)<3.56:
				continue
			var h=region.ground(q)
			if absf(h-region.ground(q+Vector2(0.42,0.36)))>0.156 or absf(h-region.ground(q-Vector2(0.42,0.36)))>0.156:
				continue
			group.append(q)
	if group.size()<2:
		return
	# Break the regular plots into free-standing homes and smaller yards.
	region.villages.append(surface(group[0],0.42))
	var layout=RandomNumberGenerator.new()
	layout.seed=hash(at)
	if group.size()>=5:
		group.remove_at(layout.randi_range(0,group.size()-1))
	for p in group:
		reserve(p,1)
		var w=rng.randf_range(0.674,0.897)
		var tile=SLATE if rng.randf()<0.45 else TILE
		box(surface(p,-0.068),Vector3(w*1.04,0.223,w*0.79),BASE)
		courtyard(surface(p,0.069),w,tile,layout.randi_range(0,3))

func place(parent,data):
	region=data
	if region.wide:
		EXTENT=Vector2(824,576)
		midpoint=Vector2(0,-72)
		SCALE=4
		SIZE=Vector2i(EXTENT*SCALE)
	roads.resize(SIZE.x*SIZE.y*2)
	rng.seed=271
	var junctions={}
	for i in region.SITES.size():
		var kind=region.SITES[i][1]
		var angle=region.site_rotation(i)
		var center=region.centers[i]
		var forward=Vector2(sin(angle),cos(angle))
		var right=forward.orthogonal()
		if kind==region.CITY:
			var edge=4.33 if i==7 else 3.37
			var gate=center+forward*edge
			var pier=gate+forward*4.72
			var river=region.stream(i).sample_baked(region.station[i])
			if region.SETBACK[i]:
				var shore=Vector2(river.x,river.z)
				var aim=gate.direction_to(shore)
				pier=gate
				for j in 120:
					if region.water_distance(pier)<2.51:
						break
					pier+=aim*0.1
				landing(pier,aim)
				region.landings[i]={"at":pier,"dir":aim}
			path(gate,pier,0.614,0.126,not region.SETBACK[i])
			var rear=center-forward*edge
			var fork=rear-forward*2.37
			path(rear,fork,0.574,0.106)
			junctions[i]=fork if region.SETBACK[i] else gate
			if i==12:
				junctions[i]+=region.approaches[i]-center
				path(fork,junctions[i],.574,.106)
			for s in [-1,1]:
				var farm=fork+right*7.51*s-forward*2.523
				hamlet(farm)
				path(fork,farm,0.353,0.51*s,true)
				var market=center+right*(7.43 if i==7 else 6.21)*s+forward*1.154
				hamlet(market)
		elif kind==region.PASS:
			junctions[i]=center
			path(center,center-forward*12+right*3.64,0.741,1.49,true)
			path(center,center+forward*4.33,0.651,0.08,true)
		else:
			junctions[i]=center-forward*0.94
			path(center,center-forward*9.5-right*2.6,0.489,0.93,true)
			hamlet(center-forward*3.11+right*1.844)
	# Record the very same curves used to paint the roads. Armies and
	# caravans start at a gate and follow the bends in either direction.
	for pair in region.scenario.land:
		var a=pair[0]
		var i=pair[1]
		var track=Curve3D.new()
		track.bake_interval=0.18
		path(junctions[a],junctions[i],1.358,minf(3.6,junctions[a].distance_to(junctions[i])*.13) if i>=9 else 3.6,false,true,track)
		if a==8 and i in [5,7]:
			var direction=Vector2(sin(region.site_rotation(i)),cos(region.site_rotation(i)))
			for j in range(1,9):
				track.add_point(surface(junctions[i]+direction*2.37*j/8.0))
		region.tracks[Vector2i(a,i)]=track
		if a==8: region.roads[i]=track
	if parent==null:return
	var mask=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_RG8,roads)
	mask.generate_mipmaps()
	region.earth.set_shader_parameter("roads",ImageTexture.create_from_image(mask))
	region.earth.set_shader_parameter("road_extent",EXTENT)
	region.earth.set_shader_parameter("road_center",midpoint)
	roads.clear()
	build(parent,region.masonry)
