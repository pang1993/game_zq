extends "res://gorge/geometry.gd"

const IRON=Color("38444c")
const GOLD=Color("d6a454")
const CORD=Color("8c5832")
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
