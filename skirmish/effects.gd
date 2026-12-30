extends RefCounted
const Art=preload("res://skirmish/armour.gd")
var world
var sim
var cloud
var shader
var sparks
var fires=[]
var markers=[]
var shadows
var n=0
var k=0
var shadow_count=0

func instances(mesh,material,cap):
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.use_colors=true
	m.mesh=mesh
	m.instance_count=cap
	for i in cap:
		m.set_instance_color(i,Color.WHITE)
	m.visible_instance_count=0
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=m
	batch.material_override=material
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(batch)
	return m

func setup(root,battle,noise):
	world=root
	sim=battle
	for i in 12:
		var marker=MeshInstance3D.new()
		marker.mesh=PlaneMesh.new()
		marker.mesh.size=Vector2(8.87,5.64)
		marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material=ShaderMaterial.new()
		material.shader=preload("res://skirmish/signal.gdshader")
		marker.material_override=material
		world.add_child(marker)
		markers.append(marker)
	shader=ShaderMaterial.new()
	shader.shader=preload("res://skirmish/particles.gdshader")
	shader.set_shader_parameter("grain",noise)
	cloud=instances(QuadMesh.new(),shader,320)
	var flare=StandardMaterial3D.new()
	flare.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	flare.albedo_color=Color("ffe58a")
	var ember=BoxMesh.new()
	ember.size=Vector3(0.035,0.035,0.221)
	sparks=instances(ember,flare,300)
	var shade=ShaderMaterial.new()
	shade.shader=preload("res://skirmish/contact.gdshader")
	shadows=instances(PlaneMesh.new(),shade,1400)
	var brazier=Art.new()
	for x in [-1,1]:
		var p=Vector3(x*5.5,0,-17.65)
		for j in 3:
			var d=Vector3(cos(j*TAU/3),0,sin(j*TAU/3))*0.462
			brazier.link(p+d,p+Vector3.UP*1.94-d*0.77,0.074,0.061,Art.CORD)
		brazier.link(p+Vector3.UP*1.728,p+Vector3.UP*2.102,0.274,0.549,Art.IRON,10)
		brazier.link(p+Vector3.UP*2.061,p+Vector3.UP*2.116,0.556,0.557,Art.GOLD,10)
		var flame=OmniLight3D.new()
		flame.light_color=Color("ff9d44")
		flame.omni_range=4.6
		flame.light_cull_mask=2
		flame.position=p+Vector3.UP*2.48
		world.add_child(flame)
		fires.append(flame)
	brazier.build(world)

func puff(p,size,age,seed,opacity,fire=false):
	if n>=cloud.instance_count:
		return
	cloud.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3(size,size*(1.61 if fire else 0.73),1)),p))
	cloud.set_instance_custom_data(n,Color(age,seed,float(fire),opacity))
	n+=1

func shade(at,width,depth):
	var ground=Vector3(at.x,0.024,at.z)
	shadows.set_instance_transform(shadow_count,Transform3D(Basis.from_scale(Vector3(width,1,depth)),ground))
	shadow_count+=1

# Front and hind contacts in the eight-frame gallop. Reconstruct the last
# contact point from stride distance so pausing never adds extra puffs.
func hooves(rider):
	for front in [true,false]:
		var phase=fposmod(rider.stride-(.16 if front else .64),1.)
		var age=phase/.86
		if age>=1.0:
			continue
		var offset=(1.29 if front else -1.57)-phase*rider.STRIDE_LENGTH
		for i in 3:
			var side=(i-1)*(.08+.28*age)
			var at=Vector3(side,.085+age*(.18+.07*i),offset-.16*i-.26*age)
			puff(rider.transform*at,.43+.85*age,age,.31*i,.46)

func begin(t):
	n=0
	k=0
	shadow_count=0
	for marker in markers:
		marker.visible=false
	shader.set_shader_parameter("clock",t)
	for flame in fires:
		var p=flame.position
		var flicker=sin(14*t+p.x)*0.14+sin(23*t)*0.08
		flame.light_energy=1.68+flicker*1.85
		puff(p,1.03+flicker,0,p.x,1,true)
		puff(p+Vector3(0.162,0.19,0.022),0.726-flicker,0,p.x+1,1,true)
		for j in 5:
			var f=fposmod(t*0.68+j*0.2,1)
			puff(p+Vector3(0.933*f,0.883+f*2.6,0),0.835+1.36*f,f,j,0.151)

func flank(p,dir,r,id,t):
	var surge=t-r.impact
	if sim.active(r) or surge<0.58:
		var marker=markers[id]
		marker.visible=true
		marker.transform=Transform3D(dir,p+dir*Vector3(0,0.046,-0.73))
		var tint=Color("70d3ec") if r.skill==sim.CHENG else Color("ffc671")
		if r.skill>=20:
			tint=[Color("ff784c"),Color("82d9ff"),Color("d69aff"),Color("90ebbc")][r.hero%4]
		if r.skill==sim.ZHOU: tint=Color("ff6639")
		marker.material_override.set_shader_parameter("ink",tint)
		marker.material_override.set_shader_parameter("age",t-r.called)
	if t-r.burn<2.4:
		for j in 11:
			var age=fposmod(t*1.4+j*0.27,1)
			var fire=p+dir*Vector3(sin(j*7.1)*2.87,0.31+age*0.67,cos(j*12.1)*1.4-0.6)
			puff(fire,(1.41-age)*minf(1.0,2.4-(t-r.burn)),age,j,1,true)
	if surge<0.72 or t-r.shock<0.72:
		var a=minf(surge,t-r.shock)/0.72
		for j in 14:
			puff(p+dir*Vector3(3.64*cos(j*2.17),0.2+a*0.95,1.05+1.65*a*sin(j*1.84)),1.58+a,a,j,0.57)
	var impact=t-r.hit
	var step=t-r.swing
	var dust=0.174 if r.speed>0 else (0.115 if impact<0.81 else 0.0)
	if dust>0:
		for j in 15:
			var a=fposmod(t*1.43+j*0.519+id*0.181,1)
			var local=Vector3((j%8-3.5)*0.881,0.177+a*0.387,-a*2.46-1.006-(j%3)*0.95)
			puff(p+dir*local,1.2+1.31*a,a,j*0.311,dust)
	if step<0.43 and r.mode!=sim.VOLLEY:
		for j in 23:
			var dt=step-0.051*(j%4)
			if dt<0 or dt>0.283:
				continue
			var a=j*5.762+id
			var v=Vector3(2.67*cos(a),3.73+sin(3.7*a),sin(a)*3.59)
			var pos=p+dir*Vector3((j%4-1.5)*1.47,1.17,1.089)+v*dt-Vector3.UP*9.8*dt*dt
			var basis=Basis.looking_at((v-Vector3.UP*19.6*dt).normalized())
			sparks.set_instance_transform(k,Transform3D(basis.scaled(Vector3.ONE*(1-dt*2.84)),pos))
			k+=1

func end():
	cloud.visible_instance_count=n
	sparks.visible_instance_count=k
	shadows.visible_instance_count=shadow_count
