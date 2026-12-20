extends RefCounted
# The player, the boss and the effects all use the same event clock.
const TIPS=["上挑腾空","地裂向前蔓延","中距三连刺","定点落箭","命中蓄力额外削韧 4 格","穿身背击"]
const GOLD=Color("ffcf79")
const EMBER=Color("ff7742")
const LEAF=Color("75ffd4")
const ICE=Color("abeaff")
const ROSE=Color("ff7392")
const STEPS=[[0.40],[0.53,0.64,0.75,0.86],[0.33,0.54,0.74],[0.32,0.41,0.50,0.59,0.68],[0.53],[0.42,0.66]]
const FINISH=[[0.54,0.66,0.77,0.88],[0.46,0.52,0.58,0.64,0.70,0.76,0.82]]

# Retiming the existing, skin-aware cels keeps the contact silhouette and
# counter damage on the same tick. The greatsword starts already braced.
const COUNTER_AT=[0.13,0.28,0.18]
static func counter_frame(g)->int:
	var w:int=g.weapon
	var contact:float=COUNTER_AT[w]
	var hit:int=[151,156,154][w]
	if g.swing<contact:
		return floori(lerpf([144,148,146][w],hit,g.swing/contact))
	return roundi(lerpf(hit,167,clampf((g.swing-contact)/(g.duration-contact),0,1)))

static func broken(g,seconds):
	if g.phase=="shift" or g.mode!="fight": return
	if g.arcade.mob_wave:
		var foe=g.arcade.focus
		if foe!=null and foe.hp>0: foe.enter(g.arcade.Foe.Act.STAGGER,seconds)
		return
	g.clash.strain(g,4)

static func parry(g,attacker=null):
	g.chain.interrupt(g)
	g.ward_time=0
	g.inv=0.46
	var gain:int=mini(g.guard.REWARD[g.weapon],ceili(g.capacity-g.energy))
	g.energy=minf(g.capacity,g.energy+gain)
	g.attack="counter"
	g.duration=[0.42,0.66,0.54][g.weapon]
	g.swing=0
	g.fired=0
	g.combo=0
	g.freeze=0.068
	g.sound.play("parry_"+str(g.weapon))
	g.burst(g.p+Vector2(19*g.face,-24),GOLD,16)
	if !g.arcade.mob_wave or (attacker!=null and attacker.hp>0): broken(g,1.14)
	g.message(["精准格挡 · 回锋","精准格挡 · 震地","精准格挡 · 追刺"][g.weapon]+("   体力 +%d"%gain if gain>0 else ""))

static func slide(g,dt,speed,stop):
	var d:float=g.approach_step(stop,dt*speed)
	if d>0:
		g.ghosts.append({p=g.p,life=0.13,weapon=g.weapon,f=g.face,who=g.hero,frame=counter_frame(g) if g.attack=="counter" else (192 if g.attack=="ultimate" else 168)+roundi(g.swing*23/g.duration)})
		g.p.x+=d*g.face

static func counter(g,dt):
	var w:int=g.weapon
	if w==0 and g.swing<0.13: slide(g,dt,440,24)
	if w==2 and g.swing>0.06 and g.swing<0.22: slide(g,dt,490,43)
	var time:float=COUNTER_AT[w]
	if g.swing<time or g.fired>0: return
	g.fired=1
	g.sound.stroke(w,true)
	var p:Vector2=g.p-Vector2(0,23)
	if w==1:
		g.area(Rect2(p-Vector2(83,48),Vector2(166,73)),g.ranked(85,1),true,false,true)
		g.shake=4
		g.sound.play("quake")
		for s in [-1,1]: g.burst(g.p+Vector2(s*41,-2),EMBER,10)
	elif w==2:
		g.area(Rect2(p.x-(127 if g.face<0 else 4),p.y-26,131,48),g.ranked(96,1),true)
		g.burst(p+Vector2(g.face*64,0),ICE,8)
	else:
		var zone:=Rect2(p.x-(67 if g.face<0 else 7),p.y-39,74,64)
		g.area(zone,g.ranked(72,1),true)
		if !zone.intersects(g.enemy_body(g.arcade.focus if g.arcade.mob_wave else null)):
			var src:=p+Vector2(g.face*16,0)
			g.shots(src,g.forward_aim(src,g.boss-Vector2(0,40))*680,48,true,true,-9)

