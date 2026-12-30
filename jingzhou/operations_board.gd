extends RefCounted

const O=preload("res://jingzhou/operations.gd")
const POINTS=preload("res://jingzhou/front_board.gd").NORTH
const STORY=[
	["汉水两岸，一渡定南北。","从襄阳强渡，或自上庸夺武当港，","再从两岸合围樊城，提防新野援军。"],
	["钟祥扼水路，舟师先行。","从沙洋出船护航，牵制钟祥守军，","也可从荆门经宜城绕击渡口。"],
	["两军压境，江陵粮少。","刘军据当阳，曹军入荆门。可先","与一方议和，从枝江港运粮北上。"]]
var chapter=0
var lord=0
var at=13
var kind=0
var page=0
var review=false
var journal=false
var message=""

func select(j):
	chapter=j
	lord=O.LEADS[j]

func open(u):
	u.pins=true
	u.paused=true
	u.dragging=0
	u.hits.clear()
	review=false
	journal=false
	page=0
	message=""
	if u.panel=="lords":
		u.panel="chapters"
		select(0)
	else:
		u.panel="operations"
		var s=u.war.s
		var goals=O.goals(s,s.player)
		pick(u.war,u.chosen_site if u.opened else goals[1])

func begin(u):
	u.switch_region(u.Scenarios.NORTH)
	u.war=u.War.new(u.life.routes,lord,true,true,true)
	u.war.s.campaign.level=u.command.level
	O.start(u.war,chapter)
	var i=O.goals(u.war.s,lord)[1]
	u.resume_map(i)
	u.overview.region(u,i)
	open(u)

func choose(u):
	u.curtain(Rect2(134,97,1172,706))
	u.label("荆 襄 战 役",194,164,36,u.PAPER)
	u.txt("二十二地    ·    外交、水战、群英开启",464,165,18,u.GOLD)
	u.btn(Rect2(928,139,153,48),"难度  "+u.War.Campaign.MODES[u.command.level],u.command.difficulty,0,true,"",17)
	u.btn(Rect2(1097,139,148,48),"返回  Esc",u.back)
	u.rule(191,213,1056)
	for j in 3:
		var x=191+j*357
		var r=Rect2(x,243,341,223)
		var active=chapter==j
		u.box(r,Color("204d47") if active else u.PANEL,u.GOLD if active or r.has_point(u.pointer) else u.EDGE,2)
		if active:u.gild(r,u.GOLD,24)
		u.opening.sigil(u,j,Vector2(x+28,274),u.GOLD,4)
		u.label(O.TITLES[j],x+85,291,29,u.PAPER)
		u.txt("%d 日"%O.DAYS[j],x+313,291,18,u.GOLD,2)
		u.txt(STORY[j][0],x+26,348,19,u.GOLD)
		for k in 2:u.txt(STORY[j][1+k],x+26,394+29*k,16,u.PAPER)
		u.bind_hit(r,select.bind(j))
	u.label("择主领兵",193,516,23,u.PAPER)
	u.txt(["从容    城池征兵 +10    行军粮耗 −20%    敌军每 4 时应变","标准    常规征兵与粮耗    敌军每 2 时应变","劲敌    城池征兵 −5    行军粮耗 +15%    敌军每时应变"][u.command.level],340,517,17,u.DIM)
	for f in 3:
		var x=191+357*f
		var r=Rect2(x,553,341,102)
		u.box(r,u.War.COLOR[f].darkened(.41 if lord==f else .7),u.GOLD if lord==f or r.has_point(u.pointer) else u.EDGE,2)
		var captain=u.War.HERO[[0,4,8][f]]
		u.portrait(captain.portrait,x+13,566,76)
		u.box(Rect2(x+14,620,74,21),Color(u.DEEP,.87))
		u.txt(captain.name,x+51,630,14,u.PAPER,1)
		u.label(u.War.LORD[f],x+109,584,24,u.PAPER)
		if f==O.LEADS[chapter]:u.txt("推荐",x+316,584,16,u.GOLD,2)
		u.txt(O.Council.STYLES[f],x+109,624,17,u.PAPER)
		u.bind_hit(r,func():lord=f)
	u.rule(191,682,1056)
	var objectives=O.OBJECTIVES[chapter][lord]
	var sites=u.Scenarios.SITES
	u.txt("%d 日内连续守住%s、%s一日，先达成者胜。"%[O.DAYS[chapter],sites[objectives[0]][0],sites[objectives[1]][0]],193,733,21,u.GOLD)
	u.btn(Rect2(939,702,306,62),"领 "+u.War.LORD[lord]+" 军出战",begin.bind(u),1)

