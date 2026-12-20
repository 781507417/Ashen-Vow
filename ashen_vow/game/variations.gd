extends RefCounted
# Ordered for the in-game move list. Each beat is one scheduled event.
const Combat=preload("res://game/weapons.gd")
enum { RISE, DOUBLE, RETREAT, CRUSH, RETURN, BREAKER, CHASE, FLURRY }
const ROUTES=["JK","JJK","KJ","KK","JKJ","JKK","KJK","KKJ"]
const NAMES=[
	["挑月","拳剑双击","撤步削","破甲拳","回锋双切","陨剑","追身刺","拳膝连剑"],
	["掀锋","破岩二连","拖剑退","裂甲","回旋斩","碎地震","奔袭劈","乱刃震波"],
	["挑锋","贯心双突","撤步刺","贯甲","燕返","坠星破","穿云突","流光三刺"],
	["弦月踢","双星连射","后跃箭","跪射满弦","旋踢回弦","翻身落羽","滑步穿射","疾风三矢"],
	["跃空挑射","双发弩","翻身点射","坐姿破城","旋踢机弩","坠火弩","伏地狙击","飞轮三发"],
	["挑刃","剪影双斩","后翻切","断脉","回身双切","落影斩","追影突","倒旋三切"],
	["升焰","连星","退步火花","熔星","双焰","星陨","流火","三星连珠"],
	["浮光","双月","退步月华","蚀星","回光","月坠","逐月","星环三重"],
	["挑月","双镰","残月退","断月","回镰","坠月","逐影斩","三日月"]
]
const BEATS=[[0.46],[0.36,0.65],[0.36],[0.61],[0.33,0.61],[0.50,0.72],[0.49],[0.30,0.51,0.72]]
# Fractions of one heavy attack. Multi-hit totals never multiply full damage.
const POWER=[[0.78],[0.47,0.59],[0.37],[1.12],[0.30,0.36],[0.82,0.36],[0.94],[0.25,0.25,0.34]]
const LENGTH=[0.87,1.12,0.64,1.14,0.81,1.25,1.03,0.99]
const REACH=[0.93,1.04,1.0,1.09,0.89,1.02,1.18,1.0]
const STEP=[14,7,-27,9,9,5,38,5]
const GUIDE=["上挑 / 腾击","二段追击","出手后撤步","蓄力重击","快速回击两次","重击后追加一击","向前追击","连续三击"]
# Samples refer to complete weapon-specific cels. Indices 8, 11 (and 13
# for triple hits) are aligned to BEATS by pose_index(), not evenly timed.
const BLADE=[
	[50,98,99,100,170,172,174,175,177,178,179,180,182,185,189,0],
	[81,82,83,84,85,85,86,86,87,89,99,103,104,106,109,111],
	[261,262,98,99,100,100,101,101,102,103,104,105,107,109,50,0],
	[50,257,259,260,261,263,264,266,269,270,271,272,273,275,277,279],
	[104,105,106,105,104,103,102,101,100,99,86,87,89,91,93,95],
	[49,257,260,262,264,265,266,267,269,270,271,273,274,275,278,0],
	[50,81,82,145,147,149,151,152,154,155,157,159,161,163,166,0],
	[50,81,82,83,84,85,85,86,87,89,100,103,105,87,92,95]
]
const RANGED=[
	[50,81,82,83,84,113,114,115,118,119,120,121,123,125,126,0],
	[81,82,83,97,98,99,100,101,102,103,104,107,108,109,110,0],
	[50,81,82,83,84,85,85,86,87,88,90,91,93,94,50,0],
	[0,257,259,260,262,264,265,266,270,271,272,273,274,275,278,0],
	[97,98,99,100,101,102,103,104,105,106,100,102,104,108,110,0],
	[50,257,259,261,262,264,266,267,271,272,114,119,122,124,126,0],
	[50,56,57,58,82,83,84,85,87,88,89,90,91,93,94,0],
	[50,81,82,83,84,85,86,86,87,89,98,102,100,106,108,0]
]
static func duration(w:int,id:int)->float:
	var span:float=Combat.HEAVY_TIME[w]*LENGTH[id]
	if w<6:
		# Room for a readable recoil and the last landing before the next input.
		return maxf([0.65,0.86,0.57,0.87,0.84,1.04,0.79,1.01][id],span)
	return maxf(0.47,span)

