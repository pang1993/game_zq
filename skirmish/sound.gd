extends Node

# Short, local samples, mixed only while a tactical encounter is active.
const KEYS=["horn","rally","drum","arrows","hoof","steel"]
static var enabled=true
var samples={}
var players=[]
var last_swing=[-2.0,-2.0,-2.0,-2.0,-2.0,-2.0]
var fired={}
var next_hoof=0.0
var next_drum=0.0
var next_steel=0.0
var next_flight=0.0
var heard=[-100.0,-100.0]
var last_drum=0.0
var last_gate=-1.0
var step=0
var hits=0
var frozen=false

func _ready():
	for key in KEYS:
		var path="res://skirmish/audio/"+key+".wav"
		samples[key]=AudioStreamWAV.load_from_file(path)
		fired[key]=0
	for i in 14:
		var player=AudioStreamPlayer.new()
		add_child(player)
		players.append(player)

func play(key,db,pitch=1.0):
	if not enabled or frozen:
		return
	for voice in players:
		if not voice.playing:
			voice.stream=samples[key]
			voice.volume_db=db
			voice.pitch_scale=pitch
			voice.play()
			fired[key]+=1
			return

func silence():
	for voice in players:
		voice.stop()
		voice.stream_paused=false

func freeze(value):
	if value==frozen:
		return
	frozen=value
	for voice in players:
		if voice.playing or voice.stream_paused:
			voice.stream_paused=value

func toggle():
	enabled=not enabled
	if not enabled:
		silence()

func start():
	freeze(false)
	play("horn",-15)
	play("rally",-21)

func finish(victory):
	silence()
	freeze(false)
	play("drum",-14,0.87)
	if victory:
		play("horn",-16,1.125)

func update(sim,close):
	var t=sim.clock
	var door=sim.siege if sim.siege else sim.gate
	if door and door.impact>last_gate:
		last_gate=door.impact
		play("drum",-12,0.66)
		if not door.hp:
			play("rally",-15,0.88)
	for side in 2:
		if sim.last_cast[side]>heard[side]:
			heard[side]=sim.last_cast[side]
			play("horn",-16,1.2 if side==sim.player else 0.8)
	if sim.drum_until>last_drum:
		last_drum=sim.drum_until
		next_drum=t
		play("rally",-18,1.07)
	if t>=next_drum:
		var rally=t<sim.drum_until
		play("drum",-12 if rally else -19,1.04 if rally else 0.93)
		next_drum=t+(0.463 if rally else 1.87)
	var moving=false
	for id in 6:
		var r=sim.ranks[id]
		if r.speed>0 and (r.troop==sim.HORSE or (sim.clash.heroes[r.side]>=0 and r.lane==1)):
			moving=true
		if r.swing>last_swing[id]:
			last_swing[id]=r.swing
			if r.mode==sim.VOLLEY:
				if t>=next_flight:
					play("arrows",-14,0.89+0.037*id)
					next_flight=t+0.353
			elif t>=next_steel:
				play("steel",-13 if close else -17,0.88+0.051*(hits%6))
				next_steel=t+0.14
				hits+=1
	if moving and t>=next_hoof:
		play("hoof",-12 if close else -19,0.84+0.086*(step%4))
		next_hoof=t+[0.127,0.248,0.122,0.253][step%4]
		step+=1
