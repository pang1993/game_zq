extends "res://tests/suite.gd"

func run():
	var routes=preload("res://jingzhou/routes.gd")
	var net=routes.new(routes.offline(true))
	for side in 6:
		var w=War.new(net,side,true,true,true)
		var s=w.s
		check(w.valid_save(s),"initial "+w.LORD[side])
		check(w.count_sites==64 and w.count_heroes==150,"full roster")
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
					check(false,"invalid long campaign %d at %d"%[side,s.tick])
					break
				check(s.realms[0].trend.size()<=24,"bounded history")
			if s.outcome:break
		print(w.LORD[side]," day ",s.tick/240," battles ",s.campaign.battles[side]," holdings ",s.owners.count(side))
		check(s.tick>=5*w.DAY or s.outcome,"simulation advanced")
	print("Realm campaign ",checks," failed ",errors)
	quit(errors)
