extends RefCounted

const C=preload("res://canvas.gd")
const Book=preload("res://jingzhou/careers.gd")
const ROWS=6
var h=-1
var page=0
var captive=false
var detail=""
var offset=0
var message=""

func roster(w,prison):
	var list=[]
	for id in w.count_heroes:
		var include=Book.held_by(w,id,w.s.player) if prison else w.s.factions[id]==w.s.player
		if include and w.s.station[id]>=Book.CAPTIVE:
			list.append(id)
	return list

func select(id):
	h=id
	message=""
	show_detail("")

func show_detail(view):
	detail=view
	offset=0

func tab(w,prison,id=-1):
	captive=prison
	var list=roster(w,captive)
	select(id if id in list else (list[0] if list else -1))
	page=maxi(0,list.find(h)/ROWS)

func open(ui,id=-1):
	ui.panel="ledger"
	ui.pins=true
	tab(ui.war,id<0 and not roster(ui.war,true).is_empty(),id)

func back(ui):
	if detail:show_detail("")
	else:ui.panel=""

func station(w,id):
	var at=w.s.station[id]
	if at==Book.CAPTIVE:return "囚于"+w.SITES[w.s.careers[id].jail][0]
	if at<0:return "行军中" if at==-1 else "流离"
	return w.SITES[at][0]+("太守" if w.governor(at)==id else "驻将")

func act(w,what,k=0):
	if h<0:return
	var ok=false
	var side=w.s.player
	var name=w.HERO[h].name
	match what:
		"赏赐":ok=Book.reward(w,h,side)
		"晋任":ok=Book.promote(w,h,side)
		"研习":ok=Book.train(w,h,k,side)
		"换防":ok=Book.rotate(w,h,k,side)
		"招降","释放":
			ok=Book.dispose(w,h,side,what=="招降")
			if ok:tab(w,what=="释放",h)
	message=(name+" · "+what+"完成") if ok else "当前无法执行该命令"
	show_detail("")

func draw(u):
	var w=u.war
	u.curtain(Rect2(82,52,1276,796))
	u.label("武 将 册",126,111,34)
	for k in 2:
		var text=["本军","俘虏营"][k]+"   "+str(roster(w,k==1).size())
		u.btn(Rect2(361+168*k,88,154,47),text,tab.bind(w,k==1),2 if k==int(captive) else 0)
	if w.wide and not captive and h>=0:u.btn(Rect2(918,88,186,47),"名将 · 官爵",u.royal.open.bind(u,h),2)
	if captive or h<0:u.txt(w.date_text(),1113,111,18,C.DIM,2)
	u.btn(Rect2(1150,88,164,47),"返回   Esc",u.back)
	u.rule(126,157,1188)
	var list=roster(w,captive)
	if h<0:
		u.label("营中暂无俘将" if captive else "暂无武将",720,442,28,C.PAPER,1)
		if message:u.txt(message,720,495,19,C.JADE,1)
		return
	for k in mini(ROWS,list.size()-page*ROWS):
		var id=list[page*ROWS+k]
		var c=w.s.careers[id]
		var y=185+92*k
		var rect=Rect2(126,y,318,84)
		u.box(rect,Color("304b40") if id==h else (C.PANEL if rect.has_point(u.pointer) else C.DEEP),C.GOLD if id==h else Color(C.EDGE,.5))
		u.bind_hit(rect,select.bind(id))
		u.portrait(w.HERO[id].portrait,136,y+9,66)
		u.label(w.HERO[id].name,218,y+26,21,C.PAPER)
		u.txt(station(w,id),218,y+59,16,C.DIM)
		var hint="忠 %d"%c.loyalty if captive else "%d 级"%Book.level(c)
		if not captive:
			if w.s.station[id]==Book.CAPTIVE:hint="被俘"
			elif c.wound:hint="负伤"
			elif Book.points(c):hint="可研习"
			elif c.rank<3 and c.merit>=Book.MERIT[c.rank+1]:hint="可晋任"
		u.txt(hint,426,y+27,16,u.DANGER if c.wound else C.JADE,2)
	var last=(list.size()-1)/ROWS
	u.btn(Rect2(126,757,94,44),"上页",func():page-=1;select(list[page*ROWS]),0,page>0)
	u.txt("%d / %d"%[page+1,last+1],285,779,18,C.DIM,1)
	u.btn(Rect2(350,757,94,44),"下页",func():page+=1;select(list[page*ROWS]),0,page<last)
	u.line(476,185,476,800)
	profile(u)
	u.rule(509,423,805)
	if detail=="军资":equipment(u)
	elif detail in ["流放","处决"]:confirm_sentence(u)
	elif detail:records(u)
	elif captive:prison(u)
	else:training(u)

