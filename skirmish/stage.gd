extends SubViewport

const Geo=preload("res://gorge/geometry.gd")
const Fort=preload("res://gorge/settlement.gd")
const War=preload("res://jingzhou/war.gd")
const Patterns=preload("res://skirmish/terrain/patterns.gd")
const Legion=preload("res://skirmish/legion.gd")
var lens=Camera3D.new()
var world=Node3D.new()
var terrain=preload("res://skirmish/terrain/gorge.gd").new()
var legion=Legion.new()
var battle
var barrier
var distance=52.0
var turn=0.0
var angle=25.0
var focus=Vector3(0,4.25,-0.6)
var lane=-1
var near=false
var tracking=false
var portrait=false
var detail=false
var preset=0.0
var noise
var pixels
var overlay=MeshInstance3D.new()
var outline=ShaderMaterial.new()
var cinema=ShaderMaterial.new()
var details
var ground_material
var fort_sign

func setup(sim,panorama):
	battle=sim
	noise=panorama.region.grain
	size=Vector2i(1440,900)
	own_world_3d=true
	msaa_3d=Viewport.MSAA_4X
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(world)
	world.add_child(lens)
	lens.current=true
	lens.near=0.3
	lens.far=330.0
	lens.fov=42
	var env=Environment.new()
	env.background_mode=Environment.BG_SKY
	# All battles use the same sky. Keep its reflection maps alive across
	# rapid practice restarts, including viewports closed before first draw.
	if not panorama.battle_sky:
		var sky=ProceduralSkyMaterial.new()
		sky.sky_top_color=Color("738d94")
		sky.sky_horizon_color=Color("f1e0bf")
		sky.ground_horizon_color=sky.sky_horizon_color
		sky.sky_curve=0.33
		sky.sun_angle_max=18
		panorama.battle_sky=Sky.new()
		panorama.battle_sky.sky_material=sky
	env.sky=panorama.battle_sky
	env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e6d2ae")
	env.ambient_light_energy=0.42
	env.fog_enabled=true
	env.fog_light_color=Color("edd8b2")
	env.fog_density=0.00154
	lens.environment=env
	var sheet=QuadMesh.new()
	sheet.size=Vector2(2,2)
	overlay.mesh=sheet
	outline.shader=preload("res://skirmish/ink.gdshader")
	# Ink only opaque geometry. Standards, sparks and skill rings draw afterwards.
	outline.render_priority=-100
	overlay.material_override=outline
	overlay.position.z=-1.0
	overlay.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lens.add_child(overlay)
	var sunlight=DirectionalLight3D.new()
	sunlight.rotation_degrees=Vector3(-32,-55,0)
	sunlight.light_color=Color("ffdfa8")
	sunlight.light_energy=0.96
	sunlight.shadow_enabled=true
	sunlight.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sunlight.directional_shadow_max_distance=95
	sunlight.directional_shadow_split_1=0.56
	sunlight.shadow_bias=0.086
	sunlight.shadow_normal_bias=0.72
	world.add_child(sunlight)
	landscape(panorama)
	if sim.gate or sim.siege:
		barrier=preload("res://skirmish/barrier.gd").new()
		barrier.build(self)
		reset_camera()
	legion.setup(world,battle,noise)
	update(0)

func pixel_mode():
	return pixels!=null and pixels.active

func toggle_pixels():
	if not pixels:
		pixels=preload("res://skirmish/pixel/company.gd").new()
		pixels.setup(legion)
		cinema.shader=preload("res://skirmish/pixel/cinema.gdshader")
		cinema.render_priority=-100
		if battle.gate:
			details=preload("res://skirmish/pixel/pass_details.gd").new()
			details.setup(self)
	pixels.switch(not pixels.active)
	if details:
		details.visible=pixels.active
		fort_sign.text="内关" if pixels.active else War.SITES[battle.clash.at][0]
		ground_material.set_shader_parameter("pass_road",pixels.active)
	if barrier:
		barrier.material.set_shader_parameter("full_scale",pixels.active)
	overlay.material_override=cinema if pixels.active else outline
	if detail:
		distance=5.6 if pixels.active else 2.48
	update(1)

func reset_camera():
	distance=52.0
	turn=0.0
	angle=25.0
	near=false
	tracking=false
	portrait=false
	detail=false
	focus=Vector3(0,4.25,-0.6)
	if battle.gate or battle.siege:
		turn=(-0.52 if battle.player==0 else 0.52) if battle.siege else -0.32
		distance=61
		angle=31.5
		focus=Vector3(0,2.25,0.8)

func close_camera():
	near=true
	tracking=false
	portrait=false
	detail=false
	distance=19.5
	angle=19.0
	turn=-0.28
	if barrier and lane in [-1,1]:
		turn=-1.02
		distance=16.8
		angle=16.0
		if pixel_mode():
			turn=-0.54
			distance=26.0
			angle=28.0

