extends Node3D

const Geo=preload("res://gorge/geometry.gd")
const WOOD=Color("8d4f2a")
const IRON=Color("3a3933")
const BRASS=Color("dc9d4b")
var shields
var beam
var wheels=[]

func build(material):
	shields=Node3D.new()
	add_child(shields)
	for side in [-1,1]:
		var screen=Geo.new()
		for j in 7:
			var z=side*(1.48+j*0.38)
			screen.box(Vector3(0,1.26,z),Vector3(0.18,2.31,0.37),WOOD.lightened(0.045*(j%2)))
			screen.box(Vector3(-0.67,2.43,z),Vector3(1.63,0.14,0.37),Color("6a412a"))
		for y in [0.36,1.4,2.3]:
			screen.box(Vector3(0.11,y,side*2.62),Vector3(0.10,0.12,2.72),IRON)
		for z in [side*1.72,side*3.52]:
			screen.box(Vector3(-0.14,0.32,z),Vector3(0.24,0.64,0.26),IRON)
			screen.box(Vector3(0.16,1.4,z),Vector3(0.08,0.21,0.21),BRASS)
		screen.build(shields,material)
	var cart=Geo.new()
	for z in [-0.82,0.82]:
		cart.box(Vector3(0,0.72,z),Vector3(3.4,0.28,0.23),WOOD)
		for x in [-1.12,1.12]:
			cart.box(Vector3(x,1.36,z),Vector3(0.21,1.65,0.23),WOOD)
			cart.box(Vector3(x,1.91,z),Vector3(0.24,0.17,0.26),BRASS)
			var wheel=Geo.new()
			for j in 12:
				var angle=j*TAU/12
				var a=Vector3(cos(angle),sin(angle),0)*0.56
				var b=a.rotated(Vector3.BACK,TAU/12)
				var side=Vector3.BACK*0.11
				wheel.quad(a-side,a+side,b+side,b-side,IRON)
				for f in [-1,1]:
					wheel.tri(side*f,a+side*f,b+side*f,WOOD.lightened(0.04*(j%2)))
			wheel.box(Vector3.ZERO,Vector3(0.24,0.24,0.35),BRASS)
			var spin=wheel.build(self,material)
			spin.position=Vector3(x,0.56,z*1.32)
			wheels.append(spin)
		cart.quad(Vector3(-1.85,2.07,z*1.38),Vector3(1.85,2.07,z*1.38),Vector3(1.85,2.62,0),Vector3(-1.85,2.62,0),Color("693722"))
		cart.box(Vector3(0,2.06,z*1.38),Vector3(3.78,0.11,0.11),BRASS)
	cart.box(Vector3(0,2.6,0),Vector3(3.8,0.12,0.15),IRON)
	cart.build(self,material)
	var log_mesh=Geo.new()
	log_mesh.box(Vector3(0,1.28,0),Vector3(4.4,0.48,0.48),WOOD)
	log_mesh.box(Vector3(2.29,1.28,0),Vector3(0.63,0.66,0.66),IRON)
	for x in [-1.1,1.1,2.06]:
		log_mesh.box(Vector3(x,1.28,0),Vector3(0.12,0.71,0.7),BRASS)
		if x<2:
			log_mesh.box(Vector3(x,1.86,0),Vector3(0.09,0.88,0.09),IRON)
	beam=log_mesh.build(self,material)

func update(sim,direction):
	var s=sim.siege
	visible=(s.ram or s.cover) and s.hp>0
	for child in get_children():
		child.visible=s.cover if child==shields else s.ram
	if not visible:
		return
	rotation.y=0 if direction>0 else PI
	var t=s.approach(sim.clock)
	position.x=-direction*lerpf(10.4,3.3,t)
	shields.position.x=lerpf(1.3,1.78,t)
	var age=sim.clock-s.impact
	var windup=smoothstep(0.5,0,s.next_hit-sim.clock)
	beam.position.x=0.59*maxf(windup,1.0-smoothstep(0,0.36,age))
	for wheel in wheels:
		wheel.rotation.z=-7.1*t/0.56
