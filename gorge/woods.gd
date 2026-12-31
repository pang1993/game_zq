extends RefCounted

# Round clumps at several heights share one mesh per species. Grouping by
# location lets the renderer skip trees outside a close camera's frustum.
var material=ShaderMaterial.new()
var batches={}
var groups=[[],[]]
var gardens=[]
var full_meshes=[]
var distant_meshes=[]
var distant=false
var rng=RandomNumberGenerator.new()

func clump(st,center,radius,rings,sides=7):
	var previous=[]
	for j in rings.size():
		var row=[]
		var h=rings[j].y
		var r=rings[j].x
		for n in sides:
			var a=TAU*n/sides+0.16*j
			# A stable, irregular perimeter keeps neighbouring crowns from matching.
			var variation=sin(7.24*n+2.63*j+center.y*11.0)
			var radial=r*(1.0+variation*0.153)
			var v=Vector3(cos(a)*radial,h+0.114*r*variation,sin(a)*radial)
			row.append(v)
		if previous:
			for n in sides:
				var strip=[]
				if row[n-1]!=row[n]:
					strip.append_array([previous[n-1],row[n-1],row[n]])
				if previous[n-1]!=previous[n]:
					strip.append_array([previous[n-1],row[n],previous[n]])
				for v in strip:
					st.set_normal((v+Vector3.UP*0.23).normalized())
					st.add_vertex(center+v*radius)
		previous=row

func tree_mesh(pine,low=false):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	if not low:
		st.set_uv(Vector2.RIGHT)
		clump(st,Vector3.ZERO,Vector3(0.085,1,0.085),[Vector2(1.25,-0.45),Vector2(0.64,0.998)],5)
		st.set_uv(Vector2.ZERO)
	if low:
		var wide=0.732 if pine else 1.031
		var top=1.51 if pine else 1.08
		clump(st,Vector3.UP*0.795,Vector3(wide,1,wide),[Vector2(0,-0.98),Vector2(1,-0.264),Vector2(0.69,0.488),Vector2(0,top)],5)
	elif pine:
		var branch=[Vector2(0.21,-0.51),Vector2(1,-0.33),Vector2(0.55,0.36),Vector2(0,1.61)]
		for j in 3:
			var radius=0.74-0.13*j
			clump(st,Vector3(0.04*j,0.56+j*0.404,0),Vector3(radius,0.64,radius),branch)
	else:
		var crown=[Vector2(0,-1),Vector2(0.92,-0.38),Vector2(0.95,0.38),Vector2(0.55,0.85),Vector2(0,1.02)]
		clump(st,Vector3(-0.1,1.21,0),Vector3(0.727,0.78,0.726),crown)
		clump(st,Vector3(0.44,1.01,0.32),Vector3(0.571,0.625,0.569),crown)
		clump(st,Vector3(-0.42,0.918,-0.438),Vector3(0.51,0.604,0.564),crown)
	st.index()
	return st.commit()

# Swap shared canopy geometry only at the zoom transition. The instance
# positions, colours and patch culling remain identical at both scales.
func update_detail(distance):
	if distant==(distance>118.0):
		return
	distant=distance>118.0
	var meshes=distant_meshes if distant else full_meshes
	for species in groups.size():
		for group in groups[species]:
			group.mesh=meshes[species]

func plant(q,h,r,pine,autumn):
	var key=Vector3i(floori(q.x/26.0),int(pine),floori(q.y/26.0))
	if not batches.has(key):
		batches[key]=[]
	var color=Color("2d4939").lerp(Color("697845"),rng.randf())
	if pine:
		color=Color("193e38").lerp(Color("406141"),rng.randf())
	if autumn:
		color=Color("794728").lerp(Color("aa7535"),rng.randf())
	var basis=Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3(1,rng.randf_range(0.81,1.245),1)*r)
	batches[key].append([Transform3D(basis,Vector3(q.x,h-r*0.067,q.y)),color])

func place(parent,region,outskirts):
	rng.seed=217
	for i in 7560:
		var p=Vector2(rng.randf_range(-179,178),rng.randf_range(-106,103))
		if i>=3660: p=Vector2(rng.randf_range(-150,255),rng.randf_range(-290,-95))
		if region.wide:p=Vector2(rng.randf_range(-403,400),rng.randf_range(-350,215))
		var h=region.ground(p)
		if h<0.4 or h>10:
			continue
		var plain=h<1.23
		if plain and rng.randf()<0.58:
			continue
		var pine=not plain and rng.randf()<0.46
		var fall=rng.randf()<0.061
		for k in (13 if plain else 21):
			var q=p+Vector2(rng.randfn(0,1.19),rng.randfn(0,0.88))
			var y=region.ground(q)
			if y<0.37 or region.centers.any(func(c):return q.distance_squared_to(c)<60) or outskirts.occupied(q):
				continue
			plant(q,y,rng.randf_range(0.158,0.418),pine,fall and k%4!=0)
	# Plant the town fringes separately so buildings and waterways stay clear.
	for i in region.centers.size():
		var radius=[7.6,6.3,5.0][region.SITES[i][1]]
		for j in 18:
			var p=region.centers[i]+Vector2.from_angle(TAU*j/18.0)*rng.randf_range(radius,radius+3.1)
			for n in 7:
				var q=p+Vector2(rng.randfn(0,0.59),rng.randfn(0,0.51))
				var y=region.ground(q)
				if y<0.42 or region.centers.any(func(c):return q.distance_to(c)<radius-0.4) or outskirts.occupied(q):
					continue
				plant(q,y,rng.randf_range(0.139,0.377),j%3==1,j%7==2 and n%3!=1)
	# Use the actual empty plots in the town mesh, including its yaw and scale.
	for garden in gardens:
		var p=garden[0]
		plant(Vector2(p.x,p.z),p.y,garden[1],false,false)
	gardens.clear()
	# The detailed quay supplies its own orchards. Clear only overlaps after
	# placement so the seeded layout of the other settlements stays stable.
	var centre=region.centers[7]
	for batch in batches.values():
		for j in range(batch.size()-1,-1,-1):
			var at=batch[j][0].origin
			var delta=Vector2(at.x,at.z)-centre
			if delta.length_squared()>225.:
				continue
			var p=delta.rotated(region.site_rotation(7))
			if (absf(p.x)<6.2 and p.y>4.48 and p.y<7.95) or (absf(p.x)>=5.9 and absf(p.x)<11.15 and p.y>2.57 and p.y<6.76):
				batch.remove_at(j)
	full_meshes=[tree_mesh(false),tree_mesh(true)]
	distant_meshes=[tree_mesh(false,true),tree_mesh(true,true)]
	material.shader=preload("res://gorge/foliage.gdshader")
	material.set_shader_parameter("grain",region.grain)
	for key in batches:
		var batch=batches[key]
		if batch.is_empty():
			continue
		var trees=MultiMesh.new()
		trees.transform_format=MultiMesh.TRANSFORM_3D
		trees.use_colors=true
		trees.mesh=full_meshes[key.y]
		groups[key.y].append(trees)
		trees.instance_count=batch.size()
		for j in batch.size():
			trees.set_instance_transform(j,batch[j][0])
			trees.set_instance_color(j,batch[j][1])
		var node=MultiMeshInstance3D.new()
		node.multimesh=trees
		node.material_override=material
		parent.add_child(node)
	batches.clear()
