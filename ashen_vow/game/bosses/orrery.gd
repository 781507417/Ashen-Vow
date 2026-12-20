extends RefCounted
# Original, articulated pixel-art clock. Rebuild the atlas with orrery_parts.mjs.
const ART=preload("res://art/bosses/orrery/clock.png")
const SKY=Color("60f9f2")
const GOLD=Color("ffcc70")
const DANGER=Color("ff7250")
const HOT=Color("fff4b0")
const NAVY=Color("181227")
const MOVES=["停摆星雨","逆行时针","回溯刻印"]
const PIVOT=Vector2(0,-52)
const ATLAS=[
	Rect2(0,0,96,96),Rect2(98,0,96,96),Rect2(196,0,56,44),
	Rect2(202,51,44,44),Rect2(0,100,88,41),Rect2(100,98,22,62),
	Rect2(135,99,12,59),Rect2(164,105,16,51),Rect2(193,114,28,36)]
const AXIS=[
	Vector2(48,48),Vector2(48,48),Vector2(28,25),Vector2(22,22),
	Vector2(7,31),Vector2(11,7),Vector2(6,46),Vector2(8,26),Vector2(14,18)]
var beat:=0
var move_id:=0
var stopped:=0.0
var wave_offset:=0.0
var lanes:Array[float]=[]
var echoes:Array[float]=[]
var fired:={}
var track:=0.0
var bloom:=0.0
var at_shift:=Vector2.ZERO
var orbit:=0.0

static func part(a,id:int,p:Vector2,s:float,angle:=0.0,mirror:=1.0,ink:=Color.WHITE):
	var rect:Rect2=ATLAS[id]
	a.draw_set_transform(p.round(),angle,Vector2(s*mirror,s))
	a.draw_texture_rect_region(ART,Rect2(-AXIS[id],rect.size),rect,ink)
	a.draw_set_transform(Vector2.ZERO)

# Core and body share exactly the same pivots in the selector and in combat.
static func assembly(a,p:Vector2,s:float,clock:float,wing:float,open:float,ink:Color,death:float,rage:bool):
	var split:=death*death
	var spread:=wing+open*0.5
	var shade:=Color("ffc988") if rage else Color.WHITE
	for side in [-1.0,1.0]:
		var joint:=p+Vector2(side*(29+54*split),-2+28*split)*s
		for i in range(3,-1,-1):
			var tilt:float=(-0.30+0.33*i+(i-1.5)*spread*0.12+0.12*sin(clock*3.8-i*.42)+open*0.31+split*(2+i*0.5))*side
			var origin:Vector2=joint+Vector2(side*(split*8*i),i*4-7+split*7*i)*s
			var scale:float=s*(0.9-0.1*i+wing*.05)
			part(a,4,origin,scale,tilt,side,ink*shade*(Color("b1cfff") if i>1 else Color.WHITE))
	var pendulum:=0.43*sin(clock*3.2)
	part(a,5,p+Vector2(0,12+split*18)*s,s,pendulum,1,ink)
	part(a,1,p,s*(1+wing*0.1+split*.64),clock*0.37+split*1.1,1,ink*shade)
	part(a,2,p+Vector2(0,-37-7*wing-60*split)*s,s,split,1,ink)
	part(a,0,p,s,-0.055*sin(clock*2.0)+split*2.8,1,ink)
	part(a,6,p,s*0.68,clock*.82,1,ink)
	part(a,6,p,s*0.89,-clock*1.8,1,ink)
	part(a,3,p,s*(0.8+0.19*wing+open*.38),clock*-.26,1,ink*shade)

static func emblem(a,center:Vector2,scale:float,clock:float):
	assembly(a,center,scale,clock,0.25,0,Color.WHITE,0.0,false)

func setup(g):
	g.boss=Vector2(457 if g.p.x<320 else 183,275)
	g.bface=1 if g.p.x>g.boss.x else -1
	at_shift=g.boss
	beat=0
	orbit=0
	bloom=0
	stopped=0
	move_id=0
	clear()

func clear():
	lanes.clear()
	echoes.clear()
	fired.clear()
	track=0

func body(g)->Rect2:
	return Rect2(g.boss+PIVOT-Vector2(32,36),Vector2(64,74))

