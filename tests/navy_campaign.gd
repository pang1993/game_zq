extends "res://tests/jingxiang.gd"

func council(w):
	# Cao replaces his first escort when a newly taken base has no fleet.
	if w.s.player==2:
		for i in w.s.navy.bases:
			if w.s.owners[i]==2 and not w.s.navy.bases[i].ships:w.Navy.build(w,2,i,0)
	super(w)

func run():
	var routes=Network.new(Network.offline("jingxiang"))
	for side in 3:campaign(routes,side,true,true)
	print("Naval campaigns ",checks," failed ",errors)
	quit(errors)
