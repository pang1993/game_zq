extends "res://tests/suite.gd"

func run():
	var routes=preload("res://jingzhou/routes.gd")
	var net=routes.new(routes.offline(true))
	var days=30
	var sides=range(6)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--days="):days=clampi(int(arg.get_slice("=",1)),1,180)
		if arg.begins_with("--side="):sides=[int(arg.get_slice("=",1))]
	for side in sides:
		var w=War.new(net,side,true,true,true)
		var s=w.s
		check(w.valid_save(s),"initial "+w.LORD[side])
		check(w.count_sites==64 and w.count_heroes==150,"full roster")
		w.interactive=true
		for tick in days*w.DAY:
			if s.tick>0 and s.tick%w.DAY==0 and side in s.owners:
				w.Dominion.Plans.council(w,side)
			if s.tick>=w.Strategy.start(w,side) and (s.tick-w.Strategy.start(w,side))%w.Strategy.interval(w)==0:
				w.Navy.computer(w,side)
				var raid=w.computer(side)
				w.computer_staff(side)
				if not raid:w.Logistics.computer(w,side)
			w.step()
			while w.pending:
				if not w.complete_battle(w.fast_result()):
					check(false,"battle")
					quit(1)
					return
			if s.tick%(30*w.DAY)==0:print("checkpoint ",side," day ",s.tick/w.DAY," holdings ",s.owners.count(side)," battles ",s.campaign.battles[side])
			if s.tick%w.DAY==0 or s.outcome:
				if not w.valid_save(s):
					check(false,"invalid long campaign %d at %d"%[side,s.tick])
					break
				check(s.realms[0].trend.size()<=24,"bounded history")
			if s.outcome:break
		print(w.LORD[side]," day ",s.tick/240," battles ",s.campaign.battles[side]," holdings ",s.owners.count(side))
		check(s.tick>=days*w.DAY or s.outcome,"simulation advanced")
	print("Realm campaign ",checks," failed ",errors)
	quit(errors)
