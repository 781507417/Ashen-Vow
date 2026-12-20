extends RefCounted
const Duel=preload('res://game/duel.gd')

const NAMES=["熔火挑斩","裂地重斩","穿云剑舞","千羽骤雨","破咏重矢","影袭双刃","霜星爆裂","引力漩涡","绯月回旋"]
const FINALS=["天火裁决","风暴狩猎","星界崩落","血月降临"]
const CAST=[0.79,1.16,0.92,1.02,0.97,0.78,0.72,0.79,0.67]
const COLOR=[Color("ff9545"),Color("ff552c"),Color("8befff"),Color("75ffd5"),Color("ffe36a"),Color("ff77b5"),Color("74dfff"),Color("c179ff"),Color("ff4570")]
const COST=[22,48]
const CD=[3.5,10.0]

static func begin(g,id):
	if g.mode!="fight" or g.hurt>0 or g.dash>0 or g.art_cd[id]>0: return
	if !g.can_link(): return
	if !g.spend(COST[id]): return
	g.art_cd[id]=CD[id]*(1-g.stats.cdr*0.01)
	g.chain.interrupt(g)
	g.attack="art" if id==0 else "ultimate"
	if g.grounded: g.commit_facing()
	else: g.air.used=true
	g.crouch=false
	g.fired=0
	g.swing=0
	g.combo=0
	g.cast_origin=g.p
	g.cast_at=g.boss-Vector2(0,40)
	g.duration=CAST[g.weapon] if id==0 else (1.31 if g.hero<2 else 1.02)
	if id==1: g.inv=maxf(g.inv,0.30)
	g.sound.play(("prep_"+str(g.weapon)) if id==0 else ("awaken_"+str(g.hero)))
	g.message(NAMES[g.weapon] if id==0 else FINALS[g.hero])

static func tick(g,dt):
	if g.hero<2:
		Duel.tick(g,dt)
		return
	var w: int=g.weapon
	var ult: bool=g.attack=="ultimate"
	var k: float=g.swing/g.duration
	var start:=0.43 if ult else 0.34
	var count: int=[2,5,3][w-6] if !ult else [5,4][g.hero-2]
	if !ult and w==8 and k<0.54 and k>0.10:
		var delta:float=g.approach_step(34,dt*380)
		g.p.x+=delta*g.face
		if delta>0: g.ghosts.append({p=g.p,life=0.1,f=g.face,who=g.hero})
	if g.fired>=count or k<start+g.fired*0.39/maxi(count-1,1): return
	var n: int=g.fired
	g.fired+=1
	var last: bool=g.fired==count
	var target: Vector2=g.boss-Vector2(0,42)
	var col: Color=COLOR[w]
	var source: Vector2=g.p+g.Weapons.anchor(w,(192 if ult else 168)+roundi(k*23))*Vector2(g.face,1)
	var power: int=roundi((184.0 if ult else 86.0)/count)
	if n==0:
		g.flash=0.28 if ult else 0.10
		g.shake=6 if ult else 3
	if n==0 and ult: g.sound.play("resolve_"+str(g.hero))
	g.sound.play("art_"+str(w),0 if n==0 else -5)
	if ult:
		col=g.ACCENTS[g.hero]
		match g.hero:
			2: source=target+Vector2((n-2)*53,-165)
			3: source=target+Vector2.from_angle(n*PI/2+PI/4)*130
		source=source.clamp(Vector2(6,10),Vector2(634,284))
		g.shots(source,source.direction_to(target)*610,power,true,true,-3)
	elif w in [6,7]:
		if w==7: source=target+Vector2.from_angle(n*TAU/5)*94
		source=source.clamp(Vector2(6,12),Vector2(634,284))
		g.shots(source,(source.direction_to(target) if w==7 else g.forward_aim(source,target))*485,power,true,last,-4)
	else:
		var reach: float=110
		g.area(Rect2(g.p.x-reach,g.p.y-95,reach*2,111),g.ranked(power,1),last)
	g.burst(source,col,10 if ult else 5)

static func paint(a,g):
	if g.attack not in ["art","ultimate"]: return
	if g.hero<2:
		Duel.paint(a,g)
		return
	var k: float=g.swing/g.duration
	var w: int=g.weapon
	var ult: bool=g.attack=="ultimate"
	var c: Color=g.ACCENTS[g.hero] if ult else COLOR[w]
	var p: Vector2=g.p-Vector2(0,23)
	var target: Vector2=g.boss-Vector2(0,42)
	var power:=sin(PI*k)
	a.light(p,78*power,Color(c,0.7))
	if ult:
		a.draw_rect(Rect2(-10,-10,660,380),Color("0e071d",power*0.36))
		var radius:=40+72*power
		var center:=target.lerp(Vector2(target.x,118),0.4)
		a.sigil(center,radius,Color(c,0.78))
		for i in 12:
			var d:=Vector2.from_angle(k*3+i*TAU/12)
			a.draw_line(center+d*radius,center+d*(radius+14),c,2)
		if g.hero==3:
			a.draw_circle(center,radius*0.76,Color("82052c",power*0.9))
			a.draw_circle(center+Vector2(15,-10),radius*0.68,Color("1c0b24",power))
		if g.hero==2:
			for j in 5: a.sigil(Vector2(target.x+(j-2)*42,58),13*power,c)
	elif w==8:
		a.draw_set_transform(p,0,Vector2(g.face,1))
		for j in 4: a.draw_arc(Vector2(16,2),27+j*4,k*10+j*1.5,k*10+j*1.5+2.4,28,Color(c,power),3)
		a.draw_set_transform(Vector2.ZERO)
	else:
		if w==6:
			for j in 8:
				var d:=Vector2.from_angle(j*PI/4)
				a.draw_line(target+d*12,target+d*68*power,Color(c,power),3)
		if w==7:
			for j in 6: a.draw_arc(target,20+7*j,k*8+j,k*8+j+3.8,32,Color(c,power),2)
