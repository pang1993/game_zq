extends RefCounted

const Geo=preload("res://gorge/geometry.gd")
const War=preload("res://jingzhou/war.gd")
const Region=preload("res://gorge/region.gd")
var view
var routes
var clock=0.0
var daylight=1.0
var layer=TextureRect.new()
var smoke=ShaderMaterial.new()
var merchants=[]
var carts=[]
var farmers=[]
var quay=preload("res://jingzhou/jiangling/quay.gd").new()
var lamps=[]
var units={}
var pixels=preload("res://skirmish/pixel/company.gd").new()
var arms=[]
var sentries=[]
var locals=[]
var walkers=[]
var flotilla=preload("res://skirmish/pixel/flotilla.gd").new()
var cloth=[]

func setup(host,panorama):
	view=panorama
	routes=preload("res://jingzhou/routes.gd").new(view.region)
	# Apply dusk and moonlight only to the 3D view. Map labels and orders
	# are drawn independently, and keep the same contrast at night.
	layer.size=Vector2(view.size)
	layer.texture=view.get_texture()
	layer.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.show_behind_parent=true
	layer.material=ShaderMaterial.new()
	layer.material.shader=preload("res://jingzhou/light.gdshader")
	host.add_child(layer)
	for i in War.COLOR.size():
		var styles=[]
		for kit in 4:
			var mat=pixels.material(kit,i)
			mat.set_shader_parameter("march",true)
			styles.append(mat)
		arms.append(styles)
		sentries.append(pixels.material(0,i))
		var banner=ShaderMaterial.new()
		banner.shader=preload("res://gorge/banner.gdshader")
		banner.set_shader_parameter("tint",War.COLOR[i])
		cloth.append(banner)
	quay.setup(view)
	for row in 3:
		var mat=quay.crowd_material.duplicate()
		mat.set_shader_parameter("walker_row",row)
		locals.append(mat)
	var trader=ship(0.53,Color("92633a"))
	for i in 7:
		var boat=mesh_node(trader,view.world)
		merchants.append(boat)
	for end in [5,6,7]:
		carts.append(cart(end))
	place_villages()
	siege_detail()
	populate_sites()
	for local in [Vector3(3.86,2.41,2.47),Vector3(-3.28,2.48,-.36),Vector3(-1.36,2.48,2.86)]:
		var plume=mesh_node(QuadMesh.new(),quay,smoke)
		plume.mesh.size=Vector2(1.52,2.33)
		plume.position=local
		plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update(0,9.0,[])

func mesh_node(mesh,parent,material=null):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material if material!=null else view.region.masonry
	parent.add_child(node)
	return node

func sprite(mat,size,parent):
	var actor=mesh_node(pixels.quad,parent,mat)
	actor.scale=Vector3.ONE*size
	actor.extra_cull_margin=1.5
	return actor

# Work in each site's own coordinates so walkers remain on the central
# avenue or pier even when the bank faces a different direction.
func populate_sites():
	for i in view.sites.size():
		var model=view.sites[i]
		var kind=view.region.SITES[i][1]
		var group=Node3D.new()
		model.add_child(group)
		var guards=[]
		var z=[1.69,-0.55,0.43][kind]
		var y=[0.0,0.01,0.096][kind]
		for sign_x in [-1,1]:
			var soldier=sprite(sentries[0],0.32/model.scale.x,group)
			var x=[.235,.47,1.87][kind]
			soldier.position=Vector3(sign_x*x,y,z)
			if kind==Region.CITY:
				soldier.position.z=1.91 if i==quay.SITE else 1.69
				var at=model.transform*soldier.position
				soldier.position.y=(view.region.ground(Vector2(at.x,at.z))-model.position.y+.018)/model.scale.x
			soldier.rotation.y=sign_x*PI*.5
			guards.append(soldier)
		var trips=[]
		if kind==Region.PORT:
			for x in [-1.62,-.14,1.46]:
				trips.append([sprite(locals[0],.86/model.scale.x,group),Vector3(x,.097,.36),Vector3(x,.055,.625)])
			trips.append([sprite(locals[1],.84/model.scale.x,group),Vector3(-1.26,.097,.47),Vector3(1.14,.097,.47)])
		elif kind==Region.CITY and i!=quay.SITE:
			for j in 3:
				var x=.075*(j-1)
				trips.append([sprite(locals[j%2],.82/model.scale.x,group),Vector3(x,.086,.31),Vector3(x,.086,1.31)])
		elif kind==Region.PASS:
			for j in [-1,1]:
				trips.append([sprite(arms[0][1],.29/model.scale.x,group),Vector3(.83*j,.97,0),Vector3(1.34*j,.97,0)])
		walkers.append({"node":group,"guards":guards,"trips":trips})

