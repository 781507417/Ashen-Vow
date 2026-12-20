extends RefCounted
# 噬渊骨螭. Coordinates use g.boss as the ground point directly under
# the jaw. Only the skull and fore-neck take damage, not the trailing bones.
const ATLAS=preload("res://art/bosses/wyrm/ossuary.png")
const HEAD=Rect2(0,0,101,65)
const JAW=Rect2(102,0,55,30)
const ORB=Rect2(161,3,23,23)
const SPLASH=Rect2(104,34,57,21)
const JADE=Color("65fca9")
const ACID=Color("d9ff75")
const BONE=Color("f9e1b0")
const HAZARD=Color("ff765b")
const FLOOR_Y:=285.0
const HUNT:="潜渊噬咬"
const POISON:="蚀骨毒沼"
const RAM:="裂岩突进"
const WHIP:="骨刺扫地"
const ORDER=[HUNT,POISON,RAM,WHIP]
var roots:=[]
var pools:=[]
var start:=Vector2.ZERO
var aim:=0.0
var edge:=0.0
var distance:=0.0
var hidden:=false
var spent:=false
var bend:=0.0
var gape:=0.0
var tilt:=0.0
var lift:=0.0
var sink:=0.0
var smash:=0.0
var arc_from:=Vector2.ZERO

func setup(g):
	g.boss.y=FLOOR_Y
	g.bface=1 if g.boss.x<g.p.x else -1

func body(g)->Rect2:
	if hidden: return Rect2(-1000,-1000,0,0)
	return Rect2(g.boss.x-32,g.boss.y-63-lift,64,60+lift)

func modify(_g,amount:int,_strong:bool,_reflected:bool)->int:
	return 0 if hidden else amount

func broken(g):
	hidden=false
	g.boss.y=FLOOR_Y
	roots.clear()
	pools.clear()
	bend=0
	sink=0
	gape=0
	tilt=0
	lift=0
	smash=0

func shift(g,k:float):
	if k<=0: broken(g)
	lift=sin(PI*k)*31
	tilt=-sin(PI*k)*0.54
	gape=sin(PI*k)*0.48
	bend=sin(PI*k)*12
	if k>0.25 and k<0.65: g.burst(g.boss+Vector2(18*g.bface,-60-lift),JADE,1)

func hint(g)->String:
	match g.move:
		HUNT: return "锁定后离开红区"
		POISON: return "毒潭不可挡，绕开落点"
		RAM: return "诱至墙边，跳过冲锋"
		WHIP: return "起跳或迎面格挡"
	return ""

func status(g)->String:
	if g.phase=="charge" and g.move==HUNT: return "潜地 · 已锁定" if g.timer/g.span<0.65 else "潜地 · 追踪"
	if g.phase=="charge" and g.move==RAM: return "撞墙削韧 7" if edge<=distance else "准备突进"
	if !pools.is_empty(): return "残毒 %.1f 秒"%pools[0].left
	if g.phase=="open": return "骨甲碎裂"
	return "攻击头部"

func polarity(g)->int:
	return 1 if g.boss.x>=g.p.x else -1

func strike(g,r:Rect2,damage:int,rule:="normal"):
	if spent or !g.contact.incoming(g,r): return
	spent=true
	g.damage(damage,null,polarity(g),rule)

func begin(g):
	g.move=g.clash.choose(g,([HUNT,POISON,WHIP,RAM,POISON,HUNT,RAM,WHIP] if g.rage else ORDER)[g.turn%(8 if g.rage else 4)])
	g.turn+=1
	g.bface=-polarity(g)
	spent=false
	start=g.boss
	aim=clampf(g.p.x,35,605)
	roots.clear()
	match g.move:
		HUNT:
			if g.arena.bait>=0:aim=g.arena.bait
			g.transition("charge",1.20 if !g.rage else 1.03)
		POISON: g.transition("charge",0.85)
		RAM:
			distance=455 if g.rage else 374
			edge=604-start.x if g.bface>0 else start.x-36
			g.transition("charge",0.94 if !g.rage else 0.82)
		WHIP: g.transition("charge",0.84)

