extends RefCounted

# Batch the small architectural and landscape details into a few static meshes.
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()

func tri(a:Vector3,b:Vector3,c:Vector3,tint:Color):
	var n=(c-a).cross(b-a).normalized()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	for j in 3:
		normals.append(n)
		colors.append(tint)

func quad(a,b,c,d,tint):
	tri(a,b,c,tint)
	tri(a,c,d,tint)

func mesh():
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	var result=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

func build(parent,mat=null):
	var node=MeshInstance3D.new()
	node.mesh=mesh()
	if not mat:
		mat=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true
		mat.vertex_color_is_srgb=true
		mat.roughness=0.94
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat
	parent.add_child(node)
	return node

func box(center:Vector3,extent:Vector3,color:Color,angle=0.0):
	var x=Vector3.RIGHT.rotated(Vector3.UP,angle)*extent.x*0.5
	var y=Vector3.UP*extent.y
	var z=Vector3.BACK.rotated(Vector3.UP,angle)*extent.z*0.5
	var p=center-y*0.5
	var ring=[p-x-z,p+x-z,p+x+z,p-x+z]
	for i in 4:
		var a=ring[i-1]
		var b=ring[i]
		quad(a,b,b+y,a+y,color)
	quad(ring[0]+y,ring[1]+y,ring[2]+y,ring[3]+y,color)

func crown(base:Vector3,r:float,h:float,tint:Color,sides=6,skew=0.0):
	var peak=base+Vector3(skew,h,0)
	var a=base+Vector3(r,0,0)
	for j in sides:
		var phi=TAU*(j+1)/sides
		var b=base+Vector3(cos(phi)*r,0,sin(phi)*r)
		tri(a,b,peak,tint.lightened(0.035) if j%2 else tint)
		a=b

# Swept eaves with raised corners, gilded ridge and red timber gallery.
func hall(p:Vector3,w:float,levels:int,tiles:Color):
	var red=Color("ad3822")
	var trim=Color("e5ae58")
	var plaster=Color("f2dbac")
	box(p+Vector3.UP*w*0.055,Vector3(0.89,0.11,0.68)*w,Color("a59980"))
	p+=Vector3.UP*w*0.11
	for level in levels:
		box(p+Vector3.UP*w*0.16,Vector3(0.68,0.32,0.49)*w,red)
		if levels>1 or w>=0.65:
			box(p+Vector3.UP*w*0.17,Vector3(0.69,0.16,0.50)*w,plaster)
			for x in [-0.34,-0.12,0.12,0.34]:
				for z in [-0.25,0.25]:
					box(p+Vector3(x,0.15,z)*w,Vector3(0.045,0.32,0.045)*w,red)
		p+=Vector3.UP*w*0.29
		var rim=[Vector3(-0.56,0.085,-0.42),Vector3(0,0,-0.42),Vector3(0.56,0.085,-0.42),Vector3(0.56,0,0),Vector3(0.56,0.085,0.42),Vector3(0,0,0.42),Vector3(-0.56,0.085,0.42),Vector3(-0.56,0,0)]
		for j in 8:
			var a=rim[j-1]
			var b=rim[j]
			var aa=Vector3(a.x*0.59,0.146,a.z*0.53)
			var bb=Vector3(b.x*0.59,0.146,b.z*0.53)
			quad(p+a*w,p+b*w,p+bb*w,p+aa*w,tiles)
			quad(p+aa*w,p+bb*w,p+Vector3(b.x*0.48,0.31,0)*w,p+Vector3(a.x*0.48,0.31,0)*w,tiles)
			quad(p+a*w,p+(a-Vector3.UP*0.04)*w,p+(b-Vector3.UP*0.04)*w,p+b*w,trim)
		box(p+Vector3.UP*0.31*w,Vector3(0.66,0.04,0.045)*w,trim)
		for signum in [-1,1]:
			crown(p+Vector3(0.303*signum,0.32,0)*w,0.045*w,0.085*w,trim,4,signum*0.068*w)
			for front in [-1,1]:
				var tip=Vector3(signum*0.56,0.085,front*0.42)
				var start=Vector3(signum*0.27,0.315,0)
				var elbow=Vector3(signum*0.33,0.15,front*0.22)
				var dx=Vector3(0.021*signum,0,0)
				for seg in [[start,elbow],[elbow,tip]]:
					quad(p+(seg[0]-dx)*w,p+(seg[0]+dx)*w,p+(seg[1]+dx)*w,p+(seg[1]-dx)*w,trim)
				if levels>1:
					crown(p+tip*w,0.045*w,0.07*w,trim,4,signum*0.05*w)
		p+=Vector3.UP*w*0.25
		w*=0.82

func city(grand):
	var stone=Color("b8ac91")
	var roof=Color("294657")
	var tile=Color("405d60")
	box(Vector3(0,-0.025,0),Vector3(3.7,0.18,2.95),Color("9e8963"))
	box(Vector3(0,0.065,0),Vector3(3.45,0.035,2.76),Color("d3b47b"))
	for axis in 2:
		var size=3.4 if axis==0 else 2.68
		var d=1.34 if axis==0 else 1.7
		var along=Vector3.RIGHT if axis==0 else Vector3.BACK
		var out=Vector3.BACK if axis==0 else Vector3.RIGHT
		for signum in [-1,1]:
			var p=out*signum*d
			box(p+Vector3.UP*0.26,along*size+Vector3.UP*0.46+out*0.18,stone)
			box(p+Vector3.UP*0.48,along*size+Vector3.UP*0.06+out*0.22,Color("736859"))
			for k in 5:
				box(p+along*size*((k+0.5)/5.0-0.5)+Vector3.UP*0.23,along*0.088+Vector3.UP*0.45+out*0.25,Color("998974"))
			box(p+Vector3.UP*0.115,along*size+Vector3.UP*0.12+out*0.24,Color("8c7a62"))
			for k in 16:
				box(p+along*size*((k+0.5)/16.0-0.5)+Vector3.UP*0.57,along*0.115+Vector3.UP*0.13+out*0.17,stone)
	for x in [-1.7,1.7]:
		for z in [-1.34,1.34]:
			box(Vector3(x,0.26,z),Vector3(0.43,0.55,0.43),stone)
			hall(Vector3(x,0.52,z),0.55,1,roof)
	for signum in [-1,1]:
		var z=1.34*signum
		box(Vector3(0,0.33,z),Vector3(0.8,0.65,0.36),stone)
		box(Vector3(0,0.26,z),Vector3(0.34,0.48,0.38),Color("472529"))
		for dx in [-0.24,0.24]:
			box(Vector3(dx,0.33,z),Vector3(0.052,0.54,0.4),Color("96402a"))
		box(Vector3(0,0.55,z),Vector3(0.61,0.058,0.42),Color("a8412b"))
		box(Vector3(0,0.56,z),Vector3(0.25,0.092,0.437),Color("eac16b"))
		hall(Vector3(0,0.63,z),0.88,1,roof)
	hall(Vector3(0,0.078,-0.17),1.5 if grand else 1.29,3 if grand else 2,Color("b46a27") if grand else roof)
	for side in [-1,1]:
		for row in 3:
			hall(Vector3(side*1.08,0.08,(row-1)*0.77),0.68,1,tile if row!=1 else roof)
