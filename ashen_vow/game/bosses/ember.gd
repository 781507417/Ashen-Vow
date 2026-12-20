extends RefCounted
# Original articulated regalia. The fists use identical transforms for telegraphs and contact.
const BODY=preload("res://art/bosses/ember/regalia.png")
const CROWN=preload("res://art/bosses/ember/crown.png")
const COAL=Color("240f25")
const EMBER=Color("ff5835")
const GOLD=Color("ffbf56")
const WHITE=Color("fff4bc")
const FLOOR_Y:=285.0
const REST_Y:=278.0
const RUSH:="裂城拳"
const DROP:="陨铁重锤"
const QUAKE:="双拳焚地"
const ORDER=[RUSH,DROP,QUAKE,DROP,RUSH,QUAKE]
# Original 1x pixel art: cuff, molten hexagonal seal and plated knuckles.
const PALETTE=["160e21","30182e","4c2941","814246","b36548","eb9751","ffd77c","fff1ae","841832","d32d29","ff6427","ffac34"]
const FIST=[
"......00.........................",
"......0600...........00000.......",
"......0576000....00006665600.....",
".00...045bb5600004557755412500...",
".06500024ab74322234432100237660..",
".056465028a5210000111100a6254540.",
".0255a52211003666530003540332120.",
"..023421103066bbb55303230111000..",
"..02898200554aaaaab5301100456550.",
"...028a30463a87128ab4303037754310",
".0001110063aa67677aa5303035422100",
"0156550063aabb777baaa6302011000..",
"0a6bb41063aab66766baa62000365760.",
"0156550063aabb777baaa630203755430",
".0001110063aa67677aa5302015421100",
"...028a30463a87128ab43031021100..",
"..02898200554aaaaab5301210356550.",
"..023421103066bbb553031010375430.",
".0255a52211003666530003210132210.",
".056465028a5210000111100a210000..",
".06500024ab7432223443210022430...",
".00...045bb560000855654320000....",
"......0576000....000022210.......",
"......0600...........0000........",
"......00........................."]
static var iron:Texture2D
var armor:=8
var exposed:=0.0
var next:=0
var from:=Vector2.ZERO
var to:=Vector2.ZERO
var anvil:=0.0
var second:=0.0
var spent:=0
var beats:=0
var last_chip:=-1.0
var rupture:=-10.0

func setup(g):
	g.boss=Vector2(459 if g.p.x<320 else 181,REST_Y)
	g.bface=1 if g.p.x>g.boss.x else -1
	next=0
	armor=8
	spent=0
	beats=0
	last_chip=-1.0
	rupture=-10.0
	build_iron()

static func build_iron():
	if iron==null:
		var img:=Image.create(33,FIST.size(),false,Image.FORMAT_RGBA8)
		for y in FIST.size():
			for x in FIST[y].length():
				var id:="0123456789ab".find(FIST[y][x])
				if id>=0: img.set_pixel(x,y,Color(PALETTE[id]))
		iron=ImageTexture.create_from_image(img)

func body(g)->Rect2:
	return Rect2(g.boss.x-19,g.boss.y-79,38,78)

func status(g)->String:
	if g.phase=="open" or !armor: return "熔甲崩解"
	if g.phase=="shift": return "炎心重铸"
	if (g.p.x-g.boss.x)*g.bface<0: return "背后 · 增伤"
	return "正面熔甲 %d / %d"%[armor,10 if g.rage else 8]

func hint(g)->String:
	match g.move:
		RUSH:return "跳过拳锋或正面格挡"
		DROP:return "红印锁定后跑开 · 不可防"
		QUAKE:return "连跳避开两道震波" if g.rage else "跳过震波 · 不可防"
	return "重击破甲 · 绕背增伤"

