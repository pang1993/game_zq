extends "res://gorge/settlement.gd"

# The base town still chooses lots, upgrades and gardens. Keep close details
# in a second mesh so a distant city costs the same as its neighbours.
const Joinery=preload("res://skirmish/armour.gd")
const LACQUER=Color("943922")
const GILT=Color("d5a45d")
const BEAM=Color("452924")
const CELADON=Color("265259")
const WINDOW=Color("503124df")
var detail=Joinery.new()

func roof(p,w,tile,ornate):
	super(p,w,tile,ornate)
	var bronze=GILT if ornate else Color("938365")
	var ridge=Color("75532e") if ornate else Color("3e4240")
	var eave=Vector3.UP*.012
	# Raised hip caps follow both pitches, up to the swept corner.
	for s in [-1,1]:
		var crest=Vector3(s*.282,.268,0)
		var neck=crest+Vector3(s*.025,.051,0)
		detail.link(p+crest*w,p+neck*w,w*.023,w*.014,bronze,5)
		detail.link(p+neck*w,p+(neck+Vector3(.038*s,.011,0))*w,w*.014,w*.002,bronze,5)
		for f in [-1,1]:
			var peak=Vector3(s*.257,.265,0)
			var elbow=Vector3(s*.394,.111,f*.243)+eave
			var tip=Vector3(s*.56,.074,f*.386)+eave
			detail.link(p+peak*w,p+elbow*w,w*.014,w*.013,bronze,6)
			detail.link(p+elbow*w,p+tip*w,w*.013,w*.009,bronze,6)
			detail.link(p+tip*w,p+(tip+Vector3(.036*s,.048,.014*f))*w,w*.012,w*.002,bronze,6)
			if ornate:
				for j in 3:
					var fin=p+elbow.lerp(tip,.37+.16*j)*w
					detail.crown(fin,w*.014,w*.041,bronze,5,.015*w*s)
		for j in range(-13,14):
			# Round end tiles and a dark underside make the eave read in silhouette.
			var x=j*.041
			var h=.014*absf(x)/.37 if absf(x)<.37 else .014+.06*(absf(x)-.37)/.19
			var end=p+Vector3(x,h-.011,.386*s)*w
			detail.link(end-Vector3.BACK*.059*s*w,end+Vector3.BACK*.005*s*w,w*.016,w*.016,ridge,6)
			if j%2==0:
				detail.link(end+Vector3.BACK*.005*s*w,end+Vector3.BACK*.009*s*w,w*.009,w*.009,bronze,6)

func pavilion(p,w,tiers,tile,royal=false):
	super(p,w,tiers,tile,royal)
	var foot=p+Vector3.UP*.074*w
	for level in tiers:
		for s in [-1,1]:
			detail.box(foot+Vector3(0,.217,.284*s)*w,Vector3(.821,.038,.05)*w,CELADON)
			detail.box(foot+Vector3(0,.196,.307*s)*w,Vector3(.83,.012,.012)*w,GILT)
			for x in [-.36,-.123,.123,.36]:
				var column=foot+Vector3(x,0,.258*s)*w
				for y in [.032,.176]:
					detail.box(column+Vector3.UP*y*w,Vector3(.046,.014,.046)*w,GILT)
				for j in 3:
					var dims=Vector3(.054+j*.037,.019,.072+j*.033)
					detail.box(column+Vector3(0,.187+j*.022,s*.019)*w,dims*w,LACQUER if j!=1 else GILT)
			for x in [-.24,0.,.24]:
				var window=foot+Vector3(x,.14,.223*s)*w
				detail.box(window,Vector3(.143,.115,.004)*w,WINDOW)
				for y in [-.05,.022,.051]:
					detail.box(window+Vector3(0,y,.006*s)*w,Vector3(.153,.009,.012)*w,BEAM)
			for x in [-.359,.359]:
				var post=foot+Vector3(x,.065,.28*s)*w
				detail.crown(post,.018*w,.061*w,GILT)
		foot+=Vector3.UP*.417*w
		w*=.78

