extends "res://skirmish/armour.gd"

const JADE=Color("16452f")
const BRONZE=Color("a66829")
const HAIR=Color("241915")
const RUSSET=Color("c4774d")
const SHADE=Color("8e422d")

# Profiles are ordered from bottom to top. Each ring describes height, forward
# offset, half width and half depth. A pitched axis also fits the horse's nose.
func profile(rows,tint,origin=Vector3.ZERO,pitch=0.0):
	var frame=Basis(Vector3.RIGHT,pitch)
	var last=[]
	var normals_before=[]
	for i in rows.size():
		var r=rows[i]
		var slope=rows[mini(i+1,rows.size()-1)]-rows[maxi(0,i-1)]
		var points=[]
		var ns=[]
		for k in 24:
			var a=k*TAU/24
			var x=sin(a)
			var z=cos(a)
			var around=Vector3(r.z*z,0,-r.w*x)
			var up=Vector3(slope.z*x,slope.x,slope.y+slope.w*z)
			points.append(origin+frame*Vector3(r.z*x,r.x,r.y+r.w*z))
			ns.append(frame*around.cross(up).normalized())
		if i:
			for k in 24:
				curve(last[k-1],points[k-1],last[k],normals_before[k-1],ns[k-1],normals_before[k],tint)
				curve(points[k-1],points[k],last[k],ns[k-1],ns[k],normals_before[k],tint)
		last=points
		normals_before=ns