func hero_camera():
	detail=false
	portrait=tracking and not portrait
	near=true
	tracking=true
	distance=6.96 if portrait else 11.6
	preset=0.695 if portrait else 0.535
	if pixel_mode() and not portrait:
		preset=0.19
	turn=preset
	angle=6.0 if portrait else 10.0
	if pixel_mode() and not portrait:
		angle=14.0

func detail_camera():
	if detail:
		portrait=false
		hero_camera()
		return
	near=true
	tracking=true
	detail=true
	portrait=true
	distance=5.6 if pixel_mode() else 2.48
	preset=0.76
	turn=preset
	angle=5.0

func zoom(factor):
	var closest=5.6 if tracking else 7.5
	if detail:
		closest=4.25 if pixel_mode() else 1.55
	distance=clampf(distance*factor,closest,66.0)

func update(dt):
	if barrier:
		barrier.update(battle)
	legion.update()
	var general=legion.riders[battle.player]
	if tracking and general!=null and general.visible:
		var offset=Vector3(0.481,2.403,0) if portrait else Vector3(0.685,2.172,0)
		var p=general.position+offset
		if pixel_mode():
			p=general.position+Vector3(0.0 if detail else 0.46,1.91,0)
		elif detail:
			p=general.seat.global_transform*Vector3(0,1.411,0.323)
		focus=focus.lerp(p,1.0-exp(-dt*14.0))
	elif near:
		tracking=false
		portrait=false
		detail=false
		var index=battle.player*3+(lane if lane!=-1 else 1)
		var r=battle.ranks[index]
		var target=battle.ranks[r.target]
		var p=r.position.move_toward(target.position,2.65)
		focus=focus.lerp(Vector3(p.x,1.31,p.y-0.8),1.0-exp(-dt*6.0))
	var pitch=deg_to_rad(angle)
	var yaw=turn
	# Ease to a side view before the sightline passes through a gate tower.
	# Preserve the requested angle so it returns as the commander moves away.
	if tracking and barrier:
		var door=battle.siege if battle.siege else battle.gate
		var reach=distance*cos(pitch)
		var blend=smoothstep(2.4,3.3+reach*0.64,absf(focus.x))
		# Keep the face in profile for inspection. The wide shot looks along
		# the passage as the leaves open. Right-drag still offsets either shot.
		var side=0.0
		if pixel_mode():
			# Leave space for the whole sprite, including the blade. Once the
			# doors open, look through the passage along its unobstructed axis.
			side=-0.54
			if not door.hp:
				side=lerpf(side,-1.52,smoothstep(0.0,0.89,battle.clock-door.breached))
		elif not detail and not door.hp:
			side=-1.31*smoothstep(0.0,0.89,battle.clock-door.breached)
		yaw=turn+(side-preset)*(1.-maxf(blend,smoothstep(6.1,8.7,absf(focus.z))))
	lens.position=focus+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance
	lens.look_at(focus)
	if pixel_mode() and tracking:
		var to_camera=(lens.position-general.position).normalized()
		var to_flag=(general.staff.position-general.position).normalized()
		general.staff.visible=to_camera.dot(to_flag)<0.77
		# The nearer cavalry can run directly between the subject and lens.
		# Legion restores visibility for every live banner on the next update.
		for flag in legion.flags:
			var offset=flag.position+Vector3.UP*2.3-lens.position
			var depth=-offset.dot(lens.basis.z)
			if depth>0.0 and depth<distance-1.0 and absf(offset.dot(lens.basis.x))<2.4:
				flag.visible=false
	var subject=Vector4(focus.x,focus.y,focus.z,1.0) if tracking else Vector4.ZERO
	if pixel_mode():
		pixels.focus(battle.clock+(0. if battle.result else battle.carry),subject)
		cinema.set_shader_parameter("distance_to_focus",distance)
	else:
		for mat in legion.kits:
			mat.set_shader_parameter("subject",subject)

