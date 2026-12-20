extends RefCounted
# Platforms are one-way surfaces. A single integer-space snapshot drives
# player support, air attack prediction, switch reach and visible tiles.
const SHEET=preload("res://art/bosses/arena.png")
const TONE=[Color("ffaaf7"),Color("ffb85e"),Color("75faff"),Color("83ffbc")]
const GUIDE=["侧台敲钟，反弹三秒内的散射","升降台开闸，引魔君入水破甲","摆台逆转星盘，迟滞首领与星针","献祭浮桥净毒，引诱下一次潜袭"]
const ACTION=["敲钟反弹","开闸淬甲","逆转星盘","献桥引螭"]
const DELAY=[10.0,9.0,13.0,9.0]
const AQUA=Color("87f2ff")
const HOT=Color("ff6434")
var id:=-1
var time:=0.0
var phase_clock:=0.0
var platforms:Array=[]
var previous:Array=[]
var cooldown:=0.0
var effect:=0.0
var origin:=Vector2.ZERO
var done:=false
var heat:Array=[]
var bait:=-1.0
var collapsed:=-1
var restore_at:=0.0
var pulse:=0.0
var reflected:=0

func reset(index:int):
	id=index
	time=0
	phase_clock=0
	cooldown=0
	effect=0
	done=false
	heat.clear()
	bait=-1
	collapsed=-1
	pulse=0
	reflected=0
	previous=[]
	layout()

func layout():
	var swing:=sin(phase_clock)
	match id:
		-1:platforms=[Rect2(58,209,100,12),Rect2(482,209,100,12)]
		0:platforms=[Rect2(55,225,112,9),Rect2(473,211,112,9),Rect2(280,162,80,9)]
		1:platforms=[Rect2(99,213+roundf(27*swing),112,9),Rect2(429,213-roundf(27*swing),112,9)]
		2:
			var dx:=roundf(75*swing)
			var dy:=roundf(17*cos(phase_clock))
			platforms=[Rect2(110+dx,214+dy,80,8),Rect2(450+dx,214-dy,80,8),Rect2(264,155,112,8)]
		3:
			platforms=[Rect2(52,227,80,10),Rect2(508,227,80,10),Rect2(174,192,112,10),Rect2(354,192,112,10)]
			if collapsed>=0:platforms[collapsed]=Rect2()

func floor_below(g,x:float,y:float,swept:=false)->float:
	var below:float=g.FLOOR_Y
	if g.mode=="haven":return below
	for i in platforms.size():
		var r:Rect2=platforms[i]
		var top:=r.position.y
		if swept and !g.grounded and i<previous.size():
			top=maxf(top,previous[i].position.y)
		if r.size.x>0 and x>=r.position.x and x<=r.end.x and y<=top+.01:
			below=minf(below,r.position.y)
	return below

func support(g)->int:
	if !g.grounded:return -1
	for i in platforms.size():
		var r:Rect2=platforms[i]
		if r.has_area() and g.p.x>=r.position.x and g.p.x<=r.end.x and absf(g.p.y-r.position.y)<.1:return i
	return -1

func station(i:int)->bool:
	return i>=0 and (i>=2 if id==3 else i<2)

func anchor(i:int)->Vector2:
	var r:Rect2=platforms[i]
	var side:=1 if r.position.x<320 else -1
	return Vector2(r.get_center().x-side*(r.size.x*.5-16),r.position.y-17)

func prompt(g)->String:
	if id<0 or g.mode!="fight" or g.arcade.delay>=0 or g.phase=="shift":return ""
	var i:=support(g)
	if !station(i):return ""
	if id==3 and bait>=0:return "诱饵已放置"
	if cooldown>0:return "%s  %.1f"%[ACTION[id],cooldown]
	return ACTION[id]