func hint(g)->String:
	if g.phase=="open": return "冲向核心追击"
	if g.phase=="recover": return "贴身等候下轮"
	match move_id:
		0: return "钻空隙 · 二次错位" if g.rage else "站进剑雨间隙"
		1: return "跳过双向针锋" if g.rage else "跳起或迎面格挡"
	return "沿地引印再撤离"

func status(g)->String:
	if g.phase=="open": return "停机 · 核心暴露"
	if g.phase=="charge":
		if move_id==2: return "刻印  %d / %d"%[echoes.size(),5 if g.rage else 3]
		return "停摆  %.1f"%maxf(0,g.timer)
	if g.phase=="active": return "末拍贴近 · 削韧 3"
	if g.phase=="wait": return "末拍贴近 · 削韧 3"
	return ""

func modify(_g,amount:int,_strong:bool,_reflected:bool)->int:
	return amount

func broken(g):
	clear()
	at_shift=g.boss
	bloom=0
	stopped=orbit

func shift(g,k:float):
	if k<=0.0:
		clear()
		at_shift=g.boss
		stopped=orbit
	g.boss=at_shift.lerp(Vector2(320,273),smoothstep(0.0,0.91,k))+Vector2(0,-45*sin(PI*k))
	bloom=sin(PI*k)
	orbit=stopped-TAU*smoothstep(0.0,1.0,k)
	if k>0.99:
		beat=1

func begin(g):
	clear()
	move_id=beat%3
	beat+=1
	g.move=g.clash.choose(g,MOVES[move_id])
	move_id=MOVES.find(g.move)
	g.bface=1 if g.p.x>g.boss.x else -1
	# Lock the first row to the current position. The next wave fills its gaps.
	wave_offset=fposmod(g.p.x,86.0)
	for i in range(-1,9): lanes.append(i*86.0+wave_offset)
	g.transition("charge",[1.12,1.0,1.84 if g.rage else 1.58][move_id])

func step(g,dt:float,k:float):
	var winding:bool=g.phase=="charge"
	at_shift=g.boss
	if winding:
		orbit+=dt*(1-smoothstep(0.0,0.67,k))*1.8
		bloom=smoothstep(0.0,0.72,k)
	else:
		orbit+=dt*(1.95 if g.phase=="active" else 1.0)*(-1.0 if g.rage else 1.0)
		bloom=move_toward(bloom,0.0,dt*2.8)
	stopped=orbit
	match g.phase:
		"wait":
			g.bface=1 if g.p.x>g.boss.x else -1
			var x:float=move_toward(g.boss.x,g.p.x,dt*71) if absf(g.p.x-g.boss.x)>97 else g.boss.x
			g.boss=Vector2(clampf(x,87,553),276+3*sin(orbit*3.0))
			if g.timer<=0: begin(g)
		"charge":
			if move_id==2:
				var count:=5 if g.rage else 3
				if echoes.size()<count and k>=.05+echoes.size()*.65/(count-1):
					echoes.append(clampf(g.p.x,20,620))
					g.sound.play("swing_7",-8)
			if g.timer<=0:
				var duration:float=[1.93 if g.rage else 1.0,2.45 if g.rage else 2.16,1.94 if g.rage else 1.49][move_id]
				g.transition("active",duration)
		"active":
			var before:=track
			track+=dt
			match move_id:
				0: rain(g,before)
				1: sweep(g,before)
				2: echo(g,before)
			if g.phase!="active" or g.mode!="fight" or g.bhp<=0: return
			if g.timer<=0:
				clear()
				if absf(g.p.x-g.boss.x)<90 and absf(g.p.y-g.boss.y)<92:
					g.burst(g.boss-Vector2(0,43),g.MINT,8)
					if g.clash.strain(g,3):return
				g.transition("recover",0.39)
		"recover":
			if g.timer<=0: g.transition("wait",0.40 if g.rage else 0.58)

# Timing and positions below are shared between hit detection and rendering.
func rain_y(sec:float)->float:
	return 111+260*pow(clampf(sec/.82,0.0,1.0),1.58)

