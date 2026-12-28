extends SubViewport
const Geo=preload("res://gorge/geometry.gd")
const War=preload("res://jingzhou/war.gd")
const Pixel=preload("res://skirmish/pixel/company.gd")
var lens=Camera3D.new()
var world=Node3D.new()
var vessels=[[],[]]
var surface=ShaderMaterial.new()
var battle
var pixels=Pixel.new()
var near=false
var ranks=1
var clock=0.

func setup(sim):
	battle=sim
	size=Vector2i(1440,900)
	own_world_3d=true
	msaa_3d=Viewport.MSAA_2X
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
	env.fog_density=.009
	env.fog_sky_affect=0.
	lens.environment=env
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
			vessels[side].append(vessel(side,k,sim.hulls[side][k].kind))
	update(0.)

func shore():
	var g=Geo.new()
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
		g.crown(Vector3(x,-.55,z),rng.randf_range(1.6,2.8),rng.randf_range(1.6,2.25),Color("898058"),8)
		g.crown(Vector3(x,-.22,z+1.92),.78,rng.randf_range(.35,.9),Color("82765c"),6)
		for k in 4:
			var p=Vector3(x,.55,z-rng.randf()*6.)
			var r=rng.randf_range(.6,1.8)
			g.box(p,Vector3(.12,2,.12),Color("66442c"))
			var shade=[Color("1d392e"),Color("435427"),Color("855623"),Color("122f2c")][rng.randi()%4]
			for layer in 3:
				g.crown(p+Vector3.UP*(.46+layer*r*.42),r*(.8-layer*.16),r*1.03,shade.lightened(.034*layer),7,.09)
	for x in [-16,-9,8,14]:
		g.hall(Vector3(x,.85,-14.5),3.3,2 if x==8 else 1,Color("394a47"))
	for x in [-12,11]:
		for j in 24:
			g.box(Vector3(x,.57,-15+j*.27),Vector3(3.44,.18,.252),Color("643827").lightened(.018*(j%4)))
		for s in [-1,1]:
			g.box(Vector3(x+s*1.58,.98,-10.9),Vector3(.086,.072,3.6),Color("442722"))
		for j in 4:
			for sign_x in [-1,1]:g.box(Vector3(x+sign_x*1.58,.21,-12.4+j*1.13),Vector3(.15,1.88,.15),Color("523928"))
	g.build(world)

func beam(g,a,b,width,col):
	var along=(b-a).normalized()
	var edge=along.cross(Vector3.UP).normalized()*width
	var up=along.cross(edge)*width
	var ring=[edge,up,-edge,-up]
	for j in 4:g.quad(a+ring[j-1],a+ring[j],b+ring[j],b+ring[j-1],col)