func modify(g,amount:int,strong:bool,reflected:bool)->int:
	if g.phase=="open" or armor<=0 or reflected: return amount
	if (g.p.x-g.boss.x)*g.bface<0: return maxi(1,roundi(amount*1.25))
	if g.elapsed-last_chip>0.22:
		last_chip=g.elapsed
		armor=maxi(0,armor-(2 if strong else 1))
		g.burst(g.boss+Vector2(23*g.bface,-41),GOLD,4)
		if !armor:
			rupture=g.elapsed
			exposed=3.8
			g.clash.strain(g,5)
			g.sound.play("guard_break")
			return amount
	return maxi(1,roundi(amount*.65))

func broken(g):
	if armor>0 or g.elapsed-rupture>0.25:
		g.burst(g.boss-Vector2(0,45),GOLD,13)
	rupture=g.elapsed
	armor=0
	exposed=.48
	spent=0
	beats=0
	g.boss.y=REST_Y

func shift(g,k:float):
	armor=10
	next=2
	spent=0
	beats=0
	g.boss.y=REST_Y-35*sin(PI*k)

func mark(g):
	anvil=clampf(g.p.x,34,606)
	# The second brand always leaves room to escape towards arena centre
	# when the player is already close to the wall.
	var side:float=1 if anvil<320 else -1
	second=clampf(anvil+side*92,34,606)

func step(g,dt:float,k:float):
	exposed=maxf(0,exposed-dt)
	if !armor and exposed<=0:armor=10 if g.rage else 8
	match g.phase:
		"wait":
			var gap:float=g.p.x-g.boss.x
			if absf(gap)>18: g.bface=1 if gap>0 else -1
			if absf(gap)>92:
				g.boss.x+=g.bface*minf(absf(gap)-92,dt*(100 if g.rage else 71))
			g.boss.y=REST_Y+sin(g.clock*3.4)*3
			if g.timer<=0:
				g.move=g.clash.choose(g,([DROP,RUSH,QUAKE,RUSH,DROP,QUAKE] if g.rage else ORDER)[next%ORDER.size()])
				next+=1
				from=g.boss
				to=Vector2(clampf(from.x+g.bface*(216 if g.rage else 172),42,598),REST_Y)
				mark(g)
				spent=0
				beats=0
				g.transition("charge",({RUSH:0.87,DROP:1.21,QUAKE:1.04}[g.move])*(0.92 if g.rage else 1.0))
		"charge":
			g.boss.y=lerpf(from.y,REST_Y-6,smoothstep(0,1,k))
			if g.move==DROP and k<0.34: mark(g)
			if g.timer<=0:
				g.transition("active",{RUSH:0.54,DROP:0.87 if g.rage else 0.59,QUAKE:2.36 if g.rage else 1.91}[g.move])
		"active":
			var age:float=g.span-g.timer
			match g.move:
				RUSH:
					g.boss=Vector2(from.x,REST_Y-6).lerp(to,smoothstep(0,0.76,k))
					var fist:=hand(g,0)
					if k<0.80 and !(spent&1) and overlaps(g,Rect2(fist-Vector2(27,21),Vector2(54,42))):
						spent|=1
						g.damage(19 if !g.rage else 23,null,-g.bface)
				DROP:
					for j in (2 if g.rage else 1):
						var u:=age-0.29*j
						if u<0.11 or u>0.33: continue
						var x:=anvil if j==0 else second
						if u>=0.19:beat(g,j,Vector2(x,FLOOR_Y))
						var y:float=hand(g,j).y+25
						if !(spent&(1<<j)) and overlaps(g,Rect2(x-33,y-62,66,62)):
							spent|=1<<j
							g.damage(24,null,0,"bypass")
							if g.phase!="active":return
				QUAKE:
					for j in (2 if g.rage else 1):
						var u:=age-0.16-j*0.71
						if u<0:continue
						beat(g,j,g.boss)
						var d:=wave_radius(g,u)
						var ground:=Rect2(g.boss.x-61,FLOOR_Y-32,122,32)
						var hit:=u<0.17 and overlaps(g,ground)
						for s in [-1,1]:
							hit=overlaps(g,Rect2(g.boss.x+s*d-13,FLOOR_Y-22,26,22)) or hit
						if hit and !(spent&(1<<j)):
							spent|=1<<j
							g.damage(17,null,0,"bypass")
							if g.phase!="active":return
			if g.phase=="active" and g.timer<=0: g.transition("recover",0.38 if g.rage else 0.55)
		"recover":
			g.boss.y=move_toward(g.boss.y,REST_Y,dt*25)
			if g.timer<=0: g.transition("wait",0.24 if g.rage else 0.37)