func update_sites():
	pixels.focus(clock,Vector4.ZERO)
	for mat in locals:
		mat.set_shader_parameter("clock",clock)
	for i in walkers.size():
		var group=walkers[i]
		group.node.visible=view.distance<50 and view.eye.distance_to(view.region.centers[i])<34
		if not group.node.visible:
			continue
		var side=view.site_sides[i]
		for guard in group.guards:
			guard.material_override=sentries[side]
		var watch=view.region.SITES[i][1]==Region.PASS
		for j in group.trips.size():
			var trip=group.trips[j]
			var actor=trip[0]
			actor.visible=watch or daylight>.28
			if watch:
				actor.material_override=arms[side][1]
			var t=fposmod(clock*.32/(trip[1].distance_to(trip[2])*group.node.get_parent().scale.x)+j*.61,2.0)
			actor.position=trip[1].lerp(trip[2],1.-absf(t-1.))
			var dir=trip[2]-trip[1]
			actor.rotation.y=atan2(dir.x,dir.z)+(PI if t>=1 else 0.)

func ship(scale,dye):
	var g=Geo.new()
	view.sailing_ship(g,Vector3.ZERO,scale,0.0,dye)
	g.box(Vector3(0,0.317,-0.72)*scale,Vector3(0.844,0.136,0.636)*scale,dye)
	return g.mesh()

func cart(end):
	var g=Geo.new()
	g.box(Vector3(0,0.215,0),Vector3(0.47,0.144,0.685),Color("825331"))
	for x in [-0.154,0.154]:
		g.box(Vector3(x,0.236,0.499),Vector3(0.042,0.043,0.886),Color("74452a"))
		g.box(Vector3(x,0.387,-0.087),Vector3(0.21,0.247,0.393),Color("b38754"))
	g.box(Vector3(0,0.56,0),Vector3(0.49,0.109,0.741),Color("d6bb8a"))
	var body=g.build(view.world,view.region.masonry)
	for side in [-1,1]:
		var wheel=Geo.new()
		for j in 12:
			var a=Vector3(0,cos(j*TAU/12),sin(j*TAU/12))*0.198
			var b=a.rotated(Vector3.RIGHT,TAU/12)
			wheel.quad(a,b,b*0.79,a*0.79,Color("412c21"))
			if j%2==0:
				wheel.tri(Vector3.ZERO,a,a.rotated(Vector3.RIGHT,0.14),Color("765335"))
		var node=wheel.build(body,view.region.masonry)
		node.position=Vector3(side*0.267,0.193,0)
	var puller=sprite(locals[0],1.0,view.world)
	return {"end":end,"cart":body,"puller":puller}

func place_villages():
	smoke.shader=preload("res://jingzhou/smoke.gdshader")
	smoke.set_shader_parameter("grain",view.region.grain)
	var plume=QuadMesh.new()
	plume.size=Vector2(1.32,2.05)
	for home in view.region.villages:
		var node=mesh_node(plume,view.world,smoke)
		node.position=home+Vector3(0.16,1.02,-0.067)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end=95
		lamps.append(home)
	var rng=RandomNumberGenerator.new()
	rng.seed=837
	for i in view.region.SITES.size():
		var p=view.region.anchors[i]
		for j in 5:
			var off=Vector3((j-2)*0.89,0.77,0.37)
			if view.region.SITES[i][1]==Region.CITY:
				off=Vector3((j-2)*1.49,0.613,1.829)
			lamps.append(p+off.rotated(Vector3.UP,view.region.site_rotation(i)))
		if view.region.SITES[i][1]!=Region.CITY:
			continue
		for j in 12:
			var q=view.region.centers[i]+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(8.4,12.1)
			var h=view.region.ground(q)
			if h<0.4 or h>1.55 or view.region.water_distance(q)<3.72:
				continue
			var angle=rng.randf()*TAU
			if i==quay.SITE:
				continue
			var actor=sprite(locals[2],.94,view.world)
			actor.position=Vector3(q.x,h,q.y)
			actor.rotation.y=angle
			farmers.append(actor)

