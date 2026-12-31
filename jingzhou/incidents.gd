extends "res://jingzhou/chronicle.gd"
const D=preload("res://jingzhou/diplomacy.gd")
const TITLES=["荆州人才来投","孙刘联盟","借荆州","水淹七军","白衣渡江","关羽败走麦城","帐下失和","洪水","旱灾","丰收","疫病","地方叛乱","山贼袭扰"]
enum {TALENT,PACT,LOAN,FLOOD,RAID,ESCAPE,FEUD,HIGH,DRY,HARVEST,PLAGUE,REVOLT,BANDITS}
const LOCAL=[
	["水涨堤危，沿岸百姓等候安置。","加固河堤","钱 −18，民心 +6","保全库银","粮 −24，民心 −6"],
	["田畴干裂，乡里请求开仓。","发粮济民","粮 −16，民心 +8","留粮备战","人口 −60，民心 −7"],
	["新谷入仓，乡老请示如何分配。","归入军仓","粮 +45","减免租赋","粮 +15，民心 +10"],
	["营中疫病蔓延，医官请求调拨药材。","延医施药","钱 −20，民心 +4","分营隔离","驻军损失至多 20 人，民心 −4"],
	["乡兵聚众拒征，县吏请示如何应对。","安抚乡里","钱 −25，民心 +12","调兵平乱","驻军损失至多 25 人，民心 −5"],
	["山贼突袭粮仓，守军请求出战。","出兵剿匪","驻军 −10，民心 +5","坚守不出","钱 −12，粮 −15"]
]

static func proposal(id,at,h=-1,k=-1):
	return {"id":id,"at":at,"h":h,"k":k}

static func eligible(w,e):
	var s=w.s
	var a=s.player
	var i=e.at
	var h=e.h
	var k=e.k
	if s.outcome or a not in s.owners:return false
	match e.id:
		TALENT:return h>=12 and s.owners[i]==a and h in w.candidates(i)
		PACT:
			return a<2 and i==D.seat(w,a) and s.diplomacy.enabled and 1-a in s.owners and 2 in s.owners and D.ally(s,a)<0 and D.ally(s,1-a)<0 and D.pair(s,0,1).lock<=s.tick
		LOAN:
			return i==7 and a<2 and D.status(s,0,1)==D.ALLY and s.owners[7]==1 and s.owners.count(1)>1 and 0 in s.owners and not s.story.loan
		FLOOD:
			return i==13 and a==0 and s.owners[12]==0 and w.hostile(0,s.owners[13]) and s.station[0]==12 and not s.careers[0].wound
		RAID:
			return i==7 and a<2 and s.owners[7]==0 and s.owners.count(0)>1 and w.routes.links[7].any(func(j):return s.owners[j]==1) and (s.story.loan or w.hostile(0,1))
		ESCAPE:
			return s.story.defeat>0 and s.station[0]==i and s.factions[0]==a
		FEUD:
			return h>=0 and k>=0 and h!=k and s.station[h]==i and s.station[k]==i and s.owners[i]==a
	return s.owners[i]==a

static func issue(w,e):
	var s=w.s
	var book=s.story
	if book.current or e.id in book.seen or not eligible(w,e):return false
	e.until=s.tick+w.DAY
	book.current=e
	w.log_event("待议 · "+TITLES[e.id]+"，按 T 裁决。")
	return true

static func seek(w):
	var s=w.s
	var a=s.player
	var book=s.story
	if not book or book.current or book.next>s.tick or w.pending or s.outcome or a not in s.owners:return
	var seat=D.seat(w,a)
	if s.station[0]>=0 and issue(w,proposal(ESCAPE,s.station[0],0)):return
	if issue(w,proposal(RAID,7,4,0)):return
	if issue(w,proposal(LOAN,7,1,4)):return
	if s.tick>=180 and issue(w,proposal(PACT,seat,1,4)):return
	if s.owners.size()>13 and s.tick>=160 and issue(w,proposal(FLOOD,13,0,8)):return
	# Low public support can interrupt the usual seasonal cycle.
	if book.cycle<s.tick/(2*w.DAY):
		var list=[]
		for i in s.owners.size():
			if s.owners[i]==a:list.append(i)
		var i=list[(book.cycle*7+a)%list.size()]
		var id=[HARVEST,BANDITS,DRY,PLAGUE,HIGH,REVOLT][book.cycle%6]
		for j in list:
			if s.economy[j].trust<40:
				i=j
				id=REVOLT
				break
		book.cycle+=1
		if issue(w,proposal(id,i,w.guard_at(i))):return
	if TALENT not in book.seen:
		for i in s.cities:
			if s.owners[i]!=a:continue
			for h in w.candidates(i):
				if issue(w,proposal(TALENT,i,h,w.guard_at(i))):return
	if s.tick>=w.DAY and FEUD not in book.seen:
		for i in s.owners.size():
			if s.owners[i]!=a:continue
			var team=w.officers(i)
			for h in team:
				for k in team:
					if h<k and link(s,h,k)<35 and (TEMPER[h]!=TEMPER[k] or link(s,h,k)<0):
						if issue(w,proposal(FEUD,i,h,k)):return

