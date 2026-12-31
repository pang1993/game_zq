extends SubViewport

const Geo=preload("res://gorge/geometry.gd")
const Jiangling=preload("res://jingzhou/jiangling/town.gd")
const Region=preload("res://gorge/region.gd")
var SITES
const SHADES=[Color("a13423"),Color("af7a33"),Color("276468")]
var region
var battle_sky:Sky
var woods=preload("res://gorge/woods.gd").new()
var light=DirectionalLight3D.new()
var world=Node3D.new()
var lens=Camera3D.new()
var contact=MeshInstance3D.new()
var reflection=preload("res://gorge/reflection.gd").new()
var boat
var harbours=[]
var flags=[]
var towns={}
var sites=[]
var site_sides=[]
var eye=Vector2.ZERO
var yaw=0.0
var pitch=deg_to_rad(51)
var distance=286.0
var tour=false
var paused=false
var progress=0.0
var show_routes=false:
	set(value):
		show_routes=value
		region.earth.set_shader_parameter("show_routes",value)
var fly:Tween

func setup(wide=false):
	region=Region.new(wide)
	SITES=region.SITES
	size=Vector2i(1440,900)
	own_world_3d=true
	msaa_3d=Viewport.MSAA_DISABLED if OS.has_feature("web") or OS.has_feature("android") else Viewport.MSAA_4X
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(world)
	world.add_child(lens)
	lens.current=true
	lens.near=0.4
	lens.far=1550 if wide else 1050
	lens.fov=43
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("dcd8c4")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d2e5ef")
	env.ambient_light_energy=0.57
	lens.environment=env
	light.rotation_degrees=Vector3(-32,-66,0)
	light.shadow_enabled=true
	light.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	light.directional_shadow_max_distance=104
	light.directional_shadow_split_1=0.48
	light.shadow_normal_bias=0.19
	light.shadow_bias=0.021
	light.light_color=Color("ffebc5")
	light.light_energy=0.7
	world.add_child(light)
	region.build(world)
	create_sites()
	create_boat()
	var outskirts=preload("res://gorge/outskirts.gd").new()
	outskirts.place(world,region)
	woods.place(world,region,outskirts)
	preload("res://gorge/shore.gd").new().place(world,region,outskirts)
	reflection.setup(self)
	var quad=QuadMesh.new()
	quad.size=Vector2(2,2)
	contact.mesh=quad
	contact.layers=reflection.SURFACE
	contact.material_override=ShaderMaterial.new()
	contact.material_override.shader=preload("res://gorge/contact.gdshader")
	contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.add_child(contact)
	contact.position.z=-1
	reset()

func add_pole(g,pole):
	g.box(Vector3(pole.x,pole.y*0.5,pole.z),Vector3(0.032,pole.y,0.032),Color("4c2e1d"))
	g.crown(pole,0.046,0.104,Color("ffd785"))

func update_town(i,levels):
	var town=towns[i]
	if levels==town.levels:
		return
	var g=Jiangling.new()
	g.town(i,levels)
	add_pole(g,town.pole)
	town.model.mesh=g.mesh()
	town.detail.mesh=g.detail.mesh()
	town.levels=levels.duplicate()