static func perch(g,n:int) -> Vector2:
	var center: Vector2=g.cast_origin-Vector2(0,55)
	var dir:=Vector2.from_angle(-PI/2+(n-3)*0.35)
	return (center+dir*103).clamp(Vector2(10,34),Vector2(630,262))

static func tick(g,dt):
	var k: float=g.swing/g.duration
	var w: int=g.weapon
	var ult: bool=g.attack=="ultimate"
	var steps: Array=FINISH[g.hero] if ult else STEPS[w]
	var n: int=g.fired
	if ult and g.hero==0 and k>0.14 and k<0.54: slide(g,dt,458,37)
	if !ult:
		if w==0 and k<0.43: slide(g,dt,241,29)
		if w==2 and k>0.18 and k<0.68: slide(g,dt,268,56)
		if w==5 and k>0.12 and k<0.59:
			slide(g,dt,520,-39)
			g.inv=maxf(g.inv,0.09)
		if w==4 and g.grounded:
			var previous:float=k-dt/g.Weapons.ATTACK_TRAVEL*g.Weapons.ATTACK_RATE/g.duration
			g.p.x-=g.face*13*(smoothstep(0.53,0.67,k)-smoothstep(0.53,0.67,previous))
	if n>=steps.size() or k<steps[n]: return
	g.fired+=1
	var t: Vector2=g.boss-Vector2(0,40)
	var p: Vector2=g.p-Vector2(0,23)
	var gap: Vector2=(t-p).abs()
	var hand: Vector2=g.p+g.Weapons.anchor(w,(192 if ult else 168)+roundi(k*23))*Vector2(g.face,1)
	if n==0 and ult: g.sound.play("resolve_"+str(g.hero))
	if n==0: g.sound.play("art_"+str(w))
	elif w==1 or (ult and g.hero==0): g.sound.play("quake",-6)
	else: g.sound.play("swing_"+str(w),-4)
	if ult:
		if g.hero==1:
			var src:=perch(g,n)
			g.shots(src,src.direction_to(t)*735,26,true,n==6,-8)
			g.bolts.back().finish_weapon=w
			g.burst(src,g.Weapons.INK[w],3)
		else:
			if n==0:
				g.cast_at=g.p
				g.shake=4
				g.area(Rect2(p-Vector2(88,76),Vector2(176,152)),g.ranked(89,1),true)
			else: fissure(g,n-1,32,53)
		return
	match w:
		0:
			g.vel.y=-212
			g.grounded=false
			g.area(Rect2(p.x-(76 if g.face<0 else 8),p.y-76,84,95),g.ranked(89,1),true,false,true)
		1:
			if n==0:
				g.cast_at=g.p
				g.shake=4
			fissure(g,n,44,41)
		2:
			g.area(Rect2(p.x-(130 if g.face<0 else 4),p.y-21,134,42),g.ranked([23,26,38][n],1),n==2)
		3:
			var src: Vector2=g.cast_at+Vector2(17*(n-2)-g.face*36,-167)
			g.shots(src,Vector2(g.face*140,624),18,true,n==4,-5)
		4:
			g.shots(hand,g.forward_aim(hand,t)*881,95,true,true,-6)
			if !g.grounded: g.vel.x=-g.face*220
			g.burst(hand,GOLD,10)
		5:
			if n==1 and g.grounded: g.face=1 if g.boss.x>g.p.x else -1
			if gap.x<70 and gap.y<65:
				var back: bool=(g.p.x-g.boss.x)*(g.cast_origin.x-g.boss.x)<0
				g.hit_boss(g.ranked(29 if n==0 else (72 if back else 39),1),t,n==1)

