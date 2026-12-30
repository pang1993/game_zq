extends RefCounted

# Each chapter keeps its own closing balance, even if the war continues.
static func initial():
	return {"trend":[],"intel":{},"water":[0,0,0],"sunk":[0,0,0],"attrition":[0,0,0]}

static func sample(s):
	var op=s.operations
	var d=op.book
	var row=[s.tick]
	for f in 3:
		row.append_array([s.owners.count(f),s.campaign.battles[f],s.campaign.wins[f],s.campaign.losses[f],d.water[f],d.sunk[f],d.attrition[f]])
	if d.trend and d.trend.back()[0]==s.tick:d.trend.pop_back()
	d.trend.append(row)

static func observe(s,i):
	s.operations.book.intel[i]=[s.tick,s.owners[i],s.men[i],s.grain[i]]

static func old_report(s,i):
	var r=s.operations.book.intel.get(i)
	if not r or r[1]!=s.owners[i]:return "敌情不明，遣斥候侦察"
	return "旧报 %.1f 时前  ·  兵 %d  粮 %d"%[(s.tick-r[0])/10.,r[2],r[3]]

static func naval(s,p,r,rows):
	if not s.operations or s.operations.result:return
	var d=s.operations.book
	for side in 2:
		var f=p.sides[side]
		if p.orders[side]!=null:d.water[f]+=p.orders[side].men-rows[side].men
		d.sunk[f]+=r.hulls[side].count(0)

static func numbers(a,n):
	return typeof(a)==TYPE_ARRAY and a.size()==n and a.all(func(x):return typeof(x)==TYPE_INT and x>=0 and x<=100000000)

static func valid(s):
	var d=s.operations.get("book")
	if typeof(d)!=TYPE_DICTIONARY or typeof(d.get("intel"))!=TYPE_DICTIONARY or typeof(d.get("trend"))!=TYPE_ARRAY or d.trend.size()>60:return false
	for key in ["water","sunk","attrition"]:
		if not numbers(d.get(key),3):return false
	for i in d.intel:
		var r=d.intel[i]
		if typeof(i)!=TYPE_INT or i not in range(22) or not numbers(r,4) or r[0]>s.tick or r[1]>2:return false
	var prev=0
	for r in d.trend:
		if not numbers(r,22) or r[0]<=prev or r[0]>s.tick or r[1]+r[8]+r[15]!=22:return false
		prev=r[0]
	return true

static func draw(u,w,offset):
	var rows=w.s.operations.book.trend
	if not rows:
		u.txt("旧档未记录结算时的战况",720,437,24,u.DIM,1)
		return
	var n=rows.size()
	var k=maxi(0,n-1-offset)
	var row=rows[k]
	u.label("三军消长",102,219,25,u.PAPER)
	u.txt("据点数    /    每六时留档，战役结束后封存",302,219,17,u.DIM)
	for y in [0,5,10,15,20]:
		u.txt(str(y),120,485-y*10,16,u.DIM,2)
		u.rule(138,485-y*10,1162)
	for f in 3:
		var a=1+7*f
		var color=w.COLOR[f].lightened(.36)
		var prev=Vector2.ZERO
		for j in n:
			var p=Vector2(140+1155.*j/maxi(n-1,1),485-rows[j][a]*10+2*f)
			if j:u.draw_line(prev,p,color,3,true)
			if j==k:u.diamond(p.x,p.y,8,color)
			prev=p
		var y=561+f*56
		u.box(Rect2(102,y-22,1220,46),w.COLOR[f].darkened(.7),u.EDGE)
		u.label(w.LORD[f],122,y,20,color)
		u.txt("据点 %2d    陆战 %d 胜 / %d 场    陆损 %d    舟师减员 %d    沉船 %d    围困断粮减员 %d"%[row[a],row[a+2],row[a+1],row[a+3],row[a+4],row[a+5],row[a+6]],244,y,18,u.PAPER)
	u.txt("第 %d 日  %02d 时   ·   第 %d / %d 份   ·   陆损含伤兵与溃兵"%[row[0]/240+1,row[0]%240/10,k+1,n],104,761,18,u.GOLD)
