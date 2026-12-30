extends Control
const INK = Color("101e2c")
const DEEP = Color("0a141e")
const PANEL = Color("203345")
const GOLD = Color("f0cd8b")
const EDGE = Color("947a50")
const PAPER = Color("fff1d9")
const DIM = Color("bac8cb")
const JADE = Color("80dac5")
const RED = Color("b53e30")
var body = SystemFont.new()
var title = SystemFont.new()
var textures = []
var hits = []
var time = 0.0
var pointer = Vector2.ZERO
var tooltip = ""
const Mix=preload("res://skirmish/sound.gd")
var hover_rect=Rect2()
var hover_age=0.
var click_age=1.
var click_rect=Rect2()
var climate=preload("res://art/weather.gd").new()
var clock_ui=0.
var veil=Control.new()
var info=""
var info_until=0.
var skin=GradientTexture2D.new()
var fade_side=GradientTexture2D.new()
var old_screen=""
var reveal=1.

func gradient(tex,vertical):
	tex.width=4 if vertical else 128
	tex.height=128 if vertical else 4
	tex.fill_to=Vector2(0,1) if vertical else Vector2(1,0)
	tex.gradient=Gradient.new()
	tex.gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,0)])

func prepare_skin():
	gradient(skin,true)
	gradient(fade_side,false)
	add_child(veil)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.draw.connect(overlay_feedback)

func skin_step(dt,screen,sfx,visible_hud=true):
	clock_ui+=dt
	click_age+=dt
	hover_age+=dt
	reveal=minf(1.,reveal+dt*4.4)
	if screen!=old_screen:
		if old_screen!="" and screen!="battle" and screen!="running" and screen!="paused":
			sfx.cue("page",-26)
		old_screen=screen
		reveal=0.
		hover_rect=Rect2()
		hover_age=0.
		tooltip=""
	var hit=Rect2()
	if visible_hud:
		for j in range(hits.size()-1,-1,-1):
			if hits[j][0].has_point(pointer):
				hit=hits[j][0]
				break
	if hit!=hover_rect:
		hover_age=0.
		hover_rect=hit
		if hit.has_area() and hit.size.x>=45 and reveal>.75:sfx.cue("tick",-33)
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hit.has_area() else Control.CURSOR_ARROW
	veil.visible=visible_hud
	veil.queue_redraw()

func press(r,sfx):
	click_age=0.
	click_rect=r
	sfx.cue("seal",-21)

func setting(key,sfx):
	match key:
		KEY_F6:
			Mix.weather=(Mix.weather+1)%4
			info="天气   "+climate.NAMES[Mix.weather]
		KEY_F8:
			if not Mix.enabled:
				Mix.soft=false
				sfx.toggle()
			elif not Mix.soft:Mix.soft=true
			else:sfx.toggle()
			info="声音   "+volume_text()
		KEY_F9:
			Mix.reduced=not Mix.reduced
			info="装饰动效   "+("简化" if Mix.reduced else "完整")
		KEY_F10:
			Mix.cinema=not Mix.cinema
			info="镜头效果   "+("开启" if Mix.cinema else "关闭")
		KEY_F7:
			Mix.ambience=not Mix.ambience
			if not Mix.ambience:get_tree().call_group("jingzhou_mix","stop_environment")
			info="环境音   "+("开启" if Mix.ambience else "关闭")
		_:return false
	sfx.cue("seal")
	if Mix.save_options()!=OK:info="偏好仅在本次游戏生效"
	info_until=clock_ui+1.35
	return true

func volume_text():
	return "静音" if not Mix.enabled else ("轻声" if Mix.soft else "标准")

