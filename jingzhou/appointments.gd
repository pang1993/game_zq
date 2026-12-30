extends RefCounted

const C=preload("res://canvas.gd")
const War=preload("res://jingzhou/war.gd")
const People=War.People
const PAGE=6
const SKILLS={"屯田":"每日额外产粮 8","理财":"每日额外收钱 8","督造":"营建速度额外提高 20%","练兵":"每次额外征兵 10 人"}
var at=-1
var selected=-1
var page=0
var local_page=0

func reset(w,i):
	at=i
	local_page=0
	var list=w.officers(i)
	selected=w.governor(i)
	if selected<0:
		for h in list:
			if selected<0 or War.Careers.stat(w,h,"politics")>War.Careers.stat(w,selected,"politics"):
				selected=h
	page=maxi(0,list.find(selected)/PAGE)
	if selected<0 and w.candidates(i):
		selected=w.candidates(i).front()

func select(h):
	selected=h

func change_page(w,next):
	page=next
	selected=w.officers(at)[page*PAGE]

func act(w):
	if w.s.station[selected]==People.FREE:
		if w.hire(at,selected,w.s.player):
			page=w.officers(at).find(selected)/PAGE
	else:
		w.appoint(at,-1 if selected==w.governor(at) else selected,w.s.player)

func draw(ui):
	var w=ui.war
	var s=w.s
	var list=w.officers(at)
	var governor=w.governor(at)
	var free=w.candidates(at)
	ui.line(624,185,624,804,Color(C.EDGE,0.7))
	ui.label(War.SITES[at][0],120,202,28,C.PAPER)
	ui.txt("太守  "+(War.HERO[governor].name if governor>=0 else "空缺"),228,203,18,C.GOLD)
	ui.txt("府钱  %d"%s.money[at],588,203,18,C.GOLD,2)
	ui.label("本城驻将",663,203,24,C.PAPER)
	ui.txt("%d 人"%list.size(),793,204,17,C.DIM)
	if list.size()>PAGE:
		var last=(list.size()-1)/PAGE
		ui.btn(Rect2(1074,183,79,39),"上页",change_page.bind(w,page-1),0,page>0,"",16)
		ui.txt("%d / %d"%[page+1,last+1],1195,203,16,C.GOLD,1)
		ui.btn(Rect2(1238,183,80,39),"下页",change_page.bind(w,page+1),0,page<last,"",16)
	else:
		ui.txt("每城每日可任命一次",1317,203,16,C.DIM,2)
	var officers=list.slice(page*PAGE,(page+1)*PAGE)
	if not officers:
		ui.txt("城中暂无驻将，可招募在野人才或从他处调将。",990,371,18,C.DIM,1)
	for j in officers.size():
		officer_card(ui,officers[j],j,officers.size()>3,officers[j]==governor)
	ui.rule(662,525,656)
	ui.label("在野人才",663,566,24,C.PAPER)
	local_page=mini(local_page,maxi(0,(free.size()-1)/2))
	if free.size()>2:
		ui.btn(Rect2(1000,541,89,44),"前页",func():local_page-=1,0,local_page>0)
		ui.btn(Rect2(1097,541,89,44),"后页",func():local_page+=1,0,(local_page+1)*2<free.size())
	var can=w.House.undiscovered(w,at)>=0 and s.money[at]>=15 and s.house.searched.get(at,-1)!=s.tick/w.DAY
	ui.btn(Rect2(1194,541,123,44),"寻访 15 钱",search.bind(w),2,can,"每城每天一次",16)
	free=free.slice(local_page*2,local_page*2+2)
	for j in free.size():
		var h=free[j]
		var hero=War.HERO[h]
		var x=663+337*j
		var r=Rect2(x,608,318,132)
		card(ui,r,h)
		ui.portrait(hero.portrait,x+12,620,108)
		ui.label(hero.name,x+137,638,23,C.PAPER)
		ui.txt(hero.trait,x+297,638,16,C.JADE,2)
		ui.txt("内政 %d    武力 %d"%[hero.politics,hero.force],x+137,676,16,C.DIM)
		ui.txt("聘金  %d 钱"%hero.fee,x+137,712,17,C.GOLD if hero.fee<=s.money[at] else ui.DANGER)
	if not free:
		ui.txt("本城已无在野人才",990,673,18,C.DIM,1)
	ui.txt("任命不耗钱粮。太守出征、调离或城池失守时自动卸任。",663,785,16,C.GOLD)
	if selected>=0:
		profile(ui,w)
	else:
		ui.txt("暂无可选人选",355,460,20,C.DIM,1)

func search(w):
	var h=w.House.search(w,at,w.s.player)
	if h>=0:
		selected=h
		local_page=w.candidates(at).find(h)/2

