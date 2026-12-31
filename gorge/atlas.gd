extends "res://canvas.gd"

signal tour_finished
const Panorama=preload("res://gorge/panorama.gd")
const Region=preload("res://gorge/region.gd")
var SITES
const TINT=[Color("a4402c"),Color("89551f"),Color("146568")]
const KIND=["城","关","港"]
const KIND_FULL=["城池","关隘","港口"]
const MAP=Rect2(0,0,1440,900)
var view
var life=preload("res://jingzhou/life.gd").new()
var chosen_site=0
var dragging=0
var last=Vector2.ZERO
var pins=true
var marker_rects={}
var route_index=0
# A fixed sun angle for sightseeing never stops pedestrians or the tour boat.
const LIGHT_NAMES=["自动昼夜","清晨","白昼","夕照","夜灯"]
const LIGHT_HOURS=[0.,6.75,10.5,17.65,22.]
var light_preset=0

var field_sound=Mix.new()

func _ready():
	add_child(field_sound)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup_fonts()
	clip_contents=true
	view=Panorama.new()
	add_child(view)
	view.setup()
	SITES=view.SITES
	life.setup(self,view)

func _process(delta):
	time+=delta
	pointer=get_local_mouse_position()
	var step=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	if step!=Vector2.ZERO and can_move():
		view.stop()
		view.eye+=step.rotated(-view.yaw)*delta*view.distance*0.39
	view.advance(delta)
	if view.tour or view.boat.visible:
		while route_index<7 and view.progress>=view.region.station[route_index+1]:
			route_index+=1
		chosen_site=route_index
	update_world(delta)
	queue_redraw()

func can_move():
	return true

func update_world(delta):
	var hour=fposmod(9.0+time/6.0,24.0) if light_preset==0 else LIGHT_HOURS[light_preset]
	life.update(delta,hour,[])

func cycle_light():
	light_preset=(light_preset+1)%LIGHT_NAMES.size()

func choose(i):
	chosen_site=i
	view.stop()

func zoom_to(i):
	choose(i)
	view.focus(i)

func waterfront():
	choose(7)
	view.focus(7,true)

func focus_name(site_name):
	for i in SITES.size():
		if SITES[i][0]==site_name:
			zoom_to(i)
			return

func pick(i):
	if chosen_site==i:
		zoom_to(i)
	else:
		choose(i)

func toggle_tour():
	if view.tour or view.paused:
		view.pause_or_resume()
	else:
		route_index=0
		chosen_site=0
		view.depart()

func toggle_labels():
	pins=not pins

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE,KEY_J: tour_finished.emit()
			KEY_F: view.reset()
			KEY_C: zoom_to(chosen_site)
			KEY_Z: waterfront()
			KEY_T: cycle_light()
			KEY_H: toggle_labels()
			KEY_SPACE: toggle_tour()
			KEY_Q,KEY_E:
				view.stop()
				view.yaw+=0.2 if event.keycode==KEY_Q else -0.2
			_: return
		get_viewport().set_input_as_handled()

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT:
				pointer=event.position
				for j in range(hits.size()-1,-1,-1):
					if hits[j][0].has_point(event.position):
						press(hits[j][0],field_sound)
						hits[j][1].call()
						hits.clear()
						return
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
					view.zoom(pow(1.16,event.factor*(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)),event.position)
				MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE:
					dragging=event.button_index
					last=event.position
		elif event.button_index==dragging:
			dragging=0
	elif event is InputEventMouseMotion:
		if dragging:
			view.stop()
			var d=event.position-last
			if dragging==MOUSE_BUTTON_RIGHT:
				view.yaw=wrapf(view.yaw-d.x*0.005,-PI,PI)
				var low=17. if view.eye.distance_to(view.region.centers[7])<12.0 else 35.
				view.pitch=clampf(view.pitch+d.y*0.004,deg_to_rad(low),deg_to_rad(78))
			else:
				view.eye+=view.plane_pos(last)-view.plane_pos(event.position)
			last=event.position
			view.update_lens()
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hits.any(func(h):return h[0].has_point(event.position)) else Control.CURSOR_ARROW
	elif event is InputEventMagnifyGesture:
		view.zoom(1.0/event.factor,event.position)
	elif event is InputEventPanGesture:
		view.stop()
		view.eye+=event.delta.rotated(-view.yaw)*view.distance*0.019

