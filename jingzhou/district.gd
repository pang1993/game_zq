extends "res://gorge/settlement.gd"

# Local-space additions share the landmark's orientation and masonry shader.
const E=preload("res://jingzhou/economy.gd")
const Region=preload("res://gorge/region.gd")
const CLOTH=Color("b25032")
const CANVAS=Color("d9b478")
const GRAIN=Color("cca24f")
const JADE=Color("337374")

func yard(p,mode,port):
	box(p-Vector3.UP*.07,Vector3(.91,.14,.63),TIMBER if port else BASE)
	for j in 11:
		box(p+Vector3(.08*(j-5),.009,0),Vector3(.076,.02,.61),Color("936943") if port else Color("948058"))
	for side in [-1,1]:
		for end in [-1,1]:
			box(p+Vector3(.418*side,-.22,.26*end),Vector3(.065,.63,.065),TIMBER)
	match mode:
		1:
			for side in [-1,1]:
				var center=p+Vector3(.203*side,.198,0)
				box(center,Vector3(.32,.37,.4),GRAIN)
				for y in [-.13,.115]:
					box(center+Vector3.UP*y,Vector3(.331,.034,.413),TIMBER)
				crown(center+Vector3.UP*.18,.32,.198,CANVAS,8)
		2:
			for x in [-.35,.35]:
				for z in [-.21,.21]:
					box(p+Vector3(x,.23,z),Vector3(.034,.47,.034),TIMBER)
			for j in 8:
				var color=CLOTH if j%2==0 else CANVAS
				box(p+Vector3(-.385+.11*j,.46,0),Vector3(.11,.045,.6),color)
				box(p+Vector3(-.385+.11*j,.412,.29),Vector3(.11,.1,.03),color)
			for j in 5:
				box(p+Vector3(j*.14-.28,.095,.12),Vector3(.13,.156,.19),[JADE,GRAIN,CLOTH][j%3])
		3:
			if port:
				box(p+Vector3.UP*.57,Vector3(.038,1.16,.038),TIMBER)
				for j in 6:
					box(p+Vector3(-.04,.34+.122*j,0),Vector3(.64-.03*j,.12,.054),CANVAS)
					box(p+Vector3(-.04,.4+.122*j,0),Vector3(.68-.03*j,.018,.061),TIMBER)
			else:
				pavilion(p,.77,1,SLATE)
				for j in 6:
					var post=p+Vector3(-.26+.105*j,.24,.279)
					box(post,Vector3(.018,.5,.018),TIMBER)
					crown(post+Vector3.UP*.25,.032,.13,Color("abafa9"))

func create(i,sector,tier,wall):
	var kind=E.kind(i)
	var port=kind==Region.PORT
	if wall and kind==Region.PASS:
		for side in [-1,1]:
			pavilion(Vector3(side*1.72,.81,-.085),.57,wall,SLATE)
	if wall and port:
		for j in 12:
			var p=Vector3(-2.03,.245,-.64+.09*j)
			box(p,Vector3(.065,.37,.064),TIMBER)
			crown(p+Vector3.UP*.185,.052,.12,Color("987051"),4)
		if wall==2:pavilion(Vector3(-1.82,.095,-.32),.56,2,SLATE)
	if not sector:return
	for j in tier:
		var side=1 if j==0 else -1
		var p=Vector3(side*1.08,.04,2.01 if i==7 else 1.81)
		if port:p=Vector3(side*2.52,.093,-.13)
		elif kind==Region.PASS:
			p=Vector3(side*1.41,.03,.54)
			if sector==3:
				box(p+Vector3.UP*.31,Vector3(.58,.78,.54),WALL)
				pavilion(p+Vector3.UP*.7,.76,2,TILE)
				continue
		yard(p,sector,port)

# Keep the main gate and the existing industrial yards clear.
func workshops(i,level,watch):
	var kind=E.kind(i)
	var x=[1.99,2.26,1.52][kind]
	var z=[2.07,.63,.91][kind]
	var y=.1 if kind==Region.PORT else .03
	if watch:
		var post=Vector3(-x,y,z)
		box(post-Vector3.UP*.08,Vector3(.48,.22,.42),BASE)
		box(post+Vector3.UP*.34,Vector3(.064,.73,.064),TIMBER)
		box(post+Vector3.UP*.58,Vector3(.19,.22,.19),GRAIN)
		crown(post+Vector3.UP*.7,.21,.16,RED,4)
	if not level:return
	var at=Vector3(x,y,z)
	box(at-Vector3.UP*.09,Vector3(.96,.23,.73),BASE)
	pavilion(at+Vector3.UP*.02,.73,level,TILE)
	var forge=at+Vector3(.32,0,.16)
	box(forge+Vector3.UP*.18,Vector3(.29,.36,.27),WALL)
	box(forge+Vector3(0,.14,.14),Vector3(.17,.14,.03),Color("f19242"))
	var height=.68+.23*level
	box(forge+Vector3.UP*height*.5,Vector3(.16,height,.16),BASE)
	box(forge+Vector3.UP*height,Vector3(.21,.07,.21),SLATE)
	for k in level+1:
		box(at+Vector3(-.31+.15*k,.11,.31),Vector3(.12,.15,.12),CLOTH if k%2 else GRAIN)

func growth(i,tier,road):
	for j in maxi(0,tier-1):
		var p=Vector3(1.94 if j else -1.94,.06,-1.72)
		box(p-Vector3.UP*.11,Vector3(1,.26,.87),BASE)
		pavilion(p,.83,j+1,SLATE)
	for j in road:
		var p=Vector3(-.45 if j else .45,.08,[2.32,1.04,1.32][E.kind(i)])
		box(p+Vector3.UP*.31,Vector3(.054,.64,.054),TIMBER)
		box(p+Vector3.UP*.59,Vector3(.16,.23,.16),Color("f69243"))
		crown(p+Vector3.UP*.71,.18,.15,SLATE,4)
