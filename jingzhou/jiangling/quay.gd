extends Node3D

# Local X runs along the south wall. Positions below are in world units,
# without the strategic model's exaggerated building scale.
const SITE=7
const Timberwork=preload("res://skirmish/armour.gd")
const Geo=preload("res://gorge/geometry.gd")
const TILES=[
	Vector4(19,42,311,320),Vector4(330,41,624,320),Vector4(648,42,934,320),Vector4(963,42,1255,320),
	Vector4(65,343,284,651),Vector4(380,343,593,651),Vector4(692,343,917,651),Vector4(1011,343,1219,651),
	Vector4(68,666,234,955),Vector4(364,666,589,955),Vector4(663,666,932,955),Vector4(1013,666,1207,955),
	Vector4(4,1006,313,1190),Vector4(318,1006,629,1190),Vector4(633,1006,946,1190),Vector4(951,1006,1261,1190)]
const TIMBER=Color("603827")
const PLANK=Color("ac7040")
const RICE=Color("e6b653")
const RED=Color("b13522")
const DECK=.866
const STREET=.855
var region
var crowd_material
var people=MultiMesh.new()
var count=0
var hull
var mooring
var pier
var path_to_pier
var cinema
var mist
var footing
var blend=0.0
var halos
var quay_lamps=PackedVector3Array()
var reeds
var produce
var fair=preload("res://jingzhou/jiangling/fair.gd").new()

func ground(x,z):
	var p=transform*Vector3(x,0,z)
	return region.ground(Vector2(p.x,p.z))

func setup(view):
	region=view.region
	var at=region.centers[SITE]
	position=Vector3(at.x,0,at.y)
	rotation.y=region.site_rotation(SITE)
	view.world.add_child(self)
	var berth=region.landings[SITE]
	pier=transform.affine_inverse()*Vector3(berth.at.x,0,berth.at.y)
	path_to_pier=transform.basis.inverse()*Vector3(berth.dir.x,0,berth.dir.y)
	var g=Timberwork.new()
	build_dock(g)
	build_market(g)
	fair.setup(self)
	wall_hangings(g)
	# Side posts, hanging lamps and brass fittings flank the main gate.
	for side in [-1,1]:
		var p=Vector3(side*.53,1.86,4.68)
		g.box(p,Vector3(.084,.072,.31),TIMBER)
		lantern(g,p+Vector3(0,-.148,.122))
	# Two low lights mark the loading ramp and the end of the stone quay.
	var left=pier+path_to_pier*1.44+path_to_pier.cross(Vector3.UP)*.307
	g.box(left+Vector3.UP*.451,Vector3(.063,.598,.063),TIMBER)
	g.box(left+Vector3(-.076,.744,0),Vector3(.235,.045,.047),TIMBER)
	lantern(g,left+Vector3(-.117,.605,0))
	var rail=Vector3(5.662,1.074,6.038)
	g.box(rail+Vector3.UP*.171,Vector3(.062,.342,.062),TIMBER)
	g.box(rail+Vector3(0,.342,.114),Vector3(.054,.048,.296),TIMBER)
	lantern(g,rail+Vector3(0,.201,.191))
	region.masonry.set_shader_parameter("lanterns",quay_lamps)
	halos=MultiMeshInstance3D.new()
	halos.multimesh=MultiMesh.new()
	halos.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	halos.multimesh.mesh=QuadMesh.new()
	halos.multimesh.instance_count=quay_lamps.size()
	for i in quay_lamps.size():
		halos.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,transform.affine_inverse()*quay_lamps[i]))
	halos.material_override=ShaderMaterial.new()
	halos.material_override.shader=preload("res://jingzhou/jiangling/halos.gdshader")
	halos.material_override.render_priority=-95
	halos.layers=view.reflection.SURFACE
	halos.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halos)
	g.build(self,region.masonry)
	var boat=Geo.new()
	view.sailing_ship(boat,Vector3.ZERO,.59,0,RED)
	hull=boat.build(self,region.masonry)
	mooring=Vector3(3.79,.059,6.76)
	hull.rotation.y=PI*.5
	harvest()
	var banks=preload("res://jingzhou/jiangling/banks.gd").new()
	reeds=banks.fringe(self)
	banks.shelterbelts(self)
	region.earth.set_shader_parameter("south_gate",Vector4(at.x,at.y,cos(rotation.y),sin(rotation.y)))
	var sign_post=Label3D.new()
	sign_post.text="江陵"
	var font=SystemFont.new()
	font.font_names=PackedStringArray(["Songti SC","STSong","Noto Serif CJK SC"])
	sign_post.font=font
	sign_post.font_size=56
	sign_post.pixel_size=.00235
	sign_post.modulate=Color("ffe4a1")
	sign_post.outline_size=1
	sign_post.position=Vector3(0,2.12,4.704)
	add_child(sign_post)
	people.transform_format=MultiMesh.TRANSFORM_3D
	people.use_custom_data=true
	people.mesh=QuadMesh.new()
	people.instance_count=32
	people.visible_instance_count=0
	var batch=MultiMeshInstance3D.new()
	batch.multimesh=people
	batch.extra_cull_margin=2
	batch.material_override=ShaderMaterial.new()
	batch.material_override.shader=preload("res://jingzhou/jiangling/people.gdshader")
	var atlas=Image.load_from_file("res://jingzhou/jiangling/people.png")
	atlas.generate_mipmaps()
	batch.material_override.set_shader_parameter("sheet",ImageTexture.create_from_image(atlas))
	batch.material_override.set_shader_parameter("frames",PackedVector4Array(TILES))
	crowd_material=batch.material_override
	add_child(batch)
	footing=MultiMeshInstance3D.new()
	footing.multimesh=people
	footing.extra_cull_margin=2.
	footing.layers=view.reflection.SURFACE
	footing.material_override=ShaderMaterial.new()
	footing.material_override.shader=preload("res://jingzhou/jiangling/footing.gdshader")
	footing.material_override.render_priority=-98
	footing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(footing)
	cinema=screen_pass(view,preload("res://skirmish/pixel/cinema.gdshader"),-100)
	mist=screen_pass(view,preload("res://jingzhou/jiangling/mist.gdshader"),-96)
	mist.material_override.set_shader_parameter("grain",region.grain)