func overlay_feedback():
	seal_feedback()
	if not Mix.reduced and click_age<.19 and click_rect.has_area() and reveal>.8:
		var f=click_age/.19
		veil.draw_rect(click_rect.grow(f*4),Color(GOLD,(1.-f)*.86),false,2)
	if clock_ui<info_until:
		veil.draw_rect(Rect2(560,85,320,42),Color(DEEP,.96))
		veil.draw_string(body,Vector2(560,113),info,HORIZONTAL_ALIGNMENT_CENTER,320,18,GOLD)
	elif tooltip and hover_age>.52 and hover_rect.has_area() and hover_rect.has_point(pointer):
		var w=body.get_string_size(tooltip,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+28
		var p=Vector2(clampf(pointer.x+15,8,1432-w),pointer.y+26 if pointer.y<817 else pointer.y-51)
		veil.draw_rect(Rect2(p,Vector2(w,38)),Color(DEEP,.98))
		veil.draw_rect(Rect2(p,Vector2(w,38)),EDGE,false,1)
		veil.draw_string(body,p+Vector2(14,25),tooltip,HORIZONTAL_ALIGNMENT_LEFT,-1,16,PAPER)

func gild(r,c=GOLD,span=14):
	for a in [-1,1]:
		for b in [-1,1]:
			var p=r.get_center()+r.size*.5*Vector2(a,b)
			draw_line(p,p-Vector2(span*a,0),c,2)
			draw_line(p,p-Vector2(0,span*b),c,2)
			diamond(p.x-4*a,p.y-4*b,2.3,c)


func setup_fonts():
	prepare_skin()
	var bundled=preload("res://art/typeface.gd").embedded()
	if bundled:
		body=bundled
		title=FontVariation.new()
		title.base_font=body
		title.variation_embolden=.45
		return
	body.font_names=PackedStringArray(["PingFang SC","Heiti SC","Microsoft YaHei","Noto Sans CJK SC"])
	title.font_names=PackedStringArray(["Songti SC","STSong","SimSun","Noto Serif CJK SC"])
	title.font_weight=800
	body.font_weight=500
	title.fallbacks=[body]

func load_portraits():
	for key in ["portraits","portraits2","portraits3"]:
		var img=Image.load_from_file("res://art/"+key+".png")
		img.generate_mipmaps()
		textures.append(ImageTexture.create_from_image(img))

func box(r,col,stroke=null,w=1.0):
	draw_rect(r,col)
	if stroke!=null:
		draw_rect(r,stroke,false,w)

func line(x,y,xx,yy,color=EDGE,w=1.0):
	draw_line(Vector2(x,y),Vector2(xx,yy),color,w,true)

func txt(s,x,y,size=19,col=PAPER,align=0,font=body):
	var value = str(s)
	var width = font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var p = Vector2(roundf(x-width*align*0.5),roundf(y+(font.get_ascent(size)-font.get_descent(size))*0.5))
	draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)

func label(s,x,y,size=24,col=GOLD,align=0):
	txt(s,x,y,size,col,align,title)

func poly(points,col):
	draw_colored_polygon(PackedVector2Array(points),col)

func diamond(x,y,r=5,col=GOLD):
	poly([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)],col)

func rule(x,y,w):
	line(x,y,x+w,y,Color(EDGE,0.7))
	diamond(x+w/2,y,4)

func frame(r):
	box(Rect2(r.position+Vector2(0,8),r.size).grow(6),Color(DEEP,.45))
	box(r,INK,EDGE,2)
	draw_texture_rect(skin,Rect2(r.position,Vector2(r.size.x, minf(183.,r.size.y))),false,Color("263f50"))
	box(r.grow(-6),Color.TRANSPARENT,Color(EDGE,0.56))
	gild(r.grow(-2),GOLD,36)
	if r.size.x>180 and r.size.y>100:fret(r.grow(-7),.45)
	for side in [-1,1]:
		var p=r.get_center()+Vector2(side*(r.size.x*.5-6),0)
		diamond(p.x,p.y,6,EDGE)
		diamond(p.x,p.y,3,GOLD)
	for x in [r.position.x+7,r.end.x-7]:
		for y in [r.position.y+7,r.end.y-7]:
			diamond(x,y,5)

func bind_hit(r,fn,tip=""):
	hits.append([r,fn,tip])
	if r.has_point(pointer):
		tooltip=tip