static func pose_index(id:int,k:float)->int:
	var beats:Array=BEATS[id]
	var from_time:=0.0
	var from_tick:=0
	for i in beats.size():
		var tick:int=[8,11,13][i]
		if k<beats[i]:
			return mini(tick-1,roundi(lerpf(from_tick,tick,inverse_lerp(from_time,beats[i],k))))
		from_tick=tick
		from_time=beats[i]
	return roundi(lerpf(from_tick,15,clampf(inverse_lerp(from_time,1,k),0,1)))

static func track(w:int,id:int)->Array:
	if w<6:
		var first:=Combat.Cels.FORMS_FIRST+16*id
		return range(first,first+16)
	return RANGED[id] if w in [6,7] else BLADE[id]

static func frame(w:int,id:int,k:float)->int:
	var slot:=pose_index(id,k)
	if w<6: return Combat.Cels.FORMS_FIRST+16*id+slot
	return track(w,id)[slot]

static func kick(w:int,id:int,n:int)->bool:
	return n==0 and ((id==RISE and w==3) or (id==RETURN and w in [3,4]))

static func projectile(g,id:int,n:int,source:Vector2,target:Vector2,damage:int,final:bool):
	var speed:float=[540,724,0,425,364][g.weapon-3]
	var v:Vector2=g.forward_aim(source,target)*speed
	if g.weapon<6 and kick(g.weapon,id,n):
		# The shooting foot produces one packet. At close range the kick connects
		# directly. At distance its pressure wave carries that same packet.
		var delta:=target-source
		if absf(delta.x)<33 and absf(delta.y)<46 and (target.x-g.p.x)*g.face>=-8:
			g.hit_boss(g.ranked(damage,0),source,final)
		else:
			g.shots(source,v,damage,true,final,g.weapon)
			g.bolts.back().wave=true
		g.burst(source,g.Weapons.INK[g.weapon],6)
		return
	if (id==RISE or (id==BREAKER and g.weapon>=6)) and (target.x-source.x)*g.face>35:
		# Aim at the boss's position at release. A moving boss can evade the arc.
		var time:=clampf(absf(target.x-source.x)/speed,0.26,0.74)
		var height:=minf(source.y-26,49 if id==RISE else 93)
		var gravity:=8*maxf(0,height)/(time*time)
		v=(target-source)/time-Vector2(0,0.5*gravity*time)
		g.shots(source,v,damage,true,final,g.weapon)
		g.bolts.back().gravity=gravity
	else:
		if id==CRUSH: v*=1.55
		if id==FLURRY: v=v.rotated((n-1)*0.051)
		g.shots(source,v,damage,true,final,g.weapon)
	g.burst(source,g.Weapons.INK[g.weapon],4)

static func tick(g,id:int):
	var n:int=g.fired
	var beats:Array=BEATS[id]
	var k:float=g.swing/g.duration
	if n>=beats.size(): return
	var dir:int=g.face
	var w:int=g.weapon
	var target:Vector2=g.boss-Vector2(0,40)
	if w<6 and n==0 and id in [BREAKER,CHASE,RETURN,FLURRY] and k>=beats[0]-0.13 and k<beats[0]:
		# Capture actual drawings, not the eventual impact cel at draw time.
		var now:int=frame(w,id,k)
		if g.chain.echo!=now and g.phase not in ["charge","active","shift"]:
			g.chain.echo=now
			g.ghosts.append({p=g.p-Vector2(dir*6,0),life=0.104,f=dir,weapon=w,frame=now,who=g.hero})
	if k<beats[n]: return
	g.fired+=1
	g.strikes=g.fired
	var melee:bool=g.Weapons.RANGE[w]>0
	var damage:=roundi(g.Weapons.HEAVY_POWER[w]*POWER[id][n]*(2 if w==5 else 1))
	var final:bool=g.fired==beats.size() and id!=RETREAT
	var color:Color=g.Weapons.INK[w]
	if kick(w,id,n): g.sound.play("kick")
	else: g.sound.stroke(w,final)
	if w<6 and final and id in [RETURN,DOUBLE,FLURRY,CHASE,BREAKER]:
		g.burst(g.p+Vector2(-dir*8,-2),color,4)
	if !melee:
		var source:Vector2=g.p+Combat.Cels.root_delta(w,frame(w,id,beats[n]))+g.Weapons.anchor(w,frame(w,id,beats[n]))*Vector2(dir,1)
		projectile(g,id,n,source,target,damage,final)
		return
	if id==BREAKER and n==1:
		g.shots(g.p+Vector2(13*dir,-16),Vector2(dir*395,0),damage,true,true,w)
		g.bolts.back().wave=true
		return
	g.contact.open(g,g.ranked(damage,0),final,id==RISE)
	if id in [CRUSH,BREAKER]:
		g.shake=maxf(g.shake,3)
		g.burst(g.p+Vector2(dir*38,-3),color,9)