func profile(u):
	var w=u.war
	var c=w.s.careers[h]
	var hero=w.HERO[h]
	u.portrait(hero.portrait,510,187,208)
	u.label(hero.name,750,212,35,C.PAPER)
	u.txt(w.LORD[w.s.factions[h]]+"军   /   "+Book.RANKS[c.rank]+"   /   "+station(w,h),885,215,18,C.GOLD)
	u.txt("等级  %d"%Book.level(c),750,269,19,C.PAPER)
	u.box(Rect2(850,265,255,8),C.PANEL)
	u.box(Rect2(850,265,255*(1. if Book.level(c)==10 else c.xp%100/100.),8),C.JADE)
	u.txt("满级" if Book.level(c)==10 else "经验  %d / 100"%(c.xp%100),1314,269,17,C.DIM,2)
	for k in 3:
		var x=750+196*k
		u.txt(["武力","守备","内政"][k],x,323,18,C.DIM)
		u.label(Book.stat(w,h,["force","guard","politics"][k]),x+60,323,28,C.PAPER)
	u.txt("战功  %d      参战  %d      胜  %d"%[c.merit,c.battles,c.wins],750,378,18,C.JADE)
	if not captive:u.btn(Rect2(890,89,130,45),"装备与离间",show_detail.bind("军资"),2 if detail=="军资" else 0,true,"",17)
	if w.s.story:u.btn(Rect2(724,89,153,45),"人物关系",u.annals.open.bind(u,1,h),2)
	u.btn(Rect2(1149,355,165,45),"返回详情" if detail else "个人履历",show_detail.bind("" if detail else "history"),0)