func create_sites():
	for i in SITES.size():
		var kind=SITES[i][1]
		var g=Jiangling.new()
		var size_factor=[2.24,1.79,1.57][kind]
		var pole=Vector3(1.63,2.057,-0.422)
		if kind==Region.CITY:
			g.town(i)
			if i==12:
				var at=region.centers[i]
				var angle=region.site_rotation(i)
				region.earth.set_shader_parameter("xiangyang",Vector4(at.x,at.y,cos(angle),sin(angle)))
			if i in preload("res://gorge/realm.gd").GRAND:
				size_factor=2.54
				pole.x=1.9
		elif kind==Region.PASS:
			g.frontier(i)
			pole=Vector3(1.061,2.312,0)
		else:
			g.wharf(i)
			sailing_ship(g,Vector3(-0.911,-0.297,1.132 if i==2 else 1.249),0.382,PI/2)
			if i!=1:
				sailing_ship(g,Vector3(0.603,-0.297,1.143),0.35,-PI/2)
			if i==6:
				sailing_ship(g,Vector3(2.285,-0.297,1.243),0.379,PI/2)
			pole=Vector3(0.155,1.728,0.298)
		if i==21: size_factor=1.43
		if i==10: size_factor=1.28
		add_pole(g,pole)
		var model=g.build(world,region.masonry)
		sites.append(model)
		site_sides.append(kind)
		if kind==Region.CITY:
			towns[i]={"model":model,"levels":[0,0,0,0],"pole":pole}
		model.position=region.anchors[i]
		model.rotation.y=region.site_rotation(i)
		model.scale=Vector3.ONE*size_factor
		for plot in g.gardens:
			woods.gardens.append([model.transform*plot,0.226*size_factor])
		if kind==Region.PORT:
			harbours.append(model)
		var flag=MeshInstance3D.new()
		var cloth=PlaneMesh.new()
		cloth.orientation=PlaneMesh.FACE_Z
		cloth.size=Vector2(0.75,0.456)
		cloth.subdivide_width=16
		cloth.subdivide_depth=4
		flag.mesh=cloth
		var dye=ShaderMaterial.new()
		dye.shader=preload("res://gorge/banner.gdshader")
		dye.set_shader_parameter("tint",SHADES[kind])
		dye.set_shader_parameter("phase",float(i))
		flag.material_override=dye
		flag.position=pole+Vector3(0.383,-0.253,0)
		model.add_child(flag)
		if kind!=Region.PORT and i!=7:
			var nameplate=Label3D.new()
			nameplate.text=SITES[i][0]
			var font=preload("res://art/typeface.gd").signboard()
			nameplate.font=font
			nameplate.font_size=64
			var w=.83 if kind==Region.CITY else 1.62
			nameplate.pixel_size=w*(.00134 if nameplate.text.length()==2 else .00102)
			nameplate.modulate=Color("ffe4a1")
			nameplate.outline_size=1
			nameplate.position=Vector3(0,.083+.522*w,1.42+.279*w) if kind==Region.CITY else Vector3(0,.522*w,-.279*w)
			if kind==Region.PASS:
				nameplate.rotation.y=PI
			nameplate.visibility_range_end=47.
			model.add_child(nameplate)
		var detail=g.detail.build(model,region.masonry)
		detail.visibility_range_end=65.0
		if kind==Region.CITY:
			towns[i].detail=detail
		flags.append(dye)

func sailing_ship(g,p,k,heading=0.0,pennant=Color("9c3021")):
	var first=g.vertices.size()
	# Shallow hull with a raised prow, steering cabin and a curved battened sail.
	var edge=[Vector3(-0.34,0.27,-1.21),Vector3(0.34,0.27,-1.21),Vector3(0.49,0.21,-0.52),Vector3(0.43,0.23,0.61),Vector3(0,0.55,1.49),Vector3(-0.43,0.23,0.61),Vector3(-0.49,0.21,-0.52)]
	for i in edge.size():
		var a=edge[i-1]*k
		var b=edge[i]*k
		var bottom=Vector3(0.59,-0.7,0.74)
		g.quad(p+a,p+b,p+b*bottom,p+a*bottom,Color("663323"))
		g.quad(p+a,p+b,p+b-Vector3.UP*k*0.075,p+a-Vector3.UP*k*0.075,Color("b1855b"))
		g.tri(p+Vector3.UP*0.19*k,p+a,p+b,Color("946d49"))
	g.box(p+Vector3(0,0.43,-0.74)*k,Vector3(0.66,0.42,0.57)*k,Color("763c24"))
	g.box(p+Vector3(0,0.68,-0.74)*k,Vector3(0.82,0.11,0.78)*k,Color("2b4041"))
	g.box(p+Vector3.UP*1.44*k,Vector3(0.077,2.85,0.077)*k,Color("53281d"))
	for j in 6:
		var h=0.68+j*0.31
		var width=0.79-0.046*j
		for side in [-1,1]:
			var a=Vector3(side*width,h,0).rotated(Vector3.UP,0.68)
			var b=Vector3(side*(width-0.046),h+0.31,0).rotated(Vector3.UP,0.68)
			var c=Vector3(0,h,0.21)
			var d=Vector3(0,h+0.31,0.21)
			g.quad(p+a*k,p+b*k,p+d*k,p+c*k,Color("dfcaa5") if side>0 else Color("c0a478"))
			g.quad(p+a*k,p+c*k,p+(c+Vector3.UP*0.044)*k,p+(a+Vector3.UP*0.044)*k,Color("795132"))
	g.tri(p+Vector3.UP*2.85*k,p+Vector3.UP*2.64*k,p+Vector3(0,2.67,-0.95)*k,pennant)
	# Stays from the masthead to the rail. Moored boats lie broadside,
	# leaving space for the tour boat through the middle of each bend.
	for s in [-1,1]:
		var line=p+Vector3(s*0.37,0.22,-0.974)*k
		var tip=p+Vector3.UP*2.568*k
		var d=Vector3.RIGHT*0.014*k
		g.quad(line-d,line+d,tip+d,tip-d,Color("5e4433"))
	if heading!=0:
		var rotation=Basis(Vector3.UP,heading)
		for j in range(first,g.vertices.size()):
			g.vertices[j]=p+rotation*(g.vertices[j]-p)
			g.normals[j]=rotation*g.normals[j]