static func paint(a,g,id:int,f:int,p:Vector2,dir:int):
	var w:int=g.weapon
	var k:=clampf(g.swing/g.duration,0,1)
	var c:Color=g.Weapons.INK[w]
	var tip:Vector2=p+g.Weapons.anchor(w,f)*Vector2(dir,1)
	if w<6:
		paint_form(a,g,id,f,p,dir,BEATS[id])
		return
	var alpha:=0.46 if g.phase in ["active","charge","shift"] else 0.86
	var ranged:bool=!g.Weapons.RANGE[w]
	var center:=p+Vector2(1,-23)
	var duel=g.Arts.Duel
	if id in [CRUSH,BREAKER] and k<BEATS[id][0]:
		var u:float=k/BEATS[id][0]
		for j in 5:
			var axis:=Vector2.from_angle(TAU*j/5+u*1.55)
			var end:=tip+axis*(17-14*u)
			duel.lance(a,end+axis*8,end,Color(c,alpha*u),1.6)
	if id==CHASE and k>=0.25 and k<0.62:
		for i in 3:
			var q:=center+Vector2(-dir*i*4,i*9-8)
			duel.lance(a,q-Vector2(dir*34,0),q,Color(c,alpha*0.60),1.3)
	for i in BEATS[id].size():
		var u:=clampf((k-BEATS[id][i]+0.065)/0.29,0,1)
		if u<=0 or u>=1: continue
		var strength:=alpha*sin(PI*u)
		if ranged:
			a.light(tip,18,Color(c,strength*0.6))
			var origin:=tip+Vector2(dir*3,0)
			a.sigil(origin,5+8*u,Color(c,strength))
			continue
		var radius:=clampf(g.Weapons.RANGE[w]*0.58,26,60)
		if id==RISE:
			duel.crescent(a,center,dir,radius,lerpf(0.94,-1.45,u),-1.55,c,strength)
		elif id in [CRUSH,BREAKER]:
			var foot:=p+Vector2(dir*radius,-2)
			for side in [-1,1]:
				duel.lance(a,foot,foot+Vector2(side*35*u,-3),Color(c,strength),1.9)
				duel.lance(a,foot,foot+Vector2(side*18*u,-31*u),Color(c,strength),1.3)
			if !i: duel.crescent(a,center,dir,radius,-1.7+2.42*u,1.35,c,strength)
		elif w==2 or id in [CHASE,RETREAT,FLURRY]:
			var q:=center+Vector2(dir*radius*0.44,(i-1)*6)
			var line:=Vector2(dir*radius*(0.45+u),-5 if i%2 else 5)
			duel.lance(a,q,q+line,Color(c,strength),2.3)
		else:
			var side:=1 if i==0 else -1
			duel.crescent(a,center,dir,radius,side*lerpf(-1.18,1.1,u),side*1.5,c,strength)

# Inset pinpoint and shoulders form a four-point pixel flare. Keep the centre
# away from the actor's face even when the blade crosses the visor.
static func flare(a,q:Vector2,r:float,col:Color):
	if r<1.1: return
	q=q.round()
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		var extent:Vector2=axis*(r if axis==Vector2.DOWN else r*0.68)
		a.draw_line(q-extent,q+extent,col,1)
	a.draw_rect(Rect2(q-Vector2.ONE,Vector2(3,3)),Color("fffad9",col.a))