func use(g)->bool:
	if prompt(g).is_empty():return false
	if cooldown>0 or g.hurt>0 or (id==3 and bait>=0):return true
	var i:=support(g)
	origin=anchor(i)
	cooldown=DELAY[id]
	effect=[3.0,3.2,3.2,.86][id]
	done=false
	g.sound.play(["switch_bell","switch_sluice","switch_clock","switch_bait"][id])
	g.burst(origin,TONE[id],12)
	match id:
		0:
			reflected=0
			g.message("圣钟回响  ·  反弹散射 3 秒")
		1:
			origin.x=platforms[i].get_center().x
			g.message("冷却水幕  ·  引入水中削甲")
			heat.clear()
		2:g.message("停星  ·  摆台静止，首领减速")
		3:
			origin.x=platforms[i].get_center().x
			bait=origin.x
			collapsed=i
			restore_at=time+6.0
			platforms[i]=Rect2()
			g.encounter.actor.pools.clear()
			g.grounded=false
			g.vel.y=-186
			g.jumps_used=1
			g.jumps=1+g.stats.triple
			g.message("毒潭净化  ·  远离诱饵，等骨螭扑咬")
	return true

func slowed()->bool:
	return id==2 and effect>0

func reflects(g,b)->bool:
	if id!=0 or effect<=0 or b.friend or b.kind!=-1:return false
	# Let new bolts leave the casting hand before the bell turns them.
	if b.age<.16 and b.p.distance_to(g.p-Vector2(0,24))>30:return false
	g.burst(b.p,TONE[0],4)
	b.friend=true
	b.v=b.p.direction_to(g.enemy_body(null).get_center())*450
	b.dmg=19
	b.kind=-2
	b.strong=false
	b.skill=false
	b.age=0.0
	reflected+=1
	if reflected==1:
		g.sound.play("parry_0",-4)
		g.clash.strain(g,3)
	return true

func scorch(x:float):
	if id==1 and effect<=0:heat.append({x=x,age=0.0,hit=false})

func snare(g,x:float)->bool:
	if bait<0 or absf(bait-x)>1:return false
	bait=-1
	pulse=.54
	g.burst(Vector2(x,268),TONE[3],18)
	g.sound.play("guard_break")
	g.message("骨刺反噬  ·  削韧 9 格")
	return g.clash.strain(g,9)

func tick(g,dt:float):
	previous=[]
	if id<0 or g.phase=="shift":return
	time+=dt
	cooldown=maxf(0,cooldown-dt)
	effect=maxf(0,effect-dt)
	pulse=maxf(0,pulse-dt)
	if id==1 or id==2:
		var i:=support(g)
		previous=platforms
		var prev:Vector2=platforms[i].position if i>=0 else Vector2.ZERO
		if !slowed():phase_clock+=dt*(1.15 if id==1 else .88)*(1.18 if g.rage else 1.0)
		layout()
		if i>=0:
			g.p+=platforms[i].position-prev
			g.p.x=clampf(g.p.x,17,623)
	if id==3 and collapsed>=0 and time>=restore_at:
		collapsed=-1
		layout()
	if id!=1:return
	if effect>0 and !done and absf(g.boss.x-origin.x)<=66:
		done=true
		var smith=g.encounter.actor
		smith.armor=0
		smith.rupture=g.elapsed
		smith.exposed=4.0
		g.burst(g.boss-Vector2(0,48),AQUA,19)
		g.sound.play("guard_break")
		g.message("淬裂  ·  熔甲剥落")
		g.clash.strain(g,6)
	for j in range(heat.size()-1,-1,-1):
		var zone=heat[j]
		zone.age+=dt
		if zone.age>=3.05:heat.remove_at(j)
		elif !zone.hit and zone.age>=.9 and g.contact.incoming(g,Rect2(zone.x-34,274,68,11)):
			zone.hit=true
			g.damage(13,null,0,"bypass")
			if g.mode!="fight":return