func rain(g,before:float):
	for row in (2 if g.rage else 1):
		var sec:=track-0.93*row
		if sec<0 or sec>0.87: continue
		var y:=rain_y(sec)
		var last:=rain_y(before-0.93*row)
		if y>=282 and last<282:
			g.sound.play("art_6",-6)
			for lane in lanes: g.burst(Vector2(lane+43*row,282),GOLD,3)
		if fired.has(row): continue
		for lane in lanes:
			var x:float=lane+43*row
			var ray:=Rect2(x-8,last-18,16,y-last+39)
			if !g.contact.incoming(g,ray): continue
			fired[row]=true
			g.damage(17,null,1 if x>=g.p.x else -1,"bypass")
			return

func needle_x(sec:float,row:int)->float:
	var t:=clampf((sec-row*.66)/1.91,0,1)
	return lerpf(-21.0,661.0,t) if row==0 else lerpf(661.0,-21.0,t)

func sweep(g,before:float):
	for row in (2 if g.rage else 1):
		var x:=needle_x(track,row)
		var a:=needle_x(before,row)
		if fired.has(row): continue
		var box:=Rect2(minf(x,a)-19,256,38+absf(x-a),20)
		if g.contact.incoming(g,box):
			fired[row]=true
			g.damage(15,null,-1 if row==0 else 1)
			return

func echo(g,before:float):
	for i in echoes.size():
		var at:=0.19+i*.38
		if track>=at and before<at:
			var x:=echoes[i]
			g.burst(Vector2(x,280),SKY,12)
			g.sound.play("hit_orb",-6)
			if g.contact.incoming(g,Rect2(x-27,100,54,185)):
				g.damage(20,null,1 if x>=g.p.x else -1,"bypass")
				return

func paint(a,g):
	var p:Vector2=(g.boss+PIVOT+g.clash.displacement(g)).round()
	var dead:bool=g.bhp<=0
	var elapsed:float=g.encounter.death if dead else 0
	var dissolve:=smoothstep(.14,.94,elapsed)
	if dead and dissolve>=1: return
	var weak:bool=g.phase=="open"
	var slide:=clampf(1-g.timer/g.span,0,1)
	var opening:=sin(PI*slide) if weak else 0.0
	var rim:=GOLD if g.rage else SKY
	var hit:=smoothstep(0.0,0.081,g.bhurt)
	var ink:=Color(1+.84*hit,1+.72*hit,1+.55*hit,1-dissolve)
	if weak: ink=Color(1,.82,.73,1.0-dissolve)
	var ground:=Vector2(g.boss.x,284)
	a.shadow(ground,28*(1-dissolve))
	a.light(p,86,Color("0f0c3eab"))
	a.light(p,61+27*bloom,Color(rim,(0.18+bloom*0.29)*(1-dissolve)))
	# A clipped meridian and orbiting satellites show the ticking direction.
	for j in 3:
		var angle:=orbit*.57+j*TAU/3.0
		var radius:=54+5*bloom+32*dissolve
		a.draw_arc(p,radius,angle,angle+1.36,25,Color(rim,.58*(1-dissolve)),1)
		var q:=p+radius*Vector2.from_angle(angle)
		var d:=Vector2.from_angle(angle)*4.0
		a.draw_line(q-d,q+d,Color(rim,1-dissolve),1.8)
		a.draw_line(q-d.orthogonal()*.7,q+d.orthogonal()*.7,Color(rim,1-dissolve),1.6)
	assembly(a,p,1.0,orbit+g.clash.drift*.024,bloom,opening,ink,dissolve,g.rage)
	if weak:
		a.light(p,15+18*opening,Color(GOLD,.74))
		a.draw_arc(p,20+opening*4,-PI/2,-PI/2+(1.0-slide)*TAU,24,HOT,2.0)
	if hit>0:
		a.light(p,39,Color(HOT,hit*.61))
	if dead:
		for i in 19:
			var theta:=i*2.39
			var dot:=p+Vector2.from_angle(theta)*((18+i%4*13)+elapsed*60)-Vector2(0,elapsed*48)
			a.draw_rect(Rect2(dot,Vector2(2,3)),Color(HOT,1-dissolve))
	elif g.phase=="shift":
		for i in 12:
			var angle:=TAU*i/12-slide*TAU
			var q:=p+Vector2.from_angle(angle)*(62+bloom*47)
			part(a,5,q,.46,angle-PI*.5,1.0,Color(1,1,1,bloom))

