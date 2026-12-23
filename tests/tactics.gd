extends SceneTree

const Field=preload("res://skirmish/battle.gd")
var count=0
var errors=0

func check(ok,message):
	count+=1
	if not ok:
		errors+=1
		push_error(message)

func scenario(hero=0,opponent=6,player=0):
	return Field.new({"heroes":[hero,opponent],"player":player,"men":[180,140],"power":[229,193]})

func exercise(at):
	var f=scenario()
	if at>=0:
		f.advance(at)
		check(f.cast(0,-1),"cast using default wing")
		check(not f.cast(0,2),"cooldown shared by all wings")
		f.order(1,Field.VOLLEY)
		check(f.ranks[1].mode==Field.CHARGE,"cannot cancel a committed rush")
	f.advance(80)
	print("Field control at ",at,"s   left ",f.result.left,"   ",f.special_log)
	check(not f.first_break.is_empty(),"record first rout")
	check(not f.cast(0,0),"no casting after result")
	return f

func _initialize():
	var base=exercise(-1)
	var early=exercise(0)
	var late=exercise(6.1)
	check(early.result.left[0]<base.result.left[0] and late.result.left[0]>base.result.left[0],"wait out the wall")
	check(early.special_log.any(func(line):return "铁壁反制" in line),"early was blocked")
	check(late.ranks[4].shock>0,"charge broke the volley")
	var f=scenario(-1,-1)
	check(not f.cast(0,1) and not f.cast(1,1),"unled")
	f=scenario(6,0)
	check(f.cast(0,2),"player iron wall")
	f.order(-1,Field.VOLLEY)
	check(f.ranks[2].mode==Field.BRACE and f.ranks[1].mode==Field.VOLLEY,"lock just the protected lane")
	f.advance(3.6)
	check(not f.active(f.ranks[2]),"guard expires")
	f=scenario(2)
	check(not f.cast(0,1) and f.cooldown[0]==0,"out of range roar")
	f.ranks[4].position=Vector2(-5,0)
	check(f.cast(0,1) and f.ranks[4].morale==88 and f.ranks[4].ready>=2,"roar blocked in part")
	f=scenario(3,-1)
	check(f.cast(0,2),"swift cavalry")
	f.advance(0.7)
	check(f.ranks[2].speed>7 and f.ranks[1].speed<4,"mounted sprint")
	f=scenario(4,-1)
	check(f.cast(0,1),"fire arrows")
	f.advance(0.8)
	check(f.shots.any(func(s):return s.fire),"delayed fire")
	f.advance(1.1)
	check(f.ranks[4].burn>0 and f.ranks[3].burn>0,"fire spreads to nearby formation")
	f=scenario(1,-1)
	f.ranks[1].morale=43
	check(f.cast(0,-1) and f.ranks[1].morale==59,"benevolence")
	f.ranks[2].routed=true
	f.advance(0.25)
	check(not f.cast(0,2),"no routed casts")
	f=scenario()
	f.advance(0.1)
	check(f.ranks[2].speed>f.ranks[1].speed and f.ranks[0].speed==0,"horse speed and bow range")
	for h in range(-1,20):
		for player in 2:
			f=scenario(h,(h+6)%20,player)
			f.cast(player,1)
			f.advance(80)
			check(f.result and f.result.left[0]<=180 and f.result.left[1]<=140 and f.clock<=75.01,"valid end %s/%s"%[h,player])
	print("Tactics ",count," checks, failed ",errors)
	quit(errors)
