extends RefCounted

# Territorial shading is an influence diagram, clipped to the neighbourhood
# of each stronghold. The road graph alone decides where troops can march.
const War=preload("res://jingzhou/war.gd")
const C=preload("res://canvas.gd")
const SKY=Color("8de3ea")
const ROAD=Color("ebcc8a")
var borders=true
var flows=true
var cells=[]
var anchors=[]
var owner_key=[]
var lookup=LineEdit.new()
var tab=0
var page=0

func install(u):
	u.add_child(lookup)
	lookup.position=Vector2(312,166)
	lookup.size=Vector2(800,52)
	lookup.placeholder_text="输入地名或武将姓名，例如 襄阳、关羽"
	lookup.add_theme_font_override("font",u.body)
	lookup.add_theme_font_size_override("font_size",21)
	lookup.clear_button_enabled=true
	lookup.max_length=18
	lookup.hide()
	lookup.text_changed.connect(func(_text):page=0)
	lookup.text_submitted.connect(func(_text):
		var list=results(u)
		if list:locate(u,list[mini(page*12,list.size()-1)]))

func open(u):
	u.panel="finder"
	u.dragging=0
	u.following=-1
	u.pins=true
	tab=0
	page=0
	lookup.clear()
	lookup.show()
	lookup.grab_focus()

func close(u):
	lookup.release_focus()
	lookup.hide()
	u.panel=""
	u.hits.clear()

func results(u):
	var q=lookup.text.strip_edges()
	var list=[]
	var w=u.war
	for i in w.count_sites:
		var name=u.SITES[i][0]
		if tab==2 or (tab==1 and w.s.owners[i]!=w.s.player) or (q and not q in name):continue
		var kind=War.Region.Scenarios.ROLES.get(i,u.KIND_FULL[u.SITES[i][1]])
		list.append({"name":name,"site":i,"side":w.s.owners[i],"info":"%s    %s 兵"%[kind,w.strength(i)]})
	if tab==1:return list
	for h in w.count_heroes:
		var name=War.HERO[h].name
		if q and not q in name:continue
		var i=w.s.station[h]
		var info=""
		var order=-1
		if i==War.People.FREE:
			if h>=20 and h not in w.s.house.found:continue
			i=w.birthplace(h)
			info="在野 · "+u.SITES[i][0]
		elif i==War.Careers.CAPTIVE:
			i=w.s.careers[h].jail
			info="被俘 · "+u.SITES[i][0]
		elif i==-1:
			for o in w.seen_armies():
				if not o.has("task") and h in w.Corps.heroes(o):
					info="往 "+u.SITES[o.path[-1]][0]
					order=o.id
					break
		elif i>=0 and not w.known(i):continue
		elif i>=0: info="驻 "+u.SITES[i][0]
		if i>=0 or order>=0:list.append({"name":name,"site":i,"side":w.s.factions[h],"info":info,"order":order})
	return list

func locate(u,item):
	close(u)
	if item.get("order",-1)>=0:u.follow(item.order)
	else:region(u,item.site,true)

func region(u,i,open_card=false):
	u.view.stop()
	u.following=-1
	u.view.eye=u.view.region.centers[i]
	u.view.distance=132
	u.view.pitch=deg_to_rad(55)
	u.view.yaw=0
	u.view.update_lens()
	if u.panel=="":
		u.choose(i)
		if open_card:u.open_site(i)
		else:u.opened=false

func filter_list(index):
	tab=index
	page=0

