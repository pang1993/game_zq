extends RefCounted

const Patterns=preload("res://skirmish/terrain/patterns.gd")
const Wood=preload("res://skirmish/armour.gd")
const Geo=preload("res://gorge/geometry.gd")
const LEAVES=preload("res://skirmish/terrain/leaves.gdshader")
var rng=RandomNumberGenerator.new()
var sprays
var uv
var population=0
var patches=0
var boughs=[]
var weeds

func between(lo,hi):
	return rng.randf_range(lo,hi)

func spray(base,tip,width,tilt,light):
	var axis=(tip-base).normalized()
	var lateral=axis.cross(Vector3.UP).normalized().rotated(axis,tilt)*width
	var center=(tip+base)*0.5
	var a=base-lateral
	var b=base+lateral
	var c=tip+lateral
	var d=tip-lateral
	# Give each fan a raised midrib to break up the plane at grazing angles.
	center.y+=width*0.24
	var shade=Color.WHITE*light
	shade.a=1
	for edge in [[a,b],[b,c],[c,d],[d,a]]:
		sprays.tri(edge[0],edge[1],center,shade)
	for point in [Vector2.DOWN,Vector2.ONE,Vector2.ONE,Vector2.RIGHT,
			Vector2.RIGHT,Vector2.ZERO,Vector2.ZERO,Vector2.DOWN]:
		uv.append(point)
		if uv.size()%3==2:
			uv.append(Vector2(0.5,0.5))

func tree(pine):
	var trunk=Wood.new()
	var bark=Color("594133")
	var bend=Vector3(between(-0.055,0.055),1,between(-0.06,0.06))
	trunk.link(Vector3.ZERO,bend*0.43,0.028,0.016,bark,7)
	trunk.link(bend*0.43,bend,0.016,0.002,bark,6)
	sprays=Geo.new()
	uv=PackedVector2Array()
	var n=37 if pine else 24
	for j in n:
		var t=float(j)/n
		var a=j*2.399+between(-0.4,0.4)
		var ray=Vector3(cos(a),0,sin(a))
		var h=0.167+t*0.806 if pine else 0.184+t*0.644
		var p=bend*h
		var radius=between(0.202,0.319)*(1.0-t*0.814) if pine else between(0.218,0.354)*(1.0-t*t*0.748)
		var mid=p+ray*(radius*0.55)+Vector3.UP*(between(-0.028,0.031) if pine else between(0.094,0.183))
		trunk.link(p,mid,0.0095*(1-0.5*t),0.002,bark,4)
		var color=0.53+t*0.32+between(-0.12,0.17)
		if pine:
			var tip=mid+ray*radius*0.73+Vector3.UP*between(0.048,0.091)
			var start=mid.lerp(p,0.89)
			spray(start,tip,radius*0.58,between(-0.58,0.58),color)
			spray(start,tip+Vector3.UP*0.037,radius*0.42,between(0.87,1.89),color)
		else:
			for k in 3:
				var end=mid+ray.rotated(Vector3.UP,(k-1)*1.207)*between(0.116,0.208)
				end.y+=between(0.064,0.22)
				spray(mid.lerp(p,0.352),end,between(0.12,0.192),between(-1.42,1.42),color)
	var verts=trunk.vertices
	var norms=trunk.normals
	var colors=trunk.colors
	var coords=PackedVector2Array()
	coords.resize(verts.size())
	coords.fill(Vector2(-1,-1))
	coords.append_array(uv)
	verts.append_array(sprays.vertices)
	norms.append_array(sprays.normals)
	colors.append_array(sprays.colors)
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=verts
	arr[Mesh.ARRAY_NORMAL]=norms
	arr[Mesh.ARRAY_COLOR]=colors
	arr[Mesh.ARRAY_TEX_UV]=coords
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

func batch(root,mesh,poses,tints,mat,shadows=true):
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_colors=true
	m.mesh=mesh
	m.instance_count=poses.size()
	for i in poses.size():
		m.set_instance_transform(i,poses[i])
		m.set_instance_color(i,tints[i])
	var node=MultiMeshInstance3D.new()
	node.multimesh=m
	node.material_override=mat
	if not shadows:
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node

