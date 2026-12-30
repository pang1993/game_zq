extends RefCounted

const Geo=preload("res://gorge/geometry.gd")
const War=preload("res://jingzhou/war.gd")
const Art=preload("res://skirmish/armour.gd")
const Rider=preload("res://skirmish/rider.gd")
const BRASS=Color("d9ad5b")
const FILES=8
const CAP=108
var palette
var materials=[]
var world
var sim
var groups=[]
var flags=[]
var riders=[]
var deputies={}
var fallen=[]
var casualties=[]
var counts=[0,0,0,0,0,0]
var previous=[]
var fleeing=[]
var rout_time=[-1.,-1.,-1.,-1.,-1.,-1.]
var arrows
var effects=preload("res://skirmish/effects.gd").new()

static func banner(parent,p,dye,k):
	var post=Geo.new()
	post.box(Vector3.UP*2.08,Vector3(0.083,4.24,0.083),Color("512e19"))
	post.box(Vector3(0.74,4.08,0),Vector3(1.9,0.061,0.061),Color("704525"))
	post.crown(Vector3.UP*4.2,0.105,0.36,BRASS)
	var pole=post.build(parent)
	pole.position=p
	pole.scale=Vector3.ONE*k
	var cloth=MeshInstance3D.new()
	var fabric=PlaneMesh.new()
	fabric.orientation=PlaneMesh.FACE_Z
	fabric.size=Vector2(1.72,2.04)
	fabric.subdivide_width=14
	fabric.subdivide_depth=5
	cloth.mesh=fabric
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/standard.gdshader")
	mat.set_shader_parameter("fabric",Art.Patterns.texture("alluvium"))
	mat.set_shader_parameter("tint",dye)
	mat.set_shader_parameter("phase",float(p.x+p.z))
	cloth.material_override=mat
	cloth.position=Vector3(0.89,3.04,0)
	pole.add_child(cloth)
	return pole

func batch(mesh,material,cap):
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	m.use_colors=true
	m.mesh=mesh
	m.instance_count=cap
	for i in cap:
		m.set_instance_color(i,Color.WHITE)
	m.visible_instance_count=0
	var node=MultiMeshInstance3D.new()
	node.multimesh=m
	node.material_override=material
	world.add_child(node)
	if mesh is QuadMesh:
		node.extra_cull_margin=3
	return m

func setup(stage,battle,noise,pixels):
	world=stage
	palette=pixels
	sim=battle
	effects.setup(stage,sim,noise)
	var arrow=Geo.new()
	arrow.box(Vector3.ZERO,Vector3(0.025,0.025,1.16),Color("362317"))
	arrow.box(Vector3(0,0,-0.52),Vector3(0.034,0.073,0.167),Color("ead6ad"))
	arrow.box(Vector3(0,0,0.56),Vector3(0.057,0.048,0.123),Art.IRON)
	var material=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.vertex_color_is_srgb=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	arrows=batch(arrow.mesh(),material,320)
	for team in 2:
		var faction=sim.clash.sides[team]
		var dye=War.COLOR[faction].lightened(0.064)
		var kits=[]
		for kit in 5:
			kits.append(pixels.material(kit,faction))
		materials.append(kits)
		fallen.append(batch(pixels.quad,kits[1],26))
		casualties.append([])
		for lane in 3:
			var line=[]
			for kit in 5:
				line.append(batch(pixels.quad,kits[kit],42 if kit>=3 else CAP))
			groups.append(line)
			previous.append([])
			fleeing.append(batch(pixels.quad,kits[1],8))
			var flag=banner(world,Vector3(0,0,lane),dye,0.937)
			flag.rotation.y=0.34
			flags.append(flag)
		var hero=sim.clash.heroes[team]
		var rider=null
		if hero>=0:
			rider=Rider.new()
			world.add_child(rider)
			rider.setup(hero,faction,team==sim.player,pixels)
		riders.append(rider)
		for lane in [0,2]:
			var idx=3*team+lane
			var id=sim.ranks[idx].hero
			if id>=0 and id!=hero:
				var deputy=Rider.new()
				world.add_child(deputy)
				deputy.setup(id,faction,team==sim.player,pixels)
				deputies[idx]=deputy

func exchange(a,b):
	var first=3*sim.player+a
	var second=3*sim.player+b
	var deputy=deputies.get(first)
	if second in deputies:
		deputies[first]=deputies[second]
	else:
		deputies.erase(first)
	if deputy: deputies[second]=deputy
	else: deputies.erase(second)

func add_column(id):
	var r=sim.ranks[id]
	var faction=sim.clash.sides[r.side]
	var kits=materials[r.side]
	var line=[]
	for kit in 5:line.append(batch(palette.quad,kits[kit],42 if kit>=3 else CAP))
	groups.append(line)
	counts.append(0)
	previous.append([])
	rout_time.append(-1.)
	fleeing.append(batch(palette.quad,kits[1],8))
	flags.append(banner(world,Vector3.ZERO,War.COLOR[faction],.85))
	var rider=Rider.new()
	world.add_child(rider)
	rider.setup(r.hero,faction,r.side==sim.player,palette)
	deputies[id]=rider