static func details(w,e):
	var s=w.s
	var a=s.player
	var h=e.h
	var k=e.k
	var name=w.HERO[h].name if h>=0 else ""
	match e.id:
		TALENT:return [name+"慕名来投，愿在本地效力。府中请定礼数。","厚礼延请","本地付 40 钱，入仕，忠诚 +8","礼送归乡","保留在野身份，本地民心 +6"]
		PACT:return ["曹军尚在，孙刘两家使者齐聚。此约将召回双方在途攻势。","合力抗曹","主城付 50 钱，直接结盟五日","各守疆界","保持当前关系，双方往来 −8"]
		LOAN:
			var offer="借出江陵" if a==1 else "接管江陵"
			return ["孙军愿将江陵交刘军代守两日。驻将回营，守军和府库随城移交。",offer,"停工撤舰，期满归还。失城则约止","另议粮饷","城池不动，双方往来 +6"]
		FLOOD:return ["汉水暴涨，关羽驻守襄阳。是否引水冲击对岸营垒？","引水破营","樊城守军损失两成，民心 −15","护堤救民","襄阳民心 +12，关羽忠诚 +5"]
		RAID:
			if a==1:return ["江陵已在刘军手中。船队可扮商旅逼近岸防。","奇袭渡江","信义 −25，弃借约，江陵仍属刘，守军减两成" if s.story.loan else "江陵仍属刘，守军减两成","按兵不动","保留约定，主城粮 +20"]
			return ["江面商船异常，江陵守卒担心孙军乘虚而入。","增设水哨","江陵付 20 钱，得粮 25，民心 +5","听任通行","江陵粮 −30，民心 −6"]
		ESCAPE:return ["关羽兵败，残部来报。麦城退路尚通，急需接应。","派兵救援","驻地付 20 粮，伤愈，疲劳 −40","就地收拢","忠诚 −6，驻地民心 +4"]
		FEUD:return ["%s与%s争论军令，两营将士等候裁决。"%[name,w.HERO[k].name],"置酒调解","本地付 15 钱，亲密 +25，各忠诚 +5","偏袒"+name,"亲密 −40，前者忠 +6，后者忠 −10"]
	return LOCAL[e.id-HIGH]

static func cost(w,e):
	match e.id:
		TALENT:return [40,0,0]
		PACT:return [50,0,0]
		RAID:return [20 if w.s.player==0 else 0,0,0]
		ESCAPE:return [0,20,0]
		FEUD:return [15,0,0]
		HIGH:return [18,0,0]
		DRY:return [0,16,0]
		PLAGUE:return [20,0,0]
		REVOLT:return [25,0,0]
		BANDITS:return [0,0,10]
	return [0,0,0]

static func reason(w,e,choice):
	if not e or w.pending or choice not in [0,1] or not eligible(w,e) or e.until<=w.s.tick:return "局势已变"
	if choice==1:return ""
	var price=cost(w,e)
	if w.s.money[e.at]<price[0]:return "府钱不足"
	if w.s.grain[e.at]<price[1]:return "存粮不足"
	if w.s.men[e.at]<=price[2]:return "驻军不足"
	return ""

static func support(s,i,delta):
	s.economy[i].trust=clampi(s.economy[i].trust+delta,0,100)

# Jiangling changes hands with its garrison, never with officers, captives
# or ships. In-flight columns resolve against the new owner as usual.
static func handover(w,to):
	var s=w.s
	var old=s.owners[7]
	var officers=w.officers(7)
	var city=s.cities[7]
	city.governor=-1
	city.appointed=false
	city.kind=-1
	city.work=0
	city.due=0
	w.Province.capture(w,7)
	s.owners[7]=to
	s.campaign.rest[7]=0
	s.campaign.peak[to]=maxi(s.campaign.peak[to],s.owners.count(to))
	var dest=w.shelter(old,7)
	for h in officers:s.station[h]=dest
	for h in s.station.size():
		if s.careers[h].jail==7:w.Careers.release_officer(w,h)
	if s.navy:
		s.navy.bases[7]=w.Navy.empty()
		w.Navy.reconcile(w)
	s.economy[7].mode=0
	w.Plans.update(w)

