extends Node3D
const Art=preload("res://skirmish/armour.gd")
const Guan=preload("res://skirmish/guanyu.gd")
const War=preload("res://jingzhou/war.gd")
const WEAPONS=["偃月刀","长剑","蛇矛","银枪","佩剑","铁鞭","长矛","长刀","重枪","长剑","长刀","铁戟","佩剑","长矛","佩剑","长刀","佩剑","长矛","佩剑","长刀"]
const HIDE=Color("341d16")
const GOLD=Color("e4ad51")
const STEEL=Color("bdcbd1")
const DARK=Color("1b1918")
var officer
var dye
var coat
var trunk=Node3D.new()
var seat=Node3D.new()
var hoofs=[]
var neck
var reins=[]
const BIT=Vector3(0.168,0.548,0.946)
const HAND=Vector3(0.293,1.135,0.453)
const HIP=Vector3(0,0.78,0)
var tail
var weapon
var shoulder=Node3D.new()
var forearm=Node3D.new()
var cloth
var staff
var flag
var flank=1
var last_time=-1.0
var escort=-1
var regrouping=false
var sprite
const STRIDE_LENGTH=2.18
var stride=0.0

func setup(h,side,player_side):
	officer=h
	flank=1 if player_side else -1
	dye=War.COLOR[side].lightened(0.03)
	if h==0:
		dye=Color("205637")
	coat=[Color("663c28"),Color("614333"),Color("292428"),Color("d8d6ca"),Color("795238"),Color("9b652e")][h%6]
	add_child(trunk)
	trunk.add_child(seat)
	build_horse()
	build_rider()
	wartag()

