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
var arms=[]
var legs=[]
var ships=[]
var civilian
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
	for i in 3:
		arms.append(person(War.COLOR[i],true))
		ships.append(ship(0.84,War.COLOR[i]))
		var banner=ShaderMaterial.new()
		banner.shader=preload("res://gorge/banner.gdshader")
		banner.set_shader_parameter("tint",War.COLOR[i])
		cloth.append(banner)
	civilian=person(Color("98704c"),false)
	var g=Geo.new()
	g.box(Vector3(0,-0.074,0),Vector3(0.066,0.171,0.061),Color("39312b"))
	g.box(Vector3(0,-0.153,0.026),Vector3(0.071,0.052,0.115),Color("291f1b"))
	var boot=g.mesh()
	legs=[boot,boot]
	var trader=ship(0.53,Color("92633a"))
	for i in 7:
		var boat=mesh_node(trader,view.world)
		merchants.append(boat)
	for end in [5,6,7]:
		carts.append(cart(end))
	place_villages()
	quay.setup(view)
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

func person(dye,armed):
	var g=Geo.new()
	g.box(Vector3(0,0.275,0),Vector3(0.218,0.225,0.157),dye)
	g.box(Vector3(0,0.24,0),Vector3(0.225,0.044,0.171),Color("4b3124"))
	g.box(Vector3(0,0.423,0),Vector3(0.139,0.141,0.132),Color("bf956c"))
	var hat=Color("333c40") if armed else Color("bd975d")
	g.crown(Vector3(0,0.471,0),0.119 if armed else 0.168,0.102,hat,8)
	for s in [-1,1]:
		g.box(Vector3(s*0.127,0.291,0.01),Vector3(0.066,0.158,0.09),dye.darkened(0.16))
	if armed:
		g.box(Vector3(0.143,0.503,0.077),Vector3(0.019,0.865,0.019),Color("613820"))
		g.crown(Vector3(0.143,0.928,0.077),0.038,0.134,Color("cbd2cd"),4)
		g.box(Vector3(-0.14,0.28,0.101),Vector3(0.155,0.236,0.039),Color("553a26"))
		g.box(Vector3(-0.14,0.28,0.126),Vector3(0.037,0.24,0.014),Color("c69854"))
	return g.mesh()

func walker(mesh,scale):
	var body=mesh_node(mesh,view.world)
	body.scale=Vector3.ONE*scale
	for j in 2:
		var leg=mesh_node(legs[j],body)
		leg.position=Vector3((j-0.5)*0.103,0.176,0)
	return body

func stride(body,phase):
	body.get_child(0).rotation.x=sin(phase)*0.57
	body.get_child(1).rotation.x=-sin(phase)*0.57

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
	var puller=walker(civilian,1.0)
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
	for i in Region.SITES.size():
		var p=view.region.anchors[i]
		for j in 5:
			var off=Vector3((j-2)*0.89,0.77,0.37)
			if Region.SITES[i][1]==Region.CITY:
				off=Vector3((j-2)*1.49,0.613,1.829)
			lamps.append(p+off.rotated(Vector3.UP,view.region.site_rotation(i)))
		if Region.SITES[i][1]!=Region.CITY:
			continue
		for j in 12:
			var q=view.region.centers[i]+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(8.4,12.1)
			var h=view.region.ground(q)
			if h<0.4 or h>1.55 or view.region.water_distance(q)<3.72:
				continue
			var angle=rng.randf()*TAU
			if i==quay.SITE:
				continue
			var actor=walker(civilian,0.785)
			actor.position=Vector3(q.x,h,q.y)
			actor.rotation.y=angle
			var tool=Geo.new()
			tool.box(Vector3(0.12,0.305,0.192),Vector3(0.037,0.55,0.036),Color("735235"))
			tool.box(Vector3(0.12,0.059,0.255),Vector3(0.14,0.038,0.173),Color("6a6251"))
			tool.build(actor,view.region.masonry)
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
	if routes.afloat(a,b):
		node.position=p+Vector3.UP*0.054
	else:
		p+=Vector3(cos(angle),0,-sin(angle))*offset
		p.y=view.region.ground(Vector2(p.x,p.z))+0.015
		node.position=p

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
		group.ships.append(mesh_node(ships[order.side],view.world))
	return group

# Reuse the tactical cavalry and gait animation at the campaign scale.
func make_riders(order):
	var node=MultiMeshInstance3D.new()
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/infantry.gdshader")
	mat.set_shader_parameter("kit",3)
	mat.set_shader_parameter("weave",preload("res://skirmish/terrain/patterns.gd").texture("alluvium"))
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.use_colors=true
	batch.mesh=preload("res://skirmish/cavalry.gd").new().mounted(War.COLOR[order.side],false)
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
	for j in (clampi(ceili(order.men/34.0),4,18) if order.men>0 else 1):
		var body=walker(arms[order.side],1.2)
		if j==0:
			var pole=Geo.new()
			pole.box(Vector3(-0.14,0.96,0),Vector3(0.035,1.82,0.035),Color("462e21"))
			pole.build(body,view.region.masonry)
			var flag=PlaneMesh.new()
			flag.orientation=PlaneMesh.FACE_Z
			flag.size=Vector2(0.974,0.643)
			flag.subdivide_width=10
			var fabric=mesh_node(flag,body,cloth[order.side])
			fabric.position=Vector3(0.36,1.521,0)
		detail.men.append(body)
	for j in clampi(ceili(order.men/140.0),1,3):
		detail.ships.append(mesh_node(ships[order.side],view.world))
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
		var aboard=routes.afloat(a,b)
		var t=(order.elapsed+partial)/routes.leg_duration(order)
		if group.has("riders"):
			ride(group.riders,a,b,t,km)
			continue
		for j in group.get("wagons",[]).size():
			var team=group.wagons[j]
			var q=t-j*2.05/km
			team.cart.visible=not aboard and q>=0.0
			team.puller.visible=team.cart.visible
			if team.cart.visible:
				pose(team.cart,a,b,q)
				pose(team.puller,a,b,minf(1,q+1.12/km))
				stride(team.puller,clock*9+j)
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
				node.visible=aboard==ship_group and fraction>=0.0
				if node.visible:
					pose(node,a,b,fraction,0.219 if j%2 else -0.219)
					if not ship_group:
						stride(node,clock*10+j*0.85)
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
	quay.update(view,clock,daylight,hour)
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
		stride(cart_data.puller,clock*6.6)
		for wheel in cart_data.cart.get_children():
			wheel.rotation.x=clock*4.46
	for farmer in farmers:
		farmer.visible=daylight>0.38
		farmer.rotation.x=0.29+0.27*sin(clock*2.18+farmer.position.x)
