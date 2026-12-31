# Offline sprite painter. Run godot --headless --script skirmish/pixel/captains.gd
extends SceneTree
const INK=Color("20192a")
const STEEL=Color("596681")
const EDGE=Color("cde1e9")
const SUN=Color("fff1bd")
const GOLD=Color("e5a04b")
const HIDE=Color("67353a")
const CLOAK=["217855","297449","574258","479cca","bd2933","942b23","a84f2e","e27131","244a99","54357f","375279","34416b","b4a786","2b6e75","b34c46","d8831e","499577","508897","8c574f","942d3f","e9e9cf","ba8929","e5eaf2","c32340","16708c","8655a1","bd4227","dab848","157f72","52678d","874964","628354","985c38"]
const COAT=["b65429","d4ae86","3e3441","f7e9cb","bd6333","81625a","864232","b96239","55404a","382c39","72443a","49374b","d9ba8f","95664b","d8a371","78433c","bf8754","725149","98756a","a94630","c5b397","904a35","f8efdf","c74b23","403853","764128","9e5527","ded6be","bebaa6","804533","473542","bfb396","654736"]
var page=Image.create(1792,CLOAK.size()*104,false,Image.FORMAT_RGBA8)
var origin=Vector2i.ZERO

func bar(x,y,w,h,c):
	var rect=Rect2i(roundi(x),roundi(y),w,h).intersection(Rect2i(0,0,128,104))
	if rect.has_area():
		rect.position+=origin
		page.fill_rect(rect,c)

func line(x,y,u,v,c,width=1):
	var n=ceili(maxf(absf(u-x),absf(v-y)))
	for j in n+1:
		var t=float(j)/maxi(1,n)
		bar(lerpf(x,u,t)-width/2,lerpf(y,v,t)-width/2,width,width,c)

func oval(x,y,w,h,c):
	for j in range(-h,h+1):
		var r=roundi(w*sqrt(1.-float(j*j)/(h*h)))
		bar(x-r,y+j,2*r+1,1,c)

func limb(x,y,u,v,w,c):
	line(x,y,u,v,INK,w+2)
	line(x,y,u,v,c,w)
	line(x,y-1,u,v-1,c.lightened(.21))

