extends RefCounted

const Geo=preload("res://gorge/geometry.gd")
const Fort=preload("res://gorge/settlement.gd")
const Legion=preload("res://skirmish/legion.gd")
const IRON=Color("363636")
const STUD=Color("cf984b")
const TIMBER=Color("54362a")
var leaves=[]
var debris=[]
var direction=1

func build(stage):
	var world=stage.world
	var material=stage.stonework()
	var sim=stage.battle
	direction=1 if sim.player==0 else -1
	var dye=stage.War.COLOR[sim.clash.sides[1]]
	var wall=Fort.new()
	for side in [-1,1]:
		# The two abutments separate the narrow lanes from the main doors.
		var z=side*4.55
		var h=3.85 if side<0 else 2.7
		var at=Vector3(0,0,z)
		wall.box(at+Vector3.UP*h*0.5,Vector3(2.4,h,2.07),Fort.WALL)
		for level in [0.14,h-0.2]:
			wall.box(at+Vector3.UP*level,Vector3(2.61,0.27,2.24),Fort.BASE)
		for x in [-1.07,1.07]:
			for dz in [-0.88,0.,0.88]:
				wall.box(at+Vector3(x,h+0.22,dz),Vector3(0.32,0.51,0.54),Fort.WALL)
		if side<0:
			wall.pavilion(at+Vector3.UP*h,3.6,1,Fort.SLATE)
			Legion.banner(world,Vector3(1.4,h-0.25,z-0.4),dye,0.87)
		else:
			wall.roof(at+Vector3.UP*(h+0.61),3.55,Fort.SLATE,false)
		# Iron-bound gateposts and a raised lintel frame the moving leaves.
		for x in [-0.38,0.38]:
			var post=Vector3(x,0,side*3.58)
			wall.box(post+Vector3.UP*1.8,Vector3(0.38,3.6,0.34),Fort.RED)
			for y in [0.28,1.65,3.15]:
				wall.box(post+Vector3.UP*y,Vector3(0.42,0.21,0.38),IRON)
			wall.box(post+Vector3.UP*3.32,Vector3(0.57,0.18,0.88),STUD)
		for j in 20:
			var pos=Vector3(0,0,side*(12.85+0.43*j))
			var high=1.6+0.19*sin(17*j)
			wall.box(pos+Vector3.UP*high*0.5,Vector3(0.33,high,0.35),TIMBER)
			wall.crown(pos+Vector3.UP*high,0.23,0.38,Color("ad8050"),5)
		for x in [-0.2,0.2]:
			wall.box(Vector3(x,0.95,side*16.93),Vector3(0.14,0.29,8.6),TIMBER)
		var leaf=Geo.new()
		for j in 9:
			var board=Vector3(0,1.58,(j+0.5)*0.39)
			leaf.box(board,Vector3(0.27,3.16,0.38),Color("853925").lightened(0.05*(j%3)))
			for y in [0.26,1.19,2.11,2.94]:
				leaf.box(Vector3(0,y,board.z),Vector3(0.41,0.096,0.094),STUD)
		for y in [0.26,1.19,2.11,2.94]:
			leaf.box(Vector3(0,y,1.75),Vector3(0.34,0.175,3.5),IRON)
		for end in [0.12,3.38]:
			leaf.box(Vector3(0,1.58,end),Vector3(0.36,3.18,0.15),TIMBER)
		for face in [-1,1]:
			leaf.box(Vector3(0.2*face,1.64,3.04),Vector3(0.09,0.42,0.36),STUD)
			leaf.box(Vector3(0.28*face,1.57,3.04),Vector3(0.12,0.19,0.16),IRON)
		var node=leaf.build(world,material)
		node.position.z=side*3.53
		leaves.append(node)
	wall.box(Vector3.UP*3.59,Vector3(1.16,0.38,7.68),Fort.RED)
	wall.box(Vector3.UP*3.82,Vector3(1.38,0.1,7.83),STUD)
	wall.box(Vector3.UP*3.97,Vector3(1.55,0.21,7.98),Fort.SLATE)
	wall.build(world,material)
	var split=Geo.new()
	split.box(Vector3.ZERO,Vector3(0.09,0.12,0.58),Color("ac6936"))
	var mesh=split.mesh()
	for j in 18:
		var bit=MeshInstance3D.new()
		bit.mesh=mesh
		bit.material_override=material
		world.add_child(bit)
		debris.append(bit)

func update(sim):
	var gate=sim.gate
	var age=sim.clock-gate.impact
	var opening=0.0 if gate.hp else smoothstep(0,0.69,sim.clock-gate.breached)
	var recoil=sin(age*32.0)*exp(-age*7.0)*0.098
	for i in 2:
		var side=2*i-1
		leaves[i].rotation.y=(PI if i else 0.0)-side*direction*(1.52*opening+recoil)
	for j in debris.size():
		var bit=debris[j]
		var t=age-(j%4)*0.027
		bit.visible=t>=0 and t<0.8 and (gate.hp==0 or j<6)
		if bit.visible:
			var v=Vector3(direction*(1.8+sin(j*7.1)*3.3),1.5+sin(1.52*j)*1.45,3.4*cos(5.1*j))
			bit.position=Vector3(0,1.3+0.73*sin(j*3.87),2.35*cos(j*1.8))+v*t-Vector3.UP*9.8*t*t
			bit.rotation=Vector3(t*11+j,j*t*4,5*t)