func screen_pass(view,shader,priority):
	var node=MeshInstance3D.new()
	node.mesh=view.contact.mesh
	node.layers=view.reflection.SURFACE
	node.material_override=ShaderMaterial.new()
	node.material_override.shader=shader
	node.material_override.render_priority=priority
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.z=-1
	view.lens.add_child(node)
	node.visible=false
	return node

func crates(g,base,n):
	for i in n:
		var p=base+Vector3((i%2)*.27,.12+(i/2)*.235,0)
		g.box(p,Vector3(.256,.23,.238),Color("cc9453") if i%2 else PLANK)
		for dx in [-.082,.082]:
			g.box(p+Vector3.RIGHT*dx,Vector3(.026,.238,.244),TIMBER)

func build_dock(g):
	# A raised pier over the shallow west bank with a clear central aisle.
	for i in 39:
		g.box(Vector3(-5.63+i*.129,DECK-.043,5.246),Vector3(.126,.086,1.47),PLANK.lightened((i%4)*.025))
	for edge in [-1,1]:
		g.box(Vector3(-3.17,.744,5.246+.65*edge),Vector3(5.05,.137,.12),TIMBER)
		for i in 8:
			var p=Vector3(-5.59+i*.686,.52,5.246+.68*edge)
			g.box(p,Vector3(.086,1.04,.086),TIMBER)
			g.box(p+Vector3.UP*.445,Vector3(.095,.053,.095),RICE)
			if i<7 and edge==1:
				g.link(p-Vector3.UP*.262,p+Vector3(.674,.167,0),.044,.044,PLANK,5)
	crates(g,Vector3(-5.16,DECK,4.77),3)
	crates(g,Vector3(-2.56,DECK,4.74),4)
	crates(g,Vector3(-1.46,DECK,4.79),2)
	for x in [-4.21,-3.22]:
		g.box(Vector3(x,1.261,4.803),Vector3(.06,.82,.06),TIMBER)
	g.box(Vector3(-3.71,1.66,4.803),Vector3(1.13,.096,.068),TIMBER)
	for j in 3:
		lantern(g,Vector3(-4.02+j*.306,1.49,4.81))

func lantern(g,p):
	g.box(p,Vector3(.135,.191,.135),Color("e0491f"))
	for dy in [-.103,.103]:
		g.box(p+Vector3.UP*dy,Vector3(.142,.031,.142),RICE)
	g.box(p-Vector3.UP*.157,Vector3(.022,.1,.022),RED)
	quay_lamps.append(transform*p)

