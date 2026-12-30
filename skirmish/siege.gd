extends RefCounted

# Siege time is tactical. The campaign clock stops at contact, as for a pass.
const SITE=8
const RAM_COST=20
const REPAIR_COST=20
const ASSEMBLY=10
const PATCH=40
var level
var maximum
var hp
var initial_hp
var ram=false
var stone=false
var repair=false
var repaired=false
var impact=-100.0
var breached=-1.0
var casualties=0
var next_hit
var volley
var cargo
var stock
var cover=false
var focus=false
var base_volley

func _init(data):
	level=data.wall
	maximum=80+40*level
	initial_hp=maximum-data.get("damage",0)
	cargo=data.order.cargo
	stock=0 if data.hungry else data.stock
	base_volley=maxi(1,ceili(data.men[1]*(0.5 if data.hungry else 1.0)/70.0))
	select(initial_hp>0 and data.ram,initial_hp>0 and data.repair)

func select(engine,patch):
	if impact>=0 or (not initial_hp and (engine or patch)) or (engine and cargo<RAM_COST) or (patch and stock<REPAIR_COST):
		return false
	if engine:stone=false
	ram=engine
	repair=patch
	hp=initial_hp
	breached=-1.0 if hp else 0.0
	return posture(cover,focus)

func bombard(enabled):
	if impact>=0 or not initial_hp or (enabled and cargo<RAM_COST):return false
	stone=enabled
	if enabled:ram=false
	return posture(cover,focus)

func posture(shields,concentrate):
	if impact>=0 or (not initial_hp and (shields or concentrate)):
		return false
	cover=shields
	focus=concentrate
	volley=maxi(1,ceili(base_volley*(0.60 if cover else 1.0)*(1.50 if focus else 1.0)))
	next_hit=4+(ASSEMBLY if ram else 0)+(5 if cover else 0)
	if stone:
		volley=ceili(volley*.5)
		next_hit=8+(5 if cover else 0)
	return true

func approach(clock):
	return clampf((clock-(5 if cover else 0)-(ASSEMBLY if ram else 0))/4.0,0,1)

# Resolve one volley before each impact. A wiped-out assault cannot breach.
func hit(men):
	impact=float(next_hit)
	next_hit+=(5 if stone else 2)+int(cover)
	casualties+=mini(volley,men)
	if men<=volley:
		return
	hp=maxi(0,hp-(32 if stone else (40 if ram else 20))-(5 if focus else 0))
	if hp==0:
		breached=impact
	elif repair and not repaired and initial_hp-hp>=PATCH:
		hp+=PATCH
		repaired=true

func project(men):
	while hp and men>casualties:
		hit(men-casualties)
	return men-casualties

func record(result):
	result.cover=cover
	result.focus=focus
	result.ram=ram
	result.stone=stone
	result.repaired=repaired
	result.breached=breached
	result.wall_hp=hp
	result.siege_loss=casualties

# Manual combat and strategic resolution consume the same impacts.
func advance(sim):
	var line=sim.ranks[1]
	var fraction=approach(sim.clock)
	line.position.x=-line.facing.x*(9.5 if stone else lerpf(14.8 if ram else 10.0,5.1 if ram else 2.4,fraction))
	line.speed=(2.425 if ram else 1.9) if not stone and fraction>0 and fraction<1 else 0.0
	if sim.clock<next_hit:
		return
	var before=casualties
	var patched=repaired
	hit(sim.strength(0))
	line.swing=sim.clock
	for i in [1,0,2]:
		var r=sim.ranks[i]
		var lost=mini(r.men,casualties-before)
		if lost:
			r.men-=lost
			r.routed=r.men==0
			r.last_loss=lost
			r.hit=sim.clock
			before+=lost
	if sim.strength(0)==0:
		sim.finish(1,"攻城部队覆没")
	elif not hp:
		if focus:
			for defender in sim.ranks.slice(3):
				defender.ready=sim.clock+2.5
		sim.log_action(line,"城门已破，三路接战")
		sim.next_read=sim.clock+0.35
	elif repaired!=patched:
		sim.log_action(sim.ranks[4],"抢修城门，耐久 +%d"%PATCH)
