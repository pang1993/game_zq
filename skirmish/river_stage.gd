extends SubViewport
const Stone=preload("res://skirmish/armour.gd")
const War=preload("res://jingzhou/war.gd")
const Pixel=preload("res://skirmish/pixel/company.gd")
var lens=Camera3D.new()
var world=Node3D.new()
var vessels=[[],[]]
var surface=ShaderMaterial.new()
var battle
var pixels=Pixel.new()
var flotilla=preload("res://skirmish/pixel/flotilla.gd").new()
var cinema=ShaderMaterial.new()
var near=false
var ranks=1
var clock=0.

func setup(sim):
	battle=sim
	size=Vector2i(1440,900)
	own_world_3d=true
	msaa_3d=Viewport.MSAA_DISABLED
	add_child(world)
	world.add_child(lens)
	lens.fov=41
	lens.current=true
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("f9deaf")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e3efff")
	env.ambient_light_energy=.43
	env.fog_enabled=true
	env.fog_light_color=Color("b8c6c4")
	env.fog_density=.004
	env.fog_sky_affect=0.
	lens.environment=env
	var grade=MeshInstance3D.new()
	grade.mesh=QuadMesh.new()
	grade.mesh.size=Vector2(2,2)
	cinema.shader=preload("res://skirmish/pixel/cinema.gdshader")
	cinema.render_priority=-100
	grade.material_override=cinema
	grade.position.z=-1
	grade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.add_child(grade)
	var sun=DirectionalLight3D.new()
	sun.light_color=Color("ffdfb1")
	sun.light_energy=.83
	sun.rotation_degrees=Vector3(-42,-38,0)
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=64
	world.add_child(sun)
	var water=MeshInstance3D.new()
	var plane=PlaneMesh.new()
	plane.size=Vector2(130,120)
	water.mesh=plane
	surface.shader=preload("res://skirmish/river_water.gdshader")
	surface.set_shader_parameter("flow",1. if sim.clash.down==0 else -1.)
	water.material_override=surface
	world.add_child(water)
	shore()
	for side in 2:
		ranks=maxi(ranks,ceili(sim.hulls[side].size()/3.))
		for k in sim.hulls[side].size():
			vessels[side].append(vessel(side,sim.hulls[side][k].kind))
	update(0.)

func shore():
	var g=Stone.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=721+battle.clash.at
	for j in 3:
		for i in 26:
			var x=i*4.-54.+rng.randf_range(-2,2)
			var z=-25.-j*11.+rng.randf_range(-4,4)
			g.crown(Vector3(x,-2,z),rng.randf_range(6,10),rng.randf_range(5,10)+j*4.,[Color("5f7562"),Color("667b75"),Color("758485")][j],9,2.)
	for j in 140:
		var x=j*.5-35.
		var z=-14.+1.4*sin(x*.24)+.45*sin(x)
		g.box(Vector3(x,-.18,z-2.6),Vector3(.61,1.7,7.1),Color("65573a"))
		g.oval(Vector3(x,.04,z),Vector3(1.55,rng.randf_range(.41,1.12),2.1),Color("465026"),9,5)
		for i in 6:
			var c=Color("2d3e23").lerp(Color("97923e"),rng.randf())
			var offset=rng.randf_range(-1.,1.5)
			var tuft=rng.randf_range(.23,.72)
			g.oval(Vector3(x,.64, z+offset),Vector3(tuft,.76*tuft,.84*tuft),c,6,4)
		for i in 4:
			var r=rng.randf_range(.18,.69)
			var rock=Color("48484a").lerp(Color("948663"),rng.randf())
			g.oval(Vector3(x+r,.02,z+1.73+rng.randf_range(-.4,.65)),Vector3(r,.69*r,r*.83),rock,7,4,rng.randf_range(-.3,.3))
	var grove=preload("res://skirmish/terrain/grove.gd").new()
	grove.rng.seed=818
	for pine in [true,false]:
		var leaves=ShaderMaterial.new()
		leaves.shader=grove.LEAVES
		leaves.set_shader_parameter("sprig",grove.Patterns.texture("needle" if pine else "leaf"))
		var poses=[]
		var tints=[]
		for i in 102:
			var x=rng.randf_range(-32,32)
			var z=-14.+1.4*sin(x*.24)+.45*sin(x)-rng.randf_range(.8,6.)
			var h=rng.randf_range(2.5,6.8)
			var basis=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*h)
			poses.append(Transform3D(basis,Vector3(x,.33,z)))
			var tone=Color("154035").lerp(Color("8f8c39"),rng.randf())
			if not pine and i%3==0:tone=Color("992e1a").lerp(Color("eb9833"),rng.randf())
			tints.append(tone)
		grove.batch(world,grove.tree(pine),poses,tints,leaves)
	for x in [-16,-9,8,14]:
		g.hall(Vector3(x,.85,-14.5),3.3,2 if x==8 else 1,Color("394a47"))
	for x in [-12,11]:
		for j in 24:
			g.box(Vector3(x,.57,-15+j*.27),Vector3(3.44,.18,.252),Color("643827").lightened(.018*(j%4)))
		for s in [-1,1]:
			g.box(Vector3(x+s*1.58,.98,-10.9),Vector3(.086,.072,3.6),Color("442722"))
		for j in 4:
			for sign_x in [-1,1]:g.box(Vector3(x+sign_x*1.58,.21,-12.4+j*1.13),Vector3(.15,1.88,.15),Color("523928"))
	var stone=ShaderMaterial.new()
	stone.shader=preload("res://skirmish/stonework.gdshader")
	stone.set_shader_parameter("gravel",Stone.Patterns.texture("alluvium"))
	stone.set_shader_parameter("full_scale",true)
	g.build(world,stone)