func overlaps(g,zone:Rect2)->bool:
	return g.contact.incoming(g,zone)

func beat(g,j:int,where:Vector2):
	if beats&(1<<j):return
	beats|=1<<j
	if g.move==DROP:g.arena.scorch(where.x)
	g.shake=maxf(g.shake,4)
	g.sound.play("quake")
	g.burst(where-Vector2(0,7),EMBER,11)

func wave_radius(g,u:float)->float:
	return 38+u*(391 if g.rage else 341)

func hand(g,j:int)->Vector2:
	var d:int=g.bface
	var side:int=d if !j else -d
	var idle:Vector2=g.boss+Vector2(side*42,-32+5*sin(g.clock*3.4+j*PI))
	if g.phase=="open":return g.boss+Vector2(side*43,-12)
	if g.phase=="shift":
		var u:float=1-g.timer/g.span
		var theta:float=TAU*smoothstep(0,1,u)+j*PI
		var arc:=Vector2(cos(theta)*63*d,-45+sin(theta)*38)
		return idle.lerp(g.boss+arc,smoothstep(0,.24,minf(u,1-u)))
	var charge:bool=g.phase=="charge"
	if !charge and g.phase!="active":return idle
	var k:=clampf(1-g.timer/g.span,0,1)
	var age:float=g.span-g.timer
	var extend:=smoothstep(0,0.74,k) if charge else 1.0
	match g.move:
		RUSH:
			var dest:Vector2=g.boss+Vector2(d*(29 if !j else -51),-54 if !j else -41)
			if charge:return idle.lerp(dest,extend)
			if !j:dest=dest.lerp(g.boss+Vector2(d*62,-27),smoothstep(0,.14,k))
			return dest.lerp(idle,smoothstep(.73,1,k))
		DROP:
			if j and !g.rage:return idle
			var x:=anvil if !j else second
			var dest:=Vector2(x,123)
			if charge:return idle.lerp(dest,extend)
			var u:=age-j*.29
			dest.y=lerpf(123,FLOOR_Y-21,smoothstep(0,.2,u))
			return dest.lerp(idle,smoothstep(.33,.59,u))
		QUAKE:
			var dest:Vector2=g.boss+Vector2(side*45,-102)
			if charge:return idle.lerp(dest,extend)
			var u:=age
			var raised:float=g.boss.y-102
			if g.rage and age>.37:
				u=age-.71
				raised=lerpf(FLOOR_Y-21,168,smoothstep(.37,.69,age))
			dest.y=lerpf(raised,FLOOR_Y-21,smoothstep(0,.16,u))
			return dest.lerp(idle,smoothstep(.34,.66,u))
	return idle

static func core(a,p:Vector2,d:int,scale:float,t:float,state:int,tint:Color,lean:float,heat:float):
	var n:=int(t*10)%8
	var anchor:=p+Vector2(0,-51)*scale
	a.draw_set_transform(anchor.round(),lean*d,Vector2(d,1)*scale)
	a.draw_texture_rect_region(BODY,Rect2(-56,-42,112,96),Rect2(n*112,state*96,112,96),tint)
	if state!=2:
		var off:=Vector2(2 if state else 0,roundf(sin(t*6))-(2 if state else 0))
		a.draw_texture(CROWN,Vector2(-32,-51)+off,tint)
		for s in [-1,1]:
			a.draw_line(off+Vector2(s*5,-20),off+Vector2(s*(8+heat*5),-21),Color(GOLD,heat*.69),1)
	a.draw_set_transform(Vector2.ZERO)