func windup(g,k:float):
	var power:=smoothstep(0,0.8,k)
	match g.move:
		HUNT:
			sink=smoothstep(0.04,0.32,k)
			hidden=sink>0.57
			if k<0.35: aim=g.arena.bait if g.arena.bait>=0 else clampf(g.p.x,35,605)
			if hidden: g.boss.x=lerpf(start.x,aim,smoothstep(0.25,0.8,k))
		POISON:
			lift=14*power
			gape=0.44*power
			tilt=-0.39*power
			if k<0.40: aim=clampf(g.p.x,48,592)
			roots=[aim]
			if g.rage: roots.append(aim+(98 if aim<320 else -98))
		RAM:
			bend=power*19
			gape=0.43*power
			tilt=-0.19*power
		WHIP:
			bend=power*9
			lift=power*23
			tilt=-0.24*power
	if g.timer>0: return
	match g.move:
		HUNT:
			g.boss.x=aim
			g.bface=-polarity(g)
			g.transition("active",0.55)
		POISON:
			arc_from=g.boss+Vector2(30*g.bface,-59)
			g.transition("active",0.70)
		RAM: g.transition("active",distance/(655 if g.rage else 548))
		WHIP: g.transition("active",0.54)

func step(g,dt:float,k:float):
	for i in range(pools.size()-1,-1,-1):
		var pool=pools[i]
		pool.left-=dt
		if pool.left<=0:
			pools.remove_at(i)
		elif g.contact.incoming(g,Rect2(pool.x-35,FLOOR_Y-11,70,13)):
			g.damage(11,null,1 if pool.x>g.p.x else -1,"bypass")
			if g.mode!="fight" or g.phase=="open" or g.bhp<=0: return
	match g.phase:
		"wait":
			# Recoil from the wall before the next tell so the neck can turn.
			var near_wall:=clampf(g.boss.x,124,516)
			g.boss.x=move_toward(g.boss.x,near_wall,dt*310.0)
			if absf(g.boss.x-near_wall)<33: g.bface=-polarity(g)
			if g.timer<=0: begin(g)
		"charge": windup(g,k)
		"active": active(g,k)
		"recover":
			smash=maxf(0,smash-dt*4.5)
			var fall:=1.0-smoothstep(0,0.58,k)
			if g.move==HUNT: lift=9*fall
			gape=0.14*fall
			tilt=0.15*fall
			if g.timer<=0: g.transition("wait",0.21 if g.rage else 0.34)

func active(g,k:float):
	match g.move:
		HUNT:
			sink=1.0-smoothstep(0.0,0.22,k)
			hidden=sink>0.57
			lift=sin(PI*k)*56+k*9
			tilt=-0.95*sin(k*PI)
			gape=0.53*smoothstep(0,0.26,k)*(1-smoothstep(0.35,0.56,k))
			if k>=.2 and g.arena.snare(g,aim):return
			if k>=0.20 and k<=0.57:
				var radius:=47.0 if g.rage else 37.0
				strike(g,Rect2(aim-radius,FLOOR_Y-63-lift,2*radius,63+lift),20,"bypass")
		POISON:
			lift=14*(1-smoothstep(0,0.5,k))
			tilt=-0.39*(1-smoothstep(0,0.46,k))
			gape=0.44*(1-smoothstep(0,0.54,k))
			if k>=1.0:
				for x in roots:
					pools.append({x=x,left=4.3 if g.rage else 3.2})
					g.burst(Vector2(x,FLOOR_Y-4),JADE,9)
				roots.clear()
		RAM:
			g.boss.x=start.x+ram_travel(k)*g.bface
			bend=19*(1-smoothstep(0,0.18,k))
			gape=0.43*(1-k)
			tilt=-0.19*(1-k)
			strike(g,Rect2(g.boss.x-28,FLOOR_Y-49,56,49),19)
			if g.phase!="active" or g.mode!="fight": return
			if edge<=distance*k:
				g.shake=6
				g.sound.play("quake")
				g.burst(g.boss+Vector2(g.bface*26,-30),BONE,18)
				if !g.clash.strain(g,7):g.transition("recover",.84)
				return
		WHIP:
			lift=23*(1.0-smoothstep(0,0.24,k))
			bend=9*(1-k)
			tilt=-0.24+0.42*smoothstep(0,0.23,k)
			if k>0.21:
				if smash==0:
					g.sound.play("quake")
					g.shake=4
				smash=(k-0.21)/0.79
				var x:float=start.x+g.bface*smash*whip_range(g)
				strike(g,Rect2(x-18,FLOOR_Y-36,36,36),17)
	if g.phase=="active" and g.timer<=0:
		g.transition("recover",0.46 if g.rage else 0.63)