func build_horse():
	var g=Art.new()
	g.fine=true
	var boot=coat.darkened(0.38)
	g.oval(Vector3(0,1.222,-0.049),Vector3(0.401,0.437,1.019),coat,16,10)
	g.oval(Vector3(0,1.238,0.505),Vector3(0.417,0.51,0.532),coat,14,10)
	g.oval(Vector3(0,1.299,-0.676),Vector3(0.43,0.483,0.529),coat,14,10)
	# A saddle blanket, leather saddle, breast band and gilt fittings.
	g.oval(Vector3(0,1.523,-0.132),Vector3(0.464,0.224,0.617),dye,14,8)
	g.oval(Vector3(0,1.655,-0.134),Vector3(0.355,0.16,0.506),HIDE,12,7)
	for s in [-1,1]:
		var x=s*0.408
		# A rounded saddle cloth, braided border and a harness that follows
		# the breast rather than passing through the barrel at a tangent.
		g.oval(Vector3(x,1.358,-0.144),Vector3(0.035,0.289,0.556),dye.darkened(0.18),12,6)
		for i in 15:
			var a=PI*i/15
			var b=PI*(i+1)/15
			var point=Vector3(1.032*x,1.351-0.255*sin(a),-0.144+0.525*cos(a))
			var next=Vector3(1.032*x,1.351-0.255*sin(b),-0.144+0.525*cos(b))
			g.link(point,next,0.014,0.014,GOLD,5)
			if i%2:
				g.link(point,point+Vector3(0.021*s,-0.1,-0.03),0.012,0.023,dye.lightened(0.16),5)
		g.link(Vector3(s*0.314,1.595,0.084),Vector3(s*0.42,1.302,0.52),0.052,0.056,HIDE)
		for i in 13:
			var a=PI*0.5*i/13
			var b=PI*0.5*(i+1)/13
			var point=Vector3(s*0.422*cos(a),1.302-0.081*sin(a),0.52+0.53*sin(a))
			var next=Vector3(s*0.422*cos(b),1.302-0.081*sin(b),0.52+0.53*sin(b))
			g.link(point,next,0.064,0.064,HIDE,7,0.64)
			g.link(point+Vector3.UP*0.046,next+Vector3.UP*0.046,0.012,0.012,Art.CORD,5)
			if i%4==2:
				g.oval(point,Vector3.ONE*0.063,GOLD,6,3)
			if i%4==0:
				g.link(point,point+Vector3(0,-0.121,-0.01),0.018,0.028,dye.darkened(0.18),5)
		# Raised gaskin and shoulder muscles merge into the moving upper leg.
		g.oval(Vector3(s*0.226,1.083,0.546),Vector3(0.167,0.284,0.287),coat,9,6,0.21)
		g.oval(Vector3(s*0.245,1.139,-0.718),Vector3(0.172,0.332,0.357),coat,9,6,-0.27)
	for j in 3:
		g.oval(Vector3(0,1.221,1.099+j*0.017),Vector3(0.118-0.032*j,0.122-0.029*j,0.032),[GOLD,HIDE,GOLD][j])
	g.build(trunk)
	var face=Guan.new() if officer==0 else Art.new()
	face.fine=true
	if officer==0:
		face.charger(coat)
	else:
		face.link(Vector3.ZERO,Vector3(0,0.854,0.446),0.353,0.185,coat,12,1.21)
		face.oval(Vector3(0,0.845,0.53),Vector3(0.208,0.29,0.261),coat,12,8,0.33)
		face.link(Vector3(0,0.879,0.566),Vector3(0,0.512,1.0),0.198,0.132,coat,10)
		face.oval(Vector3(0,0.517,0.995),Vector3(0.141,0.138,0.154),boot,10,7)
		face.link(Vector3(0,0.542,0.957),Vector3(0,0.593,0.901),0.169,0.168,HIDE,10)
		for j in 25:
			var a=Vector3(0,0.325+j*0.032,0.143+j*0.017)
			var mid=a+Vector3(-0.048,-0.042,-0.26)
			var end=a+Vector3(-0.156-0.036*cos(j*3.7),-0.25-0.068*sin(j*1.5),-0.348)
			var tint=DARK.lightened(0.033+0.031*sin(1.6*j))
			face.link(a,mid,0.067,0.053,tint,5)
			face.link(mid,end,0.053,0.002,tint,5)
	for s in [-1,1]:
		face.link(Vector3(0.108*s,1.019,0.454),Vector3(s*0.148,1.292,0.539),0.08,0.009,coat,7)
		face.link(Vector3(0.108*s,1.086,0.538),Vector3(s*0.144,1.274,0.552),0.038,0.004,boot,6)
		face.oval(Vector3(s*0.159,0.883,0.683),Vector3(0.043,0.039,0.064),boot,8,4,0.64)
		face.oval(Vector3(s*0.193,0.884,0.692),Vector3(0.023,0.023,0.038),Color("140f0b"),8,5,0.45)
		face.oval(Vector3(s*0.215,0.89,0.698),Vector3.ONE*0.006,Color.WHITE,5,3)
		face.oval(Vector3(s*0.112,0.519,1.066),Vector3(0.019,0.033,0.034),DARK,7,4,0.54)
		face.link(Vector3(s*0.129,0.473,0.986),Vector3(s*0.046,0.437,1.123),0.009,0.012,DARK,5)
		var bit=Vector3(s*BIT.x,BIT.y,BIT.z)
		var brow=Vector3(s*0.19,1.023,0.472)
		# The cheek straps sit outside the jaw and move with the horse's head.
		var cheek=Vector3(s*0.228,0.797,0.524)
		var clasp=Vector3(s*0.207,0.71,0.819)
		face.link(brow,cheek,0.036,0.035,HIDE)
		face.link(cheek,clasp,0.033,0.035,HIDE)
		face.link(clasp,bit,0.035,0.035,HIDE)
		face.link(cheek,Vector3(s*0.296,0.537,0.193),0.038,0.036,HIDE)
		face.oval(cheek,Vector3(0.025,0.061,0.062),GOLD)
		face.oval(cheek+Vector3(s*0.024,0,0),Vector3(0.014,0.039,0.039),HIDE)
		face.oval(clasp,Vector3.ONE*0.043,GOLD)
		face.link(brow,Vector3(0,1.026,0.802),0.031,0.031,HIDE)
		for j in 5:
			face.oval(cheek.lerp(clasp,0.19*j)+Vector3(s*0.032,0,0),Vector3.ONE*0.012,GOLD,5,3)
		face.oval(bit,Vector3.ONE*0.047,GOLD)
		face.oval(bit+Vector3(s*0.043,0,0),Vector3.ONE*0.021,DARK)
		var strap=Art.new()
		strap.link(Vector3.ZERO,Vector3.BACK,0.016,0.016,HIDE,5)
		reins.append([strap.build(trunk),strap.build(trunk),strap.build(trunk)])
	face.oval(Vector3(0,1.023,0.806),Vector3(0.059,0.068,0.021),GOLD)
	face.link(Vector3(0,1.002,0.799),Vector3(0,0.861,0.891),0.053,0.005,dye,7)
	neck=face.build(trunk)
	neck.position=Vector3(0,1.302,0.548)
	var mane=Art.new()
	for j in 8:
		var tip=Vector3(0.086*sin(j*3.6),-0.89-j*0.051,-0.32-j*0.054)
		mane.link(Vector3.ZERO,tip*0.52,0.094,0.085,DARK,6)
		mane.link(tip*0.52,tip,0.081,0.008,DARK,6)
	tail=mane.build(trunk)
	tail.position=Vector3(0,1.49,-1.096)
	for j in 4:
		var hind=j>=2
		var upper=Art.new()
		upper.fine=true
		upper.link(Vector3.ZERO,Vector3.DOWN*0.66,0.155 if hind else 0.135,0.077,coat,9)
		upper.oval(Vector3.DOWN*0.224,Vector3(0.13,0.236,0.169),coat,8,5,-0.087)
		upper.oval(Vector3.DOWN*0.654,Vector3(0.092,0.103,0.094),boot)
		var shank=Art.new()
		shank.fine=true
		shank.link(Vector3.ZERO,Vector3.DOWN*0.548,0.069,0.056,boot,8)
		shank.link(Vector3.DOWN*0.341,Vector3.DOWN*0.491,0.071,0.068,HIDE)
		for y in [0.357,0.394,0.431,0.468]:
			shank.link(Vector3.DOWN*y,Vector3.DOWN*(y+0.022),0.073,0.072,dye.darkened(0.27),6)
		shank.oval(Vector3.DOWN*0.521,Vector3(0.071,0.083,0.083),boot,6,4)
		var hoof=Art.new()
		hoof.fine=true
		hoof.link(Vector3.UP*0.122,Vector3.ZERO,0.073,0.104,DARK,8,1.24)
		hoofs.append([upper.build(self),shank.build(self),hoof.build(self)])