func wall_hangings(g):
	# A pair of double-bordered silk streamers on each side of the gate.
	for x in [-4.65,-1.82,1.82,4.65]:
		var p=Vector3(x,1.96,4.48)
		g.box(p,Vector3(.47,.044,.13),TIMBER)
		for s in [-1,1]:
			g.oval(p+Vector3.RIGHT*.23*s,Vector3.ONE*.038,RICE,6,3)
		var hem=p+Vector3(0,-.667,.044)
		g.box(hem+Vector3.UP*.329,Vector3(.32,.658,.015),Color("942815"))
		for s in [-1,1]:
			g.box(hem+Vector3(.133*s,.329,.01),Vector3(.009,.658,.009),RICE)
		g.tri(hem-Vector3.RIGHT*.16,hem+Vector3.RIGHT*.16,hem-Vector3.UP*.144,Color("942815"))
		var center=p+Vector3(0,-.277,.061)
		for r in [.112,.07]:
			var a=Vector3.RIGHT*r
			var b=Vector3.UP*r*1.43
			g.quad(center-a,center+b,center+a,center-b,RICE if r>.1 else RED)
			center.z+=.004

func wares(g,p,j):
	var fruit=[Color("f3bb51"),Color("a1b549"),Color("e95923")][j]
	for n in 3:
		var basket=p+Vector3((n-1)*.324,.354,.254)
		g.link(basket,basket+Vector3.UP*.084,.109,.136,Color("85532a"),10)
		g.link(basket+Vector3.UP*.074,basket+Vector3.UP*.092,.14,.14,Color("d89d55"),10)
		for i in 8:
			var a=i*TAU/6.+n*.8
			var offset=Vector3(cos(a),0,sin(a))*(.084 if i<6 else .04)
			var at=basket+offset+Vector3.UP*(.108 if i<6 else .165)
			g.oval(at,Vector3(.046,.053,.046),fruit.darkened(.074*((n+i)%3)),6,4)

func build_market(g):
	# Revetment holds a level terrace on the sloping east side of the gate.
	g.box(Vector3(3.353,.394,5.17),Vector3(4.974,.838,1.62),Color("79726144"))
	g.box(Vector3(3.353,STREET-.035,5.17),Vector3(5.03,.07,1.68),Color("b39d7844"))
	for i in 9:
		var x=1.03+i*.579
		g.box(Vector3(x,.529,6.038),Vector3(.094,1.06,.12),TIMBER)
		g.box(Vector3(x,1.074,6.038),Vector3(.109,.044,.136),PLANK)
		g.box(Vector3(x,.48,6.038),Vector3(.11,.052,.13),Color("393533"))
	for y in [.7,.99]:
		g.box(Vector3(3.36,y,6.048),Vector3(4.77,.065,.065),PLANK if y>.8 else TIMBER)
	var goods=Timberwork.new()
	for j in 3:
		var x=1.61+1.281*j
		var p=Vector3(x,STREET,4.865)
		var dye=[Color("952f1e"),Color("336461"),Color("ab581e")][j]
		g.box(p+Vector3.UP*.04,Vector3(1.18,.091,.74),TIMBER)
		for side in [-1,1]:
			for dz in [-.24,.28]:
				g.box(p+Vector3(.5*side,.458,dz),Vector3(.048,.916,.048),TIMBER)
		g.box(p+Vector3(0,.228,.254),Vector3(1.05,.26,.236),PLANK)
		g.box(p+Vector3(0,.92,.287),Vector3(1.216,.061,.074),TIMBER)
		wares(goods,p,j)
		for i in 9:
			var a=p+Vector3((i-4.5)*.133,1.14,-.36)
			var b=a+Vector3(.133,0,0)
			var cloth=dye if i not in [1,7] else Color("d6aa6b")
			var fold=Vector3(0,-.149,.46)
			var end=Vector3(0,-.187,.779)
			g.quad(a,b,b+fold,a+fold,cloth)
			g.quad(a+fold,b+fold,b+end,a+end,cloth.lightened(.047))
			var fringe=end+Vector3(0,-.061,.016)
			g.quad(a+end,b+end,b+fringe,a+fringe,cloth.darkened(.24))
			g.tri(a+fringe,b+fringe,(a+b)*.5+fringe-Vector3.UP*.049,cloth.darkened(.24))
			var braid=fringe+Vector3.BACK*.004
			g.quad(a+braid,b+braid,b+braid+Vector3.UP*.014,a+braid+Vector3.UP*.014,RICE)
		for height in [.131,.313]:
			g.box(p+Vector3(0,height,.383),Vector3(1.077,.038,.031),TIMBER)
		lantern(g,p+Vector3(-.55,.81,.455))
	produce=goods.build(self,region.masonry)
	crates(g,Vector3(5.05,STREET,4.84),4)
	# A common landing links both working platforms to the gate, with
	# narrower stone steps continuing down to the original river pier.
	g.box(Vector3(0,.695,4.76),Vector3(1.91,.313,.51),Color("95846544"))
	for i in 3:
		g.box(Vector3(0,.982-.057*i,4.55+.081*i),Vector3(.87,.076,.091),Color("ae9e8744"))
	for i in 8:
		var height=.81-.084*i
		g.box(Vector3(.054*i,height*.5,5.056+.102*i),Vector3(.79,height,.114),Color("a3937644"))