func vessel(side,kind):
	var actor=Node3D.new()
	world.add_child(actor)
	var faction=battle.clash.sides[side]
	for front in [false,true]:flotilla.layer(actor,kind,faction,side,front)
	var crew=[[0,1,0],[2,2,2],[2,1,2],[0,1,1,0],[1,1]][kind]
	for j in crew.size():
		var sailor=MeshInstance3D.new()
		sailor.mesh=pixels.quad
		sailor.material_override=pixels.material(crew[j],faction,true)
		sailor.scale=Vector3.ONE*.74
		var sign_x=1 if side==0 else -1
		sailor.position=Vector3((71-j*12-48)*sign_x*flotilla.PX,12*flotilla.PX,.08)
		sailor.rotation.y=sign_x*PI*.5
		sailor.extra_cull_margin=2.
		actor.add_child(sailor)
	return actor

func update(delta):
	clock+=delta
	var close=near and not battle.result
	var distance=1.+.19*(ranks-1)
	lens.position=Vector3(0,14.2 if close else 17.5*distance,17.9 if close else 22.5*distance)
	lens.look_at(Vector3(0,.58,1.12 if close else .56))
	cinema.set_shader_parameter("distance_to_focus",lens.position.length())
	surface.set_shader_parameter("clock",clock)
	var wakes=PackedVector4Array()
	for side in 2:
		for k in vessels[side].size():
			var h=battle.hulls[side][k]
			var ship=vessels[side][k]
			var sink=clampf((battle.tick-h.sunk)*.07,0.,1.) if not h.hp else 0.
			var x=.94*h.x+.7*(k/3)+maxf(0.,3.5-battle.hulls[side][k%3].x)*.41
			var size_factor=[.96,1.06,1.13,.96,.94][h.kind]
			var sign_x=1 if side==0 else -1
			var bob=roundf(sin(clock*2.+k*3.)*1.4)*flotilla.PX
			ship.position=Vector3(-x*sign_x,.14+bob-sink*4.,[-6.75,0.,5.8][h.lane]+(k/3)*.18)
			ship.basis=lens.basis.rotated(lens.basis.z,sink*sign_x*.65).scaled(Vector3.ONE*size_factor)
			ship.visible=sink<1
			var frame=(int(clock*6)+k)%4
			ship.get_child(0).frame=frame
			ship.get_child(1).frame=frame
			var severity=2 if h.hp*3<h.maxhp else (1 if h.hp*3<2*h.maxhp else 0)
			if ship.get_meta("damage",0)!=severity:
				for j in 2:
					ship.get_child(j).texture=flotilla.texture(h.kind,battle.clash.sides[side],j==1,severity)
				ship.set_meta("damage",severity)
			var impact=0.
			var strike=false
			for shot in battle.shots:
				if shot.side==side and shot.source==k and battle.tick-shot.tick<5:strike=true
				if shot.side!=side and shot.target==k and battle.tick>=shot.due:
					impact=maxf(impact,1.-(battle.tick-shot.due)*.17)
			if not preload("res://skirmish/sound.gd").reduced:
				ship.rotate_object_local(Vector3.BACK,sign_x*(.024*sin(clock*1.85+k)+.089*impact+severity*.014))
				ship.position.x-=sign_x*impact*.21
			ship.position.y-=severity*.055
			for j in ship.get_child_count()-2:
				var sailor=ship.get_child(j+2)
				sailor.material_override.set_shader_parameter("rider_pose",Vector4(0.,float(strike),impact,j*.3))
			wakes.append(Vector4(ship.position.x,ship.position.z,sign_x,(1.-sink)*size_factor))
	wakes.resize(14)
	surface.set_shader_parameter("fleet",wakes)

func point(side,k,height=1.):
	return vessels[side][k].position+Vector3.UP*height