func build_rider():
	var arm_pivot=Vector3(-0.234,1.274,0)
	var elbow_pivot=Vector3(-0.326,1.051,0.076)
	seat.add_child(shoulder)
	shoulder.position=arm_pivot
	shoulder.add_child(forearm)
	forearm.position=elbow_pivot-arm_pivot
	var rider=Guan.new() if officer==0 else Art.new()
	rider.fine=true
	rider.body(dye,officer)
	for s in [-1,1]:
		var knee=Vector3(s*0.366,0.601,0.221)
		rider.link(Vector3(s*0.112,0.88,0),knee,0.159,0.106,dye)
		rider.oval(knee,Vector3(0.129,0.123,0.149),dye)
		rider.oval(knee+Vector3(s*0.086,0,0.034),Vector3(0.047,0.103,0.119),Art.IRON)
		rider.link(knee,Vector3(0.375*s,0.208,0.107),0.105,0.079,HIDE)
		rider.link(knee,Vector3(0.381*s,0.469,0.183),0.116,0.092,Art.IRON)
		for j in 4:
			var p=Vector3(s*0.376,0.502-j*0.079,0.192-0.025*j)
			var radius=0.108-0.005*j
			rider.link(p,p+Vector3.DOWN*0.021,radius,radius,Art.CORD)
		rider.link(Vector3(s*0.447,0.108,0.231),knee+Vector3(s*0.08,0,-0.06),0.013,0.016,GOLD)
		rider.link(Vector3(s*0.447,0.108,0.133),knee+Vector3(s*0.08,0,-0.06),0.014,0.016,GOLD)
		rider.oval(Vector3(0.38*s,0.165,0.151),Vector3(0.094,0.084,0.167),DARK)
		rider.link(Vector3(s*0.351,0.117,0.23),Vector3(s*0.472,0.117,0.23),0.024,0.024,GOLD)
		var elbow=Vector3(0.326*s,1.051,0.076)
		var wrist=Vector3(s*HAND.x,HAND.y,HAND.z)
		var upper=Art.new() if s==-1 else rider
		var lower=Art.new() if s==-1 else rider
		upper.link(Vector3(s*0.234,1.274,0),elbow,0.116,0.093,dye)
		lower.link(elbow,wrist,0.103,0.063,Color("483029"))
		lower.oval(elbow,Vector3(0.104,0.112,0.123),dye.darkened(0.27))
		if officer==0:
			rider.pauldron(s)
		else:
			for j in 4:
				var p=Vector3(s*(0.277+0.019*j),1.329-j*0.058,0.012*j)
				var size=0.12+0.006*j
				# Nested shoulder lames with a leather edge and paired brass rivets.
				rider.oval(p,Vector3(size,0.073,0.171),Art.IRON.darkened(0.057*j),10,5)
				rider.oval(p-Vector3.UP*0.026,Vector3(size+0.003,0.047,0.174),GOLD if j==3 else Art.INK,10,4)
				for side in [-1,1]:
					var pin=p+Vector3(s*size*0.91,0.012,side*0.067)
					rider.oval(pin,Vector3.ONE*0.014,Art.CORD,5,3)
		for j in 5:
			var q=elbow.lerp(wrist,0.179+j*0.172)
			var r=0.106-j*0.007
			lower.link(q,q+Vector3(0,0.004,0.019),r,r,GOLD if j in [0,4] else Art.CORD,8)
		lower.oval(wrist,Vector3.ONE*0.078,Art.SKIN)
		for j in 4:
			lower.oval(wrist+Vector3(0.023*s,0.046-0.03*j,0.044),Vector3(0.056,0.018,0.029),Art.SKIN,5,3)
		lower.oval(wrist+Vector3(0.052*s,0.036,0.029),Vector3(0.023,0.023,0.056),Art.SKIN)
		if s==-1:
			upper.build(shoulder).position=-arm_pivot
			lower.build(forearm).position=-elbow_pivot
	rider.build(seat)
	seat.position=Vector3(0,0.797,-0.197)
	seat.scale=Vector3.ONE*1.23
	var mantle=Art.new()
	var fabric=dye.darkened(0.135)
	for j in 10:
		for i in 12:
			var v=[]
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
				var f=(j+corner.y)/10
				var x=(i+corner.x)/6.0-1.0
				v.append(Vector3(x*(0.26+0.183*f),1.346-0.694*f+0.049*sin(10*x+f*2),-0.125-1.001*f))
			mantle.quad(v[0],v[1],v[2],v[3],GOLD if j==9 or i==0 or i==11 else fabric.lightened(0.035*(i%2)))
	cloth=ShaderMaterial.new()
	cloth.shader=preload("res://skirmish/mantle.gdshader")
	mantle.build(seat,cloth)
	var arm=Guan.new() if officer==0 else Art.new()
	arm.fine=true
	if officer in [1,4,9,12,14,16,18]:
		arm.blade()
		arm.oval(Vector3.DOWN*0.244,Vector3.ONE*0.046,GOLD)
	elif officer==5:
		arm.link(Vector3.DOWN*0.264,Vector3.UP*0.155,0.047,0.044,HIDE)
		arm.link(Vector3.UP*0.122,Vector3.UP*0.173,0.096,0.097,GOLD)
		for i in 10:
			var y=0.169+i*0.109
			var r=0.078-i*0.0034
			arm.link(Vector3.UP*y,Vector3.UP*(y+0.113),r,r*0.684,Art.EDGE,8)
	else:
		arm.link(Vector3.DOWN*1.41,Vector3.UP*1.318,0.033,0.035,STEEL if officer==3 else HIDE)
		for y in [-1.4,-0.63,0.767,1.214]:
			arm.link(Vector3.UP*y,Vector3.UP*(y+0.084),0.046,0.045,GOLD)
		if officer==11:
			arm.link(Vector3.UP*1.298,Vector3.UP*2.013,0.091,0.005,STEEL,4)
			for side in [-1,1]:
				var edge=Vector3(0,1.462,side*0.283)
				arm.link(Vector3.UP*1.367,edge,0.097,0.076,Art.EDGE,5)
				arm.link(edge,edge+Vector3(0,0.398,side*0.069),0.078,0.003,STEEL,4)
		elif officer==0:
			arm.crescent()
		elif officer in [7,10,15,19]:
			# A swept blade with a contrasting bevel along the outer edge.
			for i in 10:
				var a=i/10.0
				var b=(i+1)/10.0
				var pa=Vector3(0,1.302+a*0.904,-0.33*a*a)
				var pb=Vector3(0,1.302+b*0.904,-0.33*b*b)
				var wa=Vector3.BACK*(0.123*(1.0-a)+0.189*sin(a*PI))
				var wb=Vector3.BACK*(0.123*(1.0-b)+0.189*sin(b*PI))
				arm.quad(pa,pb,pb+wb*0.69,pa+wa*0.69,Color("728f95"))
				arm.quad(pa+wa*0.69,pb+wb*0.69,pb+wb,pa+wa,STEEL)
			arm.oval(Vector3.UP*1.268,Vector3(0.062,0.092,0.101),GOLD)
		else:
			for i in 9:
				var q=Vector3(0,1.3+i*0.087,0.063*sin(i*1.48) if officer==2 else 0.0)
				var tip=Vector3(0,q.y+0.087,0.063*sin((i+1)*1.48) if officer==2 else 0.0)
				arm.link(q,tip,0.079*(1-i*0.107),0.079*(1-(i+1)*0.107),STEEL,5)
		for j in 14:
			var p=Vector3(cos(2.4*j)*0.061,1.108+0.026*sin(j*1.94),sin(2.4*j)*0.072)
			var tail_end=p+Vector3(0.08*sin(5.2*j),-0.218-0.052*sin(j),-0.124)
			var red=Color("9f2517").lightened(0.041*(j%3))
			arm.link(Vector3.UP*1.25,p,0.014,0.022,red,5)
			arm.link(p,tail_end,0.023,0.002,red,5)
	weapon=arm.build(forearm)
	weapon.position=Vector3(-0.293,1.135,0.453)-elbow_pivot

