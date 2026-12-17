extends RefCounted

# Short reaches share one mesh, so distant shingle and reeds can be culled.
const Geometry=preload("res://gorge/geometry.gd")
var rng=RandomNumberGenerator.new()

func shingle(g,p,r):
	var flat=rng.randf_range(0.43,0.96)
	var color=Color("4f514b").lerp(Color("928774"),rng.randf())
	var top=p+Vector3(r*0.13,r*flat,0)
	var start=rng.randf()*TAU
	var first=p+Vector3(cos(start)*r,-0.24*r,sin(start)*r)
	var a=first
	for j in 6:
		var angle=start+(j+1)*TAU/6.0
		var b=p+Vector3(cos(angle),-0.25,sin(angle))*r*rng.randf_range(0.73,1.29) if j<5 else first
		var c=a.lerp(top,0.58)
		var d=b.lerp(top,0.58)
		c.y+=r*0.119
		d.y+=r*0.119
		g.quad(a,b,d,c,color.darkened(0.145))
		g.tri(c,d,top,color)
		a=b

func sedge(g,p,h):
	var color=Color("445338").lerp(Color("ac9754"),rng.randf())
	for j in 7:
		var a=j*2.4
		var side=Vector3(cos(a),0,sin(a))
		var root=p+side*h*0.21
		var edge=Vector3(-side.z,0,side.x)*h*0.117
		var tip=root+(Vector3.UP*rng.randf_range(0.57,1.2)+side*0.47+Vector3.RIGHT*0.25)*h
		g.tri(root-edge,root+edge,tip,color)

func place(parent,region,outskirts):
	rng.seed=2513
	var river=region.river
	var begin=region.station[0]-17.0
	while begin<region.station[7]+15:
		var g=Geometry.new()
		for j in 75:
			var d=begin+rng.randf()*21.0
			var center=river.sample_baked(d)
			var tangent=river.sample_baked(d+0.5)-river.sample_baked(d-0.5)
			var along=Vector2(tangent.x,tangent.z).normalized()
			var outward=along.orthogonal()*(-1 if j%2 else 1)
			var grassy=rng.randf()<0.48
			var offset=rng.randf_range(2.05,2.86) if grassy else rng.randf_range(1.84,2.33)
			var base=Vector2(center.x,center.z)+outward*offset
			if region.centers.any(func(c):return c.distance_squared_to(base)<17):
				continue
			for k in rng.randi_range(5,14):
				var q=base+along*rng.randfn(0,0.412)+outward*rng.randfn(0,0.112)
				var bank=region.water_distance(q)
				if bank<1.736 or bank>3.18 or outskirts.occupied(q):
					continue
				var p=Vector3(q.x,region.ground(q)-0.017,q.y)
				if grassy:
					sedge(g,p,rng.randf_range(0.083,0.209))
				else:
					shingle(g,p,rng.randf_range(0.05,0.149))
		if not g.vertices.is_empty():
			var patch=g.build(parent,region.masonry)
			patch.visibility_range_end=87.0
		begin+=21.0