func head(dye,_officer,trim,_plate):
	link(Vector3.UP*1.343,Vector3.UP*1.529,0.121,0.117,SHADE)
	profile([Vector4(1.412,0.068,0.061,0.08),Vector4(1.461,0.055,0.125,0.125),
		Vector4(1.552,0.036,0.154,0.157),Vector4(1.607,0.021,0.153,0.159),
		Vector4(1.656,0.018,0.163,0.177),Vector4(1.745,0,0.163,0.149)],RUSSET)
	oval(Vector3(0,1.607,-0.075),Vector3(0.172,0.18,0.132),HAIR)
	# Planes along the bridge and nostrils, below the brow ridge.
	profile([Vector4(1.536,0.201,0.019,0.019),Vector4(1.559,0.213,0.031,0.036),
		Vector4(1.586,0.207,0.025,0.03),Vector4(1.667,0.175,0.019,0.015)],Color("d48b5c"))
	for s in [-1,1]:
		oval(Vector3(0.031*s,1.557,0.201),Vector3(0.022,0.013,0.018),SHADE)
		oval(Vector3(s*0.156,1.563,0.01),Vector3(0.032,0.065,0.041),RUSSET)
		oval(Vector3(s*0.179,1.566,0.023),Vector3(0.015,0.041,0.022),SHADE)
		oval(Vector3(s*0.095,1.563,0.145),Vector3(0.046,0.037,0.029),Color("ca754f"))
		var inner=Vector3(s*0.032,1.602,0.187)
		var outer=Vector3(s*0.121,1.622,0.131)
		var lid=Vector3(s*0.072,1.612,0.176)
		link(inner,lid,0.005,0.012,Color("f7d9a2"),5)
		link(lid,outer,0.012,0.002,Color("ebc39a"),5)
		oval(lid+Vector3(0,0,0.009),Vector3(0.012,0.011,0.008),HAIR)
		link(inner,lid+Vector3.UP*0.01,0.004,0.007,HAIR,5)
		link(lid+Vector3.UP*0.01,outer+Vector3.UP*0.009,0.007,0.002,HAIR,5)
		var brow=Vector3(s*0.09,1.658,0.173)
		link(Vector3(s*0.017,1.634,0.198),brow,0.014,0.017,HAIR,7)
		link(brow,Vector3(s*0.151,1.683,0.092),0.017,0.002,HAIR,7)
		link(Vector3(0.147*s,1.673,0.059),Vector3(0.116*s,1.444,0.135),0.026,0.036,HAIR)
		link(Vector3(0,1.526,0.203),Vector3(s*0.073,1.501,0.211),0.015,0.024,HAIR)
		link(Vector3(s*0.073,1.501,0.211),Vector3(s*0.119,1.417,0.253),0.024,0.006,HAIR)
	link(Vector3(-0.044,1.489,0.196),Vector3(0.044,1.489,0.196),0.006,0.006,Color("612f23"))
	# Continuous locks taper independently. No transverse seams across the beard.
	for i in range(-10,11):
		var t=i*0.1
		var shade=HAIR.lightened(0.037+0.035*cos(i*7.8))
		var tip=0.886+0.174*t*t+0.037*cos(i*2.17)
		var previous=[]
		for j in 9:
			var f=j/8.0
			var p=Vector3(t*(0.129+0.013*sin(f*PI)-0.042*f*f)+0.023*sin(i*0.65)*f*f,
				lerpf(1.455+0.061*absf(t),tip,f),0.153-0.048*t*t+0.25*(1.-pow(1.-f,3.))+0.042*sin(i*1.61)*f)
			var r=0.029*(1.-f*f)+0.001
			var row=[]
			for k in 6:
				var a=TAU*k/6
				row.append(p+Vector3(cos(a)*r,0,sin(a)*r))
			if j:
				for k in 6:
					quad(previous[k-1],previous[k],row[k],row[k-1],shade)
			previous=row
	# Folded headcloth, bronze mount and the two loose ends at the nape.
	oval(Vector3(0,1.769,-0.043),Vector3(0.203,0.154,0.202),JADE)
	for i in 4:
		var c=Vector3(0,1.699+0.045*i,-0.012-0.018*i)
		oval(c,Vector3(0.196-i*0.006,0.063,0.21-i*0.008),dye.lightened(i*0.021),10,5,-0.13+0.098*i)
		var prev
		for n in 29:
			var a=TAU*n/28
			var at=c+Vector3((0.205-0.006*i)*sin(a),0.012*cos(2*a+i)+0.021*sin(a+i*1.72),(0.211-i*0.008)*cos(a))
			if n:
				link(prev,at,0.018,0.018,[JADE,dye.lightened(0.045),JADE,dye][i],6)
			prev=at
	for s in [-1,1]:
		var knot=Vector3(s*0.057,1.721,-0.201)
		var fold=Vector3(s*0.125,1.626,-0.402)
		link(knot,fold,0.068,0.053,JADE,6,0.53)
		link(fold,Vector3(s*0.141,1.46+0.066*s,-0.633),0.054,0.011,dye,6,0.46)
	oval(Vector3(0,1.725,0.194),Vector3(0.051,0.056,0.023),trim)
	oval(Vector3(0,1.725,0.214),Vector3(0.032,0.039,0.013),JADE)
	oval(Vector3(0,1.732,0.228),Vector3(0.012,0.022,0.004),BRONZE)

func pauldron(s):
	# Each overlapping row fans out from the shoulder towards the upper arm.
	var center=Vector3(0.264*s,1.355,0)
	oval(center,Vector3(0.156,0.115,0.187),Color("28353a"),10,6)
	for j in 4:
		var c=center+Vector3(0.019*j*s,-j*0.063,0.007*j)
		for k in range(-6,7):
			var a=k*0.237
			var dir=Vector3(s*cos(a),0,sin(a))
			var at=c+dir*(0.141+0.004*j)
			var side=Vector3(-s*sin(a),0,cos(a))*0.017
			var out=dir*0.026-Vector3.UP*0.076
			var tint=Color("4a5450").darkened(0.061*j+0.087*cos(k*3.6))
			quad(at-side,at+side,at+out+side*1.1,at+out-side*1.1,tint)
			link(at+out-side*1.18,at+out+side*1.18,0.007,0.007,GOLD if j==3 else INK,4)
			if k%2==0:
				oval(at+out*0.47,Vector3.ONE*0.008,GOLD,4,2)
	for i in 5:
		var p=center+Vector3(0.156*s*sin(i*PI/8),0.112*cos(i*PI/8),0)
		oval(p,Vector3(0.024,0.019,0.016),BRONZE)
	oval(center+Vector3(0,0.018,0.17),Vector3(0.067,0.062,0.034),GOLD)
	oval(center+Vector3(0,0.018,0.202),Vector3(0.039,0.038,0.018),JADE)