func landscape(panorama):
	var kind=battle.clash.kind
	var beach=kind==2
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/plain.gdshader")
	ground_material=mat
	mat.set_shader_parameter("ground",Patterns.texture("alluvium"))
	mat.set_shader_parameter("beach",beach)
	mat.set_shader_parameter("road",kind==3)
	mat.set_shader_parameter("narrow",battle.gate!=null)
	var plain=MeshInstance3D.new()
	plain.mesh=PlaneMesh.new()
	plain.layers=3
	plain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plain.mesh.size=Vector2(232,212)
	plain.material_override=mat
	world.add_child(plain)
	terrain.grow(world,kind,battle.clash.at)
	if kind in [0,1]:
		var fort=Fort.new()
		if kind==1:
			fort.pass_gate()
		else:
			fort.gate(Vector3.ZERO,1.49)
			for side in [-1,1]:
				fort.rampart(Vector3(2.53*side,0,0),Vector3.RIGHT,3.64,0.845)
				fort.pavilion(Vector3(2.23*side,0.85,0),0.89,1,fort.SLATE)
				for j in 5:
					fort.house(Vector3(side*(0.72+j*0.61),0.62,-0.82),0.78,fort.TILE)
		var width=1.62 if kind==1 else 1.49
		doors(fort,width)
		var node=fort.build(world,stonework())
		var plaque=Label3D.new()
		fort_sign=plaque
		var font=SystemFont.new()
		font.font_names=PackedStringArray(["Songti SC","STSong","Noto Serif CJK SC"])
		plaque.font=font
		plaque.text=War.SITES[battle.clash.at][0]
		plaque.font_size=40
		plaque.outline_size=1
		plaque.modulate=Color("f5cd82")
		plaque.position=Vector3(0,0.522,0.283)*width
		plaque.pixel_size=0.00152*width
		node.add_child(plaque)
		node.scale=Vector3.ONE*(7.0 if kind==1 else 7.4)
		node.position=Vector3(0,-0.2,-25)
	elif beach:
		var wharf=Fort.new()
		wharf.wharf(battle.clash.at)
		var node=wharf.build(world,stonework())
		node.position=Vector3(4,-0.47,-21.2)
		node.rotation.y=PI
		node.scale=Vector3.ONE*7.0
		var ships=Geo.new()
		var tint=War.COLOR[battle.clash.sides[1]]
		for loc in [Vector3(-23,0.19,-26),Vector3(-14,0.19,-32),Vector3(22,0.19,-28)]:
			panorama.sailing_ship(ships,loc,2.62,PI*0.43,tint)
		ships.build(world,stonework())
	else:
		var inn=Fort.new()
		for i in 4:
			inn.house(Vector3(i-1.5,0,0),0.92,inn.TILE)
		var row=inn.build(world,stonework())
		row.position=Vector3(-9,0,-25)
		row.scale=Vector3.ONE*6
	edges(kind)

func stonework():
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/stonework.gdshader")
	mat.set_shader_parameter("gravel",Patterns.texture("alluvium"))
	return mat

func edges(kind):
	var props=Geo.new()
	for side in [-1,1]:
		for j in 3:
			var x=side*(9.4+j*6.4)
			var base=Vector3(x,0,-16)
			var tint=War.COLOR[battle.clash.sides[battle.player if side<0 else 1-battle.player]]
			Legion.banner(world,base,tint,1.35)
			for k in 5:
				var pole=base+Vector3(k*0.96-2,0,1.0)
				props.box(pole+Vector3.UP*0.58,Vector3(0.17,1.16,0.17),Color("563723"))
				props.crown(pole+Vector3.UP*1.16,0.12,0.31,Color("ad8959"),4)
			props.box(base+Vector3(0,0.8,1.02),Vector3(4.57,0.18,0.19),Color("775332"))
	if kind in [0,1]:
		for x in [-15,-8,8,15]:
			Legion.banner(world,Vector3(x,5.26,-25),War.COLOR[battle.clash.sides[1]],1.05)
	props.build(world)

func doors(fort,w):
	var at=Vector3(0,0.206,0.206)*w
	fort.box(at,Vector3(0.288,0.437,0.055)*w,Color("55291b"))
	for n in range(-4,5):
		fort.box(at+Vector3(n*0.032,0,0.028)*w,Vector3(0.028,0.424,0.008)*w,Color("793521"))
	for y in [-0.156,-0.073,0.023,0.116,0.176]:
		fort.box(at+Vector3(0,y,0.039)*w,Vector3(0.291,0.013,0.013)*w,Color("382921"))
		for i in range(-4,5):
			if i:
				fort.box(at+Vector3(i*0.031,y,0.049)*w,Vector3.ONE*0.008*w,Color("ba9450"))
	fort.box(at+Vector3(0,0,0.047)*w,Vector3(0.005,0.416,0.011)*w,Color("2a2221"))
	for side in [-1,1]:
		var origin=at+Vector3(side*0.042,0.019,0.054)*w
		fort.box(origin,Vector3(0.031,0.033,0.009)*w,Color("966b3c"))
		for j in 12:
			var a=TAU*j/12
			var b=TAU*(j+1)/12
			var p=origin+Vector3(0,-0.018,0.007)*w
			var u=Vector3(cos(a),sin(a),0)*w
			var v=Vector3(cos(b),sin(b),0)*w
			fort.quad(p+0.015*u,p+0.015*v,p+0.021*v,p+0.021*u,Color("ce9846"))