func card(ui,r,h):
	var focus=h==selected
	var fill=Color("344c43") if focus else (C.PANEL if r.has_point(ui.pointer) else C.DEEP)
	ui.box(r,fill,C.GOLD if focus else Color(C.EDGE,0.64),2 if focus else 1)
	ui.bind_hit(r,select.bind(h))

func officer_card(ui,h,j,compact,governor):
	var hero=War.HERO[h]
	var x=663+223*(j%3)
	var y=244+135*(j/3)
	var r=Rect2(x,y,209,121 if compact else 257)
	card(ui,r,h)
	if compact:
		ui.portrait(hero.portrait,x+11,y+16,88)
		ui.label(hero.name,x+112,y+30,20,C.PAPER)
		ui.txt("内政 %d"%War.Careers.stat(ui.war,h,"politics"),x+112,y+62,16,C.GOLD)
		ui.txt("太守" if governor else hero.trait,x+112,y+93,16,C.JADE)
	else:
		ui.portrait(hero.portrait,x+26,y+15,157)
		ui.label(hero.name,x+104,y+199,23,C.PAPER,1)
		ui.txt("内政 %d    ·    %s"%[War.Careers.stat(ui.war,h,"politics"),hero.trait],x+104,y+232,16,C.GOLD,1)
		if governor:
			ui.box(Rect2(x+111,y+15,72,33),C.RED,C.GOLD)
			ui.txt("太守",x+147,y+31,16,C.PAPER,1)

func profile(ui,w):
	var s=w.s
	var h=selected
	var hero=War.HERO[h]
	var hired=s.station[h]!=People.FREE
	var current=w.governor(at)
	var incumbent=current==h
	var city=s.cities[at]
	ui.portrait(hero.portrait,120,244,167)
	ui.label(hero.name,311,267,29,C.PAPER)
	ui.txt("太守" if incumbent else ("驻将" if hired else "在野"),586,268,17,C.GOLD,2)
	for j in 3:
		var value=War.Careers.stat(w,h,["politics","force","guard"][j])
		var y=315+37*j
		ui.txt(["内政","武力","守备"][j],311,y,16,C.DIM)
		ui.box(Rect2(370,y-3,161,6),C.PANEL)
		ui.box(Rect2(370,y-3,mini(value,100)*1.61,6),[C.JADE,ui.DANGER,C.GOLD][j])
		ui.txt(value,586,y,17,C.PAPER,2)
	ui.txt("%s    /    %s"%[hero.trait,SKILLS[hero.trait]],120,447,18,C.GOLD)
	ui.rule(120,480,467)
	ui.label("卸任影响" if incumbent else "任职预览",120,515,21,C.PAPER)
	ui.txt("当前",414,515,16,C.DIM,1)
	ui.txt("卸任后" if incumbent else "任命后",553,515,16,C.DIM,1)
	var next=-1 if incumbent else h
	var a=People.effects(current)
	var b=People.effects(next)
	var before=War.Careers.yield_bonus(w,current)
	var after=War.Careers.yield_bonus(w,next)
	a.grain+=before[0]
	a.money+=before[1]
	b.grain+=after[0]
	b.money+=after[1]
	var yields=w.income(at)
	var base=[yields[0],yields[1],w.levy(at)[0],a.speed]
	var proposed=[yields[0]-a.grain+b.grain,yields[1]-a.money+b.money,base[2]-a.troops+b.troops,b.speed]
	for j in 4:
		var y=552+33*j
		var fmt="+%d%%" if j==3 else "%d"
		ui.txt(["每日产粮","每日税收","每次征兵","营建加速"][j],120,y,17,C.DIM)
		ui.txt(fmt%base[j],414,y,17,C.PAPER,1)
		ui.txt("→",480,y,16,C.DIM,1)
		ui.txt(fmt%proposed[j],553,y,17,C.JADE if proposed[j]>base[j] else (ui.DANGER if proposed[j]<base[j] else C.PAPER),1)
	var note="招募后可另行任命太守。" if not hired else "太守留城时生效，离城后停止。"
	if city.appointed and not incumbent:
		note="今日已任命，下一次任命需等到明日。"
	elif city.kind>=0:
		note="%s剩余工期    %.1f → %.1f 小时"%[War.Works.TYPES[city.kind].name,(city.due-s.tick)/10.0,People.duration(city.work,next)/10.0]
	elif city.appointed:
		note="今日已任命，下一次任命需等到明日。"
	ui.txt(note,120,704,16,C.GOLD)
	var action="卸任太守" if incumbent else "任命%s为太守"%hero.name
	var reason=""
	if hired:
		reason=w.appoint_reason(at,next,s.player)
	else:
		action="招募%s    /    %d 钱"%[hero.name,hero.fee]
		reason=w.hire_reason(at,h,s.player)
	ui.btn(Rect2(120,744,467,56),reason if reason else action,act.bind(w),0 if incumbent else (2 if hired else 1),not reason)
