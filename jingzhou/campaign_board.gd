extends RefCounted

const C=preload("res://jingzhou/campaign.gd")
const War=preload("res://jingzhou/war.gd")
const TABS=["战后整备","战役目标","征战史册"]
var tab=0
var page=0
var previous=""
var at=0
var slots=[]
var confirm=-1
var level=1

func open(u,section=0,site=-1):
	previous=u.panel
	u.panel="campaign"
	u.paused=true
	u.pins=true
	tab=section
	page=0
	at=u.chosen_site if site<0 else site
	if u.war.s.owners[at]!=u.war.s.player and u.war.s.player in u.war.s.owners:
		at=u.war.s.owners.find(u.war.s.player)

func change(index):
	tab=index
	page=0

func difficulty():
	level=(level+1)%3

func path(u,i):
	if i==0:
		return u.save_path
	return u.save_path.get_basename()+["","_2","_3","_auto","_backup"][i]+".dat"

func archive(u):
	previous=u.panel
	u.panel="archive"
	confirm=-1
	refresh(u)

func refresh(u):
	slots.clear()
	for i in 5:
		var source=path(u,i)
		var exists=FileAccess.file_exists(source)
		var label="空档"
		var ok=false
		if exists:
			var copy=u.read_slot(source)
			ok=copy!=null
			if ok:
				var s=copy.s
				label="%s  %s军  %s   %s  %d / %d"%[War.Operations.TITLES[s.operations.chapter] if s.operations else ("%d方%s"%[s.realms.size(),"称霸" if s.ambition else "统一"]),War.LORD[s.player],C.MODES[s.campaign.level],copy.date_text(),s.owners.count(s.player),s.owners.size()]
				if s.diplomacy.enabled:label+="   外交"
				if copy.pending:label+="    交战前"
			else:label="无法读取"
		slots.append({"label":label,"ok":ok,"exists":exists})

func store_slot(u,i):
	if slots[i].exists and confirm!=i:
		confirm=i
		return
	if not u.war.save(path(u,i)):
		u.notice("保存失败，原存档仍保留")
	else:
		u.notice("已保存到手动档 %d"%(i+1))
		refresh(u)
	confirm=-1

func draw_slots(u):
	u.curtain(Rect2(155,91,1130,713))
	u.label("战役存档",211,155,32)
	u.btn(Rect2(1030,130,194,48),"返回  Esc",u.back)
	u.txt("每日零时轮换两个自动档。军帐的快捷保存使用手动档一。",212,215,18,u.DIM)
	for i in 5:
		var y=290+i*98
		var info=slots[i]
		u.rule(210,y-43,1018)
		var name=["手动一","手动二","手动三","自动甲","自动乙"][i]
		u.label(name,219,y,22)
		u.txt(info.label,342,y,18,u.PAPER if info.ok else u.DIM)
		if previous=="menu" and i<3:
			u.btn(Rect2(901,y-24,164,48),"确认覆盖" if confirm==i else "保存",store_slot.bind(u,i),1 if confirm==i else 0)
		u.btn(Rect2(1082,y-24,140,48),"载入",u.restore_game.bind(path(u,i)),2,info.ok)

func draw(u):
	if u.panel=="archive":
		draw_slots(u)
		return
	u.curtain(Rect2(145,78,1150,753))
	for i in 3:
		u.btn(Rect2(191+231*i,118,215,52),TABS[i],change.bind(i),2 if tab==i else 0,true)
	u.btn(Rect2(1058,118,185,52),"返回  Esc",u.back)
	u.rule(190,194,1055)
	match tab:
		0: muster(u)
		1: objectives(u)
		2: history(u)

func select(u,i):
	at=i
	u.choose(i)

func action(u,kind):
	var w=u.war
	var s=w.s
	match kind:
		0: C.repair(w,s.player)
		1: C.rest(w,at,s.player)
		2:
			u.choose(at)
			u.panel=""
			u.target()
		3:
			u.panel=""
			u.open_intel()
			u.select_front(at)
		4:
			u.panel=""
			u.choose(at)
			u.zoom_to(at)
		5:
			u.panel=""
			u.grain_board.open(u)
			u.grain_board.destination(w,at)