static func return_loan(w):
	var s=w.s
	if not s.story or not s.story.loan:return
	var text=""
	if s.owners[7]!=0 or 1 not in s.owners:
		text="江陵易主或孙军失地，借约终止。"
	elif s.story.loan<=s.tick or D.status(s,0,1)!=D.ALLY:
		if s.owners.count(0)>1:
			handover(w,1)
			text="江陵归还孙军。"
		else:text="江陵已为刘军最后据点，借约终止。"
	if text:
		s.story.loan=0
		add(w,3,s.owners[7],7,text)
		w.log_event(text)

static func settle(w,e,first):
	var s=w.s
	var i=e.at
	var h=e.h
	var k=e.k
	match e.id:
		TALENT:
			if first:
				s.station[h]=i
				s.factions[h]=s.player
				loyalty(s,h,8)
				change(s,h,k,20)
				note(w,h,"主动来投，受礼入仕")
			else:support(s,i,6)
		PACT:
			if first:D.sign_pact(w,s.player,1-s.player,D.ALLY)
			else:D.trust(D.pair(s,0,1),-8)
		LOAN:
			if first:
				handover(w,0)
				s.story.loan=s.tick+2*w.DAY
			else:D.trust(D.pair(s,0,1),6)
		FLOOD:
			if first:
				s.men[13]-=s.men[13]/5
				support(s,13,-15)
			else:
				support(s,12,12)
				loyalty(s,0,5)
		RAID:
			if s.player==1:
				if first:
					s.story.loan=0
					if D.status(s,0,1)!=D.WAR:D.act(w,1,0,D.BREAK)
					s.men[7]-=s.men[7]/5
				else:w.Rations.receive(w,D.seat(w,1),20)
			elif first:
				w.Rations.receive(w,7,25)
				support(s,7,5)
			else:
				s.grain[7]=maxi(0,s.grain[7]-30)
				support(s,7,-6)
		ESCAPE:
			if first:
				s.careers[h].wound=0
				s.campaign.fatigue[h]=maxi(0,s.campaign.fatigue[h]-40)
			else:
				loyalty(s,h,-6)
				support(s,i,4)
			s.story.defeat=0
		FEUD:
			change(s,h,k,25 if first else -40)
			loyalty(s,h,5 if first else 6)
			loyalty(s,k,5 if first else -10)
		HIGH,DRY,PLAGUE,REVOLT,BANDITS:
			if first:support(s,i,[6,8,0,4,12,5][e.id-HIGH])
			else:
				support(s,i,[-6,-7,0,-4,-5,0][e.id-HIGH])
				match e.id:
					HIGH:s.grain[i]=maxi(0,s.grain[i]-24)
					DRY:s.people[i]=maxi(1,s.people[i]-60)
					PLAGUE,REVOLT:s.men[i]=maxi(1,s.men[i]-(20 if e.id==PLAGUE else 25))
					BANDITS:
						s.money[i]=maxi(0,s.money[i]-12)
						s.grain[i]=maxi(0,s.grain[i]-15)
		HARVEST:
			w.Rations.receive(w,i,45 if first else 15)
			if not first:support(s,i,10)

static func close(w,e,result):
	var s=w.s
	if e.id<HIGH and e.id not in s.story.seen:s.story.seen.append(e.id)
	s.story.next=s.tick+40
	s.story.current={}
	var text=TITLES[e.id]+" · "+result
	add(w,4 if e.id>=HIGH else 0,s.player,e.at,text,e.h,e.k)
	w.log_event(text)
	return text

static func decide(w,choice):
	var s=w.s
	if not s.story:return ""
	var e=s.story.current
	if reason(w,e,choice):return ""
	var lines=details(w,e)
	if choice==0:
		var price=cost(w,e)
		s.money[e.at]-=price[0]
		s.grain[e.at]-=price[1]
		s.men[e.at]-=price[2]
	settle(w,e,choice==0)
	var result=lines[1+2*choice]+" · "+lines[2+2*choice]
	for h in [e.h,e.k]:
		if h>=0:w.Careers.note(w,h,TITLES[e.id]+" · "+lines[1+2*choice])
	return close(w,e,result)

static func withdraw_stale(w):
	var e=w.s.story.current
	if e and not eligible(w,e):
		close(w,e,"局势有变，议案撤回")

