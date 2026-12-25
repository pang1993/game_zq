extends RefCounted

const D=preload("res://jingzhou/diplomacy.gd")
var other=0
var tab=0
var route=0
var target=0
var offset=0
var request=true
var confirm=false
var feedback=""

func open(u,side=-1):
	var s=u.war.s
	if side<0:side=D.inbox(s)
	if side<0:side=(s.player+1)%3
	if side not in s.owners and 3-side-s.player in s.owners:side=3-side-s.player
	u.pins=true
	u.dragging=0
	u.panel="envoys"
	u.hits.clear()
	select(side)

func select(side):
	other=side
	change(0)

func change(index):
	tab=index
	route=0
	target=0
	offset=0
	request=true
	confirm=false
	feedback=""

func act(w,kind):
	if kind==D.BREAK and not confirm:
		confirm=true
		feedback="毁约后信义 −25，往来 −45，三日内不能再缔约。"
		return
	confirm=false
	feedback=w.s.diplomacy.history[0] if D.act(w,w.s.player,other,kind) else "条件已变，请重新选择。"

func reply(w,accept):
	feedback=w.s.diplomacy.history[0] if D.answer(w,other,accept) else "使者已离开或出使方府钱不足。"

func state(w,a,b):
	var p=D.pair(w.s,a,b)
	if a not in w.s.owners or b not in w.s.owners:return "失地"
	return D.NAMES[p.kind]+("  ·  余 %.1f 时"%((p.until-w.s.tick)/10.) if p.kind else "")

# Keep pact deadlines visible without covering a selectable map marker.
func ribbons(u):
	var s=u.war.s
	var row=0
	for i in 3:
		if not D.status(s,s.player,i):continue
		var pact=D.pair(s,s.player,i)
		var box=Rect2(25,91+row*48,274,41)
		if u.marker_rects.values().any(func(r):return r.intersects(box)):continue
		var text=u.war.LORD[i]+"    "+state(u.war,s.player,i)
		u.btn(box,text,open.bind(u,i),1 if pact.until-s.tick<=60 else 2,true,"",16)
		row+=1

func draw(u):
	var w=u.war
	var s=w.s
	var a=s.player
	var p=D.pair(s,a,other)
	var home=D.seat(w,a)
	u.curtain(Rect2(79,71,1282,758))
	u.label("诸 侯 外 交",126,127,33,u.PAPER)
	u.txt(w.date_text()+"    ·    战局暂停",351,130,17,u.DIM)
	var base=w.SITES[home][0]+"府钱  "+str(s.money[home]) if home>=0 else "暂无领地"
	u.txt("%s军    信义 %+d    /    %s"%[w.LORD[a],s.diplomacy.honor[a],base],1110,130,18,u.GOLD,2)
	u.btn(Rect2(1143,103,165,48),"返回   D",u.back,0,true,"",18)
	u.rule(122,175,1194)
	u.label("往来势力",130,218,23,u.GOLD)
	var ids=[]
	for i in 3:
		if i==a:continue
		var y=251+ids.size()*145
		ids.append(i)
		var r=Rect2(124,y,338,130)
		var chosen=i==other
		u.box(r,Color("2d4841") if chosen else u.PANEL,u.GOLD if chosen else u.EDGE,2 if chosen else 1)
		u.box(Rect2(141,y+21,55,55),w.COLOR[i],u.GOLD)
		u.label(w.SEAL[i],168,y+48,28,u.PAPER,1)
		u.label(w.LORD[i],214,y+35,24,u.PAPER)
		u.txt("往来 %+d"%D.pair(s,a,i).trust,443,y+35,16,u.GOLD,2)
		u.txt("据点 %d    信义 %+d"%[s.owners.count(i),s.diplomacy.honor[i]],214,y+67,16,u.DIM)
		u.txt("来使候见" if D.pair(s,a,i).sender==i else state(w,a,i),144,y+103,17,u.JADE if D.status(s,a,i) else u.GOLD)
		u.bind_hit(r,select.bind(i))
	u.rule(125,556,335)
	u.label("天下形势",130,599,22,u.GOLD)
	u.txt("%s、%s两军    %s"%[w.SEAL[ids[0]],w.SEAL[ids[1]],state(w,ids[0],ids[1])],130,642,17)
	u.txt("军力含驻军、行军与据点加成",130,686,16,u.DIM)
	var powers=[]
	for i in 3:powers.append(D.power(w,i))
	for i in 3:
		var y=720+29*i
		u.txt(w.SEAL[i],130,y,16)
		u.box(Rect2(160,y-6,200,12),u.PANEL)
		u.box(Rect2(160,y-6,200.*powers[i]/maxi(1,powers.max()),12),w.COLOR[i])
		u.txt(powers[i],449,y,16,u.PAPER,2)
	u.line(490,204,490,788,u.EDGE)
	for k in 3:
		u.btn(Rect2(520+k*186,202,174,47),["议和与结盟","盟军协作","外交纪事"][k],change.bind(k),2 if tab==k else 0,true,"",18)
	u.txt("与"+w.LORD[other]+"    "+D.NAMES[p.kind],1309,225,19,u.GOLD,2)
	if not s.diplomacy.enabled:
		u.label("本局沿用无外交规则",530,330,28,u.PAPER)
		u.txt("新开战役时可在选势力页开启外交，已有进度保留原规则。",530,395,19,u.DIM)
		return
	if tab==0:negotiate(u,w,a,p)
	elif tab==1:cooperate(u,w,a,p)
	else:history(u,s.diplomacy.history)
	u.rule(521,731,786)
	var note=feedback if feedback else ("守约到期，双方信义各增 4，间隔一日可再缔约。" if tab==0 else "双方不得借道，盟约到期或收粮地易主时，在途援粮撤回。")
	if tab!=2:u.txt(note,528,769,17,u.GOLD if feedback else u.DIM)

