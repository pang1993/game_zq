extends SceneTree

const Battle=preload("res://skirmish/battle.gd")
var errors=0
var checks=0

func check(ok,message):
	checks+=1
	if not ok:
		errors+=1
		push_error(message)

func _initialize():
	var totals=[]
	for field in 3:
		for side in 2:
			var data=Battle.exercise(side,field)
			var unchanged=data.duplicate(true)
			var outcomes=[]
			for form in 3:
				var s=Battle.new(data)
				s.formation(form)
				var own=s.ranks[side*3]
				var order=s.ranks.duplicate(true)
				var preview=s.predict()
				check(s.ranks==order and s.clock==0 and data==unchanged and not s.result,"preview is isolated")
				s.advance(6.25)
				check(not s.exchange(1,2) and not s.formation(0) and not s.flank(2),"deployment locked")
				s.advance(75)
				check(s.result==preview,"skip and manual share all resolution fields")
				check(s.strength(side)==preview.left[side] and own.men>=0,"men conserved")
				outcomes.append(preview.left)
				if side==0 and form==0:totals.append(preview.left)
			check(outcomes[0]!=outcomes[1] and outcomes[1]!=outcomes[2],"formation matters")
			print("Site ",field," player ",side," remaining ",outcomes)
	check(totals[0]!=totals[1] and totals[1]!=totals[2],"same army different ground")
	var at_gate=Battle.new(Battle.exercise(0,1))
	check(at_gate.predict().winner==1,"unassisted assault stops at pass")
	at_gate.delegate(1)
	var led=at_gate.predict()
	check(led.winner==0 and led.left==[88,24] and led.orders[0]>0,"central command turns the battle")
	var f=Battle.new(Battle.exercise(0,0))
	check(f.exchange(0,1) and f.ranks[0].hero==4 and f.ranks[1].men==80,"full units change lanes")
	check(f.exchange(1,0) and f.flank(2),"flank on an open road")
	f.tactics.pursue[0]=true
	f.delegate(0)
	var projection=f.predict()
	f.advance(4)
	check(f.ranks[2].position.y>12 and f.ranks[2].position.x>0,"cavalry traverses outer waypoint")
	f.advance(80)
	print("Flank ",f.result," ",f.special_log)
	check(f.result==projection and f.result.rear[0]>0,"actual contact from behind")
	check(f.result.orders[0]>0,"officer acts independently")
	f=Battle.new(Battle.exercise(0,1))
	check(not f.flank(2),"no detour around closed pass")
	f.exchange(2,1)
	check(f.ranks[1].reserve==42 and f.ranks[2].reserve==92,"reapply lane caps")
	f=Battle.new(Battle.exercise(0,2))
	var initial=f.predict()
	f.siege.posture(true,false)
	var protection=f.predict()
	check(protection.breached>initial.breached and protection.siege_loss<initial.siege_loss,"shield cart trades time for cover")
	f.siege.posture(false,true)
	var fire=f.predict()
	check(fire.siege_loss>initial.siege_loss and fire.breached<initial.breached,"concentrated defense wears out gate")
	f=Battle.new(Battle.exercise(0,0))
	f.order(1,Battle.BRACE)
	f.advance(0.1)
	check(f.withdraw_rate()==0.9,"guard covers retreat")
	f.withdraw()
	check(f.result.left[0]==261 and f.result.survivors[0].values().reduce(func(a,b):return a+b)==261,"road retreat charges real units")
	f=Battle.new(Battle.exercise(0,0))
	f.tactics.pursue[0]=true
	f.ranks[2].position=f.ranks[5].position+Vector2(2,0)
	f.shake(f.ranks[5],100)
	check(f.tactics.chased[0]>0 and f.ranks[2].morale==88 and f.ranks[2].recover>0,"pursuit removes soldiers, delays horse")
	f=Battle.new(Battle.exercise(0,0))
	f.delegate(1)
	f.order(1,Battle.CHARGE)
	check(not f.ranks[1].delegate,"manual order overrides autonomy")
	f.ranks[1].position.y=-9
	check(f.tactics.ground(f.ranks[1])==f.Maneuvers.HEIGHT,"terrain follows position")
	print("Maneuvers ",checks," failed ",errors)
	quit(errors)