func finder(u):
	u.curtain(Rect2(249,84,942,719))
	u.label("舆 图 索 引",311,130,29,C.PAPER)
	u.txt("定位据点、在野人才、驻将和行军部队",555,133,17,C.DIM)
	u.btn(Rect2(994,108,120,44),"返回 Esc",close.bind(u),0,true,"",17)
	for i in 3:
		u.btn(Rect2(312+170*i,240,158,42),["全境","我方据点","武将"][i],filter_list.bind(i),2 if i==tab else 0,true,"",17)
	var list=results(u)
	u.txt("共 %d 项"%list.size(),1111,260,17,C.DIM,2)
	var pages=maxi(1,ceili(list.size()/12.0))
	page=mini(page,pages-1)
	for k in mini(12,list.size()-12*page):
		var item=list[12*page+k]
		var box=Rect2(312+k%2*406,305+k/2*67,394,58)
		var p=box.position
		u.box(box,C.PANEL if not box.has_point(u.pointer) else Color("35574b"),C.GOLD if box.has_point(u.pointer) else C.EDGE)
		u.box(Rect2(p+Vector2(9,9),Vector2(41,40)),War.COLOR[item.side] if item.side>=0 else C.EDGE)
		u.label(War.SEAL[item.side] if item.side>=0 else "野",p.x+30,p.y+29,21,C.PAPER,1)
		u.label(item.name,p.x+67,p.y+29,21,C.PAPER)
		u.txt(item.info+"    ›",p.x+373,p.y+29,17,C.GOLD,2)
		u.bind_hit(box,locate.bind(u,item))
	if not list:u.txt("没有匹配的据点或武将",720,465,22,C.DIM,1)
	u.btn(Rect2(511,723,128,43),"上一页",func():page-=1,0,page>0)
	u.txt("%d / %d"%[page+1,pages],720,745,19,C.GOLD,1)
	u.btn(Rect2(802,723,128,43),"下一页",func():page+=1,0,page+1<pages)

func partition(points,owners):
	cells.clear()
	owner_key=owners.duplicate()
	for i in points.size():
		var site=points[i]
		var polygon=[]
		for j in 32:polygon.append(site+Vector2.from_angle(j*TAU/32)*72)
		for other in points:
			if site==other or site.distance_to(other)>144:continue
			var axis=other-site
			var mid=(site+other)*.5
			var clipped=[]
			for j in polygon.size():
				var a=polygon[j-1]
				var b=polygon[j]
				var f=axis.dot(a-mid)
				var g=axis.dot(b-mid)
				if (f<0)!=(g<0):clipped.append(a.lerp(b,f/(f-g)))
				if g<0:clipped.append(b)
			polygon=clipped
		var edges=[]
		for j in polygon.size():
			var mid=(polygon[j-1]+polygon[j])*.5
			for k in points.size():
				if owners[i]!=owners[k] and absf(mid.distance_to(site)-mid.distance_to(points[k]))<.02:
					edges.append(j)
					break
		cells.append({"polygon":polygon,"edges":edges})

func landscape(u):
	var v=u.view
	if v.distance<115:return
	var points=v.region.centers
	var owners=u.war.s.owners
	var layer=u.royal.layer if u.war.wide else 0
	var network=War.Dominion.lines(u.war,u.war.s.player) if layer==2 else {}
	var groups=u.war.s.court.index if layer==1 else owners
	if owner_key!=groups:partition(points,groups)
	if (borders or layer) and (v.distance>=200 or layer):
		for i in cells.size():
			var poly=PackedVector2Array()
			for p in cells[i].polygon:
				var pos=Vector3(p.x,v.region.ground(p),p.y)
				if v.lens.is_position_behind(pos):
					poly.clear()
					break
				poly.append(v.lens.unproject_position(pos))
			if poly.size()<3:continue
			var col=War.COLOR[owners[i]]
			if layer==1:col=Color.from_hsv(fmod(.39+.618*groups[i],1.),.72,.99)
			if layer==2:col=(C.JADE if i in network else Color("ff5f49")) if owners[i]==u.war.s.player else C.INK
			if Geometry2D.triangulate_polygon(poly).size():u.draw_colored_polygon(poly,Color(col,.29 if layer else .135))
			for j in cells[i].edges:
				u.draw_line(poly[j-1],poly[j],Color(C.INK,.45),3,true)
				u.draw_line(poly[j-1],poly[j],Color(C.GOLD,.75),1.4,true)
	if layer==2:
		for i in network:
			if network[i]>=0:u.route_line([i,network[i]],C.JADE)
	elif flows:
		for a in points.size():
			for b in u.life.routes.links[a]:
				if a<b:
					var water=u.life.routes.afloat(a,b)
					var line=PackedVector2Array()
					for k in 24:
						var p=u.life.routes.sample(a,b,k/23.)
						if not v.lens.is_position_behind(p):line.append(v.lens.unproject_position(p))
					if line.size()>1:
						u.draw_polyline(line,Color(C.INK,.35),3.6,true)
						u.draw_polyline(line,Color(SKY if water else ROAD,.68),1.7,true)
		for a in u.war.s.plans:
			var plan=u.war.s.plans[a]
			if u.war.s.owners[a]==u.war.s.player:u.route_line(plan.path,C.JADE if not plan.hold else u.DANGER)
	for warning in u.alerts:
		var p=v.screen(warning.at)
		u.draw_circle(p,29,Color(C.RED,.24))
		u.draw_arc(p,25+3*sin(u.time*3),0,TAU,36,u.DANGER,3,true)