func update():
	var t=sim.clock+sim.carry
	if sim.result:
		t=sim.clock
	effects.begin(t)
	while groups.size()<sim.ranks.size():add_column(groups.size())
	for id in sim.ranks.size():
		place(id,t)
	for team in 2:
		mount(team,t)
		track_fallen(team,t)
	for idx in deputies:
		position_rider(deputies[idx],sim.ranks[idx],t)
	var count=0
	for shot in sim.shots:
		var f=clampf((t-shot.from)/(shot.to-shot.from),0,1)
		var delta=shot.end-shot.start
		var h=1.2+delta.length()*0.17
		var pos=shot.start.lerp(shot.end,f)
		for i in 21:
			if count>=arrows.instance_count:break
			var spread=Vector3(sin(i*33.8)*1.44,0.25*cos(i*3.5),cos(19.3*i)*2.9)
			var trajectory=h+0.545*sin(i*7.8)
			var p=Vector3(pos.x,1.55*(1-f)+0.63*f+4*trajectory*f*(1-f),pos.y)+spread
			if shot.fire and i%2==0:
				effects.puff(p,0.38,f,i,1,true)
			var dir=Vector3(delta.x,-0.92+4*trajectory*(1-2*f),delta.y)
			arrows.set_instance_transform(count,Transform3D(Basis.looking_at(-dir.normalized()),p))
			count+=1
	arrows.visible_instance_count=count
	effects.end()

# Keep a mounted file inside the door jamb. The foot soldiers give it room
# on approach. The stone towers remain in place after the door opens.
func gate_approach(r):
	if not sim.gate or r.lane!=1:
		return 0.0
	return (1.-smoothstep(2.5,8.5,absf(r.position.x)))*(1.-smoothstep(1.0,5.0,absf(r.position.y)))

func mount(team,t):
	var rider=riders[team]
	if rider==null:
		return
	var lane=sim.led[team] if t-sim.last_cast[team]<6.0 else 1
	var idx=3*team+lane
	if idx in deputies:
		for other in 3:
			if sim.ranks[team*3+other].hero==sim.generals[team]:
				idx=team*3+other
				break
	if sim.ranks[idx].routed:
		for wing in [0,2]:
			var fallback=team*3+wing
			if fallback not in deputies and not sim.ranks[fallback].routed:
				idx=fallback
				break
	position_rider(rider,sim.ranks[idx],t)

func position_rider(rider,r,t):
	rider.visible=not r.routed
	rider.staff.visible=rider.visible
	if rider.visible:
		var dir=Basis(Vector3.UP,atan2(r.facing.x,r.facing.y))
		var anchor=front(r)
		if sim.active(r) and r.skill in [sim.GUAN,sim.ZHAO]:
			anchor+=dir*Vector3.BACK*smoothstep(0.0,0.67,t-r.called)*1.32
		elif t-r.impact<0.83:
			anchor+=dir*Vector3.BACK*(1.0-smoothstep(0.0,0.83,t-r.impact))*1.32
		var approach=gate_approach(r)
		if approach>0:
			anchor+=dir*Vector3.RIGHT*(1.66*approach*rider.flank)
			var stop=signf(r.position.x)*maxf(2.33,absf(anchor.x))
			var closed=1.0 if sim.gate.hp else 1.0-smoothstep(0.,0.84,t-sim.gate.breached)
			anchor.x=lerpf(anchor.x,stop,approach*closed)
		rider.move(r,anchor,dir,t)
		rider.sprite.material_override.set_shader_parameter("salute",not sim.result.is_empty() and sim.result.winner==r.side)
		effects.shade(rider.position,1.94,0.76)
		if rider.sprite and rider.sprite.visible and rider.officer==0 and r.speed>0.0:
			var pose=rider.sprite.material_override.get_shader_parameter("rider_pose")
			if pose.y==0:
				effects.hooves(rider)

func track_fallen(team,t):
	var m=fallen[team]
	var bodies=casualties[team]
	while bodies and t-bodies.front().time>5.6:
		bodies.pop_front()
	for j in bodies.size():
		var body=bodies[j]
		var age=t-body.time
		var f=smoothstep(0.0,0.63,age)
		var dir=body.pose.basis*Basis(Vector3.UP,body.spin*f)
		var pose=dir*Basis(Vector3.RIGHT,-1.57*f)
		var origin=body.pose.origin+Vector3.UP*(0.21*f-1.15*smoothstep(4.7,5.6,age))
		m.set_instance_transform(j,Transform3D(pose,origin))
		m.set_instance_custom_data(j,Color(0,0,0,0.4))
	m.visible_instance_count=bodies.size()

func front(r):
	var q=r.position+r.facing*minf(sim.carry,sim.STEP)*r.speed
	return Vector3(q.x,0,q.y)