static func fissure(g,n,raw,space):
	var foot: Vector2=g.cast_at+Vector2(g.face*(29+space*n),0)
	g.burst(foot,ICE if g.weapon==2 else EMBER,10)
	g.area(Rect2(foot.x-space*0.62,foot.y-74,space*1.24,77),g.ranked(raw,1),n==0)

static func lance(a,start:Vector2,end:Vector2,c:Color,width:float):
	var normal:=start.direction_to(end).orthogonal()*width
	var mid:=start.lerp(end,0.67)
	if start.distance_squared_to(end)<2 or width<0.1: return
	a.draw_colored_polygon(PackedVector2Array([start,mid+normal,end,mid-normal]),c)
	a.draw_line(mid,end,Color("fff7ce",c.a),1)

static func arrow(a,p:Vector2,v:Vector2,c:Color,alpha:float,heavy=false):
	var d:=v.normalized()
	var side:=d.orthogonal()
	var size:=1.6 if heavy else 1.0
	var tail:=p-d*21*size
	a.draw_line(tail,p,Color(c,alpha),size)
	for s in [-1,1]:
		a.draw_line(p,p+(-d*6+side*3*s)*size,Color(c,alpha),size)
		a.draw_line(tail+d*5,tail+side*3*s,Color(c,alpha),size)
	lance(a,tail,p,Color("fffbcb",alpha),size)

static func paint(a,g):
	var k:=clampf(g.swing/g.duration,0,1)
	var w: int=g.weapon
	var ult: bool=g.attack=="ultimate"
	var p: Vector2=g.p-Vector2(0,23)
	var t: Vector2=g.boss-Vector2(0,40)
	var face: int=g.face
	var power:=sin(k*PI)
	var tint:Color=g.Weapons.INK[w]
	var caution:=0.41 if g.phase in ["active","charge","shift"] else 1.0
	if ult and g.hero==1:
		for i in range(g.fired,7):
			var end:=perch(g,i)
			var u:=smoothstep(i*0.029,0.28+i*0.029,k)
			var pos: Vector2=(g.cast_origin-Vector2(0,29)).lerp(end,u)
			if w==5:
				var axis:Vector2=pos.direction_to(t)
				var edge:=Vector2.from_angle(k*8+i*PI/3).lerp(axis,smoothstep(0.2,0.46,k)).normalized()
				lance(a,pos-edge*12,pos+edge*11,Color(tint,caution*u),3)
				lance(a,pos-edge*5-edge.orthogonal()*5,pos-edge*5+edge.orthogonal()*5,Color(GOLD,u*caution),1.3)
			else: arrow(a,pos,t-pos,tint,u*caution,w==4)
			a.light(pos,15,Color(tint,u*0.55*caution))
		return
	if ult or w==1:
		var seq: Array=FINISH[0] if ult else STEPS[1]
		var step:=53 if ult else 41
		if k<seq[0]:
			for j in 7:
				var v:=Vector2.from_angle(j*TAU/7+k*4)
				var q:=p+v*(55-85*k)
				lance(a,q+v*9,q,Color(tint,power*caution),1.6)
		for i in range(1 if ult else 0,g.fired):
			var u:=clampf((k-seq[i])/0.23,0,1)
			if u>=1: continue
			var base: Vector2=g.cast_at+Vector2(face*(29+(i-int(ult))*step),0)
			for j in [-1,0,1]:
				var end:=base+Vector2(face*(13+j*15),-sin(u*PI)*(76-abs(j)*32)*(1.3 if ult else 1.0))
				if w==2:
					end.x-=face*(34+12*j)
					lance(a,end,base,Color(ICE,(1-u)*caution),3)
					lance(a,end.lerp(base,0.4),base,Color("ffffff",(1-u)*caution),1)
				else:
					lance(a,base,end,Color(EMBER,(1-u)*caution),7)
					lance(a,base,base.lerp(end,0.77),Color(GOLD,(1-u)*caution),3)
			a.light(base,37,Color(tint,(1-u)*caution))
		return
	match w:
		0:
			var u:=smoothstep(0.24,0.73,k)
			for j in 14:
				var ang:=1.1-u*3.5+j*0.11
				var v:=Vector2(cos(ang)*face,sin(ang))
				var q:=p+v*48
				lance(a,q,q+v.orthogonal()*face*7,Color(GOLD,power*(1-j/14.0)),4-j*0.22)
		2:
			for i in g.fired:
				var u:=clampf((k-STEPS[w][i])/0.25,0,1)
				var h: int=[-11,6,-2][i]
				lance(a,p+Vector2(face*12,h),p+Vector2(face*(107+u*35),h-6),Color(ICE,1-u),3)
		3:
			var center: Vector2=g.cast_at+Vector2(0,52)
			for s in [-1,1]:
				var end:=center+Vector2(s*52,0)
				lance(a,center,end,Color(LEAF,power),2)
				a.draw_line(end,end+Vector2(-6*s,-6),Color(LEAF,power),1)
			if k<0.38: lance(a,p,p+Vector2(48*face,-170)*power,Color(LEAF,power),2)
		4:
			if !g.fired:
				a.draw_dashed_line(p,t,Color(GOLD,power*0.7),1,4)
				for j in 4:
					var d:=Vector2.from_angle(PI/2*j)
					var q:=t+d*(60-84*k)
					lance(a,q+13*d,q,GOLD,2)
		5:
			for i in g.fired:
				var u:=clampf((k-STEPS[w][i])/0.27,0,1)
				var v:=Vector2(54,32 if i==0 else -32)
				if t.distance_to(p)<90: lance(a,t-v,t+v,Color(ROSE,1-u),4)