func create_boat():
	var g=Geo.new()
	sailing_ship(g,Vector3.ZERO,1.04)
	boat=g.build(world,region.masonry)
	boat.visible=false

func reset():
	stop()
	eye=Vector2(-2,-42) if region.wide else Vector2(50,-87)
	distance=840 if region.wide else 528
	yaw=0
	pitch=deg_to_rad(72)
	update_lens()

func update_lens():
	eye=eye.clamp(Vector2(-397,-344),Vector2(385,212)) if region.wide else eye.clamp(Vector2(-140,-279),Vector2(234,79))
	var target=Vector3(eye.x,focus_height(),eye.y)
	var dir=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	lens.position=target+dir*distance
	if distance<45.0:
		var under_lens=region.ground(Vector2(lens.position.x,lens.position.z))
		lens.position.y=maxf(lens.position.y,under_lens+2.5)
	lens.look_at(target,Vector3.UP)
	woods.update_detail(distance)
	reflection.sync(lens,target,distance)
	contact.visible=distance<85.0
	if contact.visible:
		contact.material_override.set_shader_parameter("strength",1.0-smoothstep(48.0,85.0,distance))
	for mat in [region.earth,region.masonry,woods.material]:
		mat.set_shader_parameter("focus_depth",distance)

func screen(i):
	var p=region.anchors[i]
	if lens.is_position_behind(p):
		return Vector2(-2000,-2000)
	return lens.unproject_position(p)

func focus_height():
	return maxf(0.87,region.ground(eye))*(1.0-smoothstep(44,104,distance))

func plane_pos(p):
	var ray=lens.project_ray_normal(p)
	var hit=lens.position-ray*((lens.position.y-focus_height())/minf(ray.y,-0.02))
	return Vector2(hit.x,hit.z)

func zoom(factor,cursor):
	stop()
	var point=plane_pos(cursor)
	var minimum=9.0 if region.centers.any(func(p):return eye.distance_to(p)<12.0) else 20.0
	distance=clampf(distance*factor,minimum,850.0 if region.wide else 540.0)
	update_lens()
	eye+=point-plane_pos(cursor)
	update_lens()

func pause_or_resume():
	paused=not paused
	tour=not paused

func stop():
	if fly and fly.is_valid():
		fly.kill()
	tour=false
	paused=false
	boat.visible=false
	region.earth.set_shader_parameter("ship",Vector4.ZERO)

func focus(i,waterfront=false):
	stop()
	fly=create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var target=region.centers[i]
	var range_to_site=[21.0,20.0,16.0][SITES[i][1]]
	var elevation=34. if SITES[i][1]==Region.CITY else 36.
	var kind=SITES[i][1]
	var angle=0.51
	if kind==Region.PORT:
		angle=region.yaw[i]-0.39
	elif kind==Region.PASS:
		angle=region.yaw[i]+PI+0.41
	elif i==7:
		angle=.095 if waterfront else .17
		elevation=21. if waterfront else 33.
		range_to_site=11.8 if waterfront else 22.5
		if waterfront:
			target+=Vector2(.68,4.63).rotated(-region.site_rotation(i))
	fly.tween_property(self,"eye",target,.68)
	fly.tween_property(self,"distance",range_to_site,0.68)
	fly.tween_property(self,"pitch",deg_to_rad(elevation),0.68)
	fly.tween_property(self,"yaw",yaw+angle_difference(yaw,angle),0.68)

func depart():
	stop()
	tour=true
	progress=region.station[0]
	boat.visible=true
	move_ship()

func move_ship():
	var p=region.river.sample_baked(progress)
	var next=region.river.sample_baked(progress+0.62)
	boat.position=p+Vector3.UP*0.105
	var dir=Vector2(next.x-p.x,next.z-p.z).normalized()
	boat.rotation.y=atan2(dir.x,dir.y)
	region.earth.set_shader_parameter("ship",Vector4(p.x,p.z,dir.x,dir.y))
	eye=Vector2(p.x,p.z)
	distance=43
	yaw=-0.22
	pitch=deg_to_rad(44)
	update_lens()

func advance(delta):
	if tour:
		progress=minf(progress+delta*9.2,region.station[7])
		move_ship()
		if progress>=region.station[7]:
			tour=false
		return
	update_lens()