func mini_point(u,p,rect):
	var start=Vector2(-415,-357) if u.war.wide else Vector2(-151,-276)
	var extent=Vector2(816,575) if u.war.wide else Vector2(392,339)
	return rect.position+(p-start)/extent*rect.size

func miniature(u,rect,interactive):
	u.box(rect,C.DEEP,C.EDGE)
	var dots=[]
	for c in u.view.region.centers:dots.append(mini_point(u,c,rect))
	for a in dots.size():
		for b in u.life.routes.links[a]:
			if a<b:u.draw_line(dots[a],dots[b],SKY if u.life.routes.afloat(a,b) else C.EDGE,1.6,true)
	for i in dots.size():
		var p=dots[i]
		var danger=u.alerts.any(func(a):return a.at==i)
		var active=i==(u.chosen_site if interactive else u.intel_site)
		u.draw_circle(p,7 if active else 5,u.DANGER if danger else (C.GOLD if active else C.PAPER))
		u.draw_circle(p,5 if active else 4,War.COLOR[u.war.s.owners[i]])
		if danger:u.draw_arc(p,10,0,TAU,20,C.RED,2,true)
		if not interactive and u.war.s.owners[i]==u.war.s.player:
			u.bind_hit(Rect2(p-Vector2(8,8),Vector2(16,16)),u.select_front.bind(i))
	if interactive:
		var center=mini_point(u,u.view.eye,rect)
		var r=Vector2(0.52,0.36)*u.view.distance
		var box=Rect2(mini_point(u,u.view.eye-r,rect),2*(center-mini_point(u,u.view.eye-r,rect))).intersection(rect)
		if box.has_area():u.draw_rect(box,Color(C.GOLD,.83),false,1.5)
		u.bind_hit(rect,jump.bind(u,dots))

func jump(u,dots):
	var best=0
	for i in dots.size():
		if dots[i].distance_to(u.pointer)<dots[best].distance_to(u.pointer):best=i
	region(u,best)

func controls(u):
	u.btn(Rect2(542,26,81,44),"查找 G",open.bind(u),0,true,"",16)
	if u.opened or u.following>=0:return
	u.frame(Rect2(20,563,232,242))
	var caption=u.theatre()+"形势"
	if u.war.wide and u.royal.layer==1 and u.chosen_site>=0:
		var row=War.Dominion.area(u.war,u.chosen_site)
		caption=row[0]+" · "+row[1]+"  "+row[3]
	elif u.war.wide and u.royal.layer==2:caption="绿通粮 · 红孤立"
	u.label(caption,35,592,16,C.GOLD)
	u.txt("%d / %d"%[u.war.s.owners.count(u.war.s.player),u.SITES.size()],230,592,16,C.PAPER,2)
	miniature(u,Rect2(33,616,206,132),true)
	u.btn(Rect2(33,756,98,35),"势力",func():u.royal.layer=0;borders=not borders,2 if borders else 0,true,"",15)
	u.btn(Rect2(141,756,98,35),"水陆线路",func():flows=not flows,2 if flows else 0,true,"",15)