# Short, phased accents live below the warning pass and character sprites.
# All distances are expressed in the 640 x 360 gameplay canvas.
static func plumage(a,base:Vector2,dir:Vector2,size:float,c:Color):
	if size<=0.5: return
	var wing:=dir.orthogonal()
	var end:=base+dir*size
	lance(a,base,end,c,size*0.105)
	for j in 3:
		var root:=base.lerp(end,0.15+j*0.15)
		var tip:=root+(dir*0.24+wing*0.18)*size
		lance(a,root,tip,c,size*0.046)

static func crescent(a,p:Vector2,dir:int,r:float,angle:float,sweep:float,c:Color,alpha:float,floor_y:float=INF):
	if alpha<=0.01: return
	var prev:=Vector2.ZERO
	for j in 25:
		var f:=j/24.0
		var theta:=angle-sweep*(1-f)
		var v:=Vector2(dir*cos(theta),sin(theta))
		var tip:Vector2=(p+v*(r+2*f)).round()
		if j and tip.y<=floor_y and prev.y<=floor_y:
			var strength:=sin(PI*f*0.75)*alpha
			a.draw_line(prev,tip,Color(c,0.42*strength),maxf(1,9*f))
			a.draw_line(prev,tip,Color(c,strength),maxf(1,4*f))
			a.draw_line(prev,tip,Color("fff9d6",strength),1.2)
			if j%5==0 and tip.y<floor_y-13:
				var shard:=tip+v*(6+5*sin(theta*5))
				lance(a,shard,shard+v.orthogonal()*dir*7,Color(c,strength),1.5)
		prev=tip

