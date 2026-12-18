extends "res://gorge/geometry.gd"

const INK=Color("202329")
const IRON=Color("38444c")
const EDGE=Color("788289")
const SKIN=Color("bb8056")
const GOLD=Color("d6a454")
const LEATHER=Color("573627")
const CORD=Color("8c5832")
const SILVER=Color("dce1de")
const Patterns=preload("res://skirmish/terrain/patterns.gd")
static var finish
var fine=false

func build(parent,mat=null):
	if not mat:
		if not finish:
			finish=ShaderMaterial.new()
			finish.shader=preload("res://skirmish/finish.gdshader")
			finish.set_shader_parameter("weave",Patterns.texture("alluvium"))
		mat=finish
	return super.build(parent,mat)

# Local +Z faces forward. Curved surfaces interpolate analytic normals while
# cut edges, blade bevels and the flat ends of tubes keep a sharp crease.
func curve(a,b,c,na,nb,nc,tint):
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	normals.append(na)
	normals.append(nb)
	normals.append(nc)
	for j in 3:
		colors.append(tint)

func link(a:Vector3,b:Vector3,r0:float,r1:float,hue:Color,n=7,aspect=1.0):
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.RIGHT if absf(axis.x)<0.94 else Vector3.FORWARD).normalized()
	var v=u.cross(axis)
	var slope=axis*(r0-r1)/maxf(0.001,a.distance_to(b))
	var prev=u*aspect
	var last=(u/aspect+slope).normalized()
	if fine and n>=6:
		n=mini(28,n*2)
	for i in range(1,n+1):
		var t=TAU*i/n
		var d=u*cos(t)*aspect+v*sin(t)
		var normal=(u*cos(t)/aspect+v*sin(t)+slope).normalized()
		if n>5:
			curve(a+prev*r0,a+d*r0,b+d*r1,last,normal,normal,hue)
			curve(a+prev*r0,b+d*r1,b+prev*r1,last,normal,last,hue)
		else:
			quad(a+prev*r0,a+d*r0,b+d*r1,b+prev*r1,hue)
		tri(b,b+prev*r1,b+d*r1,hue)
		prev=d
		last=normal

func oval(p:Vector3,r:Vector3,hue:Color,n=8,stacks=5,tilt=0.0):
	if fine:
		n=mini(30,n*2)
		stacks=mini(18,stacks*2)
	var row=[]
	var prior=[]
	var rotate=Basis(Vector3.RIGHT,tilt)
	for j in stacks+1:
		var h=PI*(float(j)/stacks-0.5)
		var next=[]
		var face=[]
		for i in n:
			var a=TAU*i/n
			var q=Vector3(cos(a)*cos(h),sin(h),sin(a)*cos(h))
			next.append(p+rotate*(q*r))
			face.append(rotate*(q/r).normalized())
		if j:
			for i in n:
				if j>1: curve(row[i-1],row[i],next[i],prior[i-1],prior[i],face[i],hue)
				if j<stacks: curve(row[i-1],next[i],next[i-1],prior[i-1],face[i],face[i-1],hue)
		row=next
		prior=face

func band(y,r,top,h,tint,n=8):
	link(Vector3.UP*y,Vector3.UP*(y+h),r,top,tint,n,0.76)

func body(dye:Color,officer=-1):
	var high=officer>=0
	var trim=GOLD if high else Color("967445")
	var plate=Color("475657") if high else IRON
	band(0.628,0.294,0.193,0.355,dye.darkened(0.12))
	band(0.701,0.274,0.201,0.269,plate)
	band(0.923,0.191,0.254,0.415,plate)
	for y in [0.718,0.792,0.862,1.041,1.125,1.211,1.29]:
		var size=0.286-(y-0.7)*0.26 if y<0.92 else 0.201+(y-0.93)*0.149
		band(y,size,size-0.006,0.021,trim if y<0.75 or y>1.28 else INK)
	band(0.914,0.218,0.216,0.088,LEATHER)
	box(Vector3(0,0.956,0.17),Vector3(0.114,0.073,0.022),trim)
	band(1.302,0.235,0.125,0.128,dye)
	for signum in [-1,1]:
		var s=float(signum)
		link(Vector3(0.116*s,1.364,0.133),Vector3(0.159*s,0.986,0.115),0.023,0.019,LEATHER,5)
		var at=Vector3(s*0.236,1.323,0)
		oval(at,Vector3(0.123,0.093,0.159),plate,7,4)
		link(at-Vector3.UP*0.16,at,0.124,0.113,plate,6)
		link(at-Vector3.UP*0.162,at-Vector3.UP*0.145,0.129,0.125,trim,6)
		if high:
			oval(at+Vector3(0,0.023,0.116),Vector3(0.079,0.066,0.056),GOLD)
			for j in 4:
				oval(Vector3(0.092*s,1.024+j*0.08,0.148+j*0.01),Vector3.ONE*0.014,GOLD,5,3)
	if high:
		oval(Vector3(0,1.24,0.178),Vector3(0.087,0.09,0.034),GOLD)
		oval(Vector3(0,1.24,0.207),Vector3(0.06,0.06,0.021),dye)
	head(dye,officer,trim,plate)