static func gauntlet(a,p:Vector2,d:int,scale:float,angle:float,heat:float,alpha:=1.0,ink:=Color.WHITE):
	a.draw_set_transform(p.round(),d*angle,Vector2(d,1)*scale)
	a.draw_texture(iron,Vector2(-16,-12),Color(1.0+heat*.49,.94+heat*.25,.96+heat*.16,alpha)*ink)
	for j in 4:
		var v:=Vector2.from_angle(j*PI*.5)
		a.draw_line(Vector2(-4,0)+v,Vector2(-4,0)+v*4,Color(WHITE,.65*heat*alpha),1)
	a.draw_set_transform(Vector2.ZERO)

static func corona(a,center:Vector2,r:float,clock:float,bright:float):
	var color:=Color(EMBER,bright)
	for i in 12:
		var start:=i*TAU/12.0+clock*.32
		var v:=Vector2.from_angle(start)
		var offset:=1.16 if i%3 else 1.24
		a.draw_arc(center,r,start+.025,start+.46,8,color,maxf(r/29,1))
		a.draw_line((center+v*r*.92).round(),(center+v*r*offset).round(),Color(GOLD,bright),maxf(1.0,r/28))
		if i%3==0:
			var end:Vector2=(center+v*r*1.32).round()
			var radius:=maxf(1,roundf(r*.052))
			a.draw_rect(Rect2(end-Vector2.ONE*radius,Vector2.ONE*2*radius),Color(WHITE,bright))

static func emblem(a,center:Vector2,scale:float,clock:float):
	build_iron()
	var feet:=center+Vector2(0,58)*scale
	corona(a,center-Vector2(0,19)*scale,29*scale,clock,.84)
	core(a,feet,1,scale,clock,0,Color.WHITE,0,.62)
	for s in [-1,1]:
		var q:=Vector2(s*42,19+3*sin(clock*3.6)*s)
		gauntlet(a,center+q*scale,s,1.46*scale,-.17,.48)