func draw_pin(i):
	var entry=SITES[i]
	var p=view.screen(i)
	if p.y<98 or p.y>771 or p.x<0 or p.x>1440:
		return
	var width=61+entry[0].length()*22
	var offset=entry[3]
	if view.distance<150:
		offset=Vector2(-1.0 if offset.x<0 else 1.0,signf(offset.y))*Vector2(112,127)
	var close=view.distance<61
	if close:
		offset=Vector2(0,-268 if entry[1]!=Region.PORT else -219)
	var center=(p+offset).clamp(Vector2(width/2.0+8,125),Vector2(1432-width/2.0,738))
	var rect=Rect2(center-Vector2(width*0.5,21),Vector2(width,42))
	for shift in [0,48,-48,96,-96,144,-144]:
		var test=Rect2(rect.position+Vector2(0,shift),rect.size)
		if test.position.y>91 and test.end.y<765 and not marker_rects.values().any(func(other):return other.grow(5).intersects(test)):
			rect=test
			break
	marker_rects[i]=rect
	center=rect.get_center()
	var active=chosen_site==i
	var hovered=rect.has_point(pointer)
	var col=GOLD if active or hovered else Color("e9dfb8")
	if not close:
		var base=Vector2(center.x,center.y+signf(p.y-center.y)*21)
		var anchor=p-Vector2(0,clampf(3200/view.distance,9,55))
		draw_line(anchor,base,Color(DEEP,0.8),3,true)
		draw_line(anchor,base,col,1.4,true)
		draw_circle(anchor,5,DEEP)
		diamond(anchor.x,anchor.y,4,col)
		if active:
			draw_arc(anchor,10+sin(time*3)*2,0,TAU,32,GOLD,1.6,true)
	box(Rect2(rect.position+Vector2(1,3),rect.size),Color(0.02,0.05,0.05,0.45))
	box(rect,Color("efdbac") if active else Color(INK,0.93),GOLD if active else Color("b6a179"),2 if active else 1)
	box(Rect2(rect.position+Vector2(5,5),Vector2(32,32)),TINT[entry[1]],Color(GOLD,0.65))
	label(KIND[entry[1]],rect.position.x+21,center.y,21,PAPER,1)
	label(entry[0],center.x+19,center.y,22,DEEP if active else (GOLD if hovered else PAPER),1)
	bind_hit(rect,pick.bind(i))

func landmark(word,point):
	if view.lens.is_position_behind(point):
		return
	var p=view.lens.unproject_position(point)
	if p.y<122 or p.y>718 or p.x<100 or p.x>1300:
		return
	for i in SITES.size():
		if (view.screen(i)+SITES[i][3]).distance_to(p)<127:
			return
	var fade=smoothstep(205,270,view.distance)
	label(word,p.x+1,p.y+2,23,Color(INK,fade*0.74),1)
	label(word,p.x,p.y,23,Color(PAPER,fade*0.9),1)

func overview_world():
	pass

func draw_sites():
	marker_rects.clear()
	if pins:
		if view.distance>205 and not view.region.wide:
			landmark("巫   山",Vector3(-83,10,-92))
			landmark("江  汉  平  原",Vector3(122,0.6,-74))
			landmark("武  陵  山  脉",Vector3(-96,7,74))
		if view.region.wide and view.distance>=500:
			overview_world()
			return
		var ids=range(SITES.size())
		ids.erase(chosen_site)
		ids.push_front(chosen_site)
		for i in ids:
			var p=view.screen(i)
			var radius=clampf(5800/view.distance,18,67)
			bind_hit(Rect2(p-Vector2(radius,radius*1.4),Vector2(radius*2,radius*2)),pick.bind(i))
		for i in ids:
			draw_pin(i)

