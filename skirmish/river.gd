extends RefCounted

# Each command is recorded against a fixed 0.1 s clock. Presentation speed
# and frame rate never change the exchange or the loss of particular hulls.
const NAMES=["艨艟","斗舰","楼船","渡船","粮船"]
const HP=[78,96,150,56,48]
const FIRE=[7,15,18,6,2]
const RAM=[27,13,20,8,3]
const FORM=["列阵齐射","冲锋接舷","收拢护卫"]
const LIMIT=360
var clash
var player
var hulls=[[],[]]
var modes=[0,0]
var focus=[-1,-1]
var fire_ready=[0,0]
var fire_until=[0,0]
var repair_ready=[0,0]
var tick=0
var carry=0.
var result={}
var commands=[]
var shots=[]
var note=""

func _init(data):
	clash=data
	player=data.player
	for side in 2:
		var fleet=data.fleets[side]
		for k in fleet.size():
			var unit=fleet[k]
			var lane=k%3
			var x=8.4+(k/3)*4.8+abs(lane-1)*1.15
			hulls[side].append({"kind":unit.kind,"maxhp":unit.hp,"hp":unit.hp,
				"x":x,"lane":lane,"ready":13+k*3,"burn":0,"sunk":-1})
		modes[side]=data.defaults[side]

func strength(side):
	var value=0
	for unit in hulls[side]:value+=unit.hp
	return value

func command(key):
	if result or typeof(key)!=TYPE_INT or key<0 or key>8 or commands.size()>=500:return false
	match key:
		0,1,2:modes[player]=key
		3,4,5:focus[player]=key-3 if focus[player]!=key-3 else -1
		6:
			if tick<fire_ready[player]:return false
			ignite(player)
		7:
			if tick<repair_ready[player]:return false
			repair(player)
		8:finish(1-player,true)
	commands.append([tick,key])
	return true

func ignite(side):
	fire_until[side]=tick+42
	fire_ready[side]=tick+128

func repair(side):
	repair_ready[side]=tick+150
	for h in hulls[side]:
		if h.hp:
			h.hp=mini(h.maxhp,h.hp+14)
			h.burn=0

func hit(h,n):
	h.hp=maxi(h.hp-n,0)
	if not h.hp:h.sunk=tick

func shoot(side,k):
	var unit=hulls[side][k]
	var opponent=1-side
	var choice=-1
	var best=INF
	for j in hulls[opponent].size():
		var h=hulls[opponent][j]
		if not h.hp:continue
		var weight=abs(h.lane-unit.lane)*9+h.x+h.hp*.018
		if h.lane==focus[side]:weight-=22
		if weight<best:
			choice=j
			best=weight
	if choice<0:return
	var target=hulls[opponent][choice]
	var close=unit.x+target.x<5.6 and unit.lane==target.lane
	var power=RAM[unit.kind] if close else FIRE[unit.kind]
	var flame=fire_until[side]>tick and not close
	power*=clash.bonus[side]*.0055
	if modes[side]==0:power*=1.2 if not close else .72
	if modes[side]==1:power*=1.4 if close else .64
	if modes[side]==2:power*=.78
	if modes[opponent]==2:power*=.66
	if flame:power*=1.35
	shots.append({"side":side,"source":k,"target":choice,"tick":tick,"close":close,"flame":flame,
		"damage":maxi(1,roundi(power)),"due":tick+(2 if close else 7)})
	unit.ready=tick+(17 if close else 23)

func step():
	tick+=1
	var enemy=1-player
	if tick==26 or tick==172 or tick==309:ignite(enemy)
	if tick in [101,264]:repair(enemy)
	for side in 2:
		for k in hulls[side].size():
			var h=hulls[side][k]
			if not h.hp:continue
			if h.burn>tick and tick%5==0:
				hit(h,2)
				if not h.hp:continue
			var goal=[5.3,1.95,7.2][modes[side]]+(k/3)*4.7
			if k<3 and modes[1-side]==1 and tick>42:goal=minf(goal,2.55)
			var pace=.13 if h.kind==0 else .095
			h.x=move_toward(h.x,goal,pace*(1.12 if clash.down==side else 1.))
			if tick>=h.ready:shoot(side,k)
	for shot in shots:
		if shot.due!=tick:continue
		var h=hulls[1-shot.side][shot.target]
		if not h.hp:continue
		hit(h,shot.damage)
		if shot.flame and modes[1-shot.side]!=2:h.burn=tick+26
		note=["火矢引燃敌帆","火矢袭船，注意灭火"][int(shot.side!=player)] if shot.flame else ("两舰接舷" if shot.close else "箭雨交锋")
	while shots and shots[0].due+12<tick:shots.pop_front()
	var a=strength(0)
	var b=strength(1)
	if tick>=LIMIT or not a or not b:finish(0 if a>b else 1)

func finish(winner,retreat=false):
	var hp=[[],[]]
	for side in 2:
		for unit in hulls[side]:hp[side].append(unit.hp)
	if strength(winner)==0:hp[winner][0]=1
	result={"winner":winner,"hulls":hp,"retreat":retreat,"ticks":tick,"commands":commands}

func advance(seconds):
	carry+=seconds*10.
	while not result and carry>=.999999:
		carry-=1.
		step()

func auto_finish():
	while not result:
		if tick in [10,140,270]:command(6)
		if tick in [70,220]:command(7)
		step()
	return result

static func quick(data):
	var fight=new(data)
	return fight.auto_finish()

static func verify(data,report):
	if typeof(report)!=TYPE_DICTIONARY or typeof(report.get("commands"))!=TYPE_ARRAY or report.commands.size()>500:return false
	var fight=new(data)
	for action in report.commands:
		if typeof(action)!=TYPE_ARRAY or action.size()!=2 or typeof(action[0])!=TYPE_INT or action[0]<fight.tick or action[0]>=LIMIT:return false
		while fight.tick<action[0] and not fight.result:fight.step()
		if not fight.command(action[1]):return false
	fight.advance(40)
	return report==fight.result