func head(dye,officer,trim,plate):
	var high=officer>=0
	var skin=Color("b56747") if officer==0 else SKIN
	var hair=Color("c5c3b6") if officer in [5,6] else Color("241b17")
	var silk=officer in [0,1,4,9,12,14,16,18]
	var cap=dye.darkened(0.18) if officer==0 else (Color("343237") if silk else plate)
	# Neck, jaw, cheekbones, brow and the shadow under the helmet.
	link(Vector3.UP*1.34,Vector3.UP*1.51,0.097,0.083,skin.darkened(0.24))
	oval(Vector3(0,1.537,0.017),Vector3(0.13,0.155,0.147),skin,9,6)
	oval(Vector3(0,1.475,0.081),Vector3(0.095,0.084,0.067),skin,7,4)
	link(Vector3(0,1.567,0.155),Vector3(0,1.508,0.184),0.016,0.021,skin.lightened(0.085),5)
	for s in [-1,1]:
		link(Vector3(0.022*s,1.573,0.169),Vector3(0.103*s,1.589,0.115),0.013,0.008,INK,5)
		link(Vector3(0.029*s,1.55,0.163),Vector3(0.084*s,1.561,0.132),0.007,0.006,INK,4)
		if high:
			oval(Vector3(0.055*s,1.548,0.155),Vector3(0.012,0.009,0.008),INK,5,3)
			oval(Vector3(0.073*s,1.518,0.123),Vector3(0.033,0.027,0.027),skin,6,4)
			oval(Vector3(s*0.127,1.503,0.003),Vector3(0.026,0.041,0.032),skin)
		if not silk:
			oval(Vector3(0.127*s,1.51,-0.035),Vector3(0.031,0.126,0.118),plate,6,4)
			link(Vector3(0.149*s,1.604,0.063),Vector3(0.133*s,1.429,0.074),0.014,0.008,trim,4)
	# The bowl sits above the eyes. The nape guard is a separate lower volume.
	oval(Vector3(0,1.659,-0.024),Vector3(0.156,0.132,0.167),cap,10,6)
	oval(Vector3(0,1.528,-0.097),Vector3(0.146,0.133,0.081),hair if silk else plate,8,4)
	band(1.596,0.178,0.175,0.046,cap if silk else INK,10)
	band(1.632,0.176,0.172,0.013,trim,10)
	if not silk:
		oval(Vector3(0,1.611,0.085),Vector3(0.166,0.021,0.125),plate,9,3)
		link(Vector3(0,1.613,0.182),Vector3.UP*1.803,0.019,0.013,trim,4)
	if high:
		if silk:
			oval(Vector3(0,1.774,-0.053),Vector3(0.123,0.092,0.15),cap)
			band(1.713,0.155,0.14,0.064,cap.lightened(0.045))
			for j in 4:
				oval(Vector3(0,1.633+j*0.035,0),Vector3(0.176-j*0.003,0.031,0.165),cap.lightened(0.032*j),11,4,0.09+0.03*j)
			for s in [-1,1]:
				link(Vector3(0,1.656,-0.125),Vector3(s*0.109,1.482,-0.444),0.048,0.034,cap,6,0.61)
		else:
			link(Vector3.UP*1.72,Vector3.UP*1.89,0.076,0.048,GOLD)
			for i in 9:
				var root=Vector3.UP*1.86
				var mid=Vector3(0.016*i-0.066,2.025,-0.19)
				var tip=Vector3(0.024*i-0.082,1.93-0.024*i,-0.53)
				link(root,mid,0.021,0.041,dye.lightened(0.094),5)
				link(mid,tip,0.042,0.005,dye,5)
		oval(Vector3(0,1.648,0.17),Vector3(0.037,0.042,0.019),GOLD)
		oval(Vector3(0,1.648,0.187),Vector3(0.019,0.026,0.009),dye)
		link(Vector3(-0.035,1.472,0.153),Vector3(0.035,1.472,0.153),0.006,0.006,Color("723225"),5)
		if officer not in [3,4,14]:
			var beard=0.48 if officer==0 else (0.188 if officer==2 else 0.245)
			for s in [-1,1]:
				link(Vector3(0,1.489,0.163),Vector3(0.088*s,1.423,0.172),0.019,0.012,hair)
				link(Vector3(0.114*s,1.542,0.069),Vector3(0.089*s,1.409,0.132),0.024,0.046,hair)
			for i in range(-7,8):
				var chin=Vector3(i*0.015,1.447+absf(i)*0.004,0.127-absf(i)*0.005)
				var mid=Vector3(i*0.016,1.322,0.241-absf(i)*0.006)
				var tip=Vector3(i*0.013,1.35-beard+absf(i)*0.025,0.309+0.049*sin(i*2.37))
				var tint=hair.lightened(0.042+0.041*cos(i*14.5))
				link(chin,mid,0.024,0.033,tint,5)
				link(mid,tip,0.031,0.001,tint,5)
	else:
		crown(Vector3.UP*1.757,0.051,0.132,dye.darkened(0.27),6)

