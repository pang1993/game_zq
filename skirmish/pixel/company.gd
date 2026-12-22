extends RefCounted

# Frame rectangles in source pixels (left, top, right, sole), followed by
# the horizontal pivot. Anchor on the saddle or belt, not the weapon tip.
const FRAMES=[
	[[10,4,308,290,129],[323,6,613,290,437],[643,4,921,290,746],[934,13,1254,283,1056]],
	[[16,305,265,606,135],[323,304,582,606,444],[639,305,893,606,746],[920,324,1248,602,1041]],
	[[16,617,262,918,135],[323,622,573,918,442],[636,622,886,918,749],[919,627,1244,916,1048]],
	[[14,948,275,1226,140],[312,949,564,1226,442],[606,946,884,1221,740],[913,944,1247,1219,1065]],
	[[4,439,412,871,199],[431,441,855,871,640],[869,449,1306,860,1085],[1310,438,1766,871,1522]],
	[[5,10,410,376,186],[418,8,824,378,601],[832,8,1254,369,1020],
	 [6,399,368,810,190],[425,447,813,810,599],[825,447,1254,810,1017],
	 [15,832,398,1237,201],[443,832,811,1237,612],[903,832,1212,1237,1024],
	 # Frames 9–16 on the gallop sheet. The bottom is the ground plane,
	 # including the air under the hooves in the two suspension phases.
	 [4,22,452,405,243],[456,22,893,400,685],[907,22,1335,400,1129],[1361,22,1774,401,1574],
	 [21,468,450,845,243],[458,468,891,846,685],[896,468,1333,846,1129],[1338,468,1774,850,1574]],
	[[3,0,408,420,196],[433,0,853,420,640],[869,0,1307,413,1085],[1310,0,1774,419,1520]]
]
const SOURCE=["troops","troops","troops","troops","aux","hero","aux"]
const SCALE=[1.65/280,1.65/285,1.65/285,2.52/260,2.52/413,3.56/345,3.46/403]
const Patterns=preload("res://skirmish/terrain/patterns.gd")
var materials=[]
var batches=[]
var officers=[]
var quad=QuadMesh.new()
var active=false
var dust=MultiMeshInstance3D.new()

func material(kit,faction,leader=false):
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/pixel/unit.gdshader")
	mat.set_shader_parameter("sheet",Patterns.texture(SOURCE[kit],"pixel"))
	if kit==5:
		mat.set_shader_parameter("gallop",Patterns.texture("gallop","pixel"))
	mat.set_shader_parameter("kit",kit)
	mat.set_shader_parameter("faction",faction)
	mat.set_shader_parameter("leader",leader)
	mat.set_shader_parameter("scale_px",SCALE[kit]*(1.43 if leader and kit==3 else 1.0))
	var rects=PackedVector4Array()
	var pivots=PackedFloat32Array()
	for f in FRAMES[kit]:
		rects.append(Vector4(f[0],f[1],f[2],f[3]))
		pivots.append(f[4])
	rects.resize(17)
	pivots.resize(17)
	mat.set_shader_parameter("rects",rects)
	mat.set_shader_parameter("pivots",pivots)
	materials.append(mat)
	return mat

func setup(legion):
	# Both styles reuse the live MultiMesh transforms and combat events.
	for team in 2:
		var faction=legion.sim.clash.sides[team]
		for kit in 5:
			var mat=material(kit,faction)
			for lane in 3:
				bind_batch(legion.nodes[legion.groups[team*3+lane][kit]],mat)
			if kit==1:
				bind_batch(legion.nodes[legion.fallen[team]],mat)
		var mounted=[legion.riders[team]]
		for idx in legion.deputies:
			if idx/3==team:
				mounted.append(legion.deputies[idx])
		for general in mounted:
			if general==null:
				continue
			var sprite=MeshInstance3D.new()
			sprite.mesh=quad
			var kit={0:5,6:6}.get(general.officer,3)
			sprite.material_override=material(kit,faction,true)
			sprite.extra_cull_margin=4
			general.add_child(sprite)
			general.sprite=sprite
			officers.append(general)
	# A single batch of sunlit dust in the volume around the gate.
	var motes=MultiMesh.new()
	motes.transform_format=MultiMesh.TRANSFORM_3D
	motes.mesh=quad
	motes.instance_count=840
	var rng=RandomNumberGenerator.new()
	rng.seed=227
	for i in motes.instance_count:
		var at=Vector3(rng.randf_range(-22,22),rng.randf_range(0.15,7),rng.randf_range(-16,16))
		motes.set_instance_transform(i,Transform3D(Basis.IDENTITY,at))
	dust.multimesh=motes
	dust.material_override=ShaderMaterial.new()
	dust.material_override.shader=preload("res://skirmish/pixel/dust.gdshader")
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	legion.world.add_child(dust)

func bind_batch(node,mat):
	batches.append([node,node.multimesh.mesh,node.material_override,mat])

func switch(enabled):
	active=enabled
	dust.visible=enabled
	for pair in batches:
		var node=pair[0]
		node.multimesh.mesh=quad if enabled else pair[1]
		node.material_override=pair[3] if enabled else pair[2]
		node.extra_cull_margin=3 if enabled else 0
	for general in officers:
		for child in general.get_children():
			child.visible=enabled if child==general.sprite else not enabled

func focus(clock,subject):
	for mat in materials:
		mat.set_shader_parameter("clock",clock)
		mat.set_shader_parameter("subject",subject)
