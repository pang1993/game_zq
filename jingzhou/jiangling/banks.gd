extends RefCounted

const Grove=preload("res://skirmish/terrain/grove.gd")
const Geo=preload("res://gorge/geometry.gd")
const Shore=preload("res://gorge/shore.gd")
var grove=Grove.new()
var rng=RandomNumberGenerator.new()

# Stems, bent leaves and silver seed heads share the rice wind shader.
func plume():
	var tuft=Geo.new()
	for i in 12:
		var ray=Vector3(cos(i*2.4),0,sin(i*2.4))
		var side=ray.cross(Vector3.UP)
		var a=ray*.11
		var b=a+Vector3.UP*rng.randf_range(.23,.49)+ray*.12
		var c=b+Vector3.UP*rng.randf_range(-.09,.28)+ray*.24
		tuft.quad(a-side*.038,a+side*.038,b+side*.021,b-side*.021,Color("9eac77"))
		tuft.tri(b-side*.021,b+side*.021,c,Color("d5d588"))
		if i%4==0:
			var end=a+Vector3.UP*rng.randf_range(.6,.85)+ray*.16
			tuft.quad(a-side*.013,a+side*.013,end+side*.008,end-side*.008,Color("dac58f"))
			for k in 4:
				var root=end+Vector3.UP*.03*k
				var tip=root+Vector3.UP*.142+side*(.071 if k%2 else -.071)+ray*.064
				tuft.tri(root-ray*.041,root+ray*.041,tip,Color("ffecd0"))
	return tuft.mesh()

func fringe(q):
	rng.seed=1223
	var shore=Shore.new()
	shore.rng.seed=933
	var rocks=Geo.new()
	var poses=[]
	var colors=[]
	# Follow the actual waterline, leaving the landing and moorings clear.
	for i in 103:
		var x0=rng.randf_range(-13.,13.)
		if x0>-.79 and x0<6.14:
			continue
		var z0=rng.randf_range(5.97,9.14)
		var height=rng.randf_range(.17,.56)
		for j in 22:
			var x=rng.randfn(x0,.38)
			var z=rng.randfn(z0,.26)
			if z<5.99 or (x>-.55 and x<5.99):
				continue
			var p=Vector3(x,q.ground(x,z)-.026,z)
			var world=q.transform*p
			var bank=q.region.water_distance(Vector2(world.x,world.z))
			if bank<1.78 or bank>3.88:
				continue
			if bank<2.05 or j%6==0:
				shore.shingle(rocks,p,rng.randf_range(.042,.167))
			else:
				var h=height*rng.randf_range(.57,1.17)
				var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*h)
				poses.append(Transform3D(basis,p))
				colors.append(Color("688045").lerp(Color("f6d487"),rng.randf()))
	rocks.build(q,q.region.masonry)
	var grass=ShaderMaterial.new()
	grass.shader=preload("res://skirmish/terrain/sedge.gdshader")
	return grove.batch(q,plume(),poses,colors,grass,false)

func shelterbelts(q):
	grove.rng.seed=397
	rng.seed=455
	# Leave the hamlets, rice terraces, rear gate and the Dangyang road open.
	var stands=[Vector2(-6.6,-1.9),Vector2(6.7,-2.2),Vector2(-10.8,1.2),Vector2(10.9,1.4),
		Vector2(-11.3,-6.7),Vector2(11.7,-6.9),Vector2(-4.4,-5.4),Vector2(4.6,-5.6),
		Vector2(-13,-13),Vector2(2,-13),Vector2(14,-14),Vector2(-5,-19),Vector2(10,-23),
		Vector2(-18,-20),Vector2(20,-18),Vector2(-16,-27),Vector2(1,-28),Vector2(18,-32)]
	var road=q.region.roads[q.SITE]
	for pine in [false,true]:
		var poses=[]
		var colors=[]
		for center in stands:
			var far=center.y< -10.
			for j in (11 if far else 6):
				var x=rng.randfn(center.x,2.85 if far else .94)
				var z=rng.randfn(center.y,1.07 if far else .58)
				if (absf(x)<6.1 and z> -4.84) or (absf(x)<9.7 and (absf(z-1.2)<1.46 or absf(z+9.2)<1.85)):
					continue
				var p=Vector3(x,q.ground(x,z)-.056,z)
				var world=q.transform*p
				if p.y<.26 or road.get_closest_point(world).distance_squared_to(world)<1.96:
					continue
				var h=rng.randf_range(1.03,2.94) if far else rng.randf_range(.78,2.15)
				var size=Vector3(.82,1.25,.82) if pine else Vector3(1.1,.96,1.1)
				poses.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(size*h),p))
				var tint=Color("21463f").lerp(Color("687643"),rng.randf()) if pine else Color("7c772c").lerp(Color("c05221"),rng.randf())
				colors.append(tint)
		var mat=ShaderMaterial.new()
		mat.shader=grove.LEAVES
		mat.set_shader_parameter("sprig",grove.Patterns.texture("needle" if pine else "leaf"))
		mat.set_shader_parameter("river_mist",true)
		grove.batch(q,grove.tree(pine),poses,colors,mat)