func muster(u):
	var w=u.war
	var s=w.s
	var c=s.campaign
	var own=s.owners[at]==s.player and not s.outcome
	var x=195
	var owned=range(s.owners.size()).filter(func(i):return s.owners[i]==s.player)
	for i in u.segment(owned,"muster",7,at,1064,221):
		u.btn(Rect2(x,218,108,42),War.SITES[i][0],select.bind(u,i),2 if at==i else 0,true,"",16)
		x+=117
	u.label(War.SITES[at][0]+"  ·  驻营",201,309,28,u.PAPER)
	u.txt("现役 %d    伤兵 %d    钱 %d    粮 %d"%[s.men[at],c.wounded[at],s.money[at],s.grain[at]],201,360,19,u.GOLD)
	var scattered=0
	for g in c.displaced:
		if g[0]==at and g[1]==s.player:scattered+=g[2]
	u.txt("待收拢 %d    /    午夜伤兵归队上限 %d，断粮暂停"%[scattered,24 if at in s.cities else (12+w.building_bonus(at,War.Works.SPECIAL) if War.SITES[at][1]==War.Region.PASS else 12)],201,400,17,u.DIM)
	var tired=false
	var officers=[]
	for h in w.officers(at):
		officers.append("%s %d"%[War.HERO[h].name,c.fatigue[h]]+("伤" if s.careers[h].wound else ""))
		tired=tired or c.fatigue[h]>0 or s.careers[h].wound>0
	u.txt("疲劳    "+("    ".join(officers.slice(0,4)) if officers else "无驻将"),201,443,17,u.PAPER)
	u.txt("驻营每两小时减 2 疲劳。休整完成时，在营武将伤愈。",201,481,16,u.DIM)
	var resting=c.rest[at]>0
	var status="休整中    "+w.date_text(c.rest[at]-s.tick)+" 结束" if resting else "休整半日    ·    8 粮"
	u.btn(Rect2(201,520,480,52),status,action.bind(u,1),2,own and (tired or c.wounded[at]>0) and not resting and s.grain[at]>=8)
	u.txt("恢复至多 40 伤兵，驻将伤愈、疲劳 −40。出兵会中断。",201,599,16,u.DIM)
	u.line(721,293,721,636)
	u.label("防务与敌情",766,309,26,u.PAPER)
	var threats=w.threats().filter(func(t):return t.at==at)
	var danger="暂未发现来敌"
	if threats:
		var t=threats[0]
		danger="%s率 %d 人来袭    %.1f 小时后抵达"%[War.HERO[t.order.hero].name,t.order.men,t.eta/10.0]
	u.txt(danger,766,360,18,u.DANGER if threats else u.JADE)
	u.txt("当前防守战力 %d    /    日耗粮 %d"%[w.defense(at),w.Rations.upkeep(s.men[at])],766,400,18,u.PAPER)
	if at==C.SITE:
		u.txt("城门耐久    %d / %d"%[C.hp(w),C.maximum(w)],766,443,20,u.GOLD)
		u.txt("每次修复 40，耗时 4 小时。城池失守将停工。",766,481,16,u.DIM)
		var title="完工于 "+w.date_text(c.due-s.tick) if c.due else ("修复城门    ·    12 粮" if c.damage else "城门完好")
		u.btn(Rect2(766,520,468,52),title,action.bind(u,0),2,own and not c.due and c.damage>0 and s.grain[at]>=C.COST)
		if c.due and threats:
			u.txt("赶得上首战" if c.due<=s.tick+threats[0].eta else "来不及修完，尽快调援",766,602,17,u.GOLD)
	else:
		u.txt("守将    "+u.stationed_names(at,3),766,443,17,u.PAPER)
		u.btn(Rect2(766,520,468,52),"查看粮道",action.bind(u,5),0,own)
	u.rule(195,662,1044)
	u.txt("战局已暂停，返回地图后按空格继续。",200,698,17,u.DIM)
	for i in 3:
		u.btn(Rect2(199+i*353,731,329,55),["继续进军","查看军情","回城驻防"][i],action.bind(u,i+2),1 if not i else 0,own and (i>0 or (w.officers(at).size()>0 and w.capacity(at)>0)))

static func mission(s):
	var c=s.campaign
	var f=s.player
	if s.outcome:return "全境已定" if s.outcome==1 else "战役结束"
	if s.ambition:
		var start=s.realms[f].since
		return ("称霸  ·  三十二地含四镇 %.1f / 24 时" if s.scenario==War.Region.Realm.ID else "称霸  ·  十二地含两都 %.1f / 24 时")%((s.tick-start)/10. if start>=0 else 0.)
	if not c.orders[f]:return "初令  ·  调动一支部队"
	if not c.wins[f]:return "首战  ·  赢得一场战斗"
	if c.peak[f]<ceili(s.owners.size()*.5):return "立足  ·  控制 %d 处据点"%ceili(s.owners.size()*.5)
	return "统一  ·  占领全境并肃清在途敌军"

func drill(u):
	var w=u.war
	var s=w.s
	var base=w.scenario.home[s.player]
	if s.owners[base]==s.player and w.recruit(base,s.player):
		u.notice(w.SITES[base][0]+"征兵完成，可试拟首令")

func guide_order(u):
	var side=u.war.s.player
	u.panel=""
	u.choose(u.war.scenario.home[side])
	u.prepare(u.war.scenario.first[side])

