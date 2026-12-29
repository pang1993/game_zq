extends Node3D

const Geo=preload("res://skirmish/armour.gd")
const WOOD=Color("582e26")
const LIP=Color("f1b85a")
var festoons=[]
var shades=[]
var lights=[]
var bulbs=Geo.new()
var motion=preload("res://skirmish/sound.gd")

func setup(quay):
	quay.add_child(self)
	var g=Geo.new()
	var mat=quay.region.masonry
	# Suspended silk lanterns follow the sag of the rope. The two spans leave
	# the opening of the gate clear for horsemen.
	for side in [-1,1]:
		var a=Vector3(side*.87,2.79,4.61)
		var b=Vector3(side*5.16,2.48,5.87)
		g.link(b-Vector3.UP*1.66,b+Vector3.UP*.13,.036,.031,WOOD)
		g.crown(b+Vector3.UP*.12,.06,.115,LIP)
		var last=a
		for i in range(1,19):
			var t=i/18.
			var p=a.lerp(b,t)-Vector3.UP*.24*sin(t*PI)
			g.link(last,p,.009,.009,WOOD,5)
			last=p
			if i%3!=1:continue
			var lamp=Geo.new()
			lamp.link(Vector3.ZERO,Vector3.DOWN*.36,.009,.009,LIP,6)
			for j in 6:
				var upper=Vector3.DOWN*(.048+j*.035)
				var r=.068+.048*sin(PI*j/6.)
				var rr=.068+.048*sin(PI*(j+1)/6.)
				lamp.link(upper,upper+Vector3.DOWN*.035,r,rr,Color("c52f1bdf") if j in [0,5] else Color("f35221df"),10)
			for y in [-.044,-.257]:
				lamp.link(Vector3.UP*y,Vector3.UP*(y-.026),.085,.082,LIP,10)
			lamp.link(Vector3.DOWN*.34,Vector3.DOWN*.43,.014,.027,Color("de4220"))
			var node=lamp.build(self,mat)
			node.position=p
			festoons.append(node)
	for j in 3:
		var p=Vector3(1.61+j*1.281,1.58,5.39)
		g.box(p,Vector3(.39,.168,.034),LIP)
		g.box(p+Vector3.BACK*.018,Vector3(.368,.15,.012),Color("362322"))
		var board=Label3D.new()
		board.font_size=88
		board.pixel_size=.00142
		board.text=["米 粮","绸 缎","茶 肆"][j]
		board.modulate=Color("ffe997")
		board.position=p+Vector3.BACK*.035
		board.outline_size=2
		board.visibility_range_end=24
		add_child(board)
	for j in 2:
		var p=Vector3(-4.36+j*1.55,quay.DECK,4.45)
		g.link(p,p+Vector3.UP*1.32,.026,.019,WOOD)
		for k in 16:
			var a=Vector3.RIGHT.rotated(Vector3.UP,k*TAU/16.)
			var b=Vector3.RIGHT.rotated(Vector3.UP,(k+1)*TAU/16.)
			var apex=p+Vector3.UP*1.28
			var rim=p+Vector3.UP*1.02
			var tint=[Color("983328"),Color("267276")][j]
			g.tri(apex,rim+a*.77,rim+b*.77,tint if k%4 else Color("e5b36c"))
			g.link(apex,rim+a*.77,.008,.012,LIP,4)
			g.quad(rim+a*.77,rim+b*.77,rim+b*.77-Vector3.UP*.061,rim+a*.77-Vector3.UP*.061,tint.darkened(.21))
		g.crown(p+Vector3.UP*1.28,.052,.107,LIP)
	var rng=RandomNumberGenerator.new()
	rng.seed=714
	for x in [-5.48,5.77]:
		var base=Vector3(x,quay.ground(x,4.41),4.41)
		var fork=base+Vector3(-.15,1.51,0)
		g.link(base-Vector3.UP*.28,fork,.154,.09,WOOD)
		for j in 9:
			var p=fork+Vector3.RIGHT.rotated(Vector3.UP,2.4*j)*(.41+.074*j)+Vector3.UP*rng.randf_range(.45,1.32)
			g.link(fork,p,.068,.033,WOOD)
			for k in 17:
				var spot=p+Vector3(rng.randf_range(-.47,.47),rng.randf_range(-.26,.3),rng.randf_range(-.5,.5))
				var tint=[Color("87333b"),Color("cb6261"),Color("ed8980"),Color("ffbc92")][clampi(int(2.2+(spot.y-p.y)*6.),0,3)]
				var span=rng.randf_range(.16,.36)
				g.oval(spot,Vector3(span,.64*span,span),tint,7,4)
				for k2 in 5:
					var offset=Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*span*.74
					var flower=spot+offset+Vector3.UP*(.35*span)
					g.oval(flower,Vector3(.061,.042,.067),tint.lightened(rng.randf_range(.03,.52)),5,2)
	g.build(self,mat).visibility_range_end=49

func animate(t):
	for j in festoons.size():
		festoons[j].rotation.z=0. if motion.reduced else .115*sin(t*1.7+j*.69)+.038*sin(t*3.+j*.31)