func actor(row,frame,at,dir,k=1.0):
	var size=[.61/268,.61/296,.59/279,1.38/302][row]*k
	people.set_instance_transform(count,Transform3D(Basis(Vector3.UP,atan2(dir.x,dir.z)),at))
	people.set_instance_custom_data(count,Color(4*row+frame,size,.91+.05*(count%4),0))
	count+=1

# Walk a round trip at constant ground speed, stopping to load at each end.
func trip(row,a,b,t,speed,k=1.0):
	var distance=a.distance_to(b)
	var each=distance/speed+1.2
	var phase=fposmod(t,2*each)
	var along=minf(fposmod(phase,each)*speed,distance)
	var progress=along/distance
	var p=a.lerp(b,progress if phase<each else 1.-progress)
	var frame=int(along*10.)%4 if along<distance else 1
	actor(row,frame,p,(b-a)*(1 if phase<each else -1),k)

func update(view,clock,daylight,hour):
	var proximity=view.eye.distance_to(region.centers[SITE])
	visible=view.distance<77. and proximity<52.
	var nearest=proximity
	for center in region.centers:
		nearest=minf(nearest,view.eye.distance_to(center))
	blend=(1.-smoothstep(25.,43.,view.distance))*(1.-smoothstep(8.,19.,nearest))
	cinema.visible=blend>.001 and preload("res://skirmish/sound.gd").cinema
	# Concentrate the first shadow split on the nearby eaves and market.
	view.light.directional_shadow_max_distance=lerpf(104.,maxf(31.,view.distance*1.94),blend)
	view.light.shadow_normal_bias=lerpf(.19,.58,blend)
	view.light.shadow_bias=lerpf(.021,.052,blend)
	region.earth.set_shader_parameter("quay_focus",blend)
	region.earth.set_shader_parameter("night",1.-daylight)
	region.masonry.set_shader_parameter("quay_focus",blend)
	var density=blend*(1.-smoothstep(.31,2.26,absf(hour-6.84)))
	mist.visible=density>.001
	if mist.visible:
		mist.material_override.set_shader_parameter("density",density)
		mist.material_override.set_shader_parameter("focus",view.distance)
		mist.material_override.set_shader_parameter("clock",clock)
		mist.material_override.set_shader_parameter("sun_dir",view.light.transform.basis.z)
	halos.visible=daylight<.98 and cinema.visible
	if halos.visible:
		halos.material_override.set_shader_parameter("strength",(1.-daylight)*blend)
		halos.material_override.set_shader_parameter("clock",clock)
	if view.contact.visible:
		var ink=(1.-smoothstep(48.,85.,view.distance))*(1.-.59*blend)
		view.contact.material_override.set_shader_parameter("strength",ink)
	if cinema.visible:
		cinema.material_override.set_shader_parameter("distance_to_focus",view.distance)
		cinema.material_override.set_shader_parameter("opacity",blend)
	if not visible:
		return
	fair.animate(clock)
	hull.position=mooring+Vector3.UP*(.018*sin(clock*1.91))
	hull.rotation.z=.019*sin(clock*1.83)
	count=0
	produce.visible=daylight>.28
	if produce.visible and view.distance<49.:
		var step=.34+.92*(.5+.5*sin(clock*1.01))
		var dock=pier+path_to_pier*step
		dock.y=maxf(ground(dock.x,dock.z)+.062,.171)
		actor(0,int(step*11.)%4,dock,path_to_pier*signf(cos(clock*1.01)),.91)
		trip(0,Vector3(-4.68,DECK,5.12),Vector3(-1.21,DECK,5.12),clock+.2,.48)
		trip(1,Vector3(-.62,1.032,1.19),Vector3(.68,1.032,1.19),clock,.37,.81)
		trip(0,Vector3(.092,1.036,.72),Vector3(.092,1.036,3.49),clock+2.4,.43,.8)
		trip(1,Vector3(-.124,1.036,3.64),Vector3(-.124,1.036,.84),clock+1.,.41,.76)
		trip(0,Vector3(1.17,STREET,5.45),Vector3(5.29,STREET,5.45),clock+.36,.52)
		trip(1,Vector3(4.36,STREET,5.83),Vector3(1.27,STREET,5.83),clock,.37)
		trip(3,Vector3(-4.82,DECK,5.65),Vector3(-1.54,DECK,5.65),clock+3.42,.59)
		for i in 3:
			actor(1,1,Vector3(1.61+1.281*i,STREET+.09,4.83),Vector3.RIGHT if i%2 else Vector3.LEFT,.87)
		for i in 5:
			var x=6.63+(i%3)*1.64
			var z=3.13+(i/3)*1.59
			actor(2,[0,3,1,2,1][int(clock*3.5+i*1.8)%5],Vector3(x,ground(x,z),z),Vector3.LEFT if i%2 else Vector3.RIGHT)
	people.visible_instance_count=count