func btn(r,name,fn,style=0,enabled=true,tip="",size=19):
	var bg = [PANEL,RED,Color("1b544e"),DEEP][style]
	var fg = [GOLD,PAPER,PAPER,DIM][style]
	var edge = [EDGE,Color("efac6f"),Color("679e8e"),Color("50615d")][style]
	if enabled:
		bind_hit(r,fn,tip)
		if r.has_point(pointer):
			bg=bg.lightened(.14)
			edge=GOLD
	else:
		bg=Color("1c292a")
		edge=Color("3c4b46")
		fg=Color("829089")
		if tip!="" and r.has_point(pointer):
			tooltip=tip
	var lit=enabled and r.has_point(pointer)
	var down=lit and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	box(r,bg.darkened(.14 if not down else .28),edge)
	if enabled:
		draw_texture_rect(skin,r.grow(-1),false,Color(bg.lightened(.055),.87))
		line(r.position.x+2,r.position.y+1,r.end.x-2,r.position.y+1,Color(fg,.23))
		if style==1:
			box(r.grow(-4),Color.TRANSPARENT,Color(GOLD,.43))
		if lit:
			var a=1. if Mix.reduced else smoothstep(0.,.14,hover_age)
			gild(r,GOLD,6+7*a)
			line(r.get_center().x-r.size.x*.44*a,r.end.y-1,r.get_center().x+r.size.x*.44*a,r.end.y-1,GOLD,2)
	var p = r.get_center()
	var fs=size
	while fs>12 and body.get_string_size(str(name),HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>r.size.x-8:fs-=1
	txt(name,p.x,p.y+int(down),fs,PAPER if lit else fg,1)

func portrait(i,x,y,size):
	var texture=textures[i/12]
	var cell=texture.get_size()/Vector2(4,3)
	var source=Rect2(Vector2(i%4,(i%12)/4)*cell,cell)
	var r=Rect2(x,y,size,size)
	draw_texture_rect_region(texture,r,source.grow(-5))
	box(r,Color.TRANSPARENT,EDGE,2)
	if size>=64:
		gild(r,GOLD,minf(22,size*.12))
		if size>90:fret(r,.84)

func stage_image(tex):
	var r=Rect2(0,0,1440,900)
	box(r,DEEP)
	draw_texture_rect(tex,r,false,Color(1,1,1,1. if Mix.reduced else smoothstep(0.,.22,clock_ui)))

func battle_trim():
	box(Rect2(0,0,1440,111),Color(INK,.984))
	draw_texture_rect(skin,Rect2(0,0,1440,110),false,Color(PANEL,.86))
	line(0,110,1440,110,GOLD,2)
	waves(Rect2(0,0,1440,28))
	for x in [580,860]:
		line(x,21,x,90,EDGE)
		diamond(x,55,4,GOLD)

func strength_bar(x,left,current,total,dye):
	var w=clampf(429.*current/maxi(1,total),0.,429.)
	box(Rect2(x,59,429,9),DEEP)
	var origin=x if left else x+429-w
	box(Rect2(origin,59,w,9),dye.lightened(.29))
	box(Rect2(origin,59,w,2),Color(PAPER,.42))
	for k in range(1,10):line(x+42.9*k,59,x+42.9*k,68,Color(DEEP,.65))

# Bronze return pattern along the corners; scales independently of panel width.
func fret(r,alpha=.62):
	for x in [-1,1]:
		for y in [-1,1]:
			var steps=PackedVector2Array()
			var corner=r.get_center()+Vector2(r.size.x*x,r.size.y*y)*.5
			for p in [Vector2(28,4),Vector2(13,4),Vector2(13,13),Vector2(4,13),Vector2(4,4),Vector2(9,4),Vector2(9,9),Vector2(4,9),Vector2(4,27)]:
				steps.append(corner-p*Vector2(x,y))
			draw_polyline(steps,Color(GOLD,alpha),1.6)

func waves(r,a=.08):
	for j in int(r.size.x/44.):
		for k in 3:
			draw_arc(r.position+Vector2(22+j*44,22),19-k*5,PI,TAU,14,Color(GOLD,a),1.4,true)

const MARKS=[
	[0x38,0x10,0x38,0x7c,0x1ff,0x44,0x54,0x54,0xff],
	[0x10,0x38,0x38,0x10,0x7c,0xd6,0x155,0x54,0x44],
	[0x101,0x82,0x44,0x28,0x10,0x28,0xee,0x82,0x101],
	[0x10,0x28,0x54,0x10,0x38,0x7c,0x10,0x10,0x38],
	[0x10,0x38,0x1ff,0x111,0x111,0x92,0x44,0x28,0x10],
	[0x100,0x180,0x1c0,0xe0,0x70,0x3a,0x1c,0xe,0x11]]
func order_icon(p,id,c):
	for y in 9:
		for x in 9:
			if MARKS[id][y]&(1<<x):box(Rect2(p+Vector2(x,y)*2,Vector2(2,2)),c)

var issued_at=-10.
func issue_seal(sfx):
	issued_at=clock_ui
	sfx.cue("order",-17)

func seal_feedback():
	var age=clock_ui-issued_at
	if age>=.88:return
	var opacity=1.-smoothstep(.59,.88,age)
	var k=1. if Mix.reduced else 1.55-.55*smoothstep(0.,.14,age)
	veil.draw_set_transform(Vector2(720,193),-.12,Vector2.ONE*k)
	var r=Rect2(-38,-38,76,76)
	veil.draw_rect(r,Color(RED,opacity))
	veil.draw_rect(r.grow(-4),Color(PAPER,opacity),false,2.5)
	for j in 2:
		veil.draw_string(title,Vector2(-30,-3+j*29),["军令","已发"][j],HORIZONTAL_ALIGNMENT_CENTER,60,26,Color(PAPER,opacity))
	veil.draw_set_transform(Vector2.ZERO)

func scroll(r):
	frame(r)
	# Twin rollers travel outwards over the paper. The action buttons remain
	# live at their final positions for keyboard and rapid dismissal.
	var travel=1. if Mix.reduced else smoothstep(0.,1.,reveal)
	for s in [-1,1]:
		var x=r.get_center().x+s*(r.size.x*.5-3)*travel
		if travel<1.:
			var outside=r.size.x*.5*(1.-travel)
			box(Rect2(x if s>0 else x-outside,r.position.y,outside,r.size.y),Color(INK,1.-travel))
		box(Rect2(x-10,r.position.y-8,20,r.size.y+16),Color("573a2b"),GOLD)
		box(Rect2(x-6,r.position.y-8,7,r.size.y+16),Color("bb7747"))
		for y in [r.position.y,r.end.y]:
			box(Rect2(x-13,y-9,26,18),EDGE,GOLD)
			diamond(x,y,6,INK)
	waves(Rect2(r.position+Vector2(16,4),r.size-Vector2(32,8)),.22)