func objectives(u):
	var s=u.war.s
	var c=s.campaign
	var f=s.player
	if s.operations:
		var op=s.operations
		var rules=War.Operations
		u.label(War.LORD[f]+"军    /    "+rules.TITLES[op.chapter],202,242,28,u.PAPER)
		u.txt("战役目标    连续守住%s一日    %.1f / 24 时"%[rules.names(u.war,rules.goals(s,f)),op.hold[f]/10.],202,298,21,u.GOLD)
		for i in 3:
			u.txt("达成" if op.stage[f]>i else "第 %d 策"%(i+1),202,374+i*67,18,u.JADE if op.stage[f]>i else u.GOLD)
			u.txt(rules.AIMS[f][i]+"     ·     "+rules.names(u.war,rules.STAGES[f][i]),313,374+i*67,18,u.PAPER)
		u.rule(199,566,1040)
		u.txt("战役结束后，方略与统一进度仍可继续。",202,621,18,u.DIM)
		u.btn(Rect2(202,722,340,54),"前往军议",u.operations.open.bind(u),2)
		u.btn(Rect2(873,722,358,54),"返回战局",u.back)
		return
	var titles=War.Region.Realm.PLANS if u.war.wide else C.NAMES
	u.label(War.LORD[f]+"军    /    "+titles[f],202,242,28,u.PAPER)
	u.txt("当前目标    "+mission(s),202,298,21,u.GOLD)
	var steps=["点己方据点，选「出征」后点目的地。也可先点驻将头像，再选「率军出征」。",
		"按 A 调阵、换位和预演，空格开战。Q 突击、W 坚守、E 齐射，T 将技，I 自主。",
		"按 J 查看来敌和增援时间。按 L 调运粮草，在 K 整备页安排休整和当阳修门。",
		("控制 32 地，含成都、建业、宛城、江陵、下邳、许昌任四镇，守满一日。" if u.war.wide else "控制 12 地，含江陵、襄阳、宛城任两地，守满一日。") if s.ambition else "占领全境或令其他势力臣服。按 I 开发城池，R 招揽人才，远征前确保后方有人驻守。"]
	var done=[c.orders[f]>0,c.wins[f]>0,c.peak[f]>=ceili(s.owners.size()*.5),s.outcome==1]
	for i in 4:
		var y=358+69*i
		u.txt("达成" if done[i] else "第 %d 步"%(i+1),202,y,18,u.JADE if done[i] else u.GOLD)
		u.txt(steps[i],313,y,18,u.PAPER)
	u.rule(199,612,1040)
	var base=u.war.scenario.home[f]
	if c.get("guided",false) and not c.battles[f] and c.tutorial:
		if not c.get("mustered",false) and s.owners[base]==f and not u.war.recruit_reason(base):
			var terms=u.war.levy(base)
			u.btn(Rect2(202,632,385,52),"%s征兵 %d   钱 %d  粮 %d"%[War.SITES[base][0],terms[0],terms[1],terms[2]],drill.bind(u),2)
			u.txt("先补充驻军，消耗人口与民心。也可以直接试拟首令。",612,659,17,u.GOLD)
		else:
			u.txt("军令已发，返回战局继续行军。遇敌时点开战，选一路下令。" if c.orders[f] else "兵力已备。点试拟首令，核对兵粮后出征，留兵防守本城。",203,660,19,u.JADE)
	else:u.txt("开局建议    "+u.guide(f)+"。   空格控制时间，右键返回，点军帐保存。",203,660,18,u.GOLD)
	u.btn(Rect2(202,722,340,54),"关闭地图引导" if c.tutorial else "打开地图引导",func():c.tutorial=not c.tutorial)
	if not c.orders[f] and not s.outcome and s.owners[u.war.scenario.home[f]]==f and u.war.officers(u.war.scenario.home[f]) and u.war.capacity(u.war.scenario.home[f])>0:
		u.btn(Rect2(555,722,305,54),"试拟首令  ·  "+War.SITES[u.war.scenario.first[f]][0],guide_order.bind(u),1)
	u.btn(Rect2(873,722,358,54),"返回战局",u.back,2)

func history(u):
	var s=u.war.s
	var c=s.campaign
	u.label(u.theatre()+"战况    /    "+C.MODES[c.level],201,237,25,u.PAPER)
	for side in s.realms.size():
		if s.realms.size()>3:
			u.txt("%s军    %d 地    出战 %d    胜 %d    损失 %d"%[War.LORD[side],s.owners.count(side),c.battles[side],c.wins[side],c.losses[side]],203+side/3*525,285+38*(side%3),17,u.GOLD if side==s.player else u.DIM)
			continue
		u.txt("%s军    据点 %d    峰值 %d    出战 %d    胜 %d    攻克 %d    战损 %d    伤愈 %d"%[War.LORD[side],s.owners.count(side),c.peak[side],c.battles[side],c.wins[side],c.captures[side],c.losses[side],c.healed[side]],203,285+38*(side%3),18,u.GOLD if side==s.player else u.DIM)
	u.rule(198,393,1041)
	u.label("最近五十场    /    交战前后兵力",202,435,21,u.GOLD)
	var pages=maxi(1,ceili(c.history.size()/6.0))
	if not c.history:u.txt("尚无交战记录",202,517,18,u.DIM)
	for i in mini(6,c.history.size()-page*6):
		u.txt(c.history[page*6+i],203,485+40*i,18,u.PAPER)
	u.btn(Rect2(199,731,190,48),"上一页",func():page-=1,0,page>0)
	u.txt("%d / %d"%[page+1,pages],720,753,19,u.DIM,1)
	u.btn(Rect2(1053,731,190,48),"下一页",func():page+=1,0,page+1<pages)