func negotiate(u,w,a,p):
	var s=w.s
	var kind=D.ALLY if p.kind else D.TRUCE
	var terms=D.proposal(w,a,other,kind)
	var gift=D.proposal(w,a,other,D.GIFT)
	u.label(state(w,a,other),526,303,28,u.PAPER)
	if p.kind:u.txt("至 "+w.date_text(p.until-s.tick),1306,304,17,u.GOLD,2)
	u.box(Rect2(523,346,783,132),u.PANEL,u.EDGE)
	if p.sender==other:
		u.label(w.LORD[other]+"遣使请停战三日",545,382,23,u.GOLD)
		u.txt("对方支付使费    ·    %.1f 时后离开"%((p.deadline-s.tick)/10.),545,432,17)
		u.btn(Rect2(985,386,143,50),"接受",reply.bind(w,true),2)
		u.btn(Rect2(1140,386,143,50),"谢绝",reply.bind(w,false))
	elif p.kind==D.ALLY:
		u.label("两军互不攻伐，可向盟军求粮或约攻。",545,386,22,u.JADE)
		u.txt("同一时间只能有一位盟友。",545,435,18,u.DIM)
	else:
		u.label("意愿 %d    ·    门槛 %d"%[terms.score,terms.need],546,385,22,u.PAPER)
		u.txt(terms.reason if terms.reason else "对方愿意接受",1284,385,18,u.GOLD if terms.reason else u.JADE,2)
		u.txt("基础 %d     往来 %+d     我方信义 %+d     第三方威胁 %+d     兵力对比 %+d"%[20-4*s.campaign.level,p.trust,s.diplomacy.honor[a],terms.threat,terms.balance],546,435,17,u.DIM)
	u.btn(Rect2(523,506,251,54),"赠礼   40 钱",act.bind(w,D.GIFT),0,not gift.reason,gift.reason)
	if p.kind!=D.ALLY:
		u.btn(Rect2(788,506,251,54),"停战三日   35 钱" if not p.kind else "结盟五日   50 钱",act.bind(w,kind),2,not terms.reason and p.sender<0,terms.reason)
	else:u.btn(Rect2(788,506,251,54),"调度盟军",change.bind(1),2)
	u.btn(Rect2(1053,506,251,54),"确认毁约" if confirm else "撕毁约定",act.bind(w,D.BREAK),1,p.kind!=D.WAR)
	u.txt("赠礼增进往来 24，每日一次。" if not gift.reason else gift.reason,525,602,18,u.GOLD)
	u.txt("停战后可结盟，往来须达 20。签约时双方撤军，停战期间禁止进攻与截粮。",525,648,17)
	u.txt("出使费用由主城支付。失去主城时改由府钱最多的据点承担。",525,693,17,u.DIM)