static func performance(a,g):
	var p: Vector2=g.p-Vector2(0,23)
	var d: int=g.face
	var w: int=g.weapon
	var soft:=0.56 if g.phase in ["active","charge","shift"] else 1.0
	if g.landing>0:
		var u:float=1-g.landing/0.19
		for s in [-1,1]:
			var foot: Vector2=g.p+Vector2(s*9,-2)
			lance(a,foot,foot+Vector2(s*(12+22*u),-2-u*4),Color("e2a871",(1-u)*0.7),2.6)
	if g.ward_time>0:
		var u:float=1-g.ward_time/0.43
		if g.hero==0:
			var q:=p+Vector2(d*26,0)
			for s in [-1,1]:
				var top:=q+Vector2(-d*9,29*s)
				lance(a,top,q+Vector2(7*d,0),Color(GOLD,1-u),3)
				lance(a,top,p+Vector2(-9*d,s*17),Color(GOLD,1-u),2)
		else:
			for i in 8:
				var v:=Vector2.from_angle(i*TAU/8+u*2)
				plumage(a,p+v*(19+u*22),v.orthogonal(),16,Color(LEAF,1-u))
	if g.attack=="" or (g.chain.running() and g.chain.variant>=0): return
	var k:=clampf(g.swing/g.duration,0,1)
	var power:=sin(k*PI)*soft
	var heavy:bool=g.attack=="heavy"
	var art:bool=g.attack=="art"
	var ultimate:bool=g.attack=="ultimate"
	# Aerial effects follow the keyed tip, never the ground-slam position.
	if g.air.active:
		if !heavy: return
		var elapsed:float=k-g.air.contact
		if elapsed< -0.19 or elapsed>0.28: return
		var edge:Vector2=g.p+g.Weapons.anchor(w,g.air.frame(g))*Vector2(d,1)
		var c:Color=g.Weapons.INK[w]
		if elapsed<0:
			var r:=3.0-62*elapsed
			for i in 4:
				var v:=Vector2.from_angle(i*PI/2+k*5)
				lance(a,edge+v*r,edge+v*(r+4),Color(c,soft*(1+elapsed*5)),1.8)
		else:
			var fade:float=soft*(1-elapsed/0.28)
			if w in [0,1]:
				for i in 3:
					var q:=edge+Vector2(-d*i*6,-i*4)
					lance(a,q,q+Vector2(-d*(7+i*3),-24*fade),Color(c,fade*0.8),1.9)
			elif w in [2,5]:
				for side in [-1,1]:
					var v:=Vector2(d,side*(0.56 if w==5 else 0.18))
					lance(a,edge-v*13,edge+v*15,Color(c,fade),2)
			elif w==3:
				for side in [-1,1]: plumage(a,edge,Vector2(-d*0.7,side*0.7),20*fade,Color(LEAF,fade))
			else:
				a.draw_arc(edge,5+elapsed*52,0,TAU,16,Color(GOLD,fade),1.4)
		return
	var hit:float=g.Weapons.HEAVY_HIT[w] if heavy else (STEPS[w][0] if art else 0.54)
	var t:=clampf((k-hit)/0.30,0,1)
	if g.attack=="normal": return
	if g.attack=="counter" and w in [1,2]:
		var u:=clampf((g.swing-COUNTER_AT[w]+0.008)/0.31,0,1)
		if u<=0: return
		if w==1:
			for s in [-1,1]:
				var foot:Vector2=g.p+Vector2(s*u*86,-1)
				lance(a,g.p,foot,Color(EMBER,1-u),4)
				lance(a,foot,foot+Vector2(s*9,-sin(PI*u)*48),Color(GOLD,1-u),5)
		else:
			for j in [-1,0,1]:
				var start:=p+Vector2(d*20,j*6)
				lance(a,start,start+Vector2(d*110,-j*6),Color(ICE,1-u),2)
		return
	if g.attack in ["skill","counter"]:
		if g.hero==0:
			for j in 3:
				var pos:=p+Vector2(d*(4+j*7),-14+j*14)
				lance(a,pos-Vector2(d*power*(76-j*16),0),pos,Color(GOLD,power*0.85),3)
			crescent(a,p,d,42,-1.8+2.4*smoothstep(0.18,0.56,k),1.65,GOLD,power)
		else:
			for i in 5:
				var u:=fposmod(k*1.6+i*0.2,1)
				var q:=p+Vector2(d*(18+42*u),23-55*u)
				plumage(a,q,Vector2(d*0.85,-0.53),12+4*i,Color(LEAF,power*(1-u)))
		return
	if ultimate and w in [1,2,4,5]:
		weapon_final(a,g,k,soft)
		return
	if ultimate and g.hero==1:
		# Seven feathers fan out from a pair of wings, then break into arrows.
		for side in [-1,1]:
			for j in 6:
				var f:=smoothstep(0.02*j,0.27+j*0.035,k)
				var v:=Vector2(side*cos(-1.12+0.22*j),sin(-1.12+0.22*j))
				var q:Vector2=g.cast_origin+Vector2(side*13,-37)
				q.y-=21*sin(minf(k/0.98,1.0)*PI)
				plumage(a,q+v*j*2,v,(68-j*6)*f,Color(LEAF,soft*0.72*(1-smoothstep(0.4,0.83,k))))
		for i in 7:
			var u:=clampf((k-FINISH[1][i]+0.12)/0.29,0,1)
			if u<=0 or u>=1: continue
			var q:=perch(g,i)
			a.draw_arc(q,6+u*13,-PI+u,PI/2+u,18,Color(LEAF,sin(u*PI)*soft),1)
		return
	if ultimate:
		var foot: Vector2=g.cast_at if g.fired else g.p
		var q:=foot+Vector2(d*13,0)
		var h:=107*minf(1,k*3.0)
		var top:=q-Vector2(0,h+40*(1-smoothstep(0.33,0.54,k)))
		var c:=Color(GOLD,power*(1-t))
		lance(a,top,top+Vector2(0,h),c,8)
		lance(a,top,top+Vector2(0,h),Color("fffbc4",c.a),3)
		lance(a,top-Vector2(0,24),top,c,3)
		for s in [-1,1]:
			lance(a,top,top+Vector2(s*26,-9),c,3)
			for j in 4:
				var v:=Vector2(s*(0.55+0.13*j),-0.84+0.15*j).normalized()
				plumage(a,top+Vector2(6*s,4*j),v,48-j*6,c)
		crescent(a,p,d,57,-2.45+3.0*smoothstep(0.38,0.61,k),2.12,EMBER,power,foot.y)
	if w==1 or ultimate:
		if t>0 and t<1:
			var root: Vector2=(g.cast_at if !heavy else g.p)+Vector2(d*39,-2)
			for i in 11:
				var v:=Vector2.from_angle(-2.8+i*0.23)
				var q:=root+v*(14+fmod(i*19,55))*t+Vector2(0,t*t*15)
				lance(a,q,q-v*11,Color(EMBER,soft*(1-t)),2.0)
				a.draw_rect(Rect2(q.round(),Vector2(2,2)),Color(GOLD,1-t))
			for s in [-1,1]:
				lance(a,root,root+Vector2(s*110*t,-1),Color(GOLD,(1-t)*soft),3)
	elif w==0:
		var u:=smoothstep(hit-0.19,hit+0.22,k)
		crescent(a,p,d,51,lerpf(-2.35,0.48,u) if heavy else lerpf(1.05,-2.2,u),1.93 if heavy else -1.97,EMBER,power)
	elif w==2:
		var u:=fposmod(k-hit,0.21)/0.21
		if k>hit-0.09:
			for s in [-1,1]:
				var q:=p+Vector2(d*42,s*(8+u*8))
				lance(a,q,q+Vector2(d*(31+u*59),-s*10),Color(ICE,power*(1-u)),2)
	elif w==3:
		if art:
			var roof: Vector2=g.cast_at-Vector2(d*36,155)
			for i in 5:
				var u:=smoothstep(0.02*i,0.24+0.04*i,k)
				if i<g.fired: continue
				var q:Vector2=p.lerp(roof+Vector2((i-2)*17,0),u)-Vector2(0,sin(u*PI)*35)
				plumage(a,q,Vector2(0.23*d,0.97),24,Color(LEAF,power))
		else:
			for s in [-1,1]:
				plumage(a,p+Vector2(d*20,4),Vector2(-d*0.65,s*0.76),power*37,Color(LEAF,power))
	elif w==4:
		var origin:=p+Vector2(d*28,0)
		for side in [-1,1]:
			var r:float=side*(16-9*minf(1,k/hit))
			lance(a,origin+Vector2(-18*d,r),origin+Vector2(18*d,r),Color(GOLD,power),1.7)
			if t>0: lance(a,origin,origin+Vector2(42*d,side*28*t),Color(ICE,(1-t)*soft),3)
	elif w==5:
		for s in [-1,1]:
			var v:=Vector2(1,s*0.49)
			var q:=p+Vector2(0,s*7)
			lance(a,q-v*d*56,q+v*d*30,Color(ROSE,0.72*power),3)
	