func pick(w,i):
	at=i
	kind=O.TRAP if w.s.owners[i]==w.s.player else O.SCOUT
	if O.find(w,O.SCOUT,i,w.s.player):kind=O.RING
	message=""

func act(u):
	var w=u.war
	if O.issue(w,w.s.player,kind,at):
		message=w.s.operations.reports[0]
		u.field_sound.cue("horn",-19)

func locate(u,attack):
	u.back()
	u.overview.region(u,at,true)
	if attack:u.attack_site()

func shortcut(u,key):
	u.back()
	match key:
		KEY_D:u.envoys.open(u)
		KEY_W:u.admiralty.open(u)
		KEY_J:u.open_intel()
		KEY_L:u.grain_board.open(u)

func toggle():
	review=false
	journal=not journal
	page=0

func advice(w):
	var s=w.s
	var f=s.player
	for o in s.operations.orders:
		if o.enemy!=f:continue
		if o.kind==O.RING:return w.SITES[o.at][0]+"被围，派 80 人以上急援，入城即可解围。"
		if o.kind==O.CUT:return w.SITES[o.at][0]+"粮道告急，按 L 调粮，送达 30 粮以上。"
	var a=w.threats()
	if a:return w.SITES[a[0].at][0]+"将受攻，可在此设伏，或按 J 调集援军。"
	if w.Diplomacy.inbox(s)>=0:return "使者求和，按 D 答复，留意停战是否会耽误夺城。"
	if not s.operations.result and s.operations.hold[f]>0:return "两处要地已在手，留足守军，防敌反攻。"
	if s.operations.result:return "战役已结，可继续实现本军方略，争夺二十二地。"
	for i in O.goals(s,f):
		if s.owners[i]==f:continue
		var place=w.SITES[i][0]
		if not w.hostile(f,s.owners[i]):return place+"尚在盟约中，按 D 查看期限，先备兵粮。"
		if not w.known(i):return "先侦察"+place+"，查明敌情后再决定是否强攻。"
		if s.grain[i]<65:return place+"存粮不多，可断粮并在粮道截运。"
		if s.operations.chapter==1:return "按 W 部署护航或封锁水面，再从陆路接应。"
		if s.operations.chapter==2:return "按 D 与侧翼议和，集中兵力争夺"+place+"。"
		return "选取"+place+"围城，控制第二条进路，再按 X 协同出兵。"
	return "两地已定，注意粮道与防守。"

