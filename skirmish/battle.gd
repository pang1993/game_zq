extends RefCounted

# Formation coordinates are the front rank's midpoint on the XZ plane.
const STEP=0.05
const LIMIT=75.0
const CHARGE=0
const BRACE=1
const VOLLEY=2
const ORDERS=["突击","坚守","齐射"]
const WINGS=["北翼","中军","南翼"]
var clash
var player
var ranks=[]
var shots=[]
var clock=0.0
var carry=0.0
var drum_until=0.0
var drum_ready=0.0
var result={}
var ai_turn=0

func _init(data):
	clash=data
	player=data.player
	for side in 2:
		var direction=1 if side==player else -1
		var wing=roundi(data.men[side]*0.3)
		for lane in 3:
			var count=wing if lane!=1 else data.men[side]-2*wing
			var stance=CHARGE if side==player else [VOLLEY,BRACE,CHARGE][lane]
			ranks.append({"side":side,"lane":lane,"start":count,"men":count,
				"position":Vector2(-direction*(10 if lane==1 else 12),(lane-1)*9.2),
				"facing":Vector2(direction,0),"speed":0.0,"mode":stance,
				"morale":100.0,"last_loss":0,"routed":count==0,"loss":0.0,"hit":-2.0,"swing":-2.0,
				"ready":0.4+0.26*lane,"target":(1-side)*3+lane})

func strength(side,active_only=false):
	var n=0
	for r in ranks:
		if r.side==side and not (active_only and r.routed):
			n+=r.men
	return n

func order(lane,mode):
	if result or mode not in [CHARGE,BRACE,VOLLEY]:
		return
	for r in ranks:
		if r.side==player and not r.routed and lane in [-1,r.lane]:
			r.mode=mode

func drum():
	if clock<drum_ready or result:
		return
	drum_ready=clock+24
	drum_until=clock+6
	for r in ranks:
		if r.side==player and not r.routed:
			r.morale=minf(100,r.morale+19)

func pick_target(r):
	var best=-1
	var cost=INF
	for id in 6:
		var enemy=ranks[id]
		if enemy.side==r.side or enemy.routed:
			continue
		var d=r.position.distance_squared_to(enemy.position)
		if enemy.lane==r.lane:
			return id
		if d<cost:
			best=id
			cost=d
	return best

func think():
	if clock<6.0+ai_turn*6.5:
		return
	ai_turn+=1
	for r in ranks:
		if r.side==player or r.routed:
			continue
		var foe=ranks[r.target]
		var far=foe.position.distance_to(r.position)>4
		if far and (foe.mode!=CHARGE or ai_turn%2==0):
			r.mode=CHARGE
		elif (ai_turn+r.lane)%3==0:
			r.mode=(foe.mode+1)%3
		else:
			r.mode=(ai_turn+r.lane)%3

func strike(r,target,distance):
	var foe=ranks[target]
	var ratio=float(clash.power[r.side])/clash.men[r.side]
	var damage=pow(r.men,0.88)*0.135*ratio
	if r.side==player and clock<drum_until:
		damage*=1.38
	if r.mode==(foe.mode+1)%3:
		damage*=1.48
	elif foe.mode==(r.mode+1)%3:
		damage*=0.68
	if r.lane!=foe.lane:
		damage*=1.18
	r.swing=clock
	if r.mode==VOLLEY:
		var flight=clampf(distance/20,0.44,1.25)
		shots.append({"start":r.position,"end":foe.position,"target":target,
			"from":clock,"to":clock+flight,"damage":damage*(0.55 if distance<3.5 else 0.84)})
		r.ready=clock+2.45
	else:
		hurt(foe,damage*(0.82 if r.mode==BRACE else 1.0))
		r.ready=clock+1.52

func hurt(r,amount):
	if r.routed:
		return
	r.hit=clock
	r.loss+=amount
	var lost=mini(r.men,floori(r.loss))
	r.loss-=lost
	r.last_loss=lost
	r.men-=lost
	r.morale=maxf(0,r.morale-118.0*lost/r.start-1.4)
	if r.men<=0 or r.morale<=0:
		r.routed=true
		r.morale=0
		r.speed=0

func march(r):
	r.speed=0
	if r.routed:
		return
	var target=pick_target(r)
	if target<0:
		return
	r.target=target
	var delta=ranks[target].position-r.position
	var d=delta.length()
	if d>0.1:
		r.facing=r.facing.slerp(delta/d,0.21).normalized()
	var limit=2.18
	var speed=3.55
	if r.mode==VOLLEY:
		limit=22
		speed=1.95
	elif r.mode==BRACE and ranks[target].lane==r.lane:
		speed=0.0
	if d>limit+0.001:
		r.speed=minf(speed,(d-limit)/STEP)
		r.position+=delta.normalized()*r.speed*STEP
	elif r.ready<=clock:
		strike(r,target,d)

func step():
	if result:
		return
	clock+=STEP
	think()
	for shot in shots.duplicate():
		if clock>=shot.to:
			hurt(ranks[shot.target],shot.damage)
			shots.erase(shot)
	# Alternate initiative for orders that land during the same step.
	for i in 6:
		march(ranks[(i+3*(roundi(clock/STEP)%2))%6])
	var a=strength(0,true)
	var b=strength(1,true)
	if a==0 or b==0 or clock>=LIMIT:
		var winner=0 if a>b else 1
		finish(winner,"军心溃散" if mini(a,b)==0 else "时限已到，按在阵兵力判定")

func finish(winner,reason):
	if result:
		return
	var left=[strength(0),strength(1)]
	left[winner]=maxi(1,left[winner])
	result={"winner":winner,"left":left,"reason":reason}

func withdraw():
	if result:
		return
	finish(1-player,"主动撤军")
	result.left[player]=floori(result.left[player]*0.78)

func advance(delta):
	carry+=delta
	while carry>=STEP and not result:
		carry-=STEP
		step()