static func advance(w):
	var s=w.s
	var book=s.story
	if not book or w.pending:return
	return_loan(w)
	if s.outcome:
		if book.last!=-2:
			add(w,0,s.player,-1,w.LORD[s.player]+(("达成称霸。" if s.ambition else "统一全境。") if s.outcome>0 else "战局失利。"))
			book.last=-2
			book.current={}
		return
	if book.exiles:return_exiles(w)
	if s.tick%w.DAY==0 and book.last!=s.tick:
		book.last=s.tick
		household(w)
		for a in s.realms.size():
			if a==s.player or a not in s.owners:continue
			var i=D.seat(w,a)
			if s.money[i]<15:continue
			if a==0 and s.economy[i].trust<75:
				s.money[i]-=15
				support(s,i,6)
				add(w,4,a,i,"刘备拨钱赈济，民心 +6。")
			elif a==1 and s.grain[i]<80:
				s.money[i]-=15
				w.Rations.receive(w,i,20)
				add(w,4,a,i,"孙权采买军粮，主城粮 +20。")
			elif a==2 and s.men[i]<160 and s.people[i]>10:
				s.money[i]-=15
				s.men[i]+=10
				s.people[i]-=10
				add(w,4,a,i,"曹操征募乡勇，主城驻军 +10。")
	var e=book.current
	if e and (e.until<=s.tick or not eligible(w,e)):
		if e.id>=HIGH and eligible(w,e):
			settle(w,e,false)
			var lines=details(w,e)
			close(w,e,"逾期 · "+lines[3]+" · "+lines[4])
		else:close(w,e,"议期已过，未执行" if e.until<=s.tick else "局势有变，议案撤回")
	if s.tick%20==0:seek(w)

static func integer(v,lo,hi):
	return typeof(v)==TYPE_INT and v>=lo and v<=hi

static func valid(s,day):
	var b=s.story
	if not b:return s.station.min()>=-4
	var base=initial(true)
	for field in base:
		if typeof(b.get(field))!=typeof(base[field]):return false
	if b.log.size()>400 or b.next<80 or b.next>s.tick+40 or b.loan<0 or b.loan>s.tick+2*day:return false
	if b.loan and (not s.diplomacy.enabled or LOAN not in b.seen):return false
	if b.cycle<0 or b.cycle>s.tick/(day*2) or b.defeat<0 or b.defeat>s.tick or b.last< -2 or b.last>s.tick:return false
	for id in b.seen:
		if not integer(id,0,HIGH-1) or b.seen.count(id)!=1:return false
	for p in b.ties:
		if not integer(p,0,N*N-1) or p%N>=s.station.size() or p/N>=p%N or not integer(b.ties[p],-100,100):return false
	for h in b.teachers:
		if not integer(h,0,s.station.size()-1) or not integer(b.teachers[h],0,s.station.size()-1):return false
	for h in b.teachers:
		var p=h
		for i in s.station.size():
			if not b.teachers.has(p):break
			p=b.teachers[p]
			if p==h:return false
	for h in b.exiles:
		if not integer(h,0,s.station.size()-1) or not integer(b.exiles[h],1,s.tick+2*day):return false
	for h in s.station.size():
		if (s.station[h]==EXILED)!=b.exiles.has(h):return false
		if preload("res://jingzhou/careers.gd").ruler(s,h) and s.station[h]<-4:return false
	for row in b.log:
		if typeof(row)!=TYPE_ARRAY or row.size()!=7:return false
		if not integer(row[0],80,s.tick) or not integer(row[1],0,4) or not integer(row[2],-1,s.realms.size()-1) or not integer(row[3],-1,s.owners.size()-1):return false
		if typeof(row[4])!=TYPE_STRING or row[4].length()>256 or not integer(row[5],-1,s.station.size()-1) or not integer(row[6],-1,s.station.size()-1):return false
	var e=b.current
	if not e:return true
	if not integer(e.get("id"),0,TITLES.size()-1) or e.id in b.seen or not integer(e.get("at"),0,s.owners.size()-1):return false
	if not integer(e.get("until"),s.tick,s.tick+day) or not integer(e.get("h"),-1,s.station.size()-1) or not integer(e.get("k"),-1,s.station.size()-1):return false
	match e.id:
		TALENT:return e.h>=12
		FLOOD:return e.at==13 and e.h==0
		ESCAPE:return e.h==0
		LOAN,RAID:return e.at==7
		FEUD:return e.h>=0 and e.k>=0 and e.h!=e.k
	return true
