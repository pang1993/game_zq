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
var confirm_term=-1
var guard=false
var quotes=[]
var buying=false

func open(u,side=-1):
	var s=u.war.s
	if side<0:side=D.inbox(s)
	if side<0 or side==s.player:
		for k in range(1,s.realms.size()):
			side=(s.player+k)%s.realms.size()
			if side in s.owners:break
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
	confirm_term=-1
	quotes=[]
	guard=false
	buying=false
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
	if w.s.realms[b].lord==a:return "臣属"
	if w.s.realms[a].lord==b:return "宗主"
	if a not in w.s.owners or b not in w.s.owners:return "失地"
	return D.NAMES[p.kind]+("  ·  余 %.1f 时"%((p.until-w.s.tick)/10.) if p.kind else "")

# Keep pact deadlines visible without covering a selectable map marker.
func ribbons(u):
	var s=u.war.s
	var row=0
	for i in s.realms.size():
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
	for i in s.realms.size():
		if i==a:continue
		var y=251+ids.size()*88
		ids.append(i)
		var r=Rect2(124,y,338,80)
		var chosen=i==other
		u.box(r,Color("2d4841") if chosen else u.PANEL,u.GOLD if chosen else u.EDGE,2 if chosen else 1)
		u.box(Rect2(139,y+15,50,50),w.COLOR[i],u.GOLD)
		u.label(w.SEAL[i],164,y+40,25,u.PAPER,1)
		u.label(w.LORD[i],205,y+23,21,u.PAPER)
		u.txt("往来 %+d"%D.pair(s,a,i).trust,440,y+23,16,u.GOLD,2)
		u.txt("来使候见" if D.pair(s,a,i).sender==i else state(w,a,i),205,y+56,16,u.JADE if D.status(s,a,i) else u.GOLD)
		u.txt("%d 地"%s.owners.count(i),440,y+56,16,u.DIM,2)
		u.bind_hit(r,select.bind(i))
	u.txt("%s军   军力 %d   信义 %+d"%[w.LORD[other],D.power(w,other),s.diplomacy.honor[other]],125,707,17,u.GOLD)
	u.btn(Rect2(124,742,338,48),"天下形势   ›",u.world_board.open.bind(u),2)
	u.line(490,204,490,788,u.EDGE)
	for k in 3:
		u.btn(Rect2(520+k*186,202,174,47),["议和与结盟","盟军协作","外交纪事"][k],change.bind(k),2 if tab==k else 0,true,"",18)
	u.btn(Rect2(1080,202,107,47),"条约",change.bind(3),2 if tab==3 else 0)
	u.btn(Rect2(1198,202,107,47),"商路",change.bind(4),2 if tab==4 else 0)
	if not s.diplomacy.enabled:
		u.label("本局沿用无外交规则",530,330,28,u.PAPER)
		u.txt("新开战役时可在选势力页开启外交，已有进度保留原规则。",530,395,19,u.DIM)
		return
	if tab==0:negotiate(u,w,a,p)
	elif tab==1:cooperate(u,w,a,p)
	elif tab==2:history(u,s.diplomacy.history)
	elif tab==3:contracts(u,w,a,p)
	else:trade(u,w,a,p)
	u.rule(521,731,786)
	var note=feedback if feedback else ("守约到期，双方信义各增 4，间隔一日可再缔约。" if tab==0 else "可在条约中另议借道与共同防御。盟约到期或收粮地易主，援粮撤回。")
	if tab in [0,1]:u.txt(note,528,769,17,u.GOLD if feedback else u.DIM)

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
		u.txt("可与多方结盟，在条约页商议共同防御或借道。",545,435,18,u.DIM)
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

func conclude(w,k,at):
	if (k>=D.Terms.MONEY or (k==D.Terms.TRADE and D.pair(w.s,w.s.player,other).trade)) and confirm_term!=k:
		confirm_term=k
		feedback="请再次确认    "+("禁运后在途货物损失，买方货款退回" if k==D.Terms.TRADE else D.Terms.INFO[k])
		return
	confirm_term=-1
	feedback=w.s.diplomacy.history[0] if D.Terms.act(w,w.s.player,other,k,at) else "局势变化，交涉失败。"

func shift(n):
	route+=n
	confirm_term=-1
	feedback=""

