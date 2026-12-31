extends "res://gorge/geometry.gd"

const WALL=Color("998e7844")
const BASE=Color("71695644")
const SLATE=Color("2a333599")
const TILE=Color("464b4899")
const RED=Color("843d2c")
const TIMBER=Color("583628")
const INK=Color("342a29")
const GOLD=Color("ba9159")
const LIME=Color("c5b497")
var gardens=PackedVector3Array()

# A roof is lofted through two curved eaves and a ridge. Work in model
# coordinates so tile spacing is the same on halls, gates and houses.
func roof(p,w,tile,ornate):
	var bands=[Vector3(0.56,0.0,0.386),Vector3(0.394,0.079,0.243),Vector3(0.257,0.253,0)]
	var old=[]
	var trim=Color("ad8957") if ornate else Color("746f5d")
	for j in bands.size():
		var b=bands[j]
		var ring=[]
		for u in [Vector2(-1,-1),Vector2(-0.66,-1),Vector2(0,-1),Vector2(0.66,-1),Vector2(1,-1),Vector2(1,0),Vector2(1,1),Vector2(0.66,1),Vector2(0,1),Vector2(-0.66,1),Vector2(-1,1),Vector2(-1,0)]:
			var lift=[0.074,0.032,0.0][j]*pow(absf(u.x*u.y),4)
			ring.append(p+w*Vector3(b.x*u.x,b.y+lift,b.z*u.y))
		for i in ring.size():
			var a=ring[i-1]
			var c=ring[i]
			if j==0:
				quad(a,c,c-Vector3.UP*0.032*w,a-Vector3.UP*0.021*w,trim)
			else:
				quad(old[i-1],old[i],c,a,tile)
				if i in [0,4,6,10]:
					var v=Vector3(0.009,0,0.004)*w
					var up=Vector3.UP*0.012*w
					quad(c+up-v,c+up+v,old[i]+up+v,old[i]+up-v,trim)
		old=ring
	box(p+Vector3.UP*w*0.254,Vector3(0.616,0.026,0.039)*w,trim)
	for side in [-1,1]:
		crown(p+Vector3(side*0.28,0.263,0)*w,0.036*w,0.079*w,trim,5,side*0.064*w)

func pavilion(p,w,tiers,tile,royal=false):
	box(p+Vector3.UP*w*0.037,Vector3(0.86,0.074,0.59)*w,WALL)
	p+=Vector3.UP*w*0.074
	for level in tiers:
		var e=Vector3.UP*w
		box(p+e*0.128,Vector3(0.666,0.257,0.41)*w,RED)
		box(p+e*0.146,Vector3(0.675,0.14,0.423)*w,LIME)
		for side in [-1,1]:
			for x in [-0.24,0.0,0.24]:
				box(p+Vector3(x,0.14,0.213*side)*w,Vector3(0.132,0.117,0.018)*w,INK)
				for dx in [-0.037,0.037]:
					box(p+Vector3(x+dx,0.14,0.224*side)*w,Vector3(0.012,0.12,0.009)*w,GOLD)
			for x in [-0.36,-0.123,0.123,0.36]:
				box(p+Vector3(x,0.13,0.258*side)*w,Vector3(0.036,0.26,0.036)*w,RED)
				box(p+Vector3(x,0.218,0.258*side)*w,Vector3(0.079,0.027,0.076)*w,GOLD)
		# Low rail and the shadow below the eaves give each storey a readable edge.
		for side in [-1,1]:
			box(p+Vector3(0,0.067,side*0.28)*w,Vector3(0.79,0.017,0.019)*w,TIMBER)
			box(p+Vector3(0,0.199,side*0.237)*w,Vector3(0.764,0.021,0.046)*w,INK)
			for n in range(-4,5):
				box(p+Vector3(0.09*n,0.033,side*0.28)*w,Vector3(0.011,0.07,0.015)*w,RED)
		box(p+e*0.24,Vector3(0.85,0.043,0.59)*w,TIMBER)
		roof(p+e*0.26,w,tile,royal or tiers>1)
		p+=e*0.417
		w*=0.78

