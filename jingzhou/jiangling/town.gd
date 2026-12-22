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
