extends Node

# Local one-shots and a single loop per active scene.
const KEYS=["horn","rally","drum","arrows","hoof","steel"]
const FOLEY=["tick","seal","page","order","bell","splash","fire","wind","current","lark","cricket","rain","thunder","watch","bazaar"]
static var enabled=true
static var soft=false
static var ambience=true
static var reduced=false
static var weather=0
static var cinema=true
static var preferences_path=""
const FIELD_CUES=["lark","watch","thunder","bazaar","cricket"]
var air_player=AudioStreamPlayer.new()
var air_key=""
var target_db=-60.
var ui_delay=0.
var last_joined=0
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

# Preferences are shared by the board and its battles, independent of campaign slots.
static func load_options(path):
	preferences_path=path
	var cfg=ConfigFile.new()
	if FileAccess.file_exists(path):
		cfg.load(path)
	enabled=cfg.get_value("sound","enabled",true)!=false
	soft=cfg.get_value("sound","soft",false)==true
	ambience=cfg.get_value("sound","ambience",true)!=false
	reduced=cfg.get_value("display","reduced",false)==true
	weather=clampi(int(cfg.get_value("display","weather",0)),0,3)
	cinema=cfg.get_value("display","cinema",true)!=false

static func save_options():
	if preferences_path=="":return OK
	var cfg=ConfigFile.new()
	cfg.set_value("sound","enabled",enabled)
	cfg.set_value("sound","soft",soft)
	cfg.set_value("sound","ambience",ambience)
	cfg.set_value("display","reduced",reduced)
	cfg.set_value("display","weather",weather)
	cfg.set_value("display","cinema",cinema)
	return cfg.save(preferences_path)

func _ready():
	add_to_group("jingzhou_mix")
	add_child(air_player)
	tree_exiting.connect(silence)
	for key in KEYS+FOLEY:
		var path="res://skirmish/audio/"+key+".wav"
		samples[key]=AudioStreamWAV.load_from_file(path)
		fired[key]=0
	for i in 14:
		var player=AudioStreamPlayer.new()
		add_child(player)
		players.append(player)

func environment(key,db):
	target_db=db
	if key=="" or not enabled or not ambience:
		air_player.stop()
		air_key=""
		return
	if key!=air_key:
		air_key=key
		var stream=samples[key]
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
		air_player.stream=stream
		air_player.volume_db=-60
		air_player.play()
	elif not air_player.playing:air_player.play()

func _process(dt):
	ui_delay=maxf(0.,ui_delay-dt)
	if air_player.playing:
		air_player.volume_db=move_toward(air_player.volume_db,target_db-(9. if soft else 0.),dt*42)

func cue(key,db=-22.):
	if key=="tick" and ui_delay>0:return
	ui_delay=.11
	play(key,db)

func stop_environment():
	air_player.stop()
	air_key=""
	for player in players:
		if player.playing and player.get_meta("environment",false):player.stop()

func play(key,db,pitch=1.0):
	if not enabled or frozen:
		return
	for voice in players:
		if not voice.playing:
			voice.set_meta("environment",key in FIELD_CUES)
			voice.stream=samples[key]
			voice.volume_db=db-(9. if soft else 0.)
			voice.pitch_scale=pitch
			voice.play()
			fired[key]+=1
			return

func silence():
	air_player.stop()
	air_key=""
	for voice in players:
		voice.stop()
		voice.stream_paused=false

func freeze(value):
	if value==frozen:
		return
	frozen=value
	air_player.stream_paused=value
	for voice in players:
		if voice.playing or voice.stream_paused:
			voice.stream_paused=value

func toggle():
	enabled=not enabled
	if not enabled:
		get_tree().call_group("jingzhou_mix","silence")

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
	if sim.joined>last_joined:
		last_joined=sim.joined
		play("order",-15)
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
	while last_swing.size()<sim.ranks.size():last_swing.append(-2.)
	for id in sim.ranks.size():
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