static func finish_light(a,g,f:int,p:Vector2,d:int):
	var beats:=[]
	for i in Combat.HITS[g.weapon][-1].size():
		beats.append(Combat.beat(g.weapon,g.combo-1,i))
	paint_form(a,g,-1,f,p,d,beats)

# Local time is reset at every contact, independent of attack speed.
static func paint_form(a,g,id:int,f:int,p:Vector2,d:int,beats:Array):
	var w:int=g.weapon
	var k:=clampf(g.swing/g.duration,0,1)
	var soft:=0.39 if g.phase in ["active","charge","shift"] else 0.94
	var c:Color=Combat.INK[w]
	var duel=g.Arts.Duel
	var scale_dir:=Vector2(d,1)
	var tip:=p+Combat.anchor(w,f)*scale_dir
	var hand:=p+Combat.anchor(w,f,true)*scale_dir
	var fin:=id in [-1,DOUBLE,RETURN,BREAKER,CHASE,FLURRY]
	var core:=p-Vector2(0,22)
	var first:float=beats[0]
	var warm:=clampf(k/first,0,1)
	if k<first:
		if id in [CRUSH,BREAKER] or id==-1:
			# The last sparks contract into the keyed tip just before release.
			for i in 5:
				var v:=Vector2.from_angle(TAU*i/5+warm*1.85)
				var end:=tip+v*(2+24*(1-warm))
				duel.lance(a,end+v*7,end,Color(c,warm*soft),1.45)
			flare(a,tip,9*pow(warm,3),Color(c,soft))
		if id==CHASE or (w==2 and id in [CRUSH,-1]):
			for i in 3:
				var q:=core+Vector2(-d*(13+i*4),i*7)
				duel.lance(a,q-Vector2(40*d*warm,0),q,Color(c,soft*warm),1.4)
	if id==BREAKER and k>0.21 and k<0.88:
		# Footprint and fragments are beneath the aerial somersault.
		var u:=smoothstep(0.21,0.88,k)
		for side in [-1,1]:
			var root:=p+Vector2(side*(4+u*31),-2)
			duel.lance(a,root,root+Vector2(side*(14-7*u),-2-10*u),Color(c,soft*sin(u*PI)),1.7)
	if w<3 and k>first-0.09 and k<beats[-1]+0.16 and tip.distance_to(hand)>10:
		var axis:=hand.direction_to(tip)
		duel.lance(a,hand.lerp(tip,0.45),tip+axis*6,Color(c,soft*0.75),1.7)
	for i in beats.size():
		var elapsed:float=(k-beats[i])*g.duration
		if elapsed< -0.06 or elapsed>0.22: continue
		var u:=clampf((elapsed+0.06)/0.28,0,1)
		var strength:=soft*sin(pow(u,0.73)*PI)
		var final:bool=fin and i==beats.size()-1
		var strike:int=frame(w,id,beats[i]) if id>=0 else Combat.frame_at(w,g.combo-1,beats[i])
		var q:=p+Combat.anchor(w,strike)*scale_dir
		var ink:=Color(c,strength)
		var side:=1 if i%2==0 else -1
		var flow:=smoothstep(0,0.49,u)
		if final:
			flare(a,q,11*(1-u),Color("fff8cf",strength))
			a.light(q,16+7*u,Color(c,strength*0.39))
		if w==0 and ((id==DOUBLE and i==0) or id==CRUSH or (id==FLURRY and i<2)):
			var knee:bool=id==FLURRY and i==1
			var axis:=Vector2(d,-0.53 if knee else 0.0)
			duel.lance(a,q-axis*23,q+axis*flow*24,ink,3)
			for j in 7:
				var v:=Vector2.from_angle((j-3)*0.42)*scale_dir
				duel.lance(a,q+v*flow*9,q+v*(17+flow*8),ink,1.5)
			flare(a,q,9*(1-u),ink)
		elif kick(w,id,i):
			var hub:=p+Vector2(d*3,-27)
			duel.crescent(a,hub,d,33,lerpf(0.52,-1.25,flow),-1.22,c,strength,p.y)
			for s in [-1,1]:
				var wind:=Vector2(d*0.78,s*0.6)
				duel.plumage(a,q+wind*13*u,wind,14*(1-u),ink)
		elif w==3:
			# Two banks of pinions peel from the release, never across the bow.
			for s in [-1,1]:
				for j in (3 if final else 1):
					var angle:=0.44+j*0.29+u*0.42
					var v:=Vector2(-d*cos(angle),s*sin(angle))
					duel.plumage(a,q+v*(4+u*23),v,18-j*3,Color(c,strength*(1-0.19*j)))
			if final:
				for j in 5:
					var tail:=q+Vector2(d*(u*42-j*7),sin(u*5+j)*9)
					flare(a,tail,3*(1-u),ink)
		elif w==4:
			# Concentric, open-sided pressure rings and falling brass.
			for j in (2 if final else 1):
				var r:=5+u*(11+j*9)
				var muzzle:=q+Vector2(d*u*(24-j*12),0)
				for s in [-1,1]:
					var prev:=muzzle+Vector2(0,s*r)
					for t in 9:
						var v:=Vector2.from_angle((t+1)*PI/10)
						var next:=muzzle+Vector2(v.y*r*d*0.42,s*r*v.x)
						a.draw_line(prev.round(),next.round(),ink,1.4)
						prev=next
			var shell:=q+Vector2(-d*(13+23*u),-48*u+61*u*u)
			duel.lance(a,shell,shell+Vector2.from_angle(u*11)*6,ink,2.1)
		elif w==5:
			var hub:=q.lerp(core,0.26)
			for s in [-1,1]:
				var vec:=Vector2(0.78*d,s*0.62*side)
				var line:=hub+vec*(flow*19-7)
				duel.lance(a,line-vec*25,line+vec*18,ink,2.4)
				if final:
					duel.crescent(a,hub,d,26,side*s*(flow*2.2-1.2),side*s*1.4,c,0.74*strength,p.y)
		elif w==2 or id==CHASE:
			var vec:=Vector2(d,(-0.42 if id==RISE else (0.52 if id==BREAKER else 0.11*side))).normalized()
			var point:=q+vec*(38*flow)
			duel.lance(a,q-vec*20,point,ink,2.3)
			for s in [-1,1]:
				var off:Vector2=vec.orthogonal()*s*(3+6*u)
				duel.lance(a,q+off-vec*9,point+off-vec*13,Color(c,strength*0.55),1.1)
			if final: flare(a,point,8*(1-u),ink)
		elif id==BREAKER or (w==1 and id in [-1,FLURRY] and final):
			var foot:=p+Vector2(14*d,-2)
			if !i: duel.lance(a,foot-Vector2(0,54),foot,ink,3.1)
			for s in [-1,1]:
				duel.lance(a,foot,foot+Vector2(s*40*flow,-3),ink,2.5)
				for j in 3:
					var base:=foot+Vector2(s*(7+j*11)*flow,-1)
					var shard:=Vector2(s*(j*4+5),-sin(PI*u)*(34-j*8))
					duel.lance(a,base,base+shard,ink,3-j*0.8)
		elif id in [RETURN,CRUSH] or (w==1 and id==DOUBLE):
			var r:=51 if w==1 else 37
			var prev:=core+Vector2(-d*r,0)
			for j in 25:
				var ang:float=side*(lerpf(-PI,0.46,flow)-j*0.093)
				var next:=core+Vector2(d*r*cos(ang),sin(ang)*12+side*i*7)
				if j:
					var glow:=strength*(1-j/25.0)
					a.draw_line(prev,next,Color(c,glow),4.4)
					a.draw_line(prev,next,Color("fff2cb",glow),1)
				prev=next
		else:
			if id==RISE: side=-1
			var radius:=47.0 if w==1 else 36.0
			core.y-=8
			duel.crescent(a,core,d,radius,side*lerpf(-1.24,1.22,flow),side*1.58,c,strength,p.y)
			if final: duel.crescent(a,core,d,radius+7,side*lerpf(-1.46,1.0,flow),side*1.24,c,strength*0.45,p.y)
