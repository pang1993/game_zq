extends RefCounted

# The three approaches cover a shooting platform, a gate and a bridle path.
const SITE=4
const WIDTH=[36,48,28]
const OPEN=[48,80,40]
const ROTATION=8.0
var hp=100
var impact=-100.0
var breached=-1.0
var committed=[0,0]

static func applies(data):
	return data.get("kind")==1 and data.get("at")==SITE

func width(lane):
	return WIDTH[lane] if hp else OPEN[lane]

func initialize(r):
	r.reserve=maxi(0,r.men-width(r.lane))
	r.exchange=-100.0
	if r.lane==1:
		# Both player perspectives have their own army on the left.
		r.mode=0 if r.side==0 else 1
		r.position.x=-r.facing.x*(13.3 if r.side==0 else 1.09)

func available(r,clock):
	if r.routed or not r.reserve or clock<r.exchange+ROTATION:
		return 0
	return mini(r.reserve,width(r.lane)-(r.men-r.reserve))

func replace(r,clock):
	var n=available(r,clock)
	if n>0:
		r.reserve-=n
		r.morale=minf(100,r.morale+48.0*n/width(r.lane))
		r.exchange=clock
		committed[r.side]+=n
	return n

func reinforce(r,clock):
	# Emergency relief cannot leave a formation empty during the cooldown.
	if r.reserve and not r.routed and (r.men-r.reserve)*2<=width(r.lane):
		if r.men==r.reserve:
			r.exchange=-100.0
		replace(r,clock)

func batter(sim,r,foe):
	impact=sim.clock
	var damage=8+roundi(0.34*(r.men-r.reserve))
	if sim.active(r) and r.skill in [sim.GUAN,sim.ZHAO]:
		damage+=22
	if sim.active(foe) and foe.skill==sim.CHENG:
		damage=4
	elif not foe.routed and foe.mode==sim.BRACE:
		damage=roundi(damage*0.65)
	hp=maxi(0,hp-damage)
	if not hp:
		breached=sim.clock
		sim.log_action(r,"攻破外关门，三路展开")
		for unit in sim.ranks:
			replace(unit,sim.clock)