func sun(hour):
	var dawn=smoothstep(4.5,8.0,hour)
	var evening=1.0-smoothstep(16.8,20.0,hour)
	daylight=dawn*evening
	view.region.masonry.set_shader_parameter("night",1.-daylight)
	var amber=maxf(0,1.0-minf(absf(hour-6.31),absf(hour-18.19))/2.7)
	layer.material.set_shader_parameter("daylight",daylight)
	layer.material.set_shader_parameter("sunset",amber)
	layer.material.set_shader_parameter("side",-1.0 if hour<12 else 1.0)
	var angle=clampf((hour-6.0)/12.0,0.0,1.0)
	view.light.rotation_degrees=Vector3(-13.0-38.0*sin(PI*angle),lerpf(74,-74,angle),0)
	var dir=view.light.transform.basis.z.normalized()
	for mat in [view.region.earth,view.woods.material]:
		mat.set_shader_parameter("sun_dir",dir)
	view.region.earth.set_shader_parameter("dawn",maxf(0,1.0-absf(hour-6.74)/3.1))
	smoke.set_shader_parameter("clock",clock)
	smoke.set_shader_parameter("visibility",0.23+daylight*0.46+amber*0.29)

func lights(canvas):
	canvas.climate.draw(canvas)
	if daylight>0.92 or view.distance>115 or quay.blend>=1.:
		return
	for lamp in lamps:
		if view.lens.is_position_behind(lamp):
			continue
		var p=view.lens.unproject_position(lamp)
		if not Rect2(0,0,1440,900).has_point(p):
			continue
		var strength=(1.0-quay.blend)*(1.0-daylight)*(0.82+0.118*sin(clock*2.4+lamp.x))
		var r=clampf(62.0/view.distance,0.65,2.25)
		canvas.draw_circle(p,r*3.3,Color(1.0,0.55,0.19,0.13*strength))
		canvas.draw_circle(p,r,Color(1.0,0.775,0.38,strength))

func pose(node,a,b,t,offset=0.0):
	var p=routes.sample(a,b,t)
	var dir=routes.sample(a,b,t+0.009)-routes.sample(a,b,t-0.009)
	var angle=atan2(dir.x,dir.z)
	node.rotation.y=angle
	if routes.on_board(a,b,t):
		node.position=p+Vector3.UP*0.054
	else:
		p+=Vector3(cos(angle),0,-sin(angle))*offset
		p.y=view.region.ground(Vector2(p.x,p.z))+0.015
		node.position=p

# Keep a separate transform for wake direction. The painted layers face the
# camera even when the player rotates the map during a ferry crossing.
func transport(side,kind):
	var keel=Node3D.new()
	var layers=Node3D.new()
	view.world.add_child(keel)
	keel.add_child(layers)
	for front in [false,true]:
		flotilla.layer(layers,kind,side,0,front)
	return keel

func row_boat(node,j):
	var layers=node.get_child(0)
	var flipped=node.basis.z.dot(view.lens.basis.x)<0
	layers.global_basis=view.lens.global_basis.scaled(Vector3.ONE*.47)
	layers.position.y=.025+.018*sin(clock*3+j)
	for part in layers.get_children():
		part.frame=(floori(clock*5.)+j)%4
		part.flip_h=flipped

func make_convoy(order):
	var group={"men":[],"ships":[],"wagons":[]}
	for j in clampi(ceili(order.cargo/25.0),2,4):
		var team=cart(-1)
		team.cart.scale=Vector3.ONE*1.28
		team.puller.scale=Vector3.ONE*1.16
		var loads=Geo.new()
		for x in [-0.12,0.12]:
			for z in [-0.18,0.1]:
				loads.box(Vector3(x,0.676,z),Vector3(0.208,0.134,0.234),Color("c58f4c"))
				loads.box(Vector3(x,0.676,z),Vector3(0.032,0.144,0.24),Color("755331"))
		loads.box(Vector3(0,0.432,-0.343),Vector3(0.426,0.258,0.027),War.COLOR[order.side])
		loads.build(team.cart,view.region.masonry)
		group.wagons.append(team)
	for j in ceili(order.cargo/45.0):
		group.ships.append(transport(order.side,4))
	return group

# Reuse the tactical cavalry and gait animation at the campaign scale.
func make_riders(order):
	var node=MultiMeshInstance3D.new()
	var mat=arms[order.side][3]
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.use_colors=true
	batch.mesh=pixels.quad
	node.extra_cull_margin=2
	batch.instance_count=8
	for j in batch.instance_count:
		batch.set_instance_color(j,Color.WHITE)
		batch.set_instance_custom_data(j,Color(0.9,0,0,j*0.117))
	node.multimesh=batch
	node.material_override=mat
	view.world.add_child(node)
	return {"men":[],"ships":[],"riders":node}