func house(p,w,tile):
	super(p,w,tile)
	for s in [-1,1]:
		# Recessed windows behind narrow uprights, lime plaster and a tile cap.
		var frame=p+Vector3(0,.157,.307*s)*w
		detail.box(frame+Vector3.UP*.08*w,Vector3(.87,.036,.052)*w,BEAM)
		for x in [-.271,.271]:
			var opening=frame+Vector3.RIGHT*x*w
			detail.box(opening,Vector3(.176,.123,.019)*w,WINDOW if sin(p.x*31.+p.z*77.+s)>.08 else INK)
			detail.box(opening+Vector3.BACK*.012*s*w,Vector3(.016,.129,.018)*w,BEAM)
			detail.box(opening+Vector3.DOWN*.066*w,Vector3(.217,.026,.053)*w,TIMBER)
		for x in [-.118,.118]:
			detail.box(frame+Vector3(x,-.026,0)*w,Vector3(.034,.211,.039)*w,BEAM)
		var top=p+Vector3(.478*s,.5,0)*w
		detail.link(top,top+Vector3(.06*s,.043,0)*w,.023*w,.012*w,tile,5)

func gate(p,w):
	super(p,w)
	for s in [-1,1]:
		for f in [-1,1]:
			# Stone quoins on the corners, bronze bands on the doorposts.
			for i in 7:
				var dims=Vector3(.086+.037*(i%2),.053,.07)
				var corner=Vector3((.488-.5*dims.x)*s,.115+i*.06,.208*f)
				detail.box(p+corner*w,dims*w,BASE if i%2 else WALL)
			for y in [.043,.358,.412]:
				detail.box(p+Vector3(.171*s,y,.254*f)*w,Vector3(.067,.025,.047)*w,GILT)
			var pos=p+Vector3(.31*s,.448,.263*f)*w
			detail.box(pos,Vector3(.089,.089,.057)*w,LACQUER)
			detail.box(pos+Vector3.BACK*.035*w*f,Vector3(.042,.042,.018)*w,GILT)
		detail.box(p+Vector3(0,.604,.247*s)*w,Vector3(1.02,.029,.04)*w,BEAM)
		detail.box(p+Vector3(0,.59,.269*s)*w,Vector3(.998,.009,.015)*w,GILT)

func rampart(p,along,length,height):
	super(p,along,length,height)
	var outward=Vector3(along.z,0,along.x)
	var count=roundi(length/.127)
	for j in count:
		var center=p+along*((j+.5)/count-.5)*length
		detail.box(center+Vector3.UP*(height+.104),along*.094+Vector3.UP*.022+outward*.166,TILE)
	detail.box(p+Vector3.UP*(height-.044),along*length+Vector3.UP*.023+outward*.241,BASE)

# Each town keeps the same road and garden slots on reconstruction.
func regional_roof(i):
	if i in [37,45,54,56,58]:return Color("79563699")
	if i in [22,23,24,25,30,33,34,35,36,38,39,50,52]:return Color("28555099")
	return Color("43455a99")