func ram_travel(k:float)->float:
	return minf(edge,distance*k)

func whip_range(g)->float:
	return 320.0 if g.rage else 234.0

# Skull origin is the upper jaw hinge. Links follow a breathing S-curve.
static func part(a,rect:Rect2,pivot:Vector2,at:Vector2,side:int,angle:float,size:float,tint:Color):
	if size<=0.005:return
	a.draw_set_transform(at.round(),angle*side,Vector2(size*side,size))
	a.draw_texture_rect_region(ATLAS,Rect2(-pivot,rect.size),rect,tint)
	a.draw_set_transform(Vector2.ZERO)

static func render(a,foot:Vector2,face:int,scale:float,tm:float,tint:Color,mouth:float,pitch:float,up:float,coil:float,lost:float):
	var pivot:=Vector2(-15,-38-up+sin(tm*3)*2)
	var basis:=Vector2(face,1)*scale
	for j in range(11,-1,-1):
		# Denser at the tail, where the curve drops sharply toward the ground.
		var f:=1.0-pow(1.0-j/11.0,1.35)
		var pulse:=sin(tm*3-f*5)
		var x:float=-15-83*sin(f*2.39)-coil*f+5*f*cos(tm*2+f*4)
		var y:float=-39-up*(1-f)+24*f-35*sin(f*PI)+pulse*3
		var offset:=Vector2(x,y)
		var loc:=foot+(offset+Vector2(0,7*lost))*basis
		var sz:float=(1.07-f*0.29)*(1.0-lost*(0.31+f*0.69))
		part(a,Rect2(2+49*(j%3),65,47,39),Vector2(23,22),loc,face,0.44-2.61*f+0.12*pulse,scale*sz,tint.darkened(0.4*f))
	var hinge:=foot+pivot*basis
	var jaw:float=mouth+0.03*sin(tm*4+1)
	part(a,JAW,Vector2(6,5),hinge,face,pitch+jaw,scale,tint)
	part(a,HEAD,Vector2(50,45),hinge,face,pitch,scale,tint)

static func emblem(a,center:Vector2,scale:float,clock:float):
	render(a,center+Vector2(37,54)*scale,1,scale,clock,Color.WHITE,.18+.075*sin(clock*2),-.07,5,0,0)