func ride(node,a,b,t,km):
	var batch=node.multimesh
	node.material_override.set_shader_parameter("clock",clock)
	var count=0
	for j in batch.instance_count:
		var q=t-(j/2)*1.64/km
		if q<0:
			break
		var p=routes.sample(a,b,q)
		var dir=routes.sample(a,b,q+0.009)-routes.sample(a,b,q-0.009)
		var angle=atan2(dir.x,dir.z)
		p+=Vector3(cos(angle),0,-sin(angle))*(0.34 if j%2 else -0.34)
		p.y=view.region.ground(Vector2(p.x,p.z))+0.02
		batch.set_instance_transform(j,Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*0.53),p))
		count+=1
	batch.visible_instance_count=count

func make_army(order):
	if order.get("task")=="raid":
		return make_riders(order)
	if order.get("task")=="convoy":
		return make_convoy(order)
	var detail={"men":[],"ships":[]}
	var count=clampi(ceili(order.men/34.0),4,18) if order.men>0 else 1
	for j in count:
		var kit=0
		if order.has("units"):
			# Sample the column in proportion to each officer's remaining troops.
			var soldier=(j+.5)*order.men/count
			for unit in order.units:
				soldier-=unit.men
				if soldier<0:
					kit=[2,1,3][unit.troop]
					break
		var body=sprite(arms[order.side][kit],.42,view.world)
		if j==0:
			var standard=Node3D.new()
			body.add_child(standard)
			standard.scale=Vector3.ONE*1.2/body.scale.x
			var pole=Geo.new()
			pole.box(Vector3(-0.14,0.96,0),Vector3(0.035,1.82,0.035),Color("462e21"))
			pole.build(standard,view.region.masonry)
			var flag=PlaneMesh.new()
			flag.orientation=PlaneMesh.FACE_Z
			flag.size=Vector2(0.974,0.643)
			flag.subdivide_width=10
			var fabric=mesh_node(flag,standard,cloth[order.side])
			fabric.position=Vector3(0.36,1.521,0)
		detail.men.append(body)
	for j in clampi(ceili(order.men/140.0),1,3):
		detail.ships.append(transport(order.side,3))
	return detail

func troops(orders,partial):
	var alive={}
	var lengths={}
	for order in orders:
		alive[order.id]=true
		if units.has(order.id) and units[order.id].get("strength",order.men)!=order.men:
			for node in units[order.id].men+units[order.id].ships:
				node.queue_free()
			units.erase(order.id)
		if not units.has(order.id):
			units[order.id]=make_army(order)
			if not order.has("task"):
				units[order.id].strength=order.men
		var group=units[order.id]
		var a=order.path[order.leg]
		var b=order.path[order.leg+1]
		var km=routes.lengths[Vector2i(a,b)]
		var t=(order.elapsed+partial)/routes.leg_duration(order)
		var aboard=routes.on_board(a,b,t)
		if group.has("riders"):
			ride(group.riders,a,b,t,km)
			continue
		for j in group.get("wagons",[]).size():
			var team=group.wagons[j]
			var q=t-j*2.05/km
			team.cart.visible=q>=0.0 and not routes.on_board(a,b,q)
			team.puller.visible=team.cart.visible
			if team.cart.visible:
				pose(team.cart,a,b,q)
				pose(team.puller,a,b,minf(1,q+1.12/km))
				for k in 2:
					team.cart.get_child(k).rotation.x=q*km/0.25
		# Stagger columns which depart together so their models do not overlap.
		var key=Vector3i(a,b,order.elapsed)
		var tail=lengths.get(key,0.0)
		lengths[key]=tail+(group.ships.size()*2.67 if aboard else ceili(group.men.size()/2.0)*0.688)
		for kind in [group.men,group.ships]:
			var ship_group=kind==group.ships
			for j in kind.size():
				var distance=j*2.67 if ship_group else (j/2)*0.688
				var fraction=t-(distance+tail)/km
				var node=kind[j]
				node.visible=fraction>=0.0 and routes.on_board(a,b,fraction)==ship_group
				if node.visible:
					pose(node,a,b,fraction,0.219 if j%2 else -0.219)
					if ship_group:row_boat(node,j)
	for id in units.keys():
		if not alive.has(id):
			for node in units[id].men+units[id].ships:
				node.queue_free()
			if units[id].has("riders"):
				units[id].riders.queue_free()
			for team in units[id].get("wagons",[]):
				team.cart.queue_free()
				team.puller.queue_free()
			units.erase(id)

