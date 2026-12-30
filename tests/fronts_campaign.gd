extends "res://tests/story_campaign.gd"

# Open by massing at the Han River, then continue with ordinary player orders.
func council(w):
	var s=w.s
	var z=s.fronts[0]
	if s.tick==80:
		z.sites=[[11,12],[7,9,20],[13,14]][s.player]
		z.goal=[13,10,12][s.player]
		# Sun preserves a garrison to keep the port trade open. Cao keeps Wancheng in reserve.
		z.keep=[70,90,90][s.player]
		z.chief=[0,4,8][s.player]
		check(w.Fronts.start(w,0) and z.rows.size()>=2,"multi-column opening")
	if z.active:
		if s.story.current:w.Story.decide(w,1)
		for i in w.count_sites:
			if s.owners[i]!=s.player:continue
			for h in w.candidates(i):w.hire(i,h,s.player)
			w.recruit(i,s.player)
			w.computer_build(i,s.player)
		return
	if s.player!=2 and s.tick%w.DAY==0 and s.tick>=5*w.DAY:
		z.sites=[]
		for i in w.count_sites:
			if s.owners[i]==s.player and w.officers(i) and not w.exposed(s.player,i):z.sites.append(i)
		var list=w.Fronts.choices(w,z)
		if list:
			z.chief=list[0]
			for goal in w.Fronts.targets(w,z.sites):
				z.goal=goal
				if w.committed(s.player,goal):continue
				var rows=w.Fronts.preview(w,z)
				var total=0
				for row in rows:total+=row.men
				if rows.size()>=2 and total>=w.s.men[goal] and w.Fronts.start(w,0):return
	super(w)

func run():
	var routes=Network.new(Network.offline())
	for side in 3:campaign(routes,side,true,true,true)
	print("Front campaigns ",checks," failed ",errors)
	quit(errors)
