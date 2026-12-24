extends RefCounted

const Port=preload("res://jingzhou/harbour.gd")
const C=preload("res://canvas.gd")

static func launch(ui,kind):
	var w=ui.war
	var first_id=w.s.serial+1
	if Port.send(w,w.s.player,kind):
		ui.panel=""
		ui.follow(first_id)
		ui.paused=false

static func draw(ui,w):
	var offer=Port.options(w,w.s.player)
	ui.label("枝江港接援",662,213,26,C.PAPER)
	ui.btn(Rect2(978,191,159,42),"暂不增援",ui.back,0,true,"",17)
	ui.btn(Rect2(1150,191,164,42),"自选援军",func():ui.port_plans=false,0,true,"",17)
	if not offer:
		ui.txt("当前无来袭敌军",662,306,20,C.DIM)
		return
	var o=offer.first.order
	var enemy=w.attack(o.hero,o.men)
	ui.txt("%s率 %d 人来袭，战力 %d   ·   %.1f 小时后抵达"%[w.HERO[o.hero].name,o.men,enemy,offer.first.eta/10.],662,264,19,ui.DANGER)
	ui.txt("维持现有军令    首战 %d 人    防守 %d    %s"%[offer.base.men,offer.base.power,"预计守住" if offer.base.holds else "预计失守"],662,301,17,C.JADE if offer.base.holds else C.GOLD)
	for k in offer.plans.size():
		var p=offer.plans[k]
		var top=327+136*k
		ui.box(Rect2(662,top,652,124),C.DEEP,C.EDGE)
		ui.label(Port.NAMES[k],680,top+25,20,C.PAPER)
		if p.has("reason"):
			ui.txt(p.reason,681,top+77,17,C.DIM)
			continue
		var r=p.result
		ui.txt("首战 %d 人   防守 %d   %s"%[r.men,r.power,"预计守住" if r.holds else "预计失守"],822,top+26,17,C.JADE if r.holds else ui.DANGER)
		ui.btn(Rect2(1174,top+38,123,48),"发令",launch.bind(ui,k),2 if r.holds else 0,true,"",17)
		var y=top+62
		for col in p.columns:
			var base=w.SITES[col.at][0]
			var lead=w.HERO[col.hero].name if col.hero>=0 else "护卫"
			ui.txt("%s  %s %d 人   耗 %d 粮   %.1f 小时到   留 %d 人"%[base,lead,col.men,col.cost,col.eta/10.,w.s.men[col.at]-col.men],681,y,16,C.PAPER)
			y+=32
		if k==Port.FREIGHT:
			ui.txt("另发 40 粮，运费 %d 钱。港口失守则携粮返航。"%p.columns[0].fee,681,y,16,C.GOLD)
		elif k==Port.FLEET:
			ui.txt("港外接应直达援船，按普通航时的 65% 计算。",681,y,16,C.GOLD)
	ui.txt("按战力预估，计入先到援军和午夜口粮。途中交战和布阵会改变战果。",662,768,16,C.DIM)