func paint(a,g):
	var t:float=g.clock
	var d:int=g.bface
	var p:Vector2=g.boss+g.clash.displacement(g)
	var age:float=maxf(0,g.span-g.timer)
	var k:=clampf(age/g.span,0.0,1.0)
	var dead:bool=g.bhp<=0
	var charge:bool=g.phase=="charge"
	var active:bool=g.phase=="active"
	var armor_down:bool=g.phase=="open" or !armor
	var shifting:bool=g.phase=="shift"
	var death:float=g.encounter.death if dead else 0.0
	var fade:=1-smoothstep(0,0.53,death)
	if dead and death>.86:return
	var intensity:=.3+.15*sin(t*4.0)
	if charge or shifting:intensity+=.68*k
	if g.rage:intensity+=.22
	if armor_down:intensity*=.32
	var center:=p-Vector2(0,74)
	a.shadow(Vector2(p.x,FLOOR_Y),33)
	a.light(center,74+intensity*14,Color(EMBER,fade*.35*intensity))
	if !armor_down:
		corona(a,center,31,t*(2.5 if shifting else 1.0),fade*(.42+.38*intensity))
	if g.rage and !dead:
		for i in 19:
			var h:=fposmod(t*56+i*23,83)
			var v:=p+Vector2(25*sin(t+i*2.42)+5*sin(t*4+i*2.2),-h-14)
			a.draw_rect(Rect2(v.round(),Vector2(1+i%2,2+i%3)),Color(GOLD,.79-h*.009))
	# Visible seal fragments split off the armor arc on break.
	var elapsed:float=g.elapsed-rupture
	if elapsed<.43:
		for i in 9:
			var dr:=Vector2.from_angle((i-4)*.33)
			dr.x*=d
			var shard:=p-Vector2(0,42)+dr*(33+116*elapsed)+Vector2(0,elapsed*elapsed*244)
			if shard.y<FLOOR_Y:
				a.draw_line(shard,shard-dr*(8-i%4),Color(GOLD,1-elapsed/.43),2)
	var tint:=Color(1.16,.85,.7) if g.rage else Color(1.06,1,.96)
	if g.bhurt>.03:tint=Color(1.58,1.4,1.32)
	var lean:float=-g.clash.drift*d*.017
	if charge: lean=-.14*smoothstep(0,.67,k)
	elif active: lean=lerpf(-.14,.23,smoothstep(0,.14,k))*(1-smoothstep(.32,.84,k))
	elif armor_down: lean=.28*sin(k*PI)
	elif dead: lean=death*.65
	tint.a=fade if dead else 1.0
	core(a,p+Vector2(0,death*35 if dead else 0.0),d,1,t,2 if armor_down or dead else 1 if charge or active else 0,tint,lean,intensity)
	if !dead and armor>0 and !shifting:
		var mx:=p-Vector2(0,42)
		var spin:=0.0 if d==1 else PI
		var segments:=10 if g.rage else 8
		var arc:=2.34/segments
		for j in segments:
			var theta:=spin+(j-segments*.5)*arc
			a.draw_arc(mx,33,theta+.01,theta+arc-.01,6,COAL,4)
			a.draw_arc(mx,33,theta+.035,theta+arc-.035,6,GOLD if j<armor else Color("873341"),2)
			if j<armor:
				var q:Vector2=(mx+Vector2.from_angle(theta+arc*.5)*33).round()
				a.draw_rect(Rect2(q-Vector2.ONE,Vector2(2,2)),WHITE)
	for i in 2:
		var hd:int=d if i==0 else -d
		var fist:=hand(g,i)
		var turn:float=-.14+.11*sin(t*3.4+i*PI)
		if dead:
			fist=p+Vector2(hd*(39+death*71),-35+death*death*220)
			turn+=death*2.7
		elif armor_down:turn=.52
		elif g.move in [DROP,QUAKE] and (charge or active) and (!i or g.rage or g.move==QUAKE):
			var angle_weight:=smoothstep(.1,.72,k) if charge else 1.0
			if active:
				var delta:=age-.29*i if g.move==DROP else age-1.06 if g.rage else age-.35
				angle_weight=1-smoothstep(.28,.55,delta)
			turn=lerpf(turn,PI*.5,angle_weight)
		if !dead and !armor_down:
			var anchor:=p+Vector2(hd*15,-44)
			var length:=anchor.distance_to(fist)
			if length>22:
				for j in range(4,int(length-13),6):
					var pt:=anchor.lerp(fist,j/length)
					a.draw_rect(Rect2(pt.round()-Vector2.ONE,Vector2(3,3)),COAL)
					a.draw_rect(Rect2(pt.round(),Vector2(2,2)),GOLD if j%12==4 else EMBER)
		var heat:=fade*intensity
		if armor_down:heat=0
		a.light(fist,38,Color(EMBER,heat*.53))
		gauntlet(a,fist,hd,1.46,turn,heat,fade)
		if heat>.68 and !dead:
			for j in 5:
				var ray:=Vector2.from_angle(j*TAU/5+t*2)
				var dist:=18+fposmod(11*j-t*49,21)
				a.draw_line((fist+ray*dist).round(),(fist+ray*(dist+4)).round(),Color(GOLD,heat*.81),1)

