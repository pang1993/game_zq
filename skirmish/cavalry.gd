extends "res://skirmish/armour.gd"

# One instanced mesh per kit. Vertex groups 11..18 are the four upper
# and lower legs. Group 19 is the horse, the other groups ride on the saddle.
func horse(tint):
	var hide=Color("6a402d")
	oval(Vector3(0,1.03,0),Vector3(0.353,0.409,0.94),hide,12,7)
	oval(Vector3(0,1.08,-0.536),Vector3(0.358,0.41,0.462),hide,10,6)
	oval(Vector3(0,1.02,0.431),Vector3(0.36,0.441,0.455),hide,10,6)
	link(Vector3(0,1.091,0.45),Vector3(0,1.82,0.834),0.31,0.15,hide,9,1.2)
	oval(Vector3(0,1.795,0.892),Vector3(0.179,0.221,0.246),hide,9,6)
	link(Vector3(0,1.802,0.932),Vector3(0,1.512,1.282),0.172,0.103,hide,8)
	oval(Vector3(0,1.509,1.287),Vector3(0.117,0.106,0.129),INK)
	link(Vector3(0,1.542,1.252),Vector3(0,1.581,1.208),0.137,0.149,LEATHER)
	for i in 8:
		var p=Vector3(0,1.39+i*0.079,0.513+i*0.042)
		link(p,p+Vector3(-0.08,-0.19,-0.34),0.113,0.021,INK,5)
	link(Vector3(0,1.258,-0.889),Vector3(0,0.883,-1.097),0.094,0.098,INK)
	link(Vector3(0,0.89,-1.099),Vector3(0,0.24,-1.26),0.1,0.018,INK)
	oval(Vector3(0,1.302,-0.098),Vector3(0.398,0.17,0.493),LEATHER)
	for s in [-1,1]:
		oval(Vector3(0.346*s,1.169,-0.094),Vector3(0.042,0.28,0.434),tint)
		link(Vector3(s*0.084,1.937,0.818),Vector3(s*0.115,2.151,0.868),0.058,0.002,hide,6)
		oval(Vector3(s*0.151,1.818,1.018),Vector3.ONE*0.03,INK,5,3)
		var bit=Vector3(0.141*s,1.54,1.22)
		link(Vector3(s*0.166,1.961,0.807),bit,0.024,0.02,INK,5)
		oval(bit,Vector3.ONE*0.041,GOLD,5,3)
		link(bit,Vector3(0.245*s,1.442,0.624),0.014,0.013,INK,4)
		link(Vector3(0.245*s,1.442,0.624),Vector3(s*0.26,1.697,0.286),0.014,0.012,INK,4)
	tag(0,19)
	for j in 4:
		var p=Vector3(-0.198 if j%2==0 else 0.198,1.064,0.502 if j<2 else -0.566)
		var start=vertices.size()
		var knee=p+Vector3.DOWN*0.534
		link(p,knee,0.137,0.062,hide)
		oval(knee,Vector3(0.072,0.082,0.074),LEATHER,6,4)
		tag(start,11+j)
		start=vertices.size()
		link(knee,knee+Vector3.DOWN*0.431,0.064,0.043,LEATHER,6)
		link(knee+Vector3.DOWN*0.332,knee+Vector3.DOWN*0.407,0.061,0.061,tint,6)
		link(knee+Vector3.DOWN*0.403,knee+Vector3.DOWN*0.53,0.058,0.09,INK,7,1.25)
		tag(start,15+j)

func mounted(tint,archery):
	horse(tint)
	var first=vertices.size()
	body(tint)
	for s in [-1,1]:
		var knee=Vector3(s*0.33,0.593,0.206)
		link(Vector3(0.104*s,0.872,0),knee,0.137,0.102,tint)
		link(knee,Vector3(s*0.326,0.251,0.076),0.104,0.076,LEATHER)
		oval(Vector3(0.33*s,0.216,0.136),Vector3(0.084,0.073,0.157),INK,6,3)
		var elbow=Vector3(s*0.31,1.016,0.024)
		var grip=Vector3(s*0.28,1.054,0.358)
		link(Vector3(s*0.27,1.318,0),elbow,0.105,0.09,tint,6)
		link(elbow,grip,0.078,0.056,LEATHER,6)
		oval(grip,Vector3.ONE*0.066,SKIN,6,3)
	tag(first,0)
	first=vertices.size()
	if archery:
		bow()
		tag(first,8)
	else:
		spear()
		tag(first,7)
	return mesh()