# At continental scale, keep the smaller garrisons selectable without
# displacing names across whole provinces. Labels return on hover or zoom.
func wide_map(u):
	anchors.clear()
	var near=-1
	var nearest=14.
	for i in u.SITES.size():
		var p=u.view.screen(i)
		anchors.append(p)
		if p.distance_to(u.pointer)<nearest:
			near=i
			nearest=p.distance_to(u.pointer)
	var ids=[]
	for i in u.SITES.size():
		var p=anchors[i]
		if p.y<80 or p.y>810 or p.x<0 or p.x>1440:continue
		var reach=u.panel=="target" and not u.reachable(i).is_empty()
		if i in War.Region.Realm.LABELS or i in [near,u.chosen_site] or reach or u.alerts.any(func(a):return a.at==i):
			ids.append(i)
		var tint=War.COLOR[u.war.s.owners[i]]
		u.draw_circle(p,7,C.INK)
		u.draw_circle(p,5,tint.lightened(.26))
		if u.SITES[i][1]==War.Region.PORT:u.draw_circle(p,2,SKY)
		else:u.box(Rect2(p-Vector2.ONE*2,Vector2.ONE*4),C.PAPER)
		u.marker_rects[i]=Rect2(p-Vector2.ONE*7,Vector2.ONE*14)
		u.bind_hit(Rect2(p-Vector2.ONE*11,Vector2.ONE*22),u.pick.bind(i))
	if u.chosen_site in ids:
		ids.erase(u.chosen_site)
		ids.push_front(u.chosen_site)
	for i in ids:
		var dot=u.marker_rects[i]
		u.marker_rects.erase(i)
		pin(u,i,anchors[i])
		if i not in u.marker_rects:u.marker_rects[i]=dot

func pin(u,i,p):
	var title=u.panel=="lords"
	if u.marker_rects.is_empty():
		anchors.clear()
		for site in u.SITES.size():anchors.append(u.view.screen(site))
	if p.y<89 or p.y>797 or p.x<0 or p.x>1440:return
	var name=u.SITES[i][0]
	var side=u.war.s.owners[i]
	var selected=u.chosen_site==i and not title
	var reachable=u.panel!="target" or selected or not u.reachable(i).is_empty()
	var compact=u.war.wide and u.view.distance>325
	if compact and p.y<82:return
	var w=(22 if compact else (37 if title else 74))+name.length()*16
	var max_y=562 if title else 789
	var offset=u.SITES[i][3]*(.41 if compact else .65)
	var center=(p+offset).clamp(Vector2(w/2+12,112),Vector2(1428-w/2,max_y))
	var height=26 if compact else 34
	var rect=Rect2(center-Vector2(w*.5,height*.5),Vector2(w,height))
	var best=INF
	var preferred=rect
	for x in [0,-67,67,-131,131]:
		for y in [0,-41,41,-82,82,-123,123,-164,164]:
			var r=Rect2(preferred.position+Vector2(x,y)*(.8 if compact else 1.),rect.size)
			if r.position.x<10 or r.end.x>1430 or r.position.y<94 or r.end.y>max_y+17:continue
			if not title and (r.intersects(Rect2(12,555,250,255)) or r.intersects(Rect2(1033,90,397,62))):continue
			if u.marker_rects.values().any(func(other):return r.grow(4).intersects(other)):continue
			var penalty=r.get_center().distance_to(p)+Vector2(x,y).length()*.45
			if anchors.any(func(point):return r.grow(8).has_point(point)):penalty+=250
			if penalty<best:
				best=penalty
				rect=r
	if best==INF and compact and u.view.distance>=500 and not selected:return
	u.marker_rects[i]=rect
	var tint=War.COLOR[side]
	var hover=rect.has_point(u.pointer)
	var base=p.clamp(rect.position,rect.end)
	u.draw_line(p,base,Color(C.DEEP,.78),3,true)
	u.draw_line(p,base,C.GOLD,1,true)
	u.site_symbol(p,u.SITES[i][1],tint,selected or hover)
	var threat=u.alerts.any(func(a):return a.at==i)
	var active=selected or hover
	u.box(rect,Color(C.PANEL if active else C.INK,.94 if reachable else .62),u.DANGER if threat else (C.GOLD if active else C.EDGE),2 if active else 1)
	var x=rect.position.x
	var cy=rect.get_center().y
	if compact:
		u.box(Rect2(x+3,cy-10,7,20),tint)
		u.txt(name,x+14,cy,16,C.GOLD if i in War.Region.Realm.HOME else (C.PAPER if reachable else C.DIM))
		if u.panel=="target" and reachable and not selected:u.line(x,cy+12,rect.end.x,cy+12,C.JADE if side==u.war.s.player else u.DANGER,3)
		u.bind_hit(rect,u.pick.bind(i))
		return
	u.box(Rect2(x+3,cy-14,26,28),tint)
	u.label(War.SEAL[side],x+16,cy,16,C.PAPER,1)
	u.txt(name,x+34,cy,16,C.PAPER if reachable else C.DIM)
	if not title:u.txt(u.war.strength(i),rect.end.x-5,cy,14,C.GOLD if reachable else C.DIM,2)
	if u.panel=="target" and reachable and not selected:
		u.line(x,cy+16,rect.end.x,cy+16,C.JADE if side==u.war.s.player else u.DANGER,3)
	var site=u.war.facility(i)
	if site.kind>=0 and side==u.war.s.player:
		u.line(x,cy-17,x+War.Works.progress(site)*w,cy-17,C.JADE,3)
	u.bind_hit(rect,u.pick.bind(i))

