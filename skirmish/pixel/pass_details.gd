extends Node3D

const Wood=preload("res://skirmish/armour.gd")
const Fort=preload("res://gorge/settlement.gd")
const SLATE=Color("33444a99")
const EDGE=Color("8a886899")
const BRASS=Color("cc9855")
const POST=Color("632c1b")
const DARK=Color("32252a")

# Pitch the tiled canopy across X. The final two bays sweep up towards
# the watchtowers. Keep all of the new timbers above the existing doors.
func tile(x,z):
	return Vector3(x,4.11+0.49*pow(1.-absf(x)/1.14,1.65)+0.19*pow(absf(z)/3.48,6),z)

func canopy(g):
	for side in [-1,1]:
		var x=side*1.14
		for i in range(-24,25):
			var z=i*0.145
			if i<24:
				for j in 4:
					var a=x*j/4.
					var b=x*(j+1)/4.
					g.quad(tile(a,z),tile(a,z+0.145),tile(b,z+0.145),tile(b,z),SLATE)
			for j in 4:
				g.link(tile(x*j/4.,z),tile(x*(j+1)/4.,z),0.036,0.036,Color("57636699"),6)
			g.link(tile(x,z),tile(x,z)+Vector3.RIGHT*side*0.052,0.056,0.054,EDGE)
			if i%4==0:
				g.box(Vector3(0.71*side,3.965,z),Vector3(0.58,0.115,0.125),DARK)
				g.box(Vector3(0.67*side,3.88,z),Vector3(0.29,0.11,0.34),POST)
				g.box(Vector3(0.81*side,3.88,z),Vector3(0.026,0.069,0.18),BRASS)
		g.box(Vector3(0.535*side,3.39,0),Vector3(.23,.10,7.13),DARK)
		for z in [-3.22,3.22]:
			g.link(Vector3(.64*side,3.74,z),Vector3(.64*side,3.2,z),.028,.028,DARK)
			var p=Vector3(.64*side,3.11,z)
			g.oval(p,Vector3(.17,.227,.17),Color("dc4820"),10,6)
			for h in [-.206,.206]:
				g.box(p+Vector3.UP*h,Vector3(.2,.065,.2),BRASS)
			g.link(p-Vector3.UP*.23,p-Vector3.UP*.43,.021,.036,Fort.RED)
	for j in range(-12,12):
		g.link(tile(0,j*.29),tile(0,(j+1)*.29),.098,.098,EDGE,8)

func towers(g):
	for sign_z in [-1,1]:
		var z=sign_z*4.55
		var h=3.85 if sign_z<0 else 2.7
		for side in [-1,1]:
			# Vertical corner stones with staggered quoins.
			for k in floori((h-.26)/.34):
				for edge in [-1,1]:
					var size=Vector3(.36,.324,.52) if k%2 else Vector3(.55,.324,.33)
					var outer=Vector3(side*1.225,.39+k*.34,z+edge*1.06)
					g.box(outer-Vector3(side,0,edge)*size*.5,size,Fort.BASE if k%3 else Fort.WALL)
			for y in [.42,h-.47]:
				g.box(Vector3(0,y,z),Vector3(2.49,.087,2.18),Fort.BASE)
			for edge in [-1,1]:
				g.box(Vector3(side*1.17,h+.22,z+edge*.8),Vector3(.195,.64,.19),POST)
				g.box(Vector3(side*1.17,h+.486,z+edge*.8),Vector3(.31,.113,.32),BRASS)
		# Heavy beams and a shadowed opening under the nearer roof.
		if sign_z>0:
			g.box(Vector3(0,h+.257,z),Vector3(2.0,.48,1.42),DARK)
			g.box(Vector3(0,h+.527,z),Vector3(3.17,.14,2.31),POST)
			for side in [-1,1]:
				for j in range(-3,4):
					g.box(Vector3(j*.292,h+.234,z+side*.738),Vector3(.061,.44,.08),Fort.RED)
				g.box(Vector3(0,h+.174,z+side*.99),Vector3(2.56,.076,.067),Fort.RED)