func spear():
	link(Vector3.DOWN*0.81,Vector3.UP*1.62,0.023,0.02,Color("59351f"),6)
	link(Vector3.UP*1.57,Vector3.UP*1.657,0.033,0.027,GOLD)
	link(Vector3.UP*1.637,Vector3.UP*1.723,0.024,0.049,EDGE,4,0.48)
	link(Vector3.UP*1.723,Vector3.UP*2.03,0.049,0.001,Color("9eaeb3"),4,0.48)
	for j in 4:
		var tip=Vector3(0.042*cos(j*1.58),1.391+0.022*j,0.042*sin(j*1.58)-0.021)
		link(Vector3.UP*1.59,tip,0.026,0.014,Color("992d1d"),3)

func shield(tint):
	var center=Vector3(0,0,0.109)
	for i in 16:
		var a=Vector3(cos(TAU*i/16)*0.317,sin(TAU*i/16)*0.4,0)
		var b=Vector3(cos(TAU*(i+1)/16)*0.317,sin(TAU*(i+1)/16)*0.4,0)
		quad(a,b,b*0.94,a*0.94,Color("ba8d4d"))
		quad(a*0.94,b*0.94,b*0.81,a*0.81,INK)
		tri(a*0.81,b*0.81,center,tint.darkened(0.29))
		# A raised bronze boss with a fluted rosette and four engraved spokes.
		var tooth=(a+b)*(0.336 if i%4==0 else 0.223)+center*0.56
		tri(center+a*0.173,center+b*0.173,tooth,GOLD if i%2 else CORD)
		if i%2==0:
			var stud=a*0.88+Vector3.BACK*0.014
			tri(stud+Vector3.UP*0.019,stud+Vector3(-0.014,-0.014,0),stud+Vector3(0.014,-0.014,0),GOLD)
	oval(center,Vector3(0.073,0.078,0.042),GOLD,7,4)

func blade():
	link(Vector3.DOWN*0.24,Vector3.UP*0.12,0.036,0.03,LEATHER)
	link(Vector3(-0.115,0.102,0),Vector3(0.115,0.102,0),0.018,0.018,GOLD)
	link(Vector3.UP*0.122,Vector3.UP*0.923,0.05,0.044,SILVER,4,0.37)
	link(Vector3.UP*0.923,Vector3.UP*1.06,0.045,0.001,SILVER,4,0.37)

func bow():
	for i in 10:
		var a=PI*i/10
		var b=PI*(i+1)/10
		link(Vector3(0,cos(a)*0.762,0.27*sin(a)),Vector3(0,cos(b)*0.762,0.27*sin(b)),0.026,0.024,CORD,4)
	link(Vector3.UP*0.76,Vector3.DOWN*0.76,0.007,0.007,Color("efe5ca"),3)

func tag(start,part):
	for i in range(start,colors.size()):
		colors[i].a=part/255.0

func infantry(dye,kit):
	body(dye)
	tag(0,0)
	for i in 2:
		var s=i*2-1
		var pos=Vector3(s*0.12,0,0)
		var start=colors.size()
		link(pos+Vector3.UP*0.793,pos+Vector3.UP*0.386,0.106,0.084,Color("363532"),6)
		tag(start,1+i)
		start=colors.size()
		link(pos+Vector3.UP*0.417,pos+Vector3.UP*0.061,0.087,0.067,LEATHER,6)
		link(pos+Vector3.UP*0.32,pos+Vector3.UP*0.372,0.092,0.094,dye,6)
		oval(pos+Vector3(0,0.066,0.049),Vector3(0.084,0.074,0.151),INK,6,3)
		tag(start,3+i)
		start=colors.size()
		link(Vector3(s*0.272,1.31,0),Vector3(s*0.311,1.015,0.025),0.101,0.089,dye,6)
		tag(start,5+i)
		start=colors.size()
		var palm=Vector3(0.28*s,1.051,0.353)
		link(Vector3(s*0.308,1.038,0.021),palm,0.084,0.062,LEATHER,6)
		oval(palm,Vector3.ONE*0.071,SKIN,6,3)
		tag(start,9+i)
	var first=colors.size()
	if kit==0:
		spear()
	elif kit==1:
		blade()
	tag(first,7)
	first=colors.size()
	if kit==2:
		bow()
	else:
		shield(dye)
	tag(first,8)
	return mesh()