func chart(u,w):
	var s=w.s
	var goals=O.goals(s,s.player)
	var base=Vector2(93,208)
	u.box(Rect2(87,204,600,433),u.DEEP,u.EDGE)
	for j in 10:u.line(113+j*60,205,113+j*60,635,Color(u.DIM,.05))
	for j in 7:u.line(88,242+j*60,686,242+j*60,Color(u.DIM,.05))
	for i in w.count_sites:
		for j in w.routes.links[i]:
			if j<=i:continue
			var river=w.routes.afloat(i,j)
			var color=Color("487b99") if river else Color("73644c")
			u.draw_line(base+POINTS[i],base+POINTS[j],color,5 if river else 2,true)
	for i in w.count_sites:
		var p=base+POINTS[i]
		var r=Rect2(p-Vector2(34,17),Vector2(68,34))
		if i in goals:u.box(r.grow(5),Color.TRANSPARENT,u.GOLD,2)
		var dye=w.COLOR[s.owners[i]]
		u.box(r,dye.darkened(.08 if at==i else .45),u.PAPER if at==i or r.has_point(u.pointer) else dye,2)
		u.txt(w.SITES[i][0],p.x,p.y,16,u.PAPER if w.known(i) else u.DIM,1)
		if O.find(w,O.RING,i) or O.find(w,O.CUT,i):u.diamond(p.x+30,p.y-15,6,u.DANGER)
		u.bind_hit(r,pick.bind(w,i))
	u.txt("点选据点行计    ·    金框为目标    ·    红菱为围城或断粮",91,666,17,u.DIM)
	var shortcuts=[["外交",KEY_D],["水军",KEY_W],["军情",KEY_J],["粮道",KEY_L]]
	for j in 4:
		var key=shortcuts[j][1]
		u.btn(Rect2(274+j*105,703,97,39),shortcuts[j][0]+" "+OS.get_keycode_string(key),shortcut.bind(u,key),0,true,"",16)
	u.label("军师议策",91,725,22,u.GOLD)
	u.txt(advice(w),91,772,18,u.PAPER)

func detail(u,w):
	var s=w.s
	var op=s.operations
	var own=s.owners[at]==s.player
	var stage=op.stage[s.player]
	u.label("本军方略",730,221,22,u.GOLD)
	var stage_text="已成  %d / 3"%stage if stage else "首策须守满一日   %.1f / 24 时"%(op.steady[s.player]/10.)
	u.txt(stage_text,1329,221,17,u.JADE,2)
	for j in 3:
		var x=729+j*205
		u.box(Rect2(x,251,193,75),u.PANEL,u.GOLD if stage==j else u.EDGE)
		u.txt(("已成   " if j<stage else "")+O.AIMS[s.player][j],x+96,274,16,u.JADE if j<stage else u.PAPER,1)
		u.txt(O.names(w,O.STAGES[s.player][j]),x+96,304,15,u.DIM,1)
	u.label(w.SITES[at][0],731,373,27,u.PAPER)
	var info=O.Book.old_report(s,at)
	if w.known(at):info="驻军 %d    粮 %d    守备 %d"%[s.men[at],s.grain[at],w.defense(at)]
	u.txt(w.SEAL[s.owners[at]]+"军   ·   "+info,1330,375,18,u.GOLD,2)
	var statuses=[]
	for o in op.orders:
		if o.at==at and (s.player==o.side or (s.player==o.enemy and o.kind!=O.SCOUT) or (o.kind==O.TRAP and w.known(at))) and O.active(w,o):
			statuses.append("%s %.1f 时"%[O.ACTIONS[o.kind],(o.until-s.tick)/10.])
	u.txt("   ".join(statuses) if statuses else "暂无计策生效",731,421,17,u.JADE if statuses else u.DIM)
	for j in 5:
		u.btn(Rect2(731+122*j,456,112,48),O.ACTIONS[j],func():kind=j;message="",2 if j==kind else 0,true,"",18)
	u.txt(O.HINT[kind],731,543,17,u.PAPER)
	var q=O.quote(w,s.player,kind,at)
	var cost="%d 粮   ·   %d 时"%[O.PRICE[kind],O.SPAN[kind]/10]
	u.txt(cost+"    "+(q.reason if q.reason else "从"+w.SITES[q.base][0]+"执行"),731,594,17,u.GOLD)
	var condition="每次行计后须等 3 时" if kind==O.SCOUT else "执行地驻兵须保持 %d 人，失守或兵力不足即止"%O.MINIMUM[kind]
	u.txt(condition,731,627,16,u.DIM)
	u.btn(Rect2(1159,578,171,53),"施行"+O.ACTIONS[kind],act.bind(u),1,not q.reason)
	u.rule(731,659,600)
	u.txt(message if message else op.reports[0],731,696,17,u.JADE)
	u.btn(Rect2(731,740,165,54),"定位据点",locate.bind(u,false))
	u.btn(Rect2(907,740,166,54),"战区调度 X",u.fronts.open.bind(u))
	u.btn(Rect2(1085,740,245,54),"选择出发地",locate.bind(u,true),1,not own and w.hostile(s.player,s.owners[at]))