func grow(root,terrain,kind,seed_value):
	rng.seed=seed_value
	var beach=kind==2
	for pine in [true,false]:
		var mesh=tree(pine)
		var mat=ShaderMaterial.new()
		mat.shader=LEAVES
		mat.set_shader_parameter("sprig",Patterns.texture("needle" if pine else "leaf"))
		var poses=[]
		var tints=[]
		for i in 455:
			var side=1 if i%2 else -1
			var width=between(0.77,1.31)
			var h=between(4.6,11.3)
			var x=side*between(28,49)
			var z=between(-32,11)
			if i>=126:
				x=between(-97,97)
				z=between(-95,-35 if beach else -30)
				h=between(2.8,6.7)
			elif i>=79:
				x=side*between(19.6,48)
				z=between(-34.3,-28.5)
				h=between(2.48,9.71)
			elif i<22:
				x=side*between(24.5,32)
				z=between(-20,10)
				h=between(0.78,3.2)
				width*=1.42
			elif z>2:
				h*=0.68
			if kind in [2,3] and i>=389:
				x=between(-43,43)
				z=between(-54,-43.8) if beach else between(-45,-32)
				h=between(2.4,5.6)
			if beach and z< -18 and z> -42:
				continue
			if kind==0 and absf(x)<34 and z< -20 and z> -30:
				continue
			var y=terrain.floor_at(x,z)
			var pos=Vector3(x,y-h*0.057-0.11,z)
			if beach and z< -18 and pos.y<0.14:
				continue
			var basis=Basis(Vector3.UP,between(0,TAU))*Basis.from_scale(Vector3(width,1,width)*h)
			poses.append(Transform3D(basis,pos))
			var color=Color("234438").lerp(Color("77814a") if pine else Color("a8a04e"),between(0.08,0.89))
			if not pine and i%6==1:
				color=Color("99612d").lerp(Color("ce963c"),rng.randf())
			tints.append(color)
		population+=poses.size()
		boughs.append(batch(root,mesh,poses,tints,mat))
	groundcover(root,beach)

func groundcover(root,beach):
	var tuft=Geo.new()
	for j in 17:
		var a=j*2.399
		var ray=Vector3(cos(a),0,sin(a))
		var base=ray*between(0.04,0.41)
		var width=ray.cross(Vector3.UP)*between(0.015,0.038)
		var h=between(0.4,1)
		var tip=base+ray*(1.16-h)*0.81+Vector3.UP*h
		var mid=base.lerp(tip,0.59)+Vector3.UP*0.066-ray*0.066
		tuft.quad(base-width,base+width,mid+width*0.61,mid-width*0.61,Color("a39979"))
		tuft.tri(mid-width*0.61,mid+width*0.61,tip,Color("fff4d4"))
	var poses=[]
	var tints=[]
	var stones=Wood.new()
	var wild=FastNoiseLite.new()
	wild.frequency=0.237
	wild.seed=413
	for i in 15840:
		var x=between(-34,34)
		var z=between(-21.4,19.7)
		if beach and z< -17.9:
			continue
		var verge=max(absf(x)*0.67,absf(z))
		var mass=wild.get_noise_2d(x,z)*0.86+smoothstep(10.4,19.1,verge)*0.52
		var path=absf(z+0.72*sin(x*0.21))
		if mass<between(-0.21,0.76) or path<between(1.24,3.16):
			continue
		var p=Vector3(x,0,z)
		var h=between(0.06,0.26)+smoothstep(12.8,20.0,verge)*between(0.18,0.74)
		if i%32==0:
			stones.oval(p,Vector3(0.731,0.396,0.52)*h,Color("6f6656").lerp(Color("aaa18d"),rng.randf()),6,3,between(-0.4,0.4))
			continue
		poses.append(Transform3D(Basis(Vector3.UP,between(0,TAU)).scaled(Vector3.ONE*h),p))
		tints.append(Color("676d3c").lerp(Color("d5b776"),clampf(0.55-0.47*mass+between(-0.34,0.34),0,1)))
	patches=poses.size()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/terrain/sedge.gdshader")
	weeds=batch(root,tuft.mesh(),poses,tints,mat,false)
	stones.build(root)
