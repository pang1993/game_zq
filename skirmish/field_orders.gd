extends RefCounted

const CHOICES=["不应战","抢攻","格挡","诱招"]
var duel=0
var duel_result={}
var detached=false
var landing=0

static func prepare(w,p):
	p.enhanced=not w.s.operations.is_empty()
	if p.enhanced and w.s.player in p.sides:p.ai_level=w.s.campaign.level
	var duel=[]
	for h in p.heroes:
		if h<0:break
		duel.append(roundi(w.Careers.stat(w,h,"force")*w.Careers.fitness(w,h))-w.Campaign.penalty(w,h))
	if duel.size()==2:
		p.contest=duel
		p.rival=w.Story.link(w.s,p.heroes[0],p.heroes[1])<=-30
	if p.other==null and p.order.has("cleared"):
		p.landing=true
		p.title+=" · 登陆"

static func settle(w,p,r):
	var outcome=r.get("duel",{})
	if outcome and p.has("contest"):
		var winner=outcome.winner
		var h=p.heroes[winner]
		var k=p.heroes[1-winner]
		w.Careers.earn(w,h,25,15,"单挑击退"+w.HERO[k].name)
		w.Careers.note(w,k,"单挑负于"+w.HERO[h].name)
		if w.s.story:w.Story.change(w.s,h,k,-18)
		w.Story.add(w,2,p.sides[winner],p.at,w.HERO[h].name+"单挑胜"+w.HERO[k].name,h,k)

func challenge(sim):
	var p=sim.clash
	if not duel or not p.has("contest"):return
	var a=sim.player
	var b=1-a
	var counter=1+(p.heroes[b]+p.at+p.men[b]/10)%3
	var adv=0 if duel==counter else (16 if (duel-counter+3)%3==1 else -16)
	var winner=a if p.contest[a]+adv>p.contest[b] else b
	var shock=24 if p.get("rival",false) else 14
	duel_result={"winner":winner,"ours":duel,"theirs":counter,"shock":shock}
	for r in sim.ranks:
		if r.side!=winner:sim.shake(r,shock)
		else:r.morale=minf(100,r.morale+10)
	sim.log_action(sim.ranks[winner*3+1],"单挑取胜，敌军士气 −%d"%shock)

func opening(sim):
	challenge(sim)
	if sim.clash.get("landing",false) and landing:
		for r in sim.ranks.slice(0,3):
			if landing==1:
				r.ready=maxf(r.ready,2.8)
				r.beach=1
			else:
				sim.shake(r,8)
				r.beach=2
		sim.log_action(sim.ranks[1],"列盾登陆" if landing==1 else "抢滩突击")

func deploy(sim,lane,point):
	if sim.clock or sim.result or lane not in [0,1,2] or sim.gate or sim.siege or not point.is_finite():return false
	if point.x> -4 or point.x< -18 or absf(point.y)>13:return false
	for other in sim.ranks:
		if other.side==sim.player and other.lane!=lane and other.position.distance_to(point)<4:return false
	var r=sim.ranks[sim.player*3+lane]
	r.position=point
	r.hook=0
	return true

func direct(sim,id,point):
	if sim.result or id<0 or id>=sim.ranks.size() or not point.is_finite():return false
	var r=sim.ranks[id]
	if r.side!=sim.player or r.routed or sim.locked(r) or (sim.gate and sim.gate.hp) or (sim.siege and sim.siege.hp):return false
	r.delegate=false
	r.hook=0
	r.erase("guard_dir")
	r.waypoint=point.clamp(Vector2(-19,-14),Vector2(19,14))
	return true

func move(sim,r):
	if not r.has("waypoint") or sim.locked(r):return false
	var gap=r.position.distance_to(r.waypoint)
	if gap<.08:
		r.erase("waypoint")
		return false
	var toward=r.position.direction_to(r.waypoint)
	r.facing=r.facing.slerp(toward,.34).normalized()
	r.speed=minf(gap/sim.STEP,[3.2,3.55,4.82,3.9][r.troop]*sim.tactics.speed(r))
	r.position=r.position.move_toward(r.waypoint,r.speed*sim.STEP)
	return true

# An arriving column can take a separate position with its own captain, troop,
# power and morale. The original contact remains six ranks for narrow doors.
func join(sim,wave):
	if not detached or sim.gate or sim.siege or not wave.has("hero") or sim.ranks.size()>=12:return false
	var side=wave.side
	var lane=sim.reserve_lane if side==sim.player and sim.reserve_lane>=0 else [0,2,1][sim.joined%3]
	var r=sim.ranks[side*3+lane].duplicate(true)
	var d=1 if side==sim.player else -1
	var troop=wave.lines[1].troop if wave.lines else wave.get("troop",1)
	var morale=0.
	for row in wave.lines:morale+=float(row.men*row.morale)/wave.men
	r.erase("waypoint")
	r.erase("concealed")
	r.erase("aim")
	r.erase("guard_dir")
	r.merge({"column":wave.id,"hero":wave.hero,"routed":false,"position":Vector2(-17*d,(lane-1)*11.0),
		"facing":Vector2(d,0),"speed":0.,"men":wave.men,"start":wave.men,"morale":morale if wave.lines else 100.,
		"troop":troop,"mode":sim.VOLLEY if troop==0 else sim.CHARGE,"hook":0,"delegate":false,
		"ready":sim.clock+.6,"skill":-1,"until":0.,"recover":0.,"loss":0.,"last_loss":0,"shaken":0.,
		"hit":-100.,"swing":-100.,"impact":-100.,"shock":-100.,"burn":-100.,"called":-100.,
		"ratio":float(wave.power)/wave.men},true)
	sim.ranks.append(r)
	sim.log_action(r,wave.name+"率%d人独立入阵"%wave.men)
	sim.joined+=1
	return true

static func factor(sim,r,foe):
	var scale=1.
	if foe.mode==sim.BRACE and foe.has("guard_dir") and r.mode!=sim.VOLLEY:
		var approach=foe.guard_dir.dot(foe.position.direction_to(r.position))
		scale*=.76 if approach>.7 else (1.4 if approach<-.3 else 1.)
	if r.troop==3 and foe.troop==0:scale*=1.32
	if r.troop==2 and foe.troop==3 and r.mode==sim.CHARGE:scale*=1.4
	if sim.clash.get("enhanced",false) and r.troop==0 and foe.troop==1 and r.mode==sim.VOLLEY:scale*=1.16
	if r.troop==3 and foe.troop==2:scale*=.8
	if sim.clock<6:
		if foe.get("beach",0)==1:scale*=.56
		if r.get("beach",0)==2:scale*=1.38
	if r.get("concealed",false) and sim.tactics.ground(r)==sim.Maneuvers.WOOD:
		r.concealed=false
		scale*=1.65
		sim.log_action(r,"林间伏击")
		sim.shake(foe,8)
	return scale