func warning(a,g):
	if g.bhp<=0 or g.phase not in ["charge","active"]: return
	var charge:bool=g.phase=="charge"
	var k:=clampf(1-g.timer/g.span,0,1)
	match move_id:
		0:
			for row in (2 if g.rage else 1):
				var sec:float=(-g.timer if charge else track)-row*.93
				if sec>.82 or (row==1 and sec<-.56): continue
				var lit:=1.0-smoothstep(.69,.82,sec)
				var y:=rain_y(sec)
				for lane in lanes:
					var x:=lane+row*43
					if x< -9 or x>649: continue
					# The inert blades hang and pulse. A moving warning and
					# collision share the same shaft, even in ranger slow time.
					if y<284:
						a.draw_line(Vector2(x,y+18),Vector2(x,284),Color(DANGER,.66*lit),1)
						a.draw_rect(Rect2(x-8,y+16,16,maxf(0,268-y)),Color(DANGER,.11*lit))
						a.draw_line(Vector2(x-8,282),Vector2(x+8,282),Color(HOT,lit),2.0)
						for j in 3:
							var pos:=Vector2(x,153+38*j+fposmod(g.clock*58,38))
							if pos.y>276 or pos.y<y+19: continue
							a.draw_polyline(PackedVector2Array([pos+Vector2(-4,-4),pos,pos+Vector2(4,-4)]),Color(GOLD,.76),1.5)
					if y>299:continue
					var center:=Vector2(x,y)
					if sec<0:
						var radius:=11+17*clampf(-sec,0,1)
						a.draw_arc(center,radius,0,TAU,20,Color(GOLD,.75),1)
						a.light(center,22,Color(DANGER,.55))
					else: a.draw_line(center-Vector2(0,42),center,Color(SKY,.78),3.0)
					part(a,7,center,.84,PI)
		1:
			for row in (2 if g.rage else 1):
				if fired.has(row): continue
				var dir:=1.0 if row==0 else -1.0
				var x:float=needle_x(track,row)
				var imminent:=charge or track<=row*.66
				if imminent: x=24 if row==0 else 616
				if x< -19 or x>659:continue
				var center:=Vector2(x,266)
				var v:=Vector2(dir,0)
				if imminent:
					a.draw_arc(center,24,-PI/2,TAU*k-PI/2,25,GOLD,1.5)
					a.draw_dashed_line(center,center+v*612,Color(DANGER,.6),1,6)
					for j in 8:
						var pt:=center+v*(24+j*64+fposmod(g.clock*94,64))
						a.draw_polyline(PackedVector2Array([pt-v*5-Vector2(0,5),pt,pt-v*5+Vector2(0,5)]),Color(GOLD,.9),2)
				else:
					a.draw_line(center-v*56,center,Color(SKY,.52),3)
				a.light(center,29,Color(DANGER,.74))
				part(a,7,center,.96,dir*PI*.5)
		2:
			var visible_marks:Array[float]=[]
			for i in echoes.size():
				var x:=echoes[i]
				var remaining:float=(g.timer if charge else -track)+.19+i*.38
				if remaining<-.29: continue
				var mark:=Vector2(x,105+27*(i%2))
				if remaining>0:
					# Stack repeated marks as pips. At one position the
					# soonest detonation owns the large countdown.
					var overlap:=false
					for earlier in visible_marks:
						if absf(x-earlier)<12: overlap=true
					if overlap:
						a.draw_rect(Rect2(x-10+i*5,89,3,3),GOLD)
						continue
					visible_marks.append(x)
					var w:=1.0-clampf(remaining/1.4,0.0,1.0)
					a.draw_rect(Rect2(x-27,100,54,185),Color(DANGER,.08+.14*w))
					for side in [-1,1]:
						var foot:=Vector2(x+side*27,284)
						a.draw_line(foot,foot-Vector2(0,184),Color(DANGER,.76),1)
						a.draw_line(foot,foot+Vector2(-side*27*w,0),HOT,2.0)
					a.draw_arc(mark,18,-PI/2,-PI/2+TAU*w,28,GOLD,1.75)
					part(a,8,mark,.84)
				else:
					var fade:=1.0+remaining/.29
					a.draw_rect(Rect2(x-27,100,54,185),Color(SKY,.28*fade))
					for j in 5:
						var beam:=Vector2(x+(j-2)*10,284)
						a.draw_line(beam,beam-Vector2(0,194*fade),Color(HOT,.82*fade),1.8)
					a.light(Vector2(x,260),48,Color(SKY,.65*fade))
