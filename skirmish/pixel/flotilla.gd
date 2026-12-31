extends RefCounted

# Right-facing 96 x 72 sprites. The water line is row 62. Foreground
# gunwales hide the crew's feet, and oars use four discrete rowing frames.
const INK=Color("201927")
const DARK=Color("412534")
const TIMBER=Color("814335")
const PLANK=Color("b96438")
const SUN=Color("e99849")
const GOLD=Color("ffce69")
const RIM=Color("fff1aa")
const SLATE=Color("334357")
const TILE=Color("577081")
const TEAMS=[
	[Color("123e42"),Color("14715b"),Color("32ad72")],
	[Color("701e31"),Color("be332b"),Color("fa6540")],
	[Color("1c2753"),Color("24519a"),Color("429fc8")]
]
const PX=.055
var sheets={}
var ink:Image
var dye:Array

func rect(x,y,w,h,c):
	ink.fill_rect(Rect2i(x,y,w,h),c)

func stroke(x,y,u,v,c):
	var n=maxi(absi(u-x),absi(v-y))
	for i in n+1:
		var f=float(i)/maxi(1,n)
		ink.set_pixel(roundi(lerpf(x,u,f)),roundi(lerpf(y,v,f)),c)

func pennant(x,y,n,frame):
	rect(x-1,y,3,49-y,DARK)
	rect(x,y,1,47-y,SUN)
	rect(x-1,y,3,3,GOLD)
	rect(x,y-1,1,2,RIM)
	for i in range(1,n):
		var top=y+3+roundi(sin(i*.31+frame*PI*.5)*1.25)
		var cut=maxi(i-n+5,0)
		rect(x-i,top,1,10,INK)
		rect(x-i,top+1,1,8,SUN)
		rect(x-i,top+2,1,6,dye[2 if i<6 else 1])
		if cut:rect(x-i,top+5-cut,1,cut*2,Color.TRANSPARENT)
		if absi(i-9)<3:rect(x-i,top+3+absi(i-9),1,5-2*absi(i-9),RIM)

func sail(x,y,w,h):
	# Bamboo battens, stitched linen and a two-tone silk stripe.
	for j in h:
		var t=float(j)/h
		var left=x-w/2-roundi(3*t)
		var span=w+roundi(5*t+4*sin(PI*t))
		rect(left-1,y+j,span+2,1,INK)
		if j==0 or j==h-1:continue
		var band=j%5
		var cloth=[TIMBER,Color("ce8548"),Color("f9cf89"),RIM,Color("ffe8ad")][band]
		var stripe=j in [2,3,4] or j>=h-4
		if stripe:cloth=dye[1] if band!=4 else dye[2]
		rect(left,y+j,span,1,cloth)
		rect(left,y+j,3,1,dye[0] if stripe else Color("bb7440"))
		rect(left+span-3,y+j,2,1,dye[0] if stripe else SUN)
		if not band:rect(left-2,y+j,span+4,1,DARK)
	# Brass ring and the fleet colours at the centre of the sail.
	var mid=y+h/2
	for j in range(-5,6):
		var r=5-absi(j)
		rect(x-r,mid+j,2*r+1,1,dye[0])
		if r:rect(x-r+1,mid+j,2*r-1,1,dye[1])
		if r>2:rect(x-r+3,mid+j,2*r-5,1,GOLD)

func tower(x,y,w):
	rect(x,y,w,9,INK)
	rect(x+1,y+2,w-2,6,TIMBER)
	for i in range(x+2,x+w-2,5):
		rect(i,y+2,4,5,DARK)
		rect(i,y+3,3,3,SUN)
		rect(i,y+3,1,3,RIM)
		rect(i+3,y+2,1,6,PLANK)
	rect(x-2,y+8,w+4,2,DARK)
	rect(x-2,y+8,w+3,1,GOLD)
	for j in 6:
		var r=j*2
		rect(x+6-r,y+j-5,w-12+r*2,2,INK)
		rect(x+7-r,y+j-5,w-14+r*2,1,TILE if j%2 else SLATE)
		for i in range(x+8-r,x+w-6+r,4):rect(i,y+j-5,1,1,Color("879a91"))
	rect(x+4,y-6,w-8,1,GOLD)
	for edge in [x-4,x+w+2]:
		rect(edge,y-2,2,3,INK)
		rect(edge,y-2,2,1,GOLD)
	rect(x-3,y+1,w+6,1,SUN)

func hold(x,y):
	rect(x,y,10,8,INK)
	rect(x+1,y+1,8,6,PLANK)
	rect(x+1,y+1,8,2,GOLD)
	rect(x+2,y+3,6,2,SUN)
	for i in [2,7]:rect(x+i,y+1,1,6,TIMBER)

