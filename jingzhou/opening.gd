extends RefCounted
# The backdrop is the campaign's own Jiangling quay, including its live boats.
var tab=0
var controls=false
const CHAPTERS=[
	[["襄阳会战","曹仁督军，三路会师","X"],["汉水护航","拦截与护送，水上交锋","W"],["群英纪事","陆逊来投，孙刘结盟","T"]],
	[["三将演武","平原、峡口与攻城","A"],["当阳攻防","冲车破城，城门抢修","D"],["南津关之战","狭道列阵，预备队轮换","B"]],
	[["用人篇","武将与装备","Y"],["军团篇","主将、副将与军师","U"],["政务篇","四时、工坊与商路","V"]]]
const SIGILS=[
	["000010000","001111100","000111000","011111110","001111100","010111010","111111111","010000010","111000111"],
	["000010000","000011000","000011100","001011110","011011100","111010000","000010001","111111110","011111100"],
	["011111110","110000011","010111010","010000010","010111010","010000010","010111010","110000011","011111110"]]

func camera(u,dt):
	var v=u.view
	var t=0. if u.Mix.reduced else u.time
	v.eye=v.region.centers[7]+Vector2(.9+.23*sin(t*.15),4.45).rotated(-v.region.site_rotation(7))
	v.distance=12.4+.44*cos(t*.13)
	v.yaw=.10+.054*sin(t*.11)
	v.pitch=deg_to_rad(20.+.65*cos(t*.17))
	v.update_lens()
	u.life.update(dt,6.94,[])

func sigil(u,id,p,col,scale=3):
	for y in 9:
		for x in 9:
			if SIGILS[id][y][x]=="1":u.draw_rect(Rect2(p+Vector2(x,y)*scale,Vector2(scale,scale)),col)

func chapters(u):
	var actions=[[u.front_trial,u.river_trial,u.story_trial],[u.tactics_start,u.practice.bind(0,true),u.practice],[u.careers_start,u.corps_start,u.economy_start]]
	u.box(Rect2(986,173,399,366),Color(u.INK,.91),u.EDGE)
	u.gild(Rect2(986,173,399,366),u.GOLD,24)
	u.fret(Rect2(990,177,391,358))
	if controls:
		u.label("画面与声音",1020,215,25,u.PAPER)
		for j in 4:
			var caption=["环境音    "+("开" if u.Mix.ambience else "关"),"音量    "+u.volume_text(),"装饰动效    "+("简化" if u.Mix.reduced else "完整"),"镜头效果    "+("开" if u.Mix.cinema else "关")][j]
			u.btn(Rect2(1011,252+j*55,350,45),caption+"      F"+str(j+7),u.setting.bind(KEY_F7+j,u.field_sound),0,true,"",17)
		u.btn(Rect2(1011,477,215,40),"天气   "+u.climate.NAMES[u.Mix.weather]+"  F6",u.setting.bind(KEY_F6,u.field_sound),0,true,"",16)
		u.btn(Rect2(1234,477,127,40),"返回选篇",toggle,2,true,"",16)
		return
	for j in 3:
		var r=Rect2(1001+j*124,186,121,48)
		var active=j==tab
		u.txt(["战役","演武","入门"][j],r.get_center().x,209,19,u.GOLD if active or r.has_point(u.pointer) else u.DIM,1)
		if active:u.line(r.position.x+18,234,r.end.x-18,234,u.GOLD,2)
		u.bind_hit(r,choose.bind(j))
	for j in 3:
		var r=Rect2(1003,248+91*j,365,82)
		var option=CHAPTERS[tab][j]
		var hover=r.has_point(u.pointer)
		u.box(r,u.PANEL.lightened(.12) if hover else Color(u.PANEL,.79),u.GOLD if hover else Color(u.GOLD,.22))
		sigil(u,j,r.position+Vector2(17,28),u.GOLD)
		u.label(option[0],1064,r.position.y+25,22,u.PAPER)
		u.txt(option[1],1064,r.position.y+57,16,u.DIM)
		u.box(Rect2(1314,r.position.y+23,36,36),u.DEEP,u.EDGE)
		u.txt(option[2],1332,r.position.y+41,17,u.GOLD,1)
		u.bind_hit(r,actions[tab][j])

func choose(j):
	tab=j

func toggle():
	controls=not controls

