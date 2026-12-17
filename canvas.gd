extends Control
const INK = Color("101f22")
const DEEP = Color("0c181a")
const PANEL = Color("1c3031")
const GOLD = Color("e8c78b")
const EDGE = Color("907750")
const PAPER = Color("fff1d7")
const DIM = Color("b2bcb0")
const JADE = Color("86d7ae")
const RED = Color("bc4831")
var body = SystemFont.new()
var title = SystemFont.new()
var textures = []
var hits = []
var time = 0.0
var pointer = Vector2.ZERO
var tooltip = ""

func setup_fonts():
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
	box(r,INK,EDGE,2)
	box(r.grow(-6),Color.TRANSPARENT,Color(EDGE,0.6))
	for x in [r.position.x+7,r.end.x-7]:
		for y in [r.position.y+7,r.end.y-7]:
			diamond(x,y,5)

func bind_hit(r,fn,tip=""):
	hits.append([r,fn,tip])
	if r.has_point(pointer):
		tooltip=tip

func btn(r,name,fn,style=0,enabled=true,tip="",size=19):
	var bg = [PANEL,RED,Color("285443"),DEEP][style]
	var fg = [GOLD,PAPER,PAPER,DIM][style]
	var edge = [EDGE,Color("efac6f"),Color("7ba689"),Color("50615d")][style]
	if enabled:
		bind_hit(r,fn,tip)
		if r.has_point(pointer):
			bg=bg.lightened(0.12)
			edge=GOLD
	else:
		bg=Color("1c292a")
		edge=Color("3c4b46")
		fg=Color("829089")
		if tip!="" and r.has_point(pointer):
			tooltip=tip
	box(r,bg,edge)
	if style==1 and enabled:
		box(r.grow(-4),Color.TRANSPARENT,Color(GOLD,0.45))
	var p = r.get_center()
	txt(name,p.x,p.y,size,fg,1)

func portrait(i,x,y,size):
	var texture=textures[i/12]
	var cell=texture.get_size()/Vector2(4,3)
	var source=Rect2(Vector2(i%4,(i%12)/4)*cell,cell)
	var r=Rect2(x,y,size,size)
	draw_texture_rect_region(texture,r,source.grow(-5))
	box(r,Color.TRANSPARENT,EDGE,2)
