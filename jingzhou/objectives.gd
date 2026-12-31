extends RefCounted

# The three limited chapters share one historical order of battle. Alternate
# line-ups use free-play victory rules, never these three-way objective lists.
const BASE=3
const KEYS=[7,12,15]
const HOLD=240
const MIN_SITES=12
const TITLES=["襄樊攻防","汉水争渡","江陵争夺"]
const DAYS=[10,12,14]
const LEADS=[0,1,1]
const OBJECTIVES=[
	[[12,13],[11,12],[13,12]],
	[[11,10],[20,10],[10,20]],
	[[8,7],[7,9],[9,7]]]
const STAGES=[
	[[12],[12,11,13],[12,13,15]],
	[[7],[3,5,6,7],[7,9,12]],
	[[13],[13,12],[12,9,7]]]
const AIMS=[
	["坚守襄阳","控汉水，取樊城","北伐宛城"],
	["巩固江陵","打通长江航运","水陆并进取荆襄"],
	["固守樊城","渡河南下襄阳","控制江汉平原"]]

static func update(w):
	var s=w.s
	if not s.ambition or s.outcome:return
	for a in s.realms.size():
		var r=s.realms[a]
		var towns=w.Region.Realm.HOME if w.wide else KEYS
		var enough=s.owners.count(a)>=(32 if w.wide else MIN_SITES) and towns.filter(func(i):return s.owners[i]==a).size()>=(4 if w.wide else 2)
		if not enough or r.lord>=0:
			r.since=-1
		elif r.since<0:
			r.since=s.tick
		elif s.tick-r.since>=HOLD:
			s.outcome=1 if a==s.player else -1
			w.log_event(w.LORD[a]+("稳据四镇，称霸天下。" if w.wide else "稳据两都，称霸荆襄。"))
			return