func house(p,w,tile):
	box(p+Vector3.UP*0.095*w,Vector3(0.87,0.36,0.58)*w,LIME)
	box(p+Vector3.UP*0.119*w,Vector3(0.205,0.245,0.605)*w,TIMBER)
	for side in [-1,1]:
		var a=p+Vector3(-0.53,0.261,0.38*side)*w
		var b=p+Vector3(0.53,0.261,0.38*side)*w
		var c=p+Vector3(0.428,0.487,0)*w
		var d=p+Vector3(-0.428,0.487,0)*w
		quad(a,b,c,d,tile)
		quad(a,b,b-Vector3.UP*0.042*w,a-Vector3.UP*0.042*w,TIMBER)
		tri(p+Vector3(0.53*side,0.261,-0.38)*w,p+Vector3(0.53*side,0.261,0.38)*w,p+Vector3(0.428*side,0.487,0)*w,tile)
		box(p+Vector3(0.269*side,0.158,0)*w,Vector3(0.128,0.102,0.6)*w,INK)
	box(p+Vector3.UP*0.49*w,Vector3(0.96,0.037,0.05)*w,BASE)
	box(p+Vector3.UP*0.039*w,Vector3(0.892,0.059,0.601)*w,BASE)
	for x in [-0.41,0.41]:
		box(p+Vector3(x,0.137,0)*w,Vector3(0.037,0.275,0.605)*w,TIMBER)

# On some lots the main house shares its yard with a side wing or a tiled
# enclosure. Keep openings towards the street and stay within the lot.
func courtyard(p,w,tile,layout):
	if layout==0:
		house(p-Vector3.BACK*0.143*w,w*0.86,tile)
		box(p+Vector3(0,0.072,0.355)*w,Vector3(0.846,0.18,0.052)*w,WALL)
		box(p+Vector3(0,0.169,0.355)*w,Vector3(0.90,0.037,0.102)*w,SLATE)
		for side in [-1,1]:
			box(p+Vector3(0.397*side,0.052,0.25)*w,Vector3(0.052,0.141,0.21)*w,WALL)
	elif layout==1:
		house(p+Vector3(-0.13,0,-0.16)*w,w*0.68,tile)
		house(p+Vector3(0.191,0.012,0.182)*w,w*0.492,TILE)
	else:
		house(p,w*0.932,tile)

func rampart(p,along,length,height):
	var outward=Vector3(along.z,0,along.x)
	var up=Vector3.UP
	box(p+up*(height*0.5-0.11),along*length+up*(height+0.22)+outward*0.183,WALL)
	box(p+up*0.032,along*length+up*0.104+outward*0.231,BASE)
	var bays=maxi(1,roundi(length/0.675))
	for j in range(1,bays):
		var foot=p+along*length*(float(j)/bays-0.5)
		box(foot+up*(height*0.41),along*0.116+up*height*0.93+outward*0.26,WALL)
		box(foot+up*(height*0.89),along*0.13+up*0.039+outward*0.268,BASE)
	box(p+up*height,along*length+up*0.052+outward*0.229,BASE)
	var count=roundi(length/0.127)
	for j in count:
		var center=p+along*((j+0.5)/count-0.5)*length
		box(center+up*(height+0.057),along*0.081+up*0.078+outward*0.118,WALL)

func gate(p,w):
	for side in [-1,1]:
		box(p+Vector3(side*0.316,0.19,0)*w,Vector3(0.328,0.72,0.473)*w,WALL)
		box(p+Vector3(side*0.317,0.047,0)*w,Vector3(0.352,0.145,0.522)*w,BASE)
		box(p+Vector3(side*0.171,0.246,0)*w,Vector3(0.05,0.49,0.529)*w,RED)
		# Doors fold back against the inner passage.
		box(p+Vector3(side*0.139,0.19,0)*w,Vector3(0.019,0.384,0.424)*w,TIMBER)
		for y in [0.083,0.294]:
			box(p+Vector3(side*0.127,y,0)*w,Vector3(0.012,0.025,0.399)*w,INK)
	box(p+Vector3.UP*0.519*w,Vector3(0.965,0.214,0.494)*w,WALL)
	box(p+Vector3.UP*0.435*w,Vector3(0.72,0.055,0.546)*w,TIMBER)
	box(p+Vector3.UP*0.522*w,Vector3(0.226,0.127,0.546)*w,GOLD)
	box(p+Vector3.UP*0.522*w,Vector3(0.2,0.102,0.551)*w,INK)
	box(p+Vector3.UP*0.615*w,Vector3(1.008,0.067,0.558)*w,BASE)
	pavilion(p+Vector3.UP*0.635*w,0.902*w,2,SLATE)