func paint(a,g):
	var crypt=g.get_node("Stage/Crypt")
	if id<0:
		for r in platforms:crypt_ledge(a,crypt,r)
		return
	var c:Color=TONE[id]
	for x in range(-64,704,64):
		a.draw_texture_rect_region(SHEET,Rect2(x,285,64,14),Rect2(56,176+14*id,64,14))
	var ready:=cooldown<=0 and !(id==3 and bait>=0)
	if id==1:
		for z in heat:
			var x:float=z.x
			var hot:bool=z.age>=.9 and !z.hit
			var k:=clampf(z.age/.9,0,1)
			var color:=HOT if !z.hit else Color("813f3c")
			a.draw_rect(Rect2(x-34,274,68,11),Color(color,.39 if hot else .12))
			a.draw_rect(Rect2(x-34*k,282,68*k,3),color)
			for j in 18:
				var h:=roundf((6+4*cos(j*2.6+time*13))*(1 if hot else .38))
				a.draw_rect(Rect2(x-34+j*4,284-h,2,h),Color("ffeb75") if hot else color)
	for i in platforms.size():
		var r:Rect2=platforms[i]
		if !r.has_area():continue
		var y:float=r.position.y
		var x:float=r.get_center().x
		if id==1:
			for s in [-1,1]:
				for j in range(int(y)-4,49,-7):
					var link:=Vector2(x+s*43,j)
					a.draw_rect(Rect2(link-Vector2(2,3),Vector2(5,7)),Color("271528"))
					a.draw_rect(Rect2(link-Vector2(1,2),Vector2(3,5)),Color("9e5246"),false)
					a.draw_rect(Rect2(link+Vector2(0,2),Vector2(1,4)),c)
		elif id==2 and i<2:
			var axis:=Vector2(150 if i==0 else 490,214)
			a.draw_line(axis-Vector2(77,0),axis+Vector2(77,0),Color(c,.25))
			for j in 9:a.draw_rect(Rect2(axis+Vector2(j*19-76,-2),Vector2(1,5)),Color(c,.57))
			a.light(Vector2(x,y+9),36,Color(c,.28))
		elif id==3:
			for s in [-1,1]:
				for j in 6:
					var pos:=Vector2(x+s*(r.size.x*.33+4*sin(j*1.6+time)),y+19+5*j).round()
					a.draw_line(pos,pos+Vector2(s*3,4),Color("459373",.78),2)
					if j%2:a.draw_rect(Rect2(pos,Vector2(2,2)),c)
		var src:=Rect2(112 if r.size.x==80 else 0,40*id,r.size.x,40)
		a.draw_texture_rect_region(SHEET,Rect2(r.position,src.size),src)
		if !station(i):continue
		var loc:=anchor(i)
		var lit:=ready or (effect>0 and absf(origin.x-x)<60)
		if lit:a.light(loc,24+3*sin(4*time),Color(c,.48))
		a.draw_texture_rect_region(SHEET,Rect2(loc-Vector2(20,20),Vector2(40,40)),Rect2(192,40*id,40,40),Color.WHITE if lit else Color("77677f"))
		if ready:
			var tip:=loc-Vector2(0,22+roundf(2*sin(time*5)))
			for s in [-1,1]:a.draw_line(tip,tip+Vector2(4*s,-4),c,2)
		elif cooldown>0:
			a.draw_rect(Rect2(loc.x-14,y-3,28,2),Color("170f22"))
			a.draw_rect(Rect2(loc.x-14,y-3,roundf(28*(1-cooldown/DELAY[id])),2),c)
	if effect>0:
		match id:
			0:
				for j in 3:
					var k:=fposmod(3-effect+j*.32,1.0)
					a.draw_arc(origin,k*315,0,TAU,68,Color(c,.64*(1-k)),2)
			1:
				for j in 26:
					var x:=origin.x-65+j*5
					var y:=80+fposmod(89*j+time*245,198)
					a.draw_line(Vector2(x,y),Vector2(x,minf(285,y+13)),Color(AQUA,.43))
				a.draw_rect(Rect2(origin.x-66,282,132,3),AQUA)
			2:
				for n in 12:
					var d:=Vector2.from_angle(n*TAU/12-time*.6)
					a.draw_line(origin+21*d,origin+26*d,c)
			3:
				for j in 12:
					var t:=.86-effect
					var p:Vector2=origin+Vector2(j*9-49,15+210*t*t-j*3*t)
					if p.y<285:a.draw_line(p,p+Vector2(4,6),c,3)
	if id==3 and (bait>=0 or pulse>0):
		var p:=Vector2(origin.x,284)
		a.light(p-Vector2(0,10),40,Color(c,.6))
		for j in range(-3,4):
			var h:=12+4*cos(time*6+j)+pulse*(100-10*absi(j))
			a.draw_line(p+Vector2(j*9,0),p+Vector2(j*6,-h),c,3)
			a.draw_line(p+Vector2(j*9-1,0),p+Vector2(j*6,-h),Color("fffac9"))

func crypt_ledge(a,crypt,r:Rect2):
	a.draw_texture_rect_region(crypt.STONE,r,Rect2(496,128,100,16))
	a.draw_rect(Rect2(r.position,Vector2(100,1)),Color("e59872"))