func vessel(side,k,kind):
	var actor=Node3D.new()
	world.add_child(actor)
	var g=Geo.new()
	var size_factor=[.94,1.05,1.13,.96,.94][kind]
	actor.scale=Vector3.ONE*size_factor
	var faction=battle.clash.sides[side]
	var dye=War.COLOR[faction]
	var gold=Color("d7a253")
	var wood=Color("6b3523")
	var black=Color("322523")
	var trim=Color("293e40")
	var stations=[Vector3(-1.96,.58,.78),Vector3(-1.56,.78,.62),Vector3(-.6,.86,.54),Vector3(.85,.83,.55),Vector3(1.65,.59,.73),Vector3(2.35,.025,1.04)]
	for j in range(1,stations.size()):
		var a=stations[j-1]
		var b=stations[j]
		for sign_x in [-1,1]:
			var prev=Vector3(0,.49,a.x)
			var next=Vector3(0,.49,b.x)
			for lay in 7:
				var h=[0.,.09,.32,.37,.48,.7,1.1][lay]
				var u=Vector3(a.y*sign_x*(1.-h*.38),a.z-h,a.x)
				var v=Vector3(b.y*sign_x*(1.-h*.38),b.z-h,b.x)
				g.quad(prev,u,v,next,[Color("ae7543"),gold,dye,gold,wood,black,wood][lay])
				prev=u
				next=v
	g.box(Vector3(0,.46,-.2),Vector3(1.35,.1,3.44),wood)
	for sign_x in [-1,1]:
		for n in 7:
			var z=-1.35+n*.4
			g.box(Vector3(.72*sign_x,.76,z),Vector3(.052,.49,.052),gold)
			g.box(Vector3(.72*sign_x,.83,z),Vector3(.068,.23,.345),dye)
			beam(g,Vector3(.55*sign_x,.57,z),Vector3(1.32*sign_x,.015,z-.44),.035,Color("b08554"))
		g.box(Vector3(.72*sign_x,.98,0),Vector3(.077,.065,2.94),black)
	g.hall(Vector3(0,.52,-1.14),1.26,2 if kind==2 else 1,trim)
	if kind==0:g.box(Vector3(0,.41,2.05),Vector3(.22,.2,1.35),black)
	if kind==4:
		for x in [-.32,.32]:
			for z in [.45,.91,1.37]:
				g.box(Vector3(x,.76,z),Vector3(.54,.43,.42),Color("c09b58"))
				g.box(Vector3(x,.76,z),Vector3(.07,.455,.435),wood)
	var mast=[3.6,4.15,4.59,3.35,3.63][kind]
	g.box(Vector3(0,mast*.5,-.08),Vector3(.083,mast,.083),black)
	for j in 8:
		var a=float(j)/8.
		var b=float(j+1)/8.
		var col=Color("e9cca0") if j not in [1,6] else dye
		for s in [-1,1]:
			var l=Vector3(s*(1.13-a*.4),1.26+(mast-1.64)*a,-.09).rotated(Vector3.UP,.87)
			var r=Vector3(s*(1.13-b*.4),1.26+(mast-1.64)*b,-.09).rotated(Vector3.UP,.87)
			var c=Vector3(0,l.y,.28)
			var d=Vector3(0,r.y,.28)
			g.quad(l,c,d,r,col)
			beam(g,l,c,.024,wood)
	for s in [-1,1]:beam(g,Vector3(0,mast-.32,-.08),Vector3(.5*s,.64,-1.69),.015,wood)
	var banner=MeshInstance3D.new()
	banner.mesh=QuadMesh.new()
	banner.mesh.size=Vector2(1.37,.57)
	banner.position=Vector3(0,mast-.03,-.74)
	banner.rotation.y=PI/2
	var cloth=ShaderMaterial.new()
	cloth.shader=preload("res://gorge/banner.gdshader")
	cloth.set_shader_parameter("tint",dye)
	cloth.set_shader_parameter("phase",float(k))
	banner.material_override=cloth
	actor.add_child(banner)
	g.build(actor)
	var mat=pixels.material(1,faction)
	for j in (2 if kind==4 else 6):
		var sailor=MeshInstance3D.new()
		sailor.mesh=pixels.quad
		sailor.material_override=mat
		sailor.scale=Vector3.ONE*.39
		sailor.position=Vector3((.52 if j%2 else -.52),.51,.23+.41*(j/2))
		sailor.extra_cull_margin=1.8
		actor.add_child(sailor)
	return actor

func update(delta):
	clock+=delta
	var close=near and not battle.result
	var distance=1.+.14*(ranks-1)
	lens.position=Vector3(0,10 if close else 14*distance,16 if close else 24*distance)
	lens.look_at(Vector3(0,.32,0))
	var wakes=PackedVector4Array()
	for side in 2:
		for k in vessels[side].size():
			var h=battle.hulls[side][k]
			var ship=vessels[side][k]
			var sink=clampf((battle.tick-h.sunk)*.07,0.,1.) if not h.hp else 0.
			var x=.94*h.x+maxf(0.,3.5-battle.hulls[side][k%3].x)*.41
			ship.position=Vector3(x*(-1. if side==0 else 1.),.045*sin(clock*2.+k*3.)-sink*4.,(h.lane-1)*4.8+(k/3)*.75)
			ship.rotation=Vector3(.028*cos(clock*2.41+k),PI*(.5 if side==0 else -.5)+.11*sin(clock*.56+k),.04*sin(clock*1.58+side+k)+sink*.65)
			ship.visible=sink<1
			wakes.append(Vector4(ship.position.x,ship.position.z,1 if side==0 else -1,(1.-sink)*ship.scale.x))
	wakes.resize(14)
	surface.set_shader_parameter("fleet",wakes)

func point(side,k,height=1.):
	return vessels[side][k].position+Vector3.UP*height