func wartag():
	var post=Art.new()
	post.link(Vector3.ZERO,Vector3.UP*4.902,0.038,0.034,HIDE)
	post.crown(Vector3.UP*4.884,0.089,0.287,GOLD)
	post.link(Vector3(-0.749,4.771,0),Vector3(0.749,4.771,0),0.032,0.032,GOLD)
	staff=post.build(get_parent())
	var field=MeshInstance3D.new()
	var silk=PlaneMesh.new()
	silk.orientation=PlaneMesh.FACE_Z
	silk.size=Vector2(1.235,2.45)
	silk.subdivide_width=18
	silk.subdivide_depth=15
	var heraldry=ShaderMaterial.new()
	heraldry.shader=preload("res://skirmish/standard.gdshader")
	heraldry.set_shader_parameter("fabric",Art.Patterns.texture("alluvium"))
	heraldry.set_shader_parameter("officer",true)
	heraldry.set_shader_parameter("phase",float(officer))
	heraldry.set_shader_parameter("tint",dye)
	field.material_override=heraldry
	field.mesh=silk
	field.position=Vector3(0,3.537,0.062)
	staff.add_child(field)
	flag=Label3D.new()
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Songti SC","STSong","Noto Serif CJK SC"])
	font.font_weight=800
	flag.font=font
	flag.font_size=83
	flag.outline_size=4
	flag.outline_modulate=dye.darkened(0.52)
	flag.modulate=Color("ffecbe")
	var name=War.HERO[officer].name
	flag.text="夏\n侯" if name.begins_with("夏侯") else name.left(1)
	flag.pixel_size=0.0102 if officer!=10 else 0.0083
	flag.position=Vector3(0,3.773,0.102)
	staff.add_child(flag)