func setup(stage):
	stage.world.add_child(self)
	autumn(stage.terrain.forest)
	scatter(stage.terrain.forest)
	var g=Wood.new()
	canopy(g)
	towers(g)
	g.build(self,stage.barrier.material)
	# The adornments are static. The hinges, leaves and debris remain on
	# the existing barrier and still use the actual combat simulation.
	for side in [-1,1]:
		var panel=Wood.new()
		panel.box(Vector3(.67*side,3.65,0),Vector3(.148,.624,2.04),BRASS)
		panel.box(Vector3(.75*side,3.65,0),Vector3(.064,.545,1.96),DARK)
		var signboard=panel.build(self,stage.barrier.material)
		var label=Label3D.new()
		label.text="南津关"
		label.font=stage.legion.riders[0].flag.font
		label.font_size=64
		label.pixel_size=.0066
		label.modulate=Color("ffe1a1")
		label.outline_size=2
		label.rotation.y=side*PI*.5
		label.position=Vector3(.79*side,3.65,0)
		signboard.add_child(label)

# Reuse the hillside tree mesh. Fill in the open end of the pass that
# becomes visible when the camera follows the rider through the gateway.
func autumn(forest):
	var rng=RandomNumberGenerator.new()
	rng.seed=314
	var poses=[]
	var colors=[]
	var palette=[Color("923618"),Color("d0711f"),Color("e1a135"),Color("52622b"),Color("923318")]
	for side in [-1,1]:
		for i in 46:
			var x=side*rng.randf_range(29.,38.)
			var z=rng.randf_range(6.,40.)
			var h=rng.randf_range(5.,13.)
			if i<19:
				x=side*rng.randf_range(6.,30.)
				z=rng.randf_range(25.,32.)
			elif i<27:
				x=side*rng.randf_range(10.,23.)
				z=rng.randf_range(-20.5,-17.5)
				h=rng.randf_range(3.9,7.8)
			var basis=Basis(Vector3.UP,rng.randf_range(0,TAU))
			poses.append(Transform3D(basis.scaled(Vector3(1.32,1,1.32)*h),Vector3(x,-.23,z)))
			colors.append(palette[rng.randi_range(0,4)])
	var broadleaf=forest.boughs[1]
	forest.batch(self,broadleaf.multimesh.mesh,poses,colors,broadleaf.material_override)

func scatter(forest):
	var rng=RandomNumberGenerator.new()
	rng.seed=327
	# Two folded blades sharing a stem. Clusters collect at the edges of
	# the road and the base of the towers, leaving the cart tracks bare.
	var leaf=Wood.new()
	for side in [-1,1]:
		var middle=Vector3(.34*side,.075,.06)
		leaf.tri(Vector3.FORWARD*.58,middle,Vector3.BACK*.56,Color.WHITE if side>0 else Color("cbb9a8"))
		leaf.tri(Vector3.ZERO,Vector3(.48*side,.04,-.07),middle,Color.WHITE)
	var poses=[]
	var colors=[]
	for cluster in 137:
		var x=rng.randf_range(-22.,22.)
		var z=rng.randf_range(-14.,14.)
		if cluster<60:
			z=(1 if cluster%2 else -1)*rng.randf_range(2.85,5.85)
		for i in 13:
			var at=Vector3(x+rng.randfn(0,1.04),.022,z+rng.randfn(0,.53))
			if absf(at.z)<2.5 and i%6:
				continue
			var size=rng.randf_range(.062,.168)
			poses.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*size),at))
			colors.append(Color("8f3a19").lerp(Color("ffba3b"),rng.randf()))
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://skirmish/pixel/leaves.gdshader")
	forest.batch(self,leaf.mesh(),poses,colors,mat,false)
