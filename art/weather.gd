extends RefCounted
# Presentation only. The campaign clock chooses a front, never modifies orders.
const Mix=preload("res://skirmish/sound.gd")
const NAMES=["自动","晴朗","江雾","阵雨"]
var rain=0.
var mist=0.
var clock=0.
var next_call=0.
var last_hour=-1
var hour=8.
var front=1
var close=1.
var tension=false
var haze=GradientTexture2D.new()
var drops=PackedVector3Array()

func _init():
	haze.fill=GradientTexture2D.FILL_RADIAL
	haze.fill_from=Vector2(.5,.5)
	haze.fill_to=Vector2(1.,.5)
	haze.width=128
	haze.height=64
	haze.gradient=Gradient.new()
	haze.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var rng=RandomNumberGenerator.new()
	rng.seed=3191
	for j in 285:
		drops.append(Vector3(rng.randf()*1510.,rng.randf()*943.,rng.randf_range(.55,1.26)))

func update(dt,audio,at,zoom,water,battle=false):
	clock+=dt
	hour=at
	close=1.-smoothstep(27.,158.,zoom)
	tension=battle
	var mode=Mix.weather
	if mode==0:
		mode=front
		if mode==1 and at>=5. and at<7.4:mode=2
	rain=move_toward(rain,float(mode==3),dt*.83)
	mist=move_toward(mist,float(mode==2),dt*.68)
	if not Mix.ambience or audio.frozen:return
	if not battle and int(at)!=last_hour:
		if last_hour>=0 and int(at) in [18,22]:audio.cue("watch",-23)
		last_hour=int(at)
	if clock<next_call:return
	next_call=clock+6.1+fposmod(clock*2.37,7.3)
	if rain>.6:audio.cue("thunder",-23)
	elif not battle and (at<5. or at>=19.):audio.cue("cricket",-34)
	elif not battle and close>.34:
		audio.cue("lark" if at<9 or water else "bazaar",-30)

func draw(u):
	var r=Rect2(0,0,1440,900)
	var t=0. if Mix.reduced else clock
	if mist>.01:
		u.box(r,Color("c9e0df",.072*mist))
		for j in 4:
			var y=135.+117*j+sin(t*.15+2*j)*36
			var x=-290+540*sin(t*.19+j*2.1)
			u.draw_texture_rect(haze,Rect2(x,y-186,2000,372),false,Color("e2e5dc",.145*mist*close))
	if rain>.01:
		u.box(r,Color("19365a",rain*.245))
		u.draw_texture_rect(u.skin,Rect2(0,0,1440,460),false,Color("c6e1e6",rain*.21))
		if not Mix.reduced:
			for j in int(70+215*close):
				var k=drops[j].z
				var y=fposmod(drops[j].y+t*612*k,943.)
				var x=fposmod(drops[j].x-t*122*k,1510.)-24
				u.draw_line(Vector2(x,y),Vector2(x-3*k,y+14*k),Color("cdeafd",rain*.37*k),k)
		return
	if Mix.reduced or close<.2:return
	if hour>18.8 or hour<5.:
		for j in 31:
			var p=Vector2(50+fposmod(j*173,1340)+23*sin(t*.8+j),464+j*11+25*cos(t*.65+j))
			var a=clampf(.35+.54*sin(j*2.+t*1.3),0.,1.)*close
			u.draw_circle(p,6,Color("dff175",a*.21))
			u.draw_rect(Rect2(p,Vector2(2,2)),Color("ffeb85",a))
	elif not tension:
		for j in 6:
			var x=fposmod(t*48,2400)-280-abs(j-3)*36
			var y=170+26*sin(t*.57)+j*12
			var dy=roundf(sin(t*6+j*.4)*4)-2
			u.line(x-8,y+dy,x,y,Color("202231",close*.74),1.9)
			u.line(x,y,x+7,y+dy,Color("202231",close*.74),1.9)