func paint(a,g):
	var dead:float=clampf(g.encounter.death/0.80,0,1) if g.bhp<=0 else 0.0
	if dead>=1: return
	for pool in pools:
		var color:=Color.WHITE
		color.a=minf(1,pool.left*3)
		var pos:=Vector2(pool.x,FLOOR_Y)
		a.light(pos,48,Color(JADE,0.45*color.a))
		part(a,SPLASH,Vector2(28,18),pos,1,0,1.43,color)
		for j in 9:
			var u:=fposmod(a.t*1.65+j*.71,1.0)
			var p:=pos+Vector2(sin(j*7.5)*32,-6-u*26)
			a.draw_circle(p,2.0-u,Color(JADE,(1-u)*color.a))
	var f:float=1-sink
	var p:Vector2=g.boss+g.clash.displacement(g)
	a.shadow(p,38+f*11)
	if f<0.14:
		for j in 10:
			var q:=p+Vector2(j*6-27,-1)
			a.draw_line(q,q+Vector2(-5,-6-4*sin(a.t*23+j)),BONE,2)
		return
	var tint:=Color(1.06,1.08,0.92) if g.rage else Color.WHITE
	tint.a=(1-dead)*minf(1,f*2)
	if g.bhurt>0.02: tint*=Color(1.70,1.48,1.41)
	var up:=lift
	var pitch:float=tilt-absf(g.clash.drift)*.018
	if g.phase=="open":
		up=-13
		pitch=0.24
		for j in 3:
			var q:=p+Vector2(sin(a.t*5+j*TAU/3)*26,-58+cos(a.t*5+j*TAU/3)*5)
			a.draw_line(q-Vector2(3,0),q+Vector2(3,0),BONE,1)
			a.draw_line(q-Vector2(0,3),q+Vector2(0,3),BONE,1)
	var size:=f*(1-dead*0.38)
	var light_at:=p+Vector2(g.bface*4,-50-up)*size
	a.light(light_at,67*size,Color(JADE,(0.68 if g.rage else 0.31)*(1-dead)))
	render(a,p,g.bface,size,a.t,tint,gape+dead*.4,pitch+dead*.3,up,bend,dead)
	if g.rage and dead<=0:
		for j in 9:
			var u:=fposmod(a.t*.8+j*.33,1)
			var mote:=light_at+Vector2(-g.bface*(16+j*10)+sin(a.t*4+j)*4,-7-u*43)
			a.draw_rect(Rect2(mote.round(),Vector2(2,2)),Color(JADE,sin(u*PI)*.9))
	if dead>0.0:
		for j in 12:
			var at:=p+Vector2.from_angle(j*4.39)*dead*67-Vector2(0,43+39*dead)
			a.draw_rect(Rect2(at,Vector2(3,4)),Color(JADE,1-dead))
	if g.move==POISON and g.phase=="active":
		for x in roots:
			var k:=clampf(1-g.timer/g.span,0,1)
			for j in range(4,-1,-1):
				var t:=maxf(0,k-j*.035)
				var q:=arc_from.lerp(Vector2(x,FLOOR_Y),t)-Vector2(0,100*sin(t*PI))
				if j==0:a.light(q,28,Color(JADE,0.66))
				part(a,ORB,Vector2(11,11),q,1,t*5,1-.16*j,Color(1,1,1,1-.15*j))
	if g.move==WHIP and smash>0 and g.phase in ["active","recover"]:
		for j in 5:
			var t:=smash-j*.06
			if t<0:continue
			var q:=start+Vector2(g.bface*whip_range(g)*t,0)
			var tip:=q+Vector2(g.bface*9,-37+j*6)
			a.draw_colored_polygon(PackedVector2Array([q-Vector2(6,0),q+Vector2(6,0),tip]),BONE)
			a.draw_line(q,tip,JADE,2)

func danger(a,x:float,w:float,h:float,k:float,c:Color):
	var box:=Rect2(x-w*.5,FLOOR_Y-h,w,h)
	a.draw_rect(box,Color(c,0.06+0.12*k))
	a.draw_rect(Rect2(box.position.x,FLOOR_Y-3,w,3),Color(c,.51))
	a.draw_rect(Rect2(x-w*.5*k,FLOOR_Y-3,w*k,3),c)
	for s in [-1,1]:
		var f:=Vector2(x+s*w*.5,FLOOR_Y)
		a.draw_line(f,f-Vector2(0,h),Color(c,0.72),1)
		a.draw_line(f-Vector2(0,h),f-Vector2(s*5,h),c,1)

func warning(a,g):
	if g.phase!="charge" and !(g.phase=="active" and g.move==POISON):return
	var k:=clampf(1-g.timer/g.span,0,1) if g.phase=="charge" else 1.0
	match g.move:
		HUNT:
			var color:=BONE if k<.35 else HAZARD
			danger(a,aim,94 if g.rage else 74,118,k,color)
			for j in 3:
				var tip:=Vector2(aim,FLOOR_Y-20-25*j-fmod(k*64,25))
				a.draw_polyline(PackedVector2Array([tip+Vector2(-10,7),tip,tip+Vector2(10,7)]),color,2)
		POISON:
			for x in roots:
				danger(a,x,70,18,k,ACID)
				var q:=Vector2(x,FLOOR_Y-24)
				a.draw_arc(q,8,0,TAU,16,JADE,1)
				a.draw_line(q-Vector2(11,0),q+Vector2(11,0),ACID,1)
				a.draw_line(q-Vector2(0,11),q+Vector2(0,11),ACID,1)
		RAM,WHIP:
			var ram:bool=g.move==RAM
			var reach:=ram_travel(1) if ram else whip_range(g)
			danger(a,start.x+g.bface*reach*.5,reach+(56 if ram else 36),49 if ram else 36,k,HAZARD)
			for j in range(0,int(reach),34):
				var tip:=start+Vector2(g.bface*(j+fmod(k*102,34)),-12)
				a.draw_polyline(PackedVector2Array([tip-Vector2(g.bface*6,6),tip,tip-Vector2(g.bface*6,-6)]),BONE,1.5)
