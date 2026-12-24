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
