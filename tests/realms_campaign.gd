extends "res://tests/suite.gd"

func run():
	var routes=preload("res://jingzhou/routes.gd")
	var net=routes.new(routes.offline())
	for run_id in [[4,3],[5,4],[6,5],[6,2],[6,0]]:
		var n=run_id[0]
		var w=War.new(net,run_id[1],true,true,true,n)
		var s=w.s
		check(w.valid_save(s),"initial %d"%n)
		check(s.owners.has(n-1) and s.realms.size()==n and net.scenario.home.size()==3,"independent start")
		w.interactive=true
		for tick in 30*w.DAY:
			if s.tick%80==0:
				w.computer(s.player)
				w.Logistics.computer(w,s.player)
			w.step()
			while w.pending:
				if not w.complete_battle(w.fast_result()):
					check(false,"battle")
					quit(1)
					return
			if s.tick%w.DAY==0 or s.outcome:
				if not w.valid_save(s):
					check(false,"invalid long campaign %d at %d"%[n,s.tick])
					break
				check(s.realms[0].trend.size()<=24,"bounded history")
			if s.outcome:break
		print(n," lords, side ",s.player,", day ",s.tick/240," battles ",s.campaign.battles," holdings ",s.owners)
		check(s.tick>=5*w.DAY or s.outcome,"simulation advanced")
	print("Long campaigns ",checks," failed ",errors)
	quit(errors)
