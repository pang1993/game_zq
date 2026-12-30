extends RefCounted

# The ground is divided into three bands along Z. Units crossing into another
# band immediately use its cover and footing, even if their home lane differs.
const PLAIN=0
const HEIGHT=1
const WOOD=2
const FORD=3
const NARROW=4
const LAND=["平原","高地","林地","河岸","狭道"]
const GROUND=["轻骑可迂回，突击提速","齐射射程 +4，威力 +18%","箭伤 −28%，骑速 −35%","行军减速，枪盾坚守减伤","压缩队列，轻骑无法绕后"]
const FORMS=["鱼鳞阵","锋矢阵","雁行阵"]
const GUIDE=["中军承伤 −12%，稳住阵线","中军突击 +32%，两翼承伤 +14%","两翼攻势 +20%，中军承伤 +15%"]
const SPACING=[9.2,7.6,10.7]
const DEPTH=[[12,10,12],[14,7,14],[9,14,9]]
const FISH=0
const WEDGE=1
const GEESE=2
var terrain=[PLAIN,PLAIN,PLAIN]
var forms=[FISH,FISH]
var pursue=[false,false]
var flanks=[0,0]
var rear=[0,0]
var chased=[0,0]
var directed=[0,0]
var advantage=[0.0,0.0]
var relief=[0.0,0.0]
var route_loss=[0,0]
var next_command=0.4

func _init(data):
	match data.get("kind",-1):
		0: terrain=[WOOD,NARROW,HEIGHT] if data.has("wall") else [HEIGHT,PLAIN,WOOD]
		1: terrain=[HEIGHT,NARROW,NARROW]
		2: terrain=[FORD,FORD,WOOD]
		3: terrain=[HEIGHT,PLAIN,PLAIN]
	if data.has("terrain"):terrain=data.terrain.duplicate()
	# Defend a constriction, spread out on open ground, mass to storm a city.
	var opponent=1-data.player
	if data.get("kind")==3:
		forms[opponent]=GEESE
		pursue[opponent]=true
	elif data.get("kind")==0 and opponent==0:
		forms[opponent]=WEDGE

func ground(r):
	return terrain[0 if r.position.y < -5.4 else (2 if r.position.y>5.4 else 1)]

func arrange(sim,side):
	var form=forms[side]
	for lane in 3:
		var r=sim.ranks[3*side+lane]
		r.lane=lane
		r.erase("concealed")
		r.erase("aim")
		r.erase("waypoint")
		r.target=3*(1-side)+lane
		var spread=9.2 if sim.gate else SPACING[form]
		r.facing=Vector2(1 if side==sim.player else -1,0)
		r.position=Vector2(-r.facing.x*DEPTH[form][lane],(lane-1)*spread)
		if sim.gate:
			sim.gate.initialize(r)
		if sim.siege and sim.siege.hp and side==0 and lane==1:
			r.position.x=-r.facing.x*(14.8 if sim.siege.ram else 10.0)
		if not can_hook(r):
			r.hook=0

func can_hook(r):
	return not r.routed and r.lane!=1 and r.troop==2 and terrain[r.lane]!=NARROW and terrain[1]!=NARROW

func speed(r):
	match ground(r):
		PLAIN: return 1.12 if r.mode==0 else 1.0
		WOOD: return 0.65 if r.troop==2 else 0.92
		FORD: return 0.6 if r.troop==2 else 0.78
		NARROW: return 0.76 if r.troop==2 else 1.0
	return 1.0

# First clear the edge of the front, then pass the enemy line. Returning
# cavalry still have to reach actual contact before a rear attack can score.
func detour(sim,r):
	if r.hook not in [1,2,3]:
		return false
	var ahead=1 if r.side==sim.player else -1
	var to=Vector2(-5*ahead,(r.lane-1)*13.5)
	if r.hook==2:
		to.x=ahead*17.5
	elif r.hook==3:
		to=Vector2(ahead*17.5,(r.lane-1)*1.0)
	var delta=to-r.position
	if delta.length()<0.25:
		r.hook+=1
		if r.hook==4:
			sim.log_action(r,"绕至敌后，合击中军")
	else:
		r.facing=r.facing.slerp(delta.normalized(),0.24).normalized()
		r.speed=5.65*speed(r)
		r.position=r.position.move_toward(to,r.speed*sim.STEP)
	return true