func move(r,origin,facing,clock):
	var xz=origin+facing*Vector3(-3.77*flank,0,-1.02)
	var dt=maxf(0,clock-last_time)
	if escort!=-1 and escort!=r.lane:
		regrouping=true
	escort=r.lane
	last_time=clock
	if regrouping:
		var offset=xz-position
		xz=position.move_toward(xz,dt*6.65)
		regrouping=offset.length()>0.33
		if regrouping:
			var yaw=atan2(offset.x,offset.z)
			facing=Basis(Vector3.UP,lerp_angle(rotation.y,yaw,1-exp(-dt*9)))
	# Accumulate travel in both render modes. Pausing, changing cameras or
	# toggling the sprite must not restart the stride or advance it twice.
	if sprite and dt>0.0 and clock>0.0 and (regrouping or r.speed>0.0):
		stride=fposmod(stride+position.distance_to(xz)/STRIDE_LENGTH,1.0)
	transform=Transform3D(facing,xz)
	var speed=1.0 if regrouping else minf(1.0,r.speed/3.55)
	var t=clock*8.4
	var bob=0.055*sin(2*t)*speed+0.009*sin(clock*2.4)
	var attack=clampf(1-absf(clock-r.swing-0.192)/0.32,0,1)
	var windup=0.0
	if r.until>clock:
		windup=smoothstep(0.0,0.38,clock-r.called)
	elif clock-r.impact<0.21:
		windup=1-smoothstep(0,0.21,clock-r.impact)
	var blow=sin(PI*clampf((clock-r.impact)/0.54,0,1))
	var hurt=sin(PI*clampf((clock-r.hit)/0.36,0,1))
	staff.position=position+facing*Vector3(0,0,-2.042)
	staff.rotation.y=-0.12+sin(clock*2.4)*0.053
	if sprite and sprite.visible:
		var frame=0
		if windup>0.1:
			frame=3
		if attack>0.08 or blow>0.08:
			var elapsed=minf(clock-r.swing,clock-r.impact)
			frame=3 if elapsed<0.1 else (4 if elapsed<0.22 else 5)
		sprite.material_override.set_shader_parameter("rider_pose",Vector4(speed,frame,hurt,stride))
		return
	shoulder.rotation.x=-0.71*windup-0.23*attack-0.44*blow
	forearm.rotation.x=-0.32*windup+0.16*attack+0.39*blow
	shoulder.rotation.z=-0.16*windup-0.28*blow
	trunk.position.y=bob
	neck.rotation.x=0.047*sin(t)*speed+0.023*sin(clock*2.02)+0.066*attack
	tail.rotation.x=0.32*speed+0.046*sin(t)
	tail.rotation.z=0.155*sin(clock*4.23)
	seat.rotation.x=0.117*speed+0.048*sin(2*t)*speed+0.127*attack+0.18*blow-0.13*hurt
	# Lean around the saddle, keeping the hip fixed even on impact.
	seat.position=Vector3(0,0.797,-0.197)+HIP*1.23-seat.basis*HIP
	update_reins()
	weapon.rotation.x=(0.747 if officer==0 else 0.59)+0.062*sin(clock*2.5)+0.921*attack+0.23*windup+0.32*blow
	weapon.rotation.z=-0.072+0.113*sin(attack*PI)-0.37*blow-0.2*windup
	cloth.set_shader_parameter("clock",clock)
	cloth.set_shader_parameter("gallop",speed)
	for j in 4:
		var hind=j>=2
		var s=1 if j%2 else -1
		var phase=t+(PI if j in [1,2] else 0.0)
		var start=Vector3(0.22*s,1.231+bob,-0.693 if hind else 0.586)
		var lift=maxf(0,sin(phase))*speed
		var swing=-cos(phase)*0.449*speed+0.101*s*(1-speed)
		var toe=Vector3(start.x,0.21*lift,start.z+swing+(-0.115 if hind else 0.083))
		var ankle=toe+Vector3.UP*0.111
		# Two rigid segments meet at the knee or hock. Hooves stay flat in stance.
		var delta=ankle-start
		var length=clampf(delta.length(),0.16,1.207)
		var along=(0.66*0.66-0.548*0.548+length*length)/(2*length)
		var bend=delta.normalized().cross(Vector3.RIGHT)*(1 if hind else -1)
		var joint=start+delta.normalized()*along+bend*sqrt(maxf(0,0.66*0.66-along*along))
		var nodes=hoofs[j]
		var thigh=Basis(Quaternion(Vector3.DOWN,(joint-start).normalized()))
		nodes[0].transform=Transform3D(thigh.scaled_local(Vector3(1,start.distance_to(joint)/0.66,1)),start)
		var shin=Basis(Quaternion(Vector3.DOWN,(ankle-joint).normalized()))
		nodes[1].transform=Transform3D(shin.scaled_local(Vector3(1,joint.distance_to(ankle)/0.548,1)),joint)
		nodes[2].position=toe

# Points are all in the moving trunk's space. Both reins meet in the free hand.
func update_reins():
	var palm=seat.transform*HAND
	for i in 2:
		var s=2*i-1
		var tip=neck.transform*Vector3(s*BIT.x,BIT.y,BIT.z)
		var guide=neck.transform*Vector3(s*0.325,0.457,0.16)
		var crest=neck.transform*Vector3(s*0.336,0.626,-0.122)
		var points=[tip,guide,crest,palm]
		for j in 3:
			var axis=points[j+1]-points[j]
			var turn=Basis(Quaternion(Vector3.BACK,axis.normalized()))
			reins[i][j].transform=Transform3D(turn.scaled_local(Vector3(1,1,axis.length())),points[j])