func aft(kind,frame):
	rect(10,44,69,9,DARK)
	rect(12,45,65,6,PLANK)
	for i in range(15,77,4):rect(i,45,1,6,TIMBER)
	var mast=[33,36,40,28,30][kind]
	var y=[9,3,2,14,8][kind]
	for end in [10,70]:stroke(mast,y+8,end,45,DARK)
	pennant(mast,y,23,frame)
	if kind!=3:sail(mast,y+13,[20,24,22,0,24][kind],48-y-13)
	if kind==2:
		tower(10,29,19)
		tower(7,39,26)
		pennant(20,10,18,frame)
	elif kind==1:tower(10,38,20)
	elif kind==4:
		for i in 4:hold(9+i*10,42)
		for i in 3:hold(14+i*10,35)
	elif kind==3:
		for i in 3:hold(9+i*10,41)
		stroke(9,42,15,34,INK)
		rect(15,34,19,9,Color("bd743e"))
		for i in range(15,35,4):rect(i,34,2,9,GOLD)
	else:
		for i in 3:
			stroke(11+i*5,44,5+i*5,32,INK)
			rect(4+i*5,30,2,4,GOLD)
			rect(11+i*5,38,4,7,dye[1])
	rect(79,39,5,12,DARK)
	rect(80,39,2,9,GOLD)
	if kind==0:
		for j in 6:rect(80,52+j,16-j*2,1,[INK,TILE,RIM,SUN,TIMBER,INK][j])

func rail(kind,frame):
	var depth=[11,14,15,10,13][kind]
	for x in range(5,90):
		var bow=maxi(0,x-70)
		var stern=maxi(0,17-x)
		var y=62-depth-bow*bow/35-stern*stern/35
		var bottom=62-bow*bow/22-stern*stern/12
		rect(x,y,1,bottom-y+1,INK)
		for j in range(1,bottom-y):
			var c=[RIM,SUN,DARK,dye[2],dye[1],dye[1],dye[0],GOLD,TIMBER,PLANK,TIMBER,DARK,PLANK,TIMBER][j-1]
			if j in [4,5] and x%7==0:c=GOLD
			if j>=9 and (x+j*6)%14==0:c=DARK
			rect(x,y+j,1,1,c)
		if x%7==3 and x<79:
			rect(x-1,y-3,3,5,INK)
			rect(x,y-3,1,4,GOLD)
	for x in range(16,74,8):
		var tip=x+[-8,-5,-1,-5][frame]
		var y=[65,67,65,63][frame]
		for dx in [-1,0,1]:stroke(x+dx,56,tip+dx,y,DARK)
		stroke(x,56,tip,y,SUN)
		rect(x-1,55,3,2,GOLD)
		rect(tip-2,y,5,1,Color("c1e4cf"))
		rect(tip-4,y+1,3,1,Color("6daea9"))
	for x in [10,80]:
		rect(x-2,48,5,6,INK)
		rect(x-1,49,3,4,SUN)
		rect(x,49,1,3,RIM)
	if kind==0:
		rect(83,45,5,4,DARK)
		rect(84,45,3,2,GOLD)
		rect(85,46,1,1,INK)

func texture(kind,faction,front,damage=0):
	var key=Vector3i(kind,faction,int(front)+damage*2)
	if sheets.has(key):return sheets[key]
	var tint=preload("res://jingzhou/realms.gd").COLOR[faction]
	dye=TEAMS[faction] if faction<TEAMS.size() else [tint.darkened(.45),tint,tint.lightened(.32)]
	var atlas=Image.create(384,72,false,Image.FORMAT_RGBA8)
	for frame in 4:
		ink=Image.create(96,72,false,Image.FORMAT_RGBA8)
		if front:rail(kind,frame)
		else:aft(kind,frame)
		if damage:
			if front:
				for k in damage*3:
					var x=19+k*11
					stroke(x,51,x-4,55,INK)
					stroke(x-4,55,x,59,DARK)
					rect(x-3,53,2,2,Color("e67938"))
			else:
				for k in damage*3:
					var x=25+(k*17)%30
					var y=19+(k*7)%19
					for dy in range(-3,4):
						var w=4-absi(dy)
						rect(x-w,y+dy,w*2,1,Color.TRANSPARENT)
				if damage==2:
					for y in 15:rect(0,y,79+(y%4),1,Color.TRANSPARENT)
		atlas.blit_rect(ink,Rect2i(0,0,96,72),Vector2i(frame*96,0))
	sheets[key]=ImageTexture.create_from_image(atlas)
	return sheets[key]

func layer(actor,kind,faction,side,front):
	var sprite=Sprite3D.new()
	sprite.texture=texture(kind,faction,front)
	sprite.hframes=4
	sprite.pixel_size=PX
	sprite.flip_h=side==1
	sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.position=Vector3(0,26*PX,.39 if front else 0.)
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	actor.add_child(sprite)