func training(u):
	var w=u.war
	var s=w.s
	var c=s.careers[h]
	var here=Book.local(w,h,s.player)
	var skill=w.Battle.SKILLS[h]
	var kind=Book.TALENT[h]
	var status="负伤  %.1f 时后恢复"%((c.wound-s.tick)/10.) if c.wound else "健康"
	u.txt("%s   ·   %s     %s"%[w.HERO[h].trait,Book.PASSIVES[kind],Book.PERKS[kind]],510,463,17,C.GOLD)
	u.txt("擅长"+w.Battle.TROOPS[Book.APT[h]]+"   编队战力 +4%",1314,463,17,C.JADE,2)
	u.txt(skill[0]+"    "+skill[1]+"    /    冷却 %d 秒"%skill[2],510,505,17,C.PAPER)
	u.box(Rect2(509,539,805,76),C.DEEP)
	u.txt("研习点   %d"%Book.points(c),529,577,19,C.GOLD)
	for k in 3:
		u.btn(Rect2(685+208*k,552,193,50),Book.PATHS[k]+" +3   ·   %d 次"%c.study[k],act.bind(w,"研习",k),2,here and Book.points(c)>0,"",17)
	var next=c.rank+1
	var rank="最高官职" if next>=Book.RANKS.size() else "%s需 %d 战功"%[Book.RANKS[next],Book.MERIT[next]]
	u.txt("领兵 %d    /    %s"%[Book.limit(w,h),rank],510,654,17,C.PAPER)
	u.txt("忠诚 %d    疲劳 %d    %s"%[c.loyalty,s.campaign.fatigue[h],status],1314,654,17,u.DANGER if c.wound or c.loyalty<60 else C.PAPER,2)
	var award=here and c.loyalty<100 and c.rewarded!=s.tick/w.DAY and s.money[s.station[h]]>=20
	u.btn(Rect2(510,695,255,55),"晋任"+("  "+Book.RANKS[next] if next<4 else ""),act.bind(w,"晋任"),1,here and next<4 and c.merit>=Book.MERIT[next])
	u.btn(Rect2(783,695,255,55),"今日已赏" if c.rewarded==s.tick/w.DAY else "赏赐  20 钱   忠 +12",act.bind(w,"赏赐"),0,award)
	var partners=Book.partners(w,h,s.player)
	u.btn(Rect2(1057,695,257,55),"两地换防",show_detail.bind("rotate"),2,not partners.is_empty())
	var hint="换防时两将轻装赴任，不调动驻军。"
	if not partners:hint="太守须先卸任才可换防" if here and w.governor(s.station[h])==h else "换防需两地有可互通的驻将"
	if Book.points(c)>0:hint="每点研习可使武力、守备或内政其中一项提高 3。"
	if c.jail>=0:hint="夺回%s可解救此将。敌方可在忠诚降至 %d 后招降。"%[w.SITES[c.jail][0],w.Story.threshold(w,h,w.s.owners[c.jail])]
	elif not here:hint="武将回到己方据点后方可下令"
	elif c.loyalty<60:hint="忠诚不足 60，战力降低一成"
	elif c.wound:hint="负伤降低 15% 战力，驻营休整可提前痊愈"
	u.txt(message if message else hint,510,790,17,C.JADE if message else C.DIM)
	if here:u.txt("驻地府钱  %d"%s.money[s.station[h]],1314,790,17,C.GOLD,2)

func prison(u):
	var w=u.war
	var c=w.s.careers[h]
	var money=w.s.money[c.jail]
	u.label("忠诚  %d"%c.loyalty,510,478,25)
	u.txt("羁押地  "+w.SITES[c.jail][0]+"    府钱  %d"%money,1314,478,19,C.PAPER,2)
	var limit=w.Story.threshold(w,h,w.s.player)
	u.txt("每满一日忠诚下降 12，降至 %d 或以下可招降。"%limit,510,543,19,C.PAPER)
	u.txt("招降后在当地归队，保留成长与战功，忠诚为 55，从部曲将起任。",510,586,18,C.DIM)
	u.txt("再过 %.1f 小时自动释放。羁押地失守也会放归。"%((c.held+4*w.DAY-w.s.tick)/10.),510,637,18,C.GOLD)
	u.btn(Rect2(510,695,280,55),"招降    40 钱",act.bind(w,"招降"),1,c.loyalty<=limit and money>=40)
	u.btn(Rect2(806,695,203,55),"释放归还原军",act.bind(w,"释放"))
	if w.s.story:
		u.btn(Rect2(1025,695,136,55),"流放",show_detail.bind("流放"))
		u.btn(Rect2(1178,695,136,55),"处决",show_detail.bind("处决"),1)
	u.txt(message if message else "归降后可在本军将册中晋任、赏赐。",510,790,17,C.JADE)

func sentence(w):
	var name=w.HERO[h].name
	var what=detail
	if w.Story.sentence(w,h,what=="处决"):
		tab(w,true)
		message=name+"已被"+what

func confirm_sentence(u):
	var w=u.war
	var death=detail=="处决"
	u.label("确认"+detail+w.HERO[h].name+"？",510,493,27,u.PAPER)
	u.txt("本局永久失去此将。亲友的忠诚与仇怨也会变化。" if death else "离开战区两日，之后可能投奔其他势力。",510,557,18,u.GOLD)
	if w.s.diplomacy.enabled:u.txt("信义 −18，双方往来 −30" if death else "信义 −3，双方往来 −6",510,609,18,u.DANGER)
	u.btn(Rect2(510,695,380,55),"取消   Esc",show_detail.bind(""),2)
	u.btn(Rect2(908,695,406,55),"确认"+detail,sentence.bind(w),1)

