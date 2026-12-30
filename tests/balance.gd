extends "res://tests/jingzhou.gd"
const Network=preload("res://jingzhou/routes.gd")
const O=War.Operations

# A fixed player policy using only public orders. No reloads or scripted wins.
func command(w):
	var s=w.s
	var f=s.player
	var goals=O.goals(s,f)
	if s.tick==80 and s.operations.chapter==2 and f==1:
		w.Diplomacy.act(w,1,0,w.Diplomacy.TRUCE)
	if s.tick%60==0:w.Logistics.computer(w,f)
	for i in s.cities:
		if s.owners[i]!=f:continue
		if not w.officers(i):
			for h in w.candidates(i):
				if w.hire(i,h,f):break
		if s.economy[i].trust<50:w.Economy.aid(w,i,f)
		if s.grain[i]>45:w.recruit(i,f)
	for j in goals:
		if s.owners[j]==f or not w.hostile(f,s.owners[j]):continue
		if not w.known(j):O.issue(w,f,O.SCOUT,j)
		elif not O.find(w,O.RING,j):O.issue(w,f,O.RING,j)
		if w.committed(f,j):continue
		var best=[]
		var top=-INF
		for i in w.count_sites:
			if s.owners[i]!=f or not w.officers(i):continue
			var path=w.routes.find(i,j,s.owners)
			if not path:continue
			var h=w.Strategy.commander(w,i,f)
			if h<0:continue
			var n=mini(w.affordable(path),w.Careers.limit(w,h))
			n-=50 if i in goals else 20
			var score=n-w.routes.travel(path)
			if score>top and n>=130 and (not w.known(j) or n>=s.men[j]*.85):
				top=score
				best=[i,h,n]
		if best:w.dispatch(f,best[0],j,best[1],best[2])
	for j in goals:
		if s.owners[j]!=f or w.committed(f,j) or s.men[j]>430:continue
		var list=O.Council.reserves(w,f,j,true)
		if list:
			var a=list[0]
			w.dispatch(f,a.a,j,a.h,a.n,0,true)

func run():
	var net=Network.new(Network.offline("jingxiang"))
	var wins=[0,0,0]
	for c in 3:
		for f in 3:
			for level in 3:
				var w=War.new(net,f,true,true,true)
				var s=w.s
				s.campaign.level=level
				w.interactive=true
				check(O.start(w,c),"start")
				while not s.operations.result and s.tick<=O.deadline(s):
					if s.tick%40==0:command(w)
					w.step()
					while w.pending:
						if not w.complete_battle(w.fast_result()):
							check(false,"settlement")
							quit(1)
							return
					if s.tick%240==0:check(w.valid_save(s),"daily save")
				var op=s.operations
				check(op.result!=0 and op.ended==s.tick and op.book.trend.back()[0]==s.tick and w.valid_save(s),"chapter closed")
				wins[level]+=int(op.result==1)
				print(O.TITLES[c]," ",w.LORD[f]," ",w.Campaign.MODES[level]," ",op.result," tick ",s.tick," battles ",s.campaign.battles[f]," loss ",s.campaign.losses[f]+op.book.water[f])
	print("Balance wins ",wins," checks ",checks," failed ",errors)
	quit(errors)