func paint(id,f):
	origin=Vector2i(f*128,id*104)
	var cloth=Color(CLOAK[id])
	var hide=Color(COAT[id])
	var dark=hide.darkened(.42)
	var metal=EDGE if id in [3,12,14,22,28] else (Color("363147") if id in [2,8,11,23,24,26] else STEEL)
	var running=f>=1 and f<=8
	var ph=(f-1)*PI*.25
	var y=roundi(66+2*sin(2*ph)) if running else 66
	var lean=[0,-2,2,5,-2,-4][clampi(f-8,0,5)]
	for j in 4:
		var x=[33,68,30,70][j]
		var angle=ph+j*2.1
		var dx=roundi(12*sin(angle)) if running else [-12,-6,3,10][j]
		var z=97-roundi(12*maxf(0.,cos(angle))) if running else 98
		var k=x+dx/2+(-4 if j%2==0 else 4)
		limb(x,y,k,y+16,6,dark)
		limb(k,y+16,x+dx,z-3,3,hide if j>1 else dark)
		bar(x+dx-3,z-2,8,5,INK)
		bar(x+dx-2,z-3,5,2,GOLD)
		bar(x+dx,z,4,1,STEEL)
	for j in 6:
		var h=roundi(y+j+sin(ph)*4)
		line(28,y-5,12,h-7,INK,5)
		line(12,h-7,4,h+9,INK,4)
		line(26,y-5,13,h-7,STEEL)
	for e in [[47,y,28,12],[31,y-2,14,13],[66,y-1,14,14]]:
		oval(e[0],e[1],e[2]+2,e[3]+2,INK)
	for e in [[47,y,28,12],[31,y-2,14,13],[66,y-1,14,14]]:
		oval(e[0],e[1],e[2],e[3],dark)
		oval(e[0],e[1]-3,e[2],e[3]-3,hide)
		oval(e[0],e[1]-7,e[2]-6,2,hide.lightened(.38))
	# Neck, mane, bit and bridle.
	limb(68,y-4,78,y-25,15,hide)
	for j in 8:
		line(76-j,y-29+2*j,62-j,y-22+j*2,INK,4)
		line(75-j,y-29+2*j,63-j,y-23+j*2,STEEL)
	limb(77,y-27,76,y-36,3,hide)
	limb(83,y-27,86,y-36,3,hide)
	limb(80,y-25,96,y-14,10,hide)
	oval(81,y-23,9,8,hide)
	oval(96,y-13,6,5,dark)
	oval(98,y-14,2,1,INK)
	bar(85,y-26,4,3,INK)
	bar(87,y-26,2,1,SUN)
	line(81,y-31,76,y-15,HIDE,3)
	line(80,y-30,75,y-15,GOLD)
	line(92,y-22,87,y-11,HIDE,4)
	line(91,y-22,86,y-11,GOLD)
	oval(90,y-10,3,3,INK)
	oval(90,y-10,2,2,GOLD)
	line(90,y-10,68,y-6,HIDE,2)
	line(68,y-6,53,y-20,HIDE,2)
	for j in 9:
		oval(21+j*6,y-3+roundi(3*sin(j*.6)),2,2,GOLD)
	# Saddle cloth and articulated skirts.
	bar(32,y-12,30,22,INK)
	bar(34,y-12,26,20,cloth)
	bar(34,y+5,26,2,GOLD)
	for j in 6:bar(34+j*5,y+9,2,4,GOLD)
	limb(47,y-10,57,y-6,8,metal)
	limb(57,y-6,54,y+6,6,HIDE)
	bar(51,y+6,12,5,INK)
	bar(52,y+10,11,1,GOLD)
	var x=49+lean
	# Wind-driven cloak, gold hem and folds.
	for i in 39:
		var wave=roundi(2*sin(i*.25+ph)+.12*i)
		var top=y-34+i/4+wave
		var h=19+roundi(sin(i*.32)*3)-i/6
		bar(x-i,top,1,h+2,INK)
		bar(x-i,top+1,1,h,cloth.darkened(.32))
		bar(x-i,top+1,1,h/2,cloth)
		bar(x-i,top+2,1,2,cloth.lightened(.24))
		bar(x-i,top+h-2,1,1,GOLD)
	oval(x,y-23,13,15,INK)
	oval(x,y-23,11,13,metal)
	for row in 5:
		for j in 5:
			bar(x-10+j*4,y-28+row*4,4,4,INK)
			bar(x-10+j*4,y-28+row*4,3,3,metal)
			bar(x-10+j*4,y-28+row*4,3,1,GOLD if row==4 else metal.lightened(.55))
	var face=y-44
	oval(x,face,12,12,INK)
	oval(x+3,face+1,9,9,Color("cf794b"))
	bar(x+2,face-3,11,8,Color("ffc17a"))
	bar(x+12,face+2,3,3,Color("ffdf9e"))
	bar(x+6,face+1,4,3,INK)
	line(x+4,face-2,x+11,face,INK,2)
	bar(x+8,face+1,2,1,SUN)
	bar(x+10,face+1,1,3,Color("973c2d"))
	bar(x+3,face+4,5,1,Color("d57447"))
	bar(x+9,face+6,4,1,HIDE)
	if id==10:bar(x+4,face-1,7,5,INK)
	if id not in [3,4,14,15,22,23,28,30]:
		for j in 8:
			line(x+4+j,face+7,x+j-(j%3),face+(17 if id in [2,8,9] else 12)+j%3,EDGE if id==21 else INK,2)
	# Scholar's gauze cap, tied scarf, or crested helmet.
	var scholar=id in [1,4,9,12,14,16,18,20,25,26,27,30]
	var helm=cloth if scholar or id in [2,17] else metal
	oval(x-1,face-6,12,8,INK)
	oval(x-1,face-6,11,7,helm)
	oval(x-3,face-10,6,2,helm.lightened(.4))
	bar(x-12,face-6,26,4,INK)
	bar(x-12,face-6,26,2,GOLD)
	bar(x+7,face-10,3,5,SUN)
	if scholar:
		bar(x-7,face-18,9,7,INK)
		bar(x-8,face-15,13,2,GOLD)
	else:
		for k in 4:
			line(x,face-13,x-9,face-19+k,cloth,3)
			line(x-9,face-19+k,x-24,face-13+k+roundi(2*sin(ph)),cloth.lightened(.15*k),3)
	# Twin pheasant feathers, silk kerchief and western helm.
	if id==23:
		for j in 2:
			for i in 32:
				var t=i/31.
				var px=x+6-i-j*3
				var py=face-11-sin(t*PI)*7+j*4+roundi(sin(ph+t)*t*3)
				bar(px,py-2,2,5,INK)
				bar(px,py-1,2,3,GOLD if i%5==0 else Color("fb3945"))
	elif id==20:
		bar(x-10,face-16,14,9,Color("364964"))
		for i in 20:bar(x-i-7,face-9+roundi(sin(ph+i*.25)*2)+i/6,2,3,EDGE)
	elif id in [22,28]:
		for j in 7:line(x-10,face-7,x-20+j,face-15+j*2,EDGE,2)
	elif id in [25,26,27]:
		bar(x-9,face-19,13,8,INK)
		bar(x-10,face-17,15,2,GOLD)
		bar(x-4,face-19,3,9,cloth)
		oval(x+3,face-6,2,2,Color("42d7b8"))
	oval(x-5,y-29,9,6,INK)
	oval(x-5,y-30,8,4,GOLD)
	oval(x-5,y-29,7,3,metal)
	var hand=Vector2(x+14+lean,y-23-(9 if f==12 else 0))
	limb(x-4,y-27,hand.x,hand.y,5,metal)
	var a=[-.93,-1.03,-.51,-.09,-1.31,-.96][clampi(f-8,0,5)]
	var dir=Vector2.from_angle(a)
	var spear=id in [2,3,7,8,13,17,22,23,24,28,29,31]
	var tip=hand+dir*(49 if spear else 36)
	var tail=hand-dir*(38 if spear else 8)
	limb(tail.x,tail.y,tip.x,tip.y,3,HIDE if spear else EDGE)
	var start=tip-dir*14
	line(start.x,start.y,tip.x,tip.y,SUN,2)
	if id==20:
		for j in 8:
			var ray=dir.rotated((j-3.5)*.166)
			var end=hand+ray*(34-absf(j-3.5))
			line(hand.x,hand.y,end.x,end.y,STEEL,6)
			line(hand.x,hand.y,end.x,end.y,SUN,4)
			line(hand.x,hand.y,end.x,end.y,EDGE)
	elif id==21:
		var prev=hand+dir.orthogonal()*24
		var lower=hand-dir.orthogonal()*24
		line(prev.x,prev.y,lower.x,lower.y,EDGE)
		for j in 25:
			var p=hand+dir.orthogonal()*(24-j*2)+dir*sin(j*PI/24)*11
			line(prev.x,prev.y,p.x,p.y,HIDE,4)
			line(prev.x,prev.y,p.x,p.y,GOLD,2)
			prev=p
	elif id in [23,24]:
		for side in [-1,1]:
			for j in 16:
				var p=start+dir*(j-7)+dir.orthogonal()*side*(3+5*sin(j*.21))
				bar(p.x,p.y,3,3,EDGE)
				bar(p.x,p.y,1,2,GOLD)
	elif id==2:
		for j in 15:
			var p=start+dir*j+dir.orthogonal()*sin(j*.63)*2.7
			bar(p.x,p.y,2,3,EDGE)
	elif spear:
		oval(start.x,start.y,4,3,EDGE)
		line(start.x,start.y,start.x-9,start.y+7,Color("f04128"),3)
	else:
		bar(hand.x+3,hand.y-6,3,12,GOLD)
	oval(hand.x,hand.y,4,4,INK)
	oval(hand.x,hand.y,3,3,GOLD)
	# Rivets, scale plates and the silk sash read at the tracking lens.
	for j in 3:
		line(x-12,y-29+j*2,x-5,y-27+j*2,INK)
		line(x-5,y-27+j*2,x+1,y-29+j*2,INK)
		bar(x-11+j*4,y-28,2,2,SUN)
	for j in 4:
		oval(39+j*3,y+3,1,1,GOLD)
		bar(36+j*4,y+5,2,1,SUN)
		line(26+j*2,y-9,28+j*2,y-8,hide.lightened(.33))
	for j in 6:
		bar(x-12-j*3,y-26+j/2,3,1,cloth.lightened(.35))
	bar(92,y-10,3,1,SUN)
	bar(78,y-20,2,2,GOLD)
	if id in [8,11]:
		for j in 17:
			var w=10-maxi(0,j-10)
			bar(x-5-w,y-28+j,2*w+1,1,GOLD)
			bar(x-4-w,y-28+j,2*w-1,1,cloth.darkened(.44))
		oval(x-5,y-21,4,4,GOLD)
		oval(x-5,y-21,2,2,INK)

func _initialize():
	for id in CLOAK.size():
		if id in [0,6]:continue
		for f in 14:paint(id,f)
	quit(page.save_png("res://skirmish/pixel/captains.png"))