func place(id,t):
	var r=sim.ranks[id]
	var group=groups[id]
	var mounted=r.troop==sim.HORSE
	var massed=r.start>=140 and not sim.gate
	var files=(7 if mounted else 11) if massed else (5 if mounted else FILES)
	var spacing=2.58 if mounted else 0.905
	if sim.gate and sim.gate.hp:
		files=4 if mounted else 6
	elif sim.tactics.ground(r)==sim.Maneuvers.NARROW:
		files=4 if mounted else 6
	var form=sim.tactics.forms[r.side]
	var full=mini(r.start,clampi(ceili(r.start*0.8),12,(42 if mounted else CAP) if massed else (20 if mounted else 72)))
	var count=0 if r.routed else ceili(float(full)*r.men/maxi(1,r.start))
	var deployed=count
	var surge=0.0
	if sim.gate and count:
		deployed=ceili(float(count)*sim.deployed(r)/r.men)
		surge=1.0-smoothstep(0,0.72,t-r.exchange)
	var ranged=r.mode==sim.VOLLEY
	var dir=Basis(Vector3.UP,atan2(r.facing.x,r.facing.y))
	var p=front(r)
	var old=previous[id]
	# Departing survivors have no combat footprint and cannot affect replay.
	var away=fleeing[id]
	if r.routed and r.men>0 and counts[id]>0 and rout_time[id]<0:rout_time[id]=t
	var elapsed=t-rout_time[id]
	away.visible_instance_count=mini(8,r.men) if r.routed and rout_time[id]>=0 and elapsed<1.65 else 0
	for j in away.visible_instance_count:
		var point=p+dir*Vector3((j%4-1.5)*(1.+elapsed*.47),0,-(j/4)-elapsed*(3.4+.25*j))
		away.set_instance_transform(j,Transform3D(dir*Basis(Vector3.UP,PI),point))
		away.set_instance_custom_data(j,Color(1.,0.,0.,j*.11))
	if count<counts[id] and r.hit>0 and not old.is_empty():
		var pile=casualties[r.side]
		for j in mini(5,counts[id]-count):
			var index=posmod(roundi(r.hit*17)+j*3,mini(files,old.size()))
			pile.append({"pose":old[index],"time":t,"spin":sin(12*index+t)*1.12})
			if pile.size()>26:
				pile.pop_front()
	counts[id]=count
	old.clear()
	var visible_counts=[0,0,0,0,0]
	flags[id].visible=count>0
	flags[id].position=p+dir*Vector3(0,0,-maxf(1.2,ceilf(float(deployed)/files)*spacing))
	if count:
		effects.flank(p,dir,r,id,t)
	var clearance=gate_approach(r)
	var moving=minf(1,r.speed/(4.82 if mounted else 3.55))
	for j in count:
		var rear=j>=deployed
		var index=j-deployed if rear else j
		var row=index/files
		var file=index%files
		var seed=fposmod(j*0.7189+id*0.45,1.0)
		var width=mini(files,(count-deployed if rear else deployed)-row*files)
		var stagger=(seed-0.5)*(0.21 if r.mode==sim.BRACE else 0.38)
		var lateral=(file-(width-1)*0.5)*(1.36 if mounted else 0.845)+sin(j*16.4)*0.063
		if clearance>0:
			var across=1.0 if r.side==sim.player else -1.0
			lateral=lerpf(lateral,lateral*(0.84 if files==6 else 0.61)+across*0.83,clearance)
		var hit=clampf(1.0-(t-r.hit)*3.52,0,1) if row<=1 and seed<0.7 else 0.0
		var swing=clampf(1.0-absf(t-r.swing-0.13-0.153*seed)/0.249,0,1)
		if rear:
			swing=0.0
			hit=0.0
		if row>1 and not ranged:
			swing*=0.16
		var push=0.84*sin(PI*clampf((t-r.shock)/0.91,0,1))
		var shift=-row*spacing+stagger+swing*0.269-hit*0.114-push
		if form==sim.Maneuvers.WEDGE:
			shift-=absf(lateral)*0.68
		elif form==sim.Maneuvers.GEESE:
			shift+=lateral*signf(r.lane-1)*0.57
		if rear:
			shift-=ceilf(float(deployed)/files)*spacing+1.72
		elif row>0:
			shift-=surge*1.72
		var local=Vector3(lateral,0,shift-(0.51 if mounted else 0.0))
		var angle=(seed-0.5)*(0.193+0.22*swing)
		var basis=dir*Basis(Vector3.UP,angle)
		var tr=Transform3D(basis.scaled(Vector3.ONE*(0.946+0.108*seed)),p+dir*local)
		var kit=2 if ranged else (1 if row==0 and file%2==1 else 0)
		if r.troop==3 and not ranged:kit=1
		if mounted:
			kit=4 if ranged else 3
		var slot=visible_counts[kit]
		group[kit].set_instance_transform(slot,tr)
		var thrust=maxf(swing,0.61) if r.mode==sim.BRACE and kit==0 and row<=1 else swing
		group[kit].set_instance_custom_data(slot,Color(maxf(moving,surge if row>0 and not rear else 0.0),thrust,hit,seed))
		visible_counts[kit]+=1
		effects.shade(tr.origin,1.39 if mounted else 0.56,0.64 if mounted else 0.38)
		if not row and not rear:
			old.append(tr)
	for kit in 5:
		group[kit].visible_instance_count=visible_counts[kit]
