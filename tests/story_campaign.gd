extends "res://tests/navy_campaign.gd"

func council(w):
	if w.s.story.current:
		var e=w.s.story.current
		var choice=0 if e.id in [w.Story.FLOOD,w.Story.ESCAPE,w.Story.FEUD] or e.id>=w.Story.HIGH else 1
		if w.Story.reason(w,e,choice):choice=1
		if not w.Story.reason(w,e,choice):check(w.Story.decide(w,choice)!="","event accepted")
	super(w)

func run():
	var routes=Network.new(Network.offline("jingxiang"))
	for side in 3:campaign(routes,side,true,true,true)
	print("Stories campaign ",checks," failed ",errors)
	quit(errors)