func town(i,levels=[0,0,0,0]):
	super(i,levels)
	var span=2.14 if i in preload("res://gorge/realm.gd").GRAND else 1.88
	var depth=1.62 if span>2 else 1.42
	var tile={3:Color("58433499"),5:Color("27534c99"),7:Color("22505499"),8:Color("70584799"),11:Color("53635499"),12:Color("30395099"),13:Color("482e3199"),14:Color("574a4199"),15:Color("262f4899"),17:Color("49514199"),21:Color("80614799")}.get(i,regional_roof(i))
	for s in [-1,1]:
		var p=Vector3(s*span,0,-depth)
		if i in [3,17,25,46,48,52,53]:
			# Hillside platform on stilts, with a stepped pair of lookout halls.
			var a=p+Vector3(s*.26,.04,-.52)
			for dx in [-.26,.26]:
				for dz in [-.23,.23]:box(a+Vector3(dx,-.32,dz),Vector3(.07,.68,.07),TIMBER)
			pavilion(a,.72,(3 if s<0 else 1) if i==3 else 2,tile)
		elif i in [8,14,21,23,24,34,39,59,62]:
			# Grain yards and thatched storehouses.
			for j in (3 if i==8 else 2):
				var a=p+Vector3(-s*(.49+.46*j),0,-.32)
				box(a-Vector3.UP*.13,Vector3(.465,.36,.51),BASE)
				detail.link(a,a+Vector3.UP*.37,.16,.16,LIME,10)
				crown(a+Vector3.UP*.36,.225,.17,tile,10)
				for h in [.12,.31]:detail.link(a+Vector3.UP*h,a+Vector3.UP*(h+.025),.17,.17,TIMBER,10)
		else:
			# Twin river defences and a raised relay gallery.
			var a=Vector3(s*span,0,.01)
			var h=.59 if i in [12,13] else .43
			box(a+Vector3.UP*(h*.5),Vector3(.43,h,.47),WALL)
			pavilion(a+Vector3.UP*h,.6,3 if i in [12,15] else 2,tile,true)
			if i in [12,13,15,37,44,45,54,56,58]:
				for k in [-1,1]:
					var b=a+Vector3(0,.456,k*.84)
					roof(b+Vector3.UP*.26,.56,tile,false)
					for dx in [-.16,.16]:detail.box(b+Vector3(dx,.13,0),Vector3(.026,.26,.026),RED)
		if i in [8,14,21,11,15,22,23,24,34,37,38,39,45,54,56,58,59,62]:
			var base=Vector3(1.16*s,0,depth+(.94 if i==8 else .49))
			if i==8:
				# Rows of campaign tents and a drill yard clear of the entry road.
				detail.box(base-Vector3.UP*.17,Vector3(1.28,.36,.81),Color("907348"))
				for k in 3:
					var centre=base+Vector3(.39*(k-1),.02,0)
					detail.box(centre+Vector3.UP*.08,Vector3(.32,.16,.51),Color("b79561"))
					for sign_x in [-1,1]:
						var tip=centre+Vector3.UP*.37
						var low=centre+Vector3(.184*sign_x,.14,0)
						var edge=Vector3.BACK*.28
						detail.quad(tip+edge,tip-edge,low-edge,low+edge,Color("ead29c"))
						detail.tri(tip+edge,low+edge,centre+Vector3.UP*.14+edge,Color("9c3523"))
					detail.box(centre+Vector3(0,.082,.26),Vector3(.12,.164,.025),INK)
				for k in 14:
					detail.link(base+Vector3(k*.093-.61,0,.4),base+Vector3(k*.093-.61,.19,.47),.027,.005,BEAM,5)
			elif i in [14,21,23,24,34,39,59,62]:
				for k in 3:
					var bed=base+Vector3((k-1)*.44,0,0)
					detail.box(bed-Vector3.UP*.19,Vector3(.435,.39,.83),Color("705635"))
					var wheat=Color("d7a13d") if (k+i)%2 else Color("949b43")
					for n in 9:
						detail.box(bed+Vector3(0,.041,.081*n-.33),Vector3(.384,.095,.064),wheat.lightened((n%3)*.04))
			else:
				var bays=3 if i==15 else 2
				for k in bays:
					var stall=base+Vector3((k-1)*.48,0,-.086)
					detail.box(stall-Vector3.UP*.17,Vector3(.48,.41,.48),BASE)
					house(stall+Vector3.UP*.04,.45,tile)
					var cloth=LACQUER if k%2 else GILT
					detail.box(stall+Vector3(0,.205,.236),Vector3(.43,.04,.204),cloth)
					for dx in [-.17,.17]:
						detail.box(stall+Vector3(dx,.11,.3),Vector3(.025,.23,.025),BEAM)
		if i==12:
			for k in range(11):
				var bridge=Vector3(0,.084-.012*k, s*(1.73+.078*k))
				detail.box(bridge,Vector3(.41,.082,.076),LIME if k%2 else WALL)
				for side in [-1,1]:
					if k%2==0:detail.box(bridge+Vector3(side*.19,.089,0),Vector3(.035,.212,.034),BASE)
					detail.box(bridge+Vector3(side*.19,.165,0),Vector3(.038,.031,.079),GILT)
			for k in 6:
				var b=Vector3(s*(.54+.28*k),.45,depth)
				detail.link(b,b+Vector3(.04*s,.38,.05),.014,.01,BEAM)
				detail.box(b+Vector3(.03*s,.31,.05),Vector3(.13,.102,.014),LACQUER)