func draw(u):
	u.draw_texture_rect(u.fade_side,Rect2(0,0,738,900),false,Color("071622",.94))
	u.draw_texture_rect(u.skin,Rect2(0,0,1440,166),false,Color(u.DEEP,.87))
	u.draw_texture_rect(u.skin,Rect2(0,900,1440,-387),false,Color(u.DEEP,.95))
	if not u.Mix.reduced:
		for j in 38:
			var p=Vector2(fposmod(j*419+u.time*(8+j%10),1480)-20,110+fposmod(j*107-u.time*(5+j%7),470)+7*sin(j+u.time))
			var c=Color(u.GOLD,.36+.27*sin(j*17+u.time))
			u.diamond(p.x,p.y,1+j%3,c)
	u.txt("荆   州   风   云     /     V"+ProjectSettings.get_setting("application/config/version"),55,47,17,u.GOLD)
	u.btn(Rect2(349,23,198,44),"荆襄战役   S",u.operations.open.bind(u),1,true,"",18)
	u.btn(Rect2(558,23,128,44),"设置",toggle,2 if controls else 0,true,"环境音、音量、动效与镜头",17)
	u.btn(Rect2(697,23,164,44),"峡江巡游  P",u.open_tour,0,true,"",17)
	u.btn(Rect2(872,23,138,44),"存档   M",u.command.archive.bind(u),0,true,"",17)
	u.btn(Rect2(1021,23,176,44),"继续战局",u.restore_game,2,FileAccess.file_exists(u.save_path))
	if OS.has_feature("web"):u.btn(Rect2(1208,23,178,44),"切换全屏",u.fullscreen,2,true,"",17)
	else:u.btn(Rect2(1208,23,178,44),"退出   Esc",u.back,3,true,"",17)
	var title=u.Scenarios.TITLE
	var intro=0. if u.Mix.reduced else 1.-smoothstep(0.,.7,u.time)
	for j in 4:
		var x=242-(j/2)*134
		var y=212+j%2*147+(j/2)*78+intro*(j+1)*12
		u.label(title[j],x+4,y+6,128,Color(u.DEEP,.78),1)
		u.label(title[j],x,y,128,u.PAPER,1)
	u.box(Rect2(291,441,44,75),u.RED,u.GOLD)
	u.label("建",313,462,23,u.PAPER,1)
	u.label("安",313,494,23,u.PAPER,1)
	chapters(u)
	u.box(Rect2(0,582,1440,318),Color(u.INK,.955))
	u.line(0,582,1440,582,u.GOLD,2)
	u.waves(Rect2(0,584,1440,24),.13)
	u.label("择 主 起 兵",53,630,26,u.PAPER)
	u.txt("荆襄 · %d 地"%u.SITES.size(),241,631,17,u.GOLD)
	u.btn(Rect2(370,607,185,46),"天下初展   O",u.world_board.setup.bind(u),1,true,"六十四地大地图与荆襄群雄逐鹿",18)
	u.btn(Rect2(573,607,158,46),"难度  "+u.War.Campaign.MODES[u.command.level],u.command.difficulty,0,true,"",17)
	for j in 3:
		var on=[u.diplomacy_on,u.navy_on,u.story_on][j]
		u.btn(Rect2(743+147*j,607,135,46),["外交","水战","群英"][j]+("   开" if on else "   关"),rule_toggle.bind(u,j),2 if on else 3,true,["Shift + D","Shift + W","Shift + T"][j],17)
	u.btn(Rect2(1184,607,202,46),"新手引导   N",u.guided_start,1,true,"",17)
	for f in 3:banner(u,f)

func rule_toggle(u,j):
	match j:
		0:u.diplomacy_on=not u.diplomacy_on
		1:u.navy_on=not u.navy_on
		2:u.story_on=not u.story_on

func banner(u,f):
	var w=u.war
	var x=54+f*449
	var r=Rect2(x,685,433,166)
	var hover=r.has_point(u.pointer)
	var col=w.COLOR[f]
	var base=w.scenario.home[f]
	u.box(r,col.darkened(.59 if not hover else .32),u.GOLD if hover else col.lightened(.21),2)
	u.draw_texture_rect(u.fade_side,r.grow(-2),false,Color(col,.62))
	# Each campaign card depicts a field commander, including Zhou Yu for Wu.
	var h=[0,4,8][f]
	u.portrait(w.HERO[h].portrait,x+13,700,136)
	u.box(Rect2(x+14,809,134,26),Color(u.DEEP,.89))
	u.txt("主将  "+w.HERO[h].name,x+81,822,15,u.PAPER,1)
	u.label(w.LORD[f],x+167,723,30,u.PAPER)
	u.txt("%d 地"%w.s.owners.count(f),x+364,724,17,u.GOLD,2)
	u.box(Rect2(x+381,707,33,33),u.DEEP,u.EDGE)
	u.txt(str(f+1),x+397,724,17,u.GOLD,1)
	u.txt(u.guide(f),x+167,771,17,u.PAPER)
	u.txt("主城 "+u.SITES[base][0]+"    驻军 "+str(w.s.men[base]) if not hover else "执掌此军      ›",x+167,813,16,u.GOLD)
	if hover:u.gild(r,u.GOLD,31)
	u.bind_hit(r,u.begin.bind(f))