func records(u):
	var w=u.war
	var history=detail=="history"
	var list=w.s.careers[h].history if history else Book.partners(w,h,w.s.player)
	var rows=6 if history else 4
	u.label("近期履历" if history else "选择换防武将",510,464,22)
	if not history:u.txt("双方轻装赴任，各增 10 疲劳，原地休整取消。",1314,464,17,C.DIM,2)
	if not list:u.txt("尚无记录",510,529,18,C.DIM)
	for k in mini(rows,list.size()-offset):
		var item=list[offset+k]
		if history:
			u.txt(item,510,513+41*k,17,C.PAPER)
		else:
			var path=w.routes.find(w.s.station[h],w.s.station[item],w.s.owners)
			var text="%s    %s    疲劳 %d    ·    去程 %.1f 小时    确认换防"%[w.HERO[item].name,station(w,item),w.s.campaign.fatigue[item],w.routes.travel(path)/10.]
			u.btn(Rect2(510,502+60*k,804,50),text,act.bind(w,"换防",item),0)
	u.btn(Rect2(510,757,126,44),"上一页",func():offset-=rows,0,offset>0)
	u.btn(Rect2(1188,757,126,44),"下一页",func():offset+=rows,0,offset+rows<list.size())

func outfit(w,j):
	if w.House.equip(w,h,j):
		message=w.HERO[h].name+"已"+("装备" if w.House.equipped(w.s,h,j) else "卸下")+w.House.ITEMS[j][0]

func sow(w,k):
	if w.House.intrigue(w,h,k):
		message=w.HERO[k].name+("已来投" if w.s.factions[k]==w.s.player else "忠诚降至 %d"%w.s.careers[k].loyalty)
		offset=0

func equipment(u):
	var w=u.war
	var s=w.s
	var here=Book.local(w,h,s.player)
	var money=s.money[s.station[h]] if here else 0
	u.txt("兵器、坐骑、宝物各选一件。购入后可免费换装。",510,455,17,C.PAPER)
	u.txt("驻地府钱 %d"%money if here else "须回营置办",1310,455,17,C.GOLD,2)
	for j in 6:
		var item=w.House.ITEMS[j]
		var r=Rect2(510+(j%2)*404,480+j/2*66,395,58)
		var active=w.House.equipped(s,h,j)
		var cost=w.House.price(s,h,j)
		var hint="卸下" if active else ("%d 钱"%cost if cost else "装备")
		u.btn(Rect2(r.position,Vector2(157,55)),item[0]+"  "+hint,outfit.bind(w,j),2 if active else 0,here and cost<=money,"",16)
		u.txt(item[1],r.position.x+168,r.position.y+27,15,C.JADE if active else C.DIM)
	u.rule(510,681,802)
	var targets=w.House.targets(w,h)
	if targets:
		offset=offset%targets.size()
		var k=targets[offset]
		var c=s.careers[k]
		u.txt("%s · %s   忠 %d   离间 −%d"%[w.SITES[s.station[k]][0],w.HERO[k].name,c.loyalty,w.House.damage(w,h,k)],510,728,17,C.PAPER)
		u.btn(Rect2(927,704,132,47),"换目标",func():offset+=1,0,targets.size()>1)
		var ready=s.house.spy.get(k,-1)!=s.tick/w.DAY
		u.btn(Rect2(1071,704,240,47),"离间    25 钱" if ready else "今日已行计",sow.bind(w,k),1,ready and money>=25)
	else:u.txt("请选邻接敌境的驻将。战役中须先侦察邻城，君主和太守不受离间。",510,728,17,C.DIM)
	u.txt(message if message else "每名目标每日一次，忠诚低于 35 即来投。内政、野心与交情影响离间效果。",510,790,17,C.GOLD)