func charger(coat):
	# Arch of the neck, broad through the shoulder and narrow at the poll.
	profile([Vector4(-0.13,0.038,0.297,0.328),Vector4(0.18,0.118,0.362,0.43),
		Vector4(0.438,0.206,0.308,0.389),Vector4(0.725,0.315,0.237,0.31),
		Vector4(0.955,0.411,0.17,0.229),Vector4(1.106,0.498,0.108,0.107)],coat)
	# A continuous ridge from the poll to the bridge of the nose.
	profile([Vector4(-0.774,-0.023,0.034,0.043),Vector4(-0.713,-0.01,0.119,0.109),
		Vector4(-0.592,0.015,0.153,0.151),Vector4(-0.474,0.018,0.127,0.126),
		Vector4(-0.253,-0.021,0.171,0.173),Vector4(-0.092,-0.024,0.211,0.218),
		Vector4(0.093,0.008,0.189,0.175),Vector4(0.204,0,0.14,0.121),
		Vector4(0.236,0,0.012,0.016)],coat,Vector3(0,0.951,0.551),-0.82)
	for s in [-1,1]:
		oval(Vector3(0.109*s,0.794,0.517),Vector3(0.128,0.201,0.182),coat,9,6,0.48)
		var brow=Vector3(0.185*s,0.933,0.682)
		link(brow+Vector3(0,0.032,-0.099),brow+Vector3(-s*0.026,-0.025,0.059),0.027,0.005,coat.lightened(0.041))
	oval(Vector3(0,0.492,1.012),Vector3(0.152,0.129,0.15),coat.darkened(0.341),10,7,0.63)
	for j in 33:
		var t=j/32.0
		var start=Vector3(0,0.407+t*0.705,-0.129+0.605*t*t)
		var mid=start+Vector3(-0.079,0.073,-0.132)
		var end=mid+Vector3(-0.233+0.128*t+0.029*sin(j*4.31),-0.302+0.085*sin(j*1.77),-0.132)
		var tint=HAIR.darkened(0.31+0.26*sin(j*2.634))
		link(start,mid,0.088,0.069,tint,5)
		link(mid,end,0.069,0.002,tint,5)

func crescent():
	# Profile of the spine, blade and honed edge, from socket to swept tip.
	var old=[]
	for i in 21:
		var t=i/20.0
		var spine=Vector3(0,1.29+0.979*t,-0.359*t*t-0.042*sin(PI*t))
		var width=0.114*(1.0-t)+0.238*sin(PI*t)
		var row=[spine,spine+Vector3.BACK*width*0.115,spine+Vector3.BACK*width*0.71,spine+Vector3.BACK*width]
		if i:
			for k in 3:
				var hue=[BRONZE,Color("536f72"),Color("d6dcd1")][k]
				quad(old[k],row[k],row[k+1],old[k+1],hue)
			if i<17:
				link(old[1],row[1],0.009,0.009,INK,4)
				link(old[1].lerp(old[2],0.33),row[1].lerp(row[2],0.33),0.006,0.006,EDGE,4)
		old=row
	for i in 5:
		var p=Vector3.UP*(1.193+i*0.042)
		link(p,p+Vector3.UP*0.048,0.061+0.009*i,0.068+0.01*i,GOLD if i%2==0 else BRONZE,9)
	for s in [-1,1]:
		var p=Vector3(0.089*s,1.318,0.022)
		oval(p,Vector3(0.025,0.064,0.067),GOLD)
		oval(p+Vector3.RIGHT*0.022*s,Vector3(0.014,0.036,0.037),JADE)