func harvest():
	var rng=RandomNumberGenerator.new()
	rng.seed=762
	# Scarlet and ochre crowns frame the wall without hiding its gate.
	var trees=MultiMesh.new()
	trees.transform_format=MultiMesh.TRANSFORM_3D
	trees.use_colors=true
	var grove=preload("res://skirmish/terrain/grove.gd").new()
	grove.rng.seed=718
	trees.mesh=grove.tree(false)
	var groves=[Vector3(-6.51,3.89,1.04),Vector3(-6.5,4.59,.67),Vector3(6.48,4.46,.84),
		Vector3(6.58,5.09,.68),Vector3(-4.67,2.02,.63),Vector3(2.46,1.74,.56),Vector3(4.69,-1.86,.71),
		Vector3(-6.3,-3.78,1.02),Vector3(6.33,-3.92,.88),Vector3(-8.18,5.23,.78)]
	trees.instance_count=groves.size()
	for i in groves.size():
		var plot=groves[i]
		var inside=absf(plot.x)<5.
		var y=1.02 if inside else ground(plot.x,plot.y)
		var basis=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(2.45,2.42,2.45)*plot.z)
		trees.set_instance_transform(i,Transform3D(basis,Vector3(plot.x,y-.036,plot.y)))
		trees.set_instance_color(i,[Color("a93a16"),Color("c68227"),Color("ac551e")][i%3])
	var canopy=MultiMeshInstance3D.new()
	canopy.multimesh=trees
	canopy.material_override=ShaderMaterial.new()
	canopy.material_override.shader=grove.LEAVES
	canopy.material_override.set_shader_parameter("sprig",grove.Patterns.texture("leaf"))
	add_child(canopy)
	# Rows of rice share one mesh and bend from the root in a river breeze.
	var tuft=Geo.new()
	for i in 6:
		var dir=Vector3(cos(2.4*i),0,sin(2.4*i))
		var side=dir.cross(Vector3.UP)
		var base=dir*.18
		var bend=base+Vector3.UP*rng.randf_range(.66,.98)+dir*.17
		var tip=bend+dir*.28-Vector3.UP*.14
		tuft.tri(base-side*.07,base+side*.07,bend,Color("977329"))
		tuft.tri(bend-side*.11,bend+side*.11,tip,Color("ffda61"))
	var grain=MultiMesh.new()
	grain.transform_format=MultiMesh.TRANSFORM_3D
	grain.use_colors=true
	grain.mesh=tuft.mesh()
	grain.instance_count=4*39*16
	var index=0
	for corner in [Vector2(6.2,2.86),Vector2(7.38,4.66),Vector2(-10.55,2.83),Vector2(-10.34,4.95)]:
		for i in 39:
			for j in 16:
				var x=corner.x+i*.115+rng.randf_range(-.033,.033)
				var z=corner.y+j*.096
				var p=Vector3(x,ground(x,z),z)
				if p.y<.58:
					continue
				var h=rng.randf_range(.19,.30)
				grain.set_instance_transform(index,Transform3D(Basis(Vector3.UP,i*1.9+j*.43).scaled(Vector3.ONE*h),p))
				grain.set_instance_color(index,Color("968339").lerp(Color("e8be64"),rng.randf()))
				index+=1
	grain.visible_instance_count=index
	var field=MultiMeshInstance3D.new()
	field.multimesh=grain
	field.material_override=ShaderMaterial.new()
	field.material_override.shader=preload("res://skirmish/terrain/sedge.gdshader")
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(field)