func _draw():
	hits.clear()
	life.lights(self)
	draw_sites()
	if not pins:
		if pointer.x>1200 and pointer.y<112:
			btn(Rect2(1271,28,137,46),"显示地名  H",toggle_labels,3,true,"",16)
		return
	box(Rect2(0,0,1440,83),Color(INK,0.95))
	line(0,82,1440,82,GOLD,2)
	box(Rect2(29,18,46,46),Color("ab3925"),GOLD)
	label("荆",52,41,31,PAPER,1)
	label("峡 江 入 楚",96,40,35,PAPER)
	line(329,20,329,63)
	txt("峡江巡游    /    夔门至江陵",353,42,19,GOLD)
	btn(Rect2(594,20,128,43),LIGHT_NAMES[light_preset]+"  T",cycle_light,2 if light_preset else 0,true,"",16)
	btn(Rect2(735,20,137,43),"隐藏地名  H",toggle_labels,0,true,"",16)
	btn(Rect2(885,20,137,43),"收起驿道" if view.show_routes else "显示驿道",func():view.show_routes=not view.show_routes,2 if view.show_routes else 0,true,"",16)
	btn(Rect2(1035,20,120,43),"全景  F",view.reset,0,true,"",16)
	btn(Rect2(1168,20,98,43),"近观  C",zoom_to.bind(chosen_site),0,true,"",16)
	btn(Rect2(1279,20,132,43),"返回  Esc",tour_finished.emit,3,true,"",16)
	var c=Vector2(1375,153)
	draw_circle(c,39,Color(INK,0.87))
	draw_arc(c,38,0,TAU,56,GOLD,1.4,true)
	var n=Vector2.UP.rotated(view.yaw)
	var r=Vector2.RIGHT.rotated(view.yaw)
	poly([c+n*34,c+r*9,c-r*9],RED)
	poly([c-n*32,c+r*9,c-r*9],GOLD)
	draw_circle(c,13,INK)
	label("北",c.x,c.y,17,PAPER,1)
	var e=SITES[chosen_site]
	box(Rect2(0,774,1440,126),Color(INK,0.965))
	line(0,774,1440,774,GOLD,2)
	box(Rect2(32,800,44,44),TINT[e[1]],GOLD)
	label(KIND[e[1]],54,821,26,PAPER,1)
	label(e[0],96,820,32,PAPER)
	txt("%s   /   %s"%[KIND_FULL[e[1]],e[4]],32,869,17,GOLD)
	line(274,796,274,877)
	txt(e[5],302,811,19,PAPER)
	var note="现代地形 · 古址示意     /     拖动平移     滚轮缩放     右键旋转"
	if view.boat.visible:
		var route=view.region.station
		var leg="抵达江陵" if route_index==7 else "下一站  "+SITES[route_index+1][0]
		note="%s    /    沿图上河道已行约 %d 公里"%[leg,roundi(view.progress-route[0])]
	elif view.show_routes:
		note="陆路示意    /    当阳连接夷陵、枝江港与江陵"
	elif chosen_site==7:
		note="Z  南门渡口     C  江陵全城     H  隐藏地名     右键旋转"
	txt(note,302,858,16,GOLD if view.boat.visible else DIM)
	btn(Rect2(889,803,60,56),"‹",zoom_to.bind(posmod(chosen_site-1,SITES.size())),0,true,"",28)
	btn(Rect2(959,803,60,56),"›",zoom_to.bind((chosen_site+1)%SITES.size()),0,true,"",28)
	btn(Rect2(1042,803,365,56),"暂停巡游    /    空格" if view.tour else ("继续巡游    /    空格" if view.paused else "顺江巡游    /    夔门至江陵"),toggle_tour,1,true,"",19)
	if view.tour or view.boat.visible:
		var ratio=(view.progress-view.region.station[0])/(view.region.station[7]-view.region.station[0])
		line(1042,873,1407,873,EDGE,2)
		line(1042,873,1042+365*ratio,873,GOLD,3)
		diamond(1042+365*ratio,873,5)