# Reserve the eastern plots for level one and mirror them west for level two.
# Roll the underlying lot before choosing its use to keep adjacent homes stable.
func city_lot(at,span,tile,layout,row,used):
	if used.farm and row==3:
		# Raised timber granaries with straw roofs.
		box(at+Vector3.UP*0.047,Vector3(0.38,0.092,0.32),BASE)
		for dx in [-0.091,0.091]:
			var p=at+Vector3(dx,0.085,0)
			box(p+Vector3.UP*0.16,Vector3(0.16,0.32,0.19),Color("bb844c"))
			for h in [0.06,0.18,0.29]:
				box(p+Vector3.UP*h,Vector3(0.172,0.021,0.20),TIMBER)
			crown(p+Vector3.UP*0.32,0.157,0.14,Color("dfb560"),8)
	elif used.market and row==5:
		# A covered row of stalls and a striped awning over the counters.
		var center=at-Vector3.BACK*0.052
		house(center,0.346,Color("88463599"))
		for j in 6:
			var a=at+Vector3((j-3)*0.059,0.178,0.04)
			var down=Vector3(0,-0.043,0.136)
			var edge=Vector3.RIGHT*0.059
			quad(a,a+edge,a+edge+down,a+down,Color("e6bf72") if j%2 else RED)
		box(at+Vector3(0,0.043,0.131),Vector3(0.352,0.088,0.065),TIMBER)
	elif used.barracks and row==2:
		pavilion(at,0.406,1,SLATE)
		for dx in [-0.159,0.159]:
			var p=at+Vector3(dx,0,0.156)
			box(p+Vector3.UP*0.354,Vector3(0.019,0.708,0.019),TIMBER)
			crown(p+Vector3.UP*0.708,0.032,0.065,GOLD)
			box(p+Vector3(0.075,0.53,0),Vector3(0.15,0.29,0.018),Color("a12d1c"))
			box(p+Vector3(0.075,0.62,0),Vector3(0.15,0.033,0.023),Color("f0c878"))
	else:
		courtyard(at,span,tile,layout)

func town(i,levels=[0,0,0,0]):
	const Works=preload("res://jingzhou/works.gd")
	var grand=i in preload("res://gorge/realm.gd").GRAND
	var width=2.14 if grand else 1.88
	var depth=1.62 if grand else 1.42
	var rng=RandomNumberGenerator.new()
	rng.seed=615+i
	# Masonry plinth, north-south avenue and two lanes.
	box(Vector3(0,-0.166,0),Vector3(2*width+0.135,0.44,2*depth+0.112),BASE)
	box(Vector3(0,0.048,0),Vector3(2*width,0.054,2*depth),Color("948365"))
	box(Vector3(0,0.073,0),Vector3(0.312,0.02,2*depth+0.42),Color("c0ac8e44"))
	box(Vector3(0,0.071,0.496),Vector3(2*width,0.02,0.134),Color("b29c7844"))
	for side in [-1,1]:
		var tier=1 if side==1 else 2
		var used={"farm":levels[Works.FARM]>=tier,"market":levels[Works.MARKET]>=tier,"barracks":levels[Works.BARRACKS]>=tier}
		rampart(Vector3(side*width,0,0),Vector3.BACK,2*depth,0.414)
		for end in [-1,1]:
			rampart(Vector3(side*(width+0.36)*0.5,0,end*depth),Vector3.RIGHT,width-0.36,0.414)
			var at=Vector3(side*width,0,end*depth)
			box(at+Vector3.UP*0.224,Vector3(0.347,0.66,0.347),WALL)
			var fortified=levels[Works.WALL]>0
			pavilion(at+Vector3.UP*0.545,0.56 if fortified else 0.49,2 if fortified else 1,SLATE)
			if levels[Works.WALL]==2:
				var post=Vector3(side*width*0.62,0,end*depth)
				box(post+Vector3.UP*0.249,Vector3(0.36,0.60,0.313),WALL)
				pavilion(post+Vector3.UP*0.549,0.454,1,SLATE)
		gate(Vector3(0,0.083,side*depth),0.83)
		# Narrow housing plots around a walled administrative quarter.
		var columns=3 if grand else 2
		var spacing=(width-0.83)/columns
		# Keep a few pockets of open ground amongst different roof widths.
		for row in 6:
			for col in columns:
				var x=side*(0.754+spacing*(col+0.5))
				var z=(row-2.5)*(depth-0.23)/3.0
				var tile=[TILE,SLATE,Color("5d554b99"),Color("52585999")][rng.randi_range(0,3)]
				if row in [1,4] and col==(0 if side>0 else columns-1):
					gardens.append(Vector3(x,0.087,z))
					box(Vector3(x,0.079,z),Vector3(0.346,0.016,0.341),Color("6a714a"))
					continue
				var at=Vector3(x+rng.randf_range(-0.017,0.017),0.086,z+rng.randf_range(-0.041,0.041))
				var span=spacing*rng.randf_range(0.795,0.968)
				var layout=rng.randi_range(0,3)
				if col==0:
					city_lot(at,span,tile,layout,row,used)
				else:
					courtyard(at,span,tile,layout)
		for j in 2:
			house(Vector3(0.485*side,0.091,0.79+0.31*j),0.386,TILE)
		box(Vector3(side*0.755,0.148,-0.385),Vector3(0.044,0.18,1.549),WALL)
		box(Vector3(side*0.755,0.248,-0.385),Vector3(0.072,0.041,1.566),SLATE)
		pavilion(Vector3(side*0.514,0.083,0.247),0.386,1,SLATE)
	var main=Vector3(0,0.082,-0.433)
	box(main+Vector3.UP*0.073,Vector3(1.29,0.15,0.893),WALL)
	for j in 4:
		box(main+Vector3(0,0.021*j,0.596-0.053*j),Vector3(0.402,0.05+0.042*j,0.08),WALL)
	pavilion(main+Vector3.UP*0.148,1.178 if grand else 1.084,3 if i==7 else 2,Color("aa793a99") if grand else SLATE,true)