func grant(w,a,b,item):
	feedback=w.s.diplomacy.history[0] if D.aid(w,a,b,item.from,item.to) else "当前无法发粮。"

func coordinate(w,at):
	feedback=w.s.diplomacy.history[0] if D.coordinate(w,w.s.player,other,at) else "目标已变化。"

func direction(value):
	request=value
	route=0
	feedback=""

func cooperate(u,w,a,p):
	if p.kind!=D.ALLY:
		u.label("尚未结盟",524,319,28,u.PAPER)
		u.txt("先议和，再赠礼增进往来。结盟后可跨境送粮，并商议共同进攻的目标。",524,380,18,u.DIM)
		return
	var donor=other if request else a
	var receiver=a if request else other
	var options=D.crossings(w,donor,receiver)
	u.label("边境援粮",524,305,25,u.PAPER)
	u.btn(Rect2(970,283,155,44),"向盟军求粮",direction.bind(true),2 if request else 0,true,"",17)
	u.btn(Rect2(1136,283,165,44),"支援盟军",direction.bind(false),0 if request else 2,true,"",17)
	if options:
		route=posmod(route,options.size())
		var item=options[route]
		u.btn(Rect2(525,359,54,46),"‹",func():route-=1)
		u.btn(Rect2(915,359,54,46),"›",func():route+=1)
		u.label("%s   →   %s    %d / %d"%[w.SITES[item.from][0],w.SITES[item.to][0],route+1,options.size()],747,383,21,u.PAPER,1)
		u.btn(Rect2(1001,356,299,53),"请求 40 粮" if request else "拨出 40 粮",grant.bind(w,donor,receiver,item),2,not item.reason)
		u.txt("发粮地库存 %d    运费 %d 钱    在途 %.1f 时    %s"%[w.s.grain[item.from],item.fee,item.eta/10.,item.reason],526,452,17,u.GOLD)
	else:u.txt("双方没有相邻据点，暂时无法运粮。",526,383,18,u.DIM)
	u.rule(524,487,780)
	u.label("约攻第三方",524,532,25,u.PAPER)
	var list=D.targets(w,a,other)
	if p.due>w.s.tick:
		u.txt("已约攻%s    还剩 %.1f 时"%[w.SITES[p.objective][0],(p.due-w.s.tick)/10.],526,603,21,u.JADE)
	elif list:
		target=posmod(target,list.size())
		u.btn(Rect2(525,577,54,46),"‹",func():target-=1)
		u.btn(Rect2(915,577,54,46),"›",func():target+=1)
		u.label("%s    %d / %d"%[w.SITES[list[target]][0],target+1,list.size()],747,601,22,u.PAPER,1)
		u.btn(Rect2(1001,574,299,53),"请盟军优先进攻",coordinate.bind(w,list[target]),2)
	else:u.txt("盟军当前没有可攻击的相邻敌地。",526,599,18,u.DIM)
	u.txt("约攻有效一日。盟军会优先集结，兵力或军粮不足时会暂缓出击。",526,684,17,u.DIM)

func history(u,h):
	if not h:u.txt("尚无外交往来",526,326,20,u.DIM)
	for k in mini(8,h.size()-offset):
		u.txt(h[k+offset],526,300+52*k,18,u.PAPER if not k else u.GOLD)
	u.btn(Rect2(526,747,142,45),"上一页",func():offset-=8,0,offset>0)
	u.btn(Rect2(1161,747,142,45),"下一页",func():offset+=8,0,offset+8<h.size())
	u.txt("%d / %d"%[offset/8+1,maxi(1,ceili(h.size()/8.0))],915,769,18,u.DIM,1)