func contracts(u,w,a,p):
	var sites=D.Terms.border(w,a,other)
	var i=sites[posmod(route,sites.size())] if sites else -1
	u.label(w.LORD[other]+"    /    "+state(w,a,other),525,291,22,u.PAPER)
	u.txt("我方军力 %d    对方 %d"%[D.power(w,a),D.power(w,other)],1304,290,17,u.GOLD,2)
	for k in D.Terms.NAMES.size():
		var x=524+(k%3)*264
		var y=329+(k/3)*92
		var why=D.Terms.reason(w,a,other,k,i)
		var title=D.Terms.NAMES[k]
		if k<3 and [p.trade,p.access,p.defend][k]:title="停止"+title if k else "实行禁运"
		if k==confirm_term:title="确认"+title
		u.btn(Rect2(x,y,248,46),title,conclude.bind(w,k,i),1 if k==confirm_term else 2,not why,why,18)
		var msg=["双方可贩运特产","仅可穿行，不能驻军","邻军自动调 30 兵 10 粮","30 钱  ·  往来 −12","40 粮  ·  往来 −12","割让下方据点及守军","每日纳贡，自动续盟","接收领地、驻军和将领","解除保护，停战一日"][k]
		u.txt(why if why else msg,x+124,y+65,15,u.DIM if why else u.GOLD,1)
	u.rule(525,609,778)
	u.txt("割地选择",526,660,18,u.GOLD)
	if i>=0:
		u.btn(Rect2(641,638,48,45),"‹",shift.bind(-1))
		u.txt(w.SITES[i][0]+"    /    驻军 %d"%w.s.men[i],847,660,18,u.PAPER,1)
		u.btn(Rect2(1003,638,48,45),"›",shift.bind(1))
		u.txt("驻将撤回，工程中止",1299,660,16,u.DIM,2)
	else:u.txt("没有可交割边地",662,660,18,u.DIM)
	u.txt(feedback if feedback else "索取钱粮、交割领地和变更臣属需要再次确认。",527,768,17,u.GOLD)

func switch_trade(buy):
	buying=buy
	route=0
	guard=false
	feedback=""
	quotes=[]

func launch(w,q):
	if w.Commerce.send(w,q.from,q.to,guard):
		feedback=w.s.diplomacy.history[0]
		quotes=[]
		route=0
	else:feedback="发运失败，请检查库存、护卫与运费。"

func trade(u,w,a,p):
	if not p.trade:
		u.label("尚未开放商路",524,325,25,u.PAPER)
		u.txt("先在议和页停战，再到条约页签订通商协定。",524,390,19,u.GOLD)
		u.btn(Rect2(525,455,235,54),"查看条约",change.bind(3),2)
		return
	if not quotes:quotes=w.Commerce.options(w,other,a) if buying else w.Commerce.options(w,a,other)
	u.btn(Rect2(524,279,165,46),"出售特产",switch_trade.bind(false),0 if buying else 2)
	u.btn(Rect2(703,279,165,46),"购入特产",switch_trade.bind(true),2 if buying else 0)
	u.btn(Rect2(1071,279,230,46),"在途商队",show_carts.bind(u))
	if not quotes:
		u.txt("两国之间没有可达的商路。",526,399,20,u.DIM)
		return
	route=posmod(route,quotes.size())
	var q=quotes[route]
	u.btn(Rect2(524,356,54,46),"‹",shift.bind(-1))
	u.btn(Rect2(1246,356,54,46),"›",shift.bind(1))
	u.label("%s   →   %s      %s    %d / %d"%[w.SITES[q.from][0],w.SITES[q.to][0],w.Province.SPECIAL[q.from],route+1,quotes.size()],913,380,22,u.PAPER,1)
	var path=w.Operations.names(w,q.path)
	u.txt(path.left(39),914,436,17,u.GOLD,1)
	u.box(Rect2(524,468,776,118),u.PANEL,u.EDGE)
	u.txt("%s    %.1f 时    货价 %d 钱    运费 %d 钱 2 粮    税 %d 钱"%[w.routes.mode(q.path),q.ticks/10.,q.price,q.cost,q.tariff],545,501,18)
	u.txt("卖方净收 %d 钱    买方净付 %d 钱    库存 %d → %d 批"%[q.net,q.price-q.tariff,w.s.province[q.from].bins[0],w.s.province[q.to].bins[0]],545,550,18,u.GOLD)
	var why=q.why
	if guard and w.s.men[q.from]<60:why="出发地至少需 60 兵"
	if not buying:u.btn(Rect2(524,608,233,49),"护卫 30 兵    "+("开" if guard else "关"),func():guard=not guard,2 if guard else 0)
	u.btn(Rect2(1044,608,257,49),"预付货款并购入" if buying else "发运一批",launch.bind(w,q),1,not why,why)
	u.txt(why if why else "买方预付，抵达后收税。途中封锁、易主或禁运则退货款，卖家损失货物。",525,692,17,u.GOLD if why else u.DIM)
	u.txt(feedback if feedback else "货价随库存、在途数量和市场变化。每地每日限发一批，护卫结算后归营。",525,768,17,u.GOLD)

func show_carts(u):
	u.world_board.open(u)
	u.world_board.change(2)