func pass_gate():
	gate(Vector3(0,0,0),1.62)
	for side in [-1,1]:
		for j in 3:
			var at=Vector3(side*(1.084+0.65*j),0,-0.085*j)
			var height=0.939-0.13*j
			rampart(at,Vector3.RIGHT,0.694,height)
			# Extend the retaining walls into the sloping bank.
			box(at-Vector3.UP*0.302,Vector3(0.69,0.54,0.18),BASE)
			if j==2:
				box(at+Vector3.UP*0.201,Vector3(0.463,1.13,0.519),WALL)
				pavilion(at+Vector3.UP*0.76,0.653,1,SLATE)
		house(Vector3(1.141*side,-0.007,-0.556),0.636,TILE)

func wharf(i):
	box(Vector3(0,-0.123,-0.112),Vector3(4.12,0.356,1.25),BASE)
	for n in 38:
		box(Vector3(-1.998+0.108*n,0.067,-0.072),Vector3(0.103,0.055,1.26),Color("896547") if n%3 else Color("936f51"))
	if i==1:
		# Wushan has a tall lookout beside a single supply shed.
		pavilion(Vector3(-0.875,0.095,-0.148),1.272,3,SLATE)
		house(Vector3(0.968,0.128,-0.142),1.167,TILE)
	elif i==2:
		pavilion(Vector3(-0.704,0.095,-0.148),1.29,2,SLATE)
		for x in [0.471,1.415]:
			house(Vector3(x,0.128,-0.142),0.828,TILE)
	else:
		# Low warehouses beside a wider loading apron at Zhijiang.
		for x in [-1.54,-0.592,0.356]:
			house(Vector3(x,0.128,-0.142),0.827,TILE)
		pavilion(Vector3(1.439,0.095,-0.148),0.91,2,SLATE)
		for j in 7:
			var load_at=Vector3(-1.454+j*.272,.189,.225)
			box(load_at,Vector3(.22,.19,.16),Color("af6d36"))
			for dx in [-.067,.067]:
				box(load_at+Vector3.RIGHT*dx,Vector3(.017,.196,.165),TIMBER)
	for x in [-1.62,-0.14,1.46]:
		var end=1.207 if x<0 else 1.33
		if x< -1.0:
			end=1.334
		var length=(end+0.365)*0.5
		box(Vector3(x,-0.064,length),Vector3(0.299,0.149,end-0.365),TIMBER)
		var count=roundi((end-0.365)/0.088)
		for j in count:
			box(Vector3(x,0.025,0.404+0.088*j),Vector3(0.337,0.042,0.083),Color("a07953") if j%3 else Color("846246"))
		for dx in [-0.148,0.148]:
			for z in [0.52,length,end-0.042]:
				var at=Vector3(x+dx,-0.213,z)
				box(at,Vector3(0.072,0.755,0.072),TIMBER)
				box(at+Vector3.UP*0.329,Vector3(0.079,0.046,0.079),GOLD)
		for j in 3:
			box(Vector3(x+0.115*(j-1),0.119+0.036*j,0.698+0.088*j),Vector3(0.128,0.137,0.137),Color("997346"))