func modify(sim,r,foe,damage):
	var ranged=r.mode==sim.VOLLEY
	var side=r.side
	var attack=1.0
	var armor=1.0
	# The initial wall and supply determine how disorganized the defenders
	# are after a breach. A second wall level absorbs the shock completely.
	if sim.siege and r.side==0 and sim.siege.breached>0:
		var shock=[0.28,0.065,0.0][sim.siege.level]
		attack+=shock*(0.7 if sim.siege.repaired else 1.0)+(0.38 if sim.clash.hungry else 0.0)
	if forms[side]==WEDGE and r.lane==1 and r.mode==sim.CHARGE:
		attack*=1.32
	if forms[side]==GEESE and r.lane!=1:
		attack*=1.20
	match forms[foe.side]:
		FISH: armor*=0.88 if foe.lane==1 and not sim.gate else 1.0
		WEDGE: armor*=1.14 if foe.lane!=1 else 1.0
		GEESE: armor*=1.15 if foe.lane==1 else 1.0
	if ground(r)==HEIGHT and ranged and (not sim.gate or r.side==1):
		attack*=1.18
	if ground(foe)==WOOD and ranged:
		armor*=0.72
	if ground(foe)==FORD and foe.mode==sim.BRACE and foe.troop==sim.GUARD:
		armor*=0.76
	if r.lane!=foe.lane and not ranged:
		var angle=foe.facing.dot(foe.position.direction_to(r.position))
		if angle<0.48:
			var back=angle< -0.36
			if back: rear[side]+=1
			else: flanks[side]+=1
			var guarded=foe.mode==sim.BRACE and foe.troop==sim.GUARD
			attack*=1.10 if guarded else (1.68 if back else 1.32)
			if sim.clock>=foe.shaken:
				foe.shaken=sim.clock+3
				sim.log_action(r,("背袭" if back else "侧击")+sim.WINGS[foe.lane]+("，遭枪盾抵挡" if guarded else "，动摇军心"))
				sim.shake(foe,3 if guarded else (14 if back else 7))
	advantage[side]+=damage*(attack-1)
	relief[foe.side]+=damage*attack*(1-armor)
	return damage*attack*armor

func command(sim):
	if sim.clock<next_command:
		return
	next_command=sim.clock+0.5
	for r in sim.ranks:
		if r.routed or sim.locked(r) or r.hook:
			continue
		var target=sim.pick_target(r)
		if target<0:
			continue
		var foe=sim.ranks[target]
		var gap=foe.position.distance_to(r.position)
		if r.side!=sim.player:
			if can_hook(r) and sim.clock<1 and foe.mode==sim.BRACE and sim.clash.get("kind")==3:
				r.mode=sim.CHARGE
				r.hook=1
				sim.log_action(r,"避开正面，轻骑迂回")
			elif foe.hook in [1,2] and r.troop!=sim.HORSE:
				r.mode=sim.VOLLEY
			elif foe.hook==4 and gap<6 and r.troop==sim.GUARD:
				r.mode=sim.BRACE
			continue
		if not r.delegate or r.hero<0:
			continue
		var mode=sim.CHARGE
		if sim.gate and sim.gate.hp and r.lane==1:
			mode=sim.CHARGE if r.side==0 else sim.BRACE
		elif foe.mode==sim.CHARGE and gap<7 and r.troop!=sim.HORSE:
			mode=sim.BRACE
		elif foe.mode==sim.BRACE or (gap>6 and r.troop==sim.ARCHER):
			mode=sim.VOLLEY
		if mode!=r.mode:
			r.mode=mode
			directed[r.side]+=1
			sim.log_action(r,"自主改令 · "+sim.ORDERS[mode])
		if gap<13 and (r.morale<75 or foe.mode!=sim.BRACE or mode!=sim.CHARGE):
			if sim.cast(r.side,r.lane):
				directed[r.side]+=1

func rout(sim,r):
	# No pursuit across a closed door. Pursuing exposes the horse to fatigue.
	var side=1-r.side
	if not pursue[side] or (sim.gate and sim.gate.hp) or not r.men:
		return
	for horse in sim.ranks:
		if horse.side==side and horse.troop==sim.HORSE and not horse.routed and horse.recover<=sim.clock and horse.morale>25 and horse.position.distance_to(r.position)<14:
			var loss=mini(ceili(r.men*0.36),ceili(sim.deployed(horse)*0.18))
			r.men-=loss
			if sim.gate: r.reserve=mini(r.reserve,r.men)
			chased[side]+=loss
			horse.morale-=12
			horse.recover=sim.clock+1.8
			sim.log_action(horse,"追击溃兵 %d 人，士气 −12"%loss)
			break