# P keeps its class damage schedule. The pose, trail and release silhouette
# are keyed to the equipped weapon, and warning frames suppress large blooms.
static func weapon_final(a,g,k:float,soft:float):
	var w:int=g.weapon
	var d:int=g.face
	var c:Color=g.Weapons.INK[w]
	var loc:Vector2=g.p if w<3 else g.cast_origin
	var center:=loc-Vector2(0,68 if w==4 else 55)
	var h:=sin(PI*k)*soft
	if w==1:
		var wind:=smoothstep(0.08,0.54,k)
		var crush:=smoothstep(0.54,0.86,k)
		for s in [-1,1]:
			for j in 4:
				var anchor:=loc+Vector2(s*(12+11*j+crush*34),-2)
				var height:=sin(PI*wind)*(49+12*j)+sin(PI*crush)*(67-10*j)
				var point:=anchor+Vector2(s*9*(2*crush-1),-height)
				lance(a,point,anchor,Color(EMBER,h),4)
				lance(a,point.lerp(anchor,0.35),anchor,Color(GOLD,h),1.6)
			if crush>0: lance(a,loc,loc+Vector2(s*121*crush,-2),Color(GOLD,(1-crush)*soft),2.6)
	elif w==2:
		for j in 6:
			var time:=0.54+j*0.055
			var u:=smoothstep(time-0.16,time,k)
			var v:=Vector2(d*0.52,0.85)
			var q:=loc+Vector2(d*(23+j*18),0)-v*114*(1-u)
			var alpha:=h*smoothstep(0.018*j,0.18+0.02*j,k)*(1-smoothstep(time,time+0.1,k))
			lance(a,q-v*(22+57*u),q,Color(ICE,alpha),2.4)
			for s in [-1,1]:
				lance(a,q-v*16,q-v*21+v.orthogonal()*4*s,Color(GOLD,alpha),1.2)
	elif w==4:
		for j in 2:
			var radius:float=(37+j*21)*smoothstep(0,0.28,k)
			var dir:=1 if j else -1
			for i in 8:
				var angle:=i*TAU/8+k*dir*3
				var opacity:=h*(1-smoothstep(0.47,0.8,k))
				if radius>0.5: a.draw_arc(center,radius,angle,angle+0.53,9,Color(c,opacity),1.2)
				var v:=Vector2.from_angle(angle)
				lance(a,center+v*radius,center+v*(radius+10),Color(c,opacity),2.1)
		for i in 7:
			var u:=clampf((k-FINISH[1][i]+0.08)/0.19,0,1)
			if u>0 and u<1: a.draw_arc(perch(g,i),6+11*u,0,TAU,18,Color(c,soft*sin(PI*u)),1.4)
	elif w==5:
		for j in 3:
			var u:=clampf((k-j*0.075)/0.72,0,1)
			var r:=26+u*39
			crescent(a,center,d,r,j*TAU/3+8*u,1.75,c,sin(PI*u)*soft,loc.y)
			for i in 5:
				var axis:=Vector2.from_angle(i*TAU/5+u*5+j)
				var q:=center+axis*r
				if q.y>loc.y-11: continue
				lance(a,q,q+axis.orthogonal()*10,Color(ROSE,sin(PI*u)*soft),1.7)