# Encode vessel scale in the heading length. Only nearby hulls need
# individual foam trails, with priority given to the player's camera.
func wakes():
	var water=view.region.earth
	if view.distance>=88:
		water.set_shader_parameter("wake_count",0)
		return
	var nearby=[]
	for group in units.values():
		for hull in group.ships:
			if hull.visible:
				nearby.append([hull,0.84])
	for hull in merchants:
		if hull.visible:
			nearby.append([hull,0.53])
	for entry in nearby:
		var pos=entry[0].position
		entry.append(view.eye.distance_squared_to(Vector2(pos.x,pos.z)))
	nearby.sort_custom(func(a,b):return a[2]<b[2])
	var data=PackedVector4Array()
	data.resize(6)
	var n=0
	for entry in nearby:
		if n==data.size() or entry[2]>view.distance*view.distance:
			break
		var hull=entry[0]
		var dir=hull.basis.z*entry[1]
		data[n]=Vector4(hull.position.x,hull.position.z,dir.x,dir.z)
		n+=1
	water.set_shader_parameter("wake_count",n)
	if n:
		water.set_shader_parameter("flotilla",data)

func update(seconds,hour,orders,partial=0.0):
	clock+=seconds
	sun(hour)
	layer.material.set_shader_parameter("near_view",1.-smoothstep(24.,95.,view.distance))
	layer.material.set_shader_parameter("effects",float(preload("res://skirmish/sound.gd").cinema))
	quay.update(view,clock,daylight,hour)
	update_sites()
	layer.material.set_shader_parameter("windows",quay.blend)
	troops(orders,partial)
	for i in merchants.size():
		var t=fposmod(clock*(0.97+0.09*i)+i*8.1+11.7,routes.lengths[Vector2i(i,i+1)])
		var node=merchants[i]
		pose(node,i,i+1,t/routes.lengths[Vector2i(i,i+1)])
		node.visible=not (view.boat.visible and node.position.distance_squared_to(view.boat.position)<13)
		for order in orders:
			if order.path[order.leg] in [i,i+1] and order.path[order.leg+1] in [i,i+1]:
				node.visible=false
	wakes()
	for cart_data in carts:
		var dest=cart_data.end
		var km=routes.lengths[Vector2i(8,dest)]
		var t=fposmod(0.072*dest+clock*0.862/km,2.0)
		var a=dest if t>=1 else 8
		var b=8 if t>=1 else dest
		var f=fposmod(t,1.0)
		pose(cart_data.cart,a,b,f,0.14)
		pose(cart_data.puller,a,b,minf(1,f+0.95/km),0.14)
		for wheel in cart_data.cart.get_children():
			wheel.rotation.x=clock*4.46
	for farmer in farmers:
		farmer.visible=daylight>0.38

# The south gate at Dangyang is the one destructible gate in campaign data.
var damage_root
var scaffolding
var charcoal
var breaches=[]
func siege_detail():
	var town=view.sites[War.Campaign.SITE]
	damage_root=Node3D.new()
	town.add_child(damage_root)
	charcoal=smoke.duplicate()
	charcoal.set_shader_parameter("ash",true)
	var scaffold=preload("res://skirmish/armour.gd").new()
	for side in [-1,1]:
		for j in 3:
			var p=Vector3(side*(.33+.26*j),0,1.71)
			scaffold.box(p+Vector3.UP*.38,Vector3(.038,.82,.038),Color("854726"))
			scaffold.link(p,p+Vector3(.26*side,.53,0),.018,.018,Color("daad68"),5)
			var rubble=Geo.new()
			for k in 15:
				rubble.box(p+Vector3(.09*sin(k*5),.02+.023*(k%4),.11*cos(k)),Vector3(.098,.07,.075),Color("49403b") if k%2 else Color("84715b"),k*.8)
			var node=rubble.build(damage_root,view.region.masonry)
			var plume=mesh_node(QuadMesh.new(),node,charcoal)
			plume.mesh.size=Vector2(2.3,4.)
			plume.position=p+Vector3.UP*.94
			plume.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			breaches.append(node)
		for k in 2:scaffold.box(Vector3(side*.64,.24+k*.29,1.71),Vector3(.86,.035,.17),Color("c59256"))
	scaffolding=scaffold.build(damage_root,view.region.masonry)
	damage_root.hide()

func show_damage(campaign):
	damage_root.visible=campaign.damage>0 and view.distance<77.
	if not damage_root.visible:return
	scaffolding.visible=campaign.due>0
	charcoal.set_shader_parameter("clock",clock)
	charcoal.set_shader_parameter("visibility",.27 if campaign.due else .93)
	for j in breaches.size():breaches[j].visible=j*16<campaign.damage