func warning(a,g):
	if g.bhp<=0 or g.phase not in ["charge","active"]:return
	var d:int=g.bface
	var p:Vector2=g.boss
	var t:float=g.clock
	var age:float=g.span-g.timer
	var charge:bool=g.phase=="charge"
	var k:=clampf(age/g.span,0,1)
	var light:=Color(WHITE,.73+.21*sin(t*19))
	match g.move:
		RUSH:
			if charge:
				var span:float=absf(to.x-p.x)+87
				var edge:=Vector2(p.x,FLOOR_Y-3)
				var stop:=Vector2(p.x+d*span,FLOOR_Y-3)
				a.draw_rect(Rect2(minf(edge.x,stop.x),edge.y-43,span,43),Color(EMBER,.06+.11*k))
				a.draw_line(edge,stop,EMBER,2)
				a.draw_line(edge,edge.lerp(stop,k),WHITE,1)
				for i in range(0,int(span)-20,26):
					var m:=edge+Vector2(d*(i+fposmod(t*60,20)),-19)
					a.draw_polyline(PackedVector2Array([m+Vector2(-d*7,-5),m,m+Vector2(-d*7,5)]),light,2)
			elif k<.79:
				var fist:=hand(g,0)
				for j in 6:
					var tip:=fist+Vector2(d*7,j*6-16)
					a.draw_line(tip-Vector2(d*20,0),tip-Vector2(d*(45+j%3*11),0),Color(EMBER,.57),1)
		DROP:
			for i in (2 if g.rage else 1):
				var x:=anvil if i==0 else second
				var u:=age-.29*i
				if !charge and u>.18:
					var split:=clampf((u-.18)/.30,0,1)
					for side in [-1,1]:
						var tip:=Vector2(x+side*(12+split*42),FLOOR_Y-3)
						a.draw_line(Vector2(x,FLOOR_Y-1),tip,Color(GOLD,1-split),2)
						var end:=tip+Vector2(side*9,-sin(split*PI)*29)
						a.draw_line(tip,end,Color(EMBER,1-split),4)
						a.draw_line(tip,end,Color(WHITE,1-split),1)
				if !charge and u>.36:continue
				var c:=GOLD if charge and k<.34 else EMBER
				a.draw_rect(Rect2(x-33,110,66,175),Color(c,.08+.09*k))
				a.draw_rect(Rect2(x-33,282,66,3),c)
				a.draw_rect(Rect2(x-33,282,66*(k if charge else 1.0),1),WHITE)
				for s in [-1,1]:
					a.draw_line(Vector2(x+s*33,110),Vector2(x+s*33,284),c,1)
				for j in 3:
					var m:=Vector2(x,160+j*32+fposmod(t*52,25))
					a.draw_polyline(PackedVector2Array([m+Vector2(-6,-6),m,m+Vector2(6,-6)]),light,2)
		QUAKE:
			if charge:
				for s in [-1,1]:
					var start:=Vector2(p.x,FLOOR_Y-3)
					var end:=Vector2(640 if s>0 else 0,FLOOR_Y-3)
					a.draw_line(start,end,Color(EMBER,.78),2)
					a.draw_line(start,start.lerp(end,k),WHITE,1)
					for j in range(0,int(absf(end.x-start.x)),30):
						var tip:=Vector2(p.x+s*j,FLOOR_Y-14-4*sin(t*10))
						a.draw_polyline(PackedVector2Array([tip+Vector2(-5,5),tip,tip+Vector2(5,5)]),light,1)
			else:
				for i in (2 if g.rage else 1):
					var u:=age-.16-i*.71
					if u<0:continue
					for s in [-1,1]:
						var x:float=p.x+s*wave_radius(g,u)
						if x< -42 or x>682:continue
						a.light(Vector2(x,274),29,Color("ff5c2fa4"))
						for j in 6:
							var root:=Vector2(x-s*(j*6-8),FLOOR_Y)
							var tip:=root+Vector2(-s*(3+j),-23+3*j+2*sin(t*22+j))
							a.draw_colored_polygon(PackedVector2Array([root-Vector2(6,0),tip,root+Vector2(6,0)]),EMBER)
							a.draw_line(root,root.lerp(tip,.7),WHITE if j<2 else GOLD,2)