func frontier(i):
	super.pass_gate()
	for s in [-1,1]:
		var p=Vector3(s*2.91,0,-.17)
		if i in [0,4,9]:
			for j in (3 if i==0 else 2):
				var b=p+Vector3(.53*s*j,.16*j,0)
				rampart(b,Vector3.RIGHT,.6,.65)
				box(b-Vector3.UP*.38,Vector3(.56,.8,.3),BASE)
			if i==4:pavilion(p+Vector3(.53*s,.81,0),.71,2,TILE)
			if i==9:house(p+Vector3(0,0,-.6),.84,SLATE)
		else:
			for k in 13:
				var b=p+Vector3(.072*s*k,0,.038*k)
				detail.link(b-Vector3.UP*.42,b+Vector3.UP*.74,.055,.045,BEAM,6)
				detail.crown(b+Vector3.UP*.74,.044,.17,GILT,5)
			if i==18:pavilion(p+Vector3(.46*s,0,-.38),.77,2,TILE)
		if i in [0,4]:
			# Stagger the rock faces, preserving the gateway and the road.
			for j in 9:
				var foot=Vector3(s*(3.4+.18*j),-.37,-.34+.44*sin(j*4.))
				var h=(1.12+.165*j+.43*cos(j*3.))*(1.5 if i==0 else .74)
				var shale=[Color("525954"),Color("666651"),Color("7e7961")][j%3]
				# Broad, overlapping shelves taper into a broken crest.
				for layer in 4:
					var w=.87-.15*layer
					var crest=foot+Vector3(.08*s*layer,h*(.11+.175*layer),.11*sin(j+layer))
					detail.oval(crest,Vector3(w,h*.36,w*.83),shale.lightened(layer*.034),7,4,.23*sin(j*3))
					if layer>=2:
						var pine=crest+Vector3(-.15*s,h*.267,-w*.38)
						detail.oval(pine,Vector3(.37,.13,.31),Color("4d603c"),6,3)
						detail.crown(pine,.17,.46,Color("193f36"),7,.06*s)
		for k in 5:
			var b=Vector3(s*(.86+.14*k),.04,-.92)
			detail.link(b-Vector3.UP*.14,b+Vector3(0,.36,.19),.045,.009,TIMBER,6)

func wharf(i):
	super(i)
	# Cargo gantries, tall spars and a roofed signal platform.
	var n={1:1,2:2,6:4,10:1,16:2,20:3,26:2,27:3,28:1,31:4,40:3,51:2}[i]
	for k in n:
		var a=Vector3(-1.82+float(k)*.93,.097,-.61)
		var h=1.24 if i in [6,16] else .82
		box(a+Vector3.UP*h*.5,Vector3(.063,h,.068),TIMBER)
		var arm=a+Vector3.UP*h
		var hook=arm+Vector3(-.37,-.07,.62)
		detail.link(arm,hook,.036,.036,GILT)
		detail.link(arm-Vector3.UP*.34,arm.lerp(hook,.58),.024,.024,BEAM)
		detail.link(hook,hook-Vector3.UP*.41,.008,.008,BEAM,4)
		detail.box(hook-Vector3.UP*.45,Vector3(.13,.12,.13),LACQUER)
	if i in [6,20,31,40]:
		# Dry berth behind the sheds: exposed keel, ribs, and two stake fences.
		var yard=Vector3(-.76,.093,-1.26)
		box(yard-Vector3.UP*.24,Vector3(2.83,.45,1.04),BASE)
		for j in 24:
			detail.box(yard+Vector3(j*.114-1.31,0,0),Vector3(.109,.061,1.),Color("96613a"))
		detail.box(yard+Vector3.UP*.137,Vector3(2.77,.103,.22),TIMBER)
		for j in 13:
			var dx=(j-6)*.21
			var keel=yard+Vector3(dx,.144+.095*dx*dx,0)
			for side in [-1,1]:
				detail.link(keel,keel+Vector3(0,.31,side*(.36-.14*dx*dx)),.048,.027,GILT,5)
		var p=Vector3(2.12,.1,-.24)
		box(p-Vector3.UP*.21,Vector3(.55,.42,.68),BASE)
		pavilion(p,.62,3 if i==6 else 2,SLATE)