func reports(u,w):
	var s=w.s
	var op=s.operations
	for f in 3:
		var y=249+111*f
		u.box(Rect2(90,y-37,468,94),w.COLOR[f].darkened(.65),u.EDGE)
		u.label(w.LORD[f],113,y,21,u.PAPER)
		u.txt(O.names(w,O.goals(s,f)),237,y,18,u.PAPER)
		u.txt("%.1f / 24 时"%(op.hold[f]/10.),537,y,17,u.GOLD,2)
		u.txt(O.Council.STYLES[f],113,y+33,16,u.DIM)
		u.txt("方略 %d / 3"%op.stage[f],537,y+33,16,u.JADE,2)
	var end=op.ended if op.result else s.tick
	u.label("战役告捷" if op.result>0 else ("战役失利" if op.result else "战局未定"),92,604,30,u.GOLD)
	var detail_text="历时 %.1f 时    ·    用计耗粮 %d"%[(end-80)/10.,op.spent[s.player]]
	if op.result<0:detail_text+="    "+(w.LORD[op.hold.find(O.HOLD)]+"胜" if O.HOLD in op.hold else "逾期")
	u.txt(detail_text,93,653,18,u.PAPER)
	u.txt("战役结束后仍可继续实现方略，夺取全境。",93,698,17,u.DIM)
	u.btn(Rect2(91,744,460,50),"返回大地图   Esc",u.back,2)
	var last=(op.reports.size()-1)/11
	for j in mini(11,op.reports.size()-page*11):
		u.txt(op.reports[page*11+j],612,244+44*j,18,u.PAPER)
	u.btn(Rect2(617,742,128,50),"上一页",func():page-=1,0,page>0)
	u.txt("%d / %d"%[page+1,last+1],821,768,18,u.GOLD,1)
	u.btn(Rect2(900,742,128,50),"下一页",func():page+=1,0,page<last)

func draw(u):
	if u.panel=="chapters":
		choose(u)
		return
	var w=u.war
	var s=w.s
	var op=s.operations
	u.curtain(Rect2(48,54,1344,792))
	u.label(O.TITLES[op.chapter],92,116,32,u.PAPER)
	var time="余 %.1f 时"%((O.deadline(s)-s.tick)/10.) if not op.result else ("告捷" if op.result>0 else "失利")
	u.txt("守住%s    %.1f / 24 时    ·    %s"%[O.names(w,O.goals(s,s.player)),op.hold[s.player]/10.,time],306,118,20,u.GOLD)
	u.btn(Rect2(820,90,140,50),"返回军议" if review else "战役复盘",func():review=not review;journal=false;page=0,1,true,"",17)
	u.btn(Rect2(972,90,191,50),"军议行计" if journal else "三军战报",toggle,2)
	u.btn(Rect2(1180,90,150,50),"返回  S",u.back)
	u.rule(90,166,1240)
	if review:
		O.Book.draw(u,w,page)
		u.btn(Rect2(949,738,115,48),"前一报",func():page+=1,0,page+1<op.book.trend.size())
		u.btn(Rect2(1076,738,115,48),"后一报",func():page-=1,0,page>0)
		u.btn(Rect2(1203,738,115,48),"最新",func():page=0,2)
	elif journal:reports(u,w)
	else:
		chart(u,w)
		detail(u,w)