# Cartouche on the eastern paper margin. Never cover displaced site labels.
func cartouche(u):
	var v=u.view
	if v.distance<470 or u.opened or u.panel!="":return
	var area=Rect2(1240,249,162,454)
	for r in u.marker_rects.values():
		if r.intersects(area):return
	var p=Vector2(1320,345)
	var dark=Color("48372b")
	var brass=Color("94683d")
	var cinnabar=Color("9c3924")
	u.draw_circle(p,63,Color("edd7a6",.64))
	for radius in [62,56,39,34,13]:
		u.draw_arc(p,radius,0,TAU,80,dark if radius==56 else brass,1.35,true)
	for k in 48:
		var a=Vector2.from_angle(k*TAU/48.)
		u.draw_line(p+a*51,p+a*(42 if k%3==0 else 47),dark,1.55,true)
	# World north projected into the actual pitched camera basis.
	var heading=Vector2(sin(v.yaw),-cos(v.yaw)*sin(v.pitch)).normalized()
	for k in 8:
		var a=heading.rotated(PI*k*.25)
		var n=a.orthogonal()*(6 if k%2 else 10)
		var tip=p+a*(28 if k%2 else (52 if not k else 39))
		u.poly([p+n,tip,p],cinnabar if k==0 else dark)
		u.poly([p-n,tip,p],Color("eeb659") if k==0 else brass)
	u.draw_circle(p,6,dark)
	u.diamond(p.x,p.y,4,Color("f1cb87"))
	var north=p+heading*74
	u.label("北",north.x,north.y,20,cinnabar,1)
	for j in 4:
		u.label((u.theatre()+"舆图")[j],1320,455+j*46,42,dark,1)
	for x in [1281,1359]:
		u.line(x,433,x,614,brass)
		u.diamond(x,433,4,brass)
		u.diamond(x,614,4,brass)
	var seal=Rect2(1294,633,52,51)
	u.box(seal,cinnabar)
	u.box(seal.grow(-4),Color.TRANSPARENT,Color("f9d695"),1.3)
	u.label(["晴","雾","雨"][2 if u.climate.rain>.4 else (1 if u.climate.mist>.4 else 0)],1320,657,30,C.PAPER,1)
	u.bind_hit(seal,u.setting.bind(KEY_F6,u.field_sound),"切换天气   F6")
