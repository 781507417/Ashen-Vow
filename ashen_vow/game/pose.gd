extends RefCounted
const Armed=preload("res://game/armed.gd")
const Combat=preload("res://game/weapons.gd")

static func install(a,count):
	for i in count:
		var spr=Armed.new()
		a.add_child(spr)
		a.armed.append(spr)

static func reset(a):
	for spr in a.armed: spr.hide()

static func frame(g,t,preview=false) -> int:
	var idle:=int(t*11)%16
	if preview: return idle
	if g.mode=="lost": return 72+mini(7,int(g.end_time*15))
	if g.hurt>0: return 64+clampi(int(8-g.hurt*36),0,7)
	if g.dash>0: return 56+clampi(int(8-g.dash*42),0,7)
	if g.attack!="":
		if g.mode!="demo" and g.air.active: return g.air.frame(g)
		var k:=clampf(g.swing/g.duration,0,1)
		if g.mode!="demo" and g.chain.running() and g.chain.variant>=0:
			var f:int=g.chain.Moves.frame(g.weapon,g.chain.variant,k)
			# The penultimate key was drawn as both the exit and the next entry.
			# With a queued ender, don't stand up in the middle of the transition.
			if g.weapon<6 and g.chain.pending!="" and g.chain.route+g.chain.pending in g.chain.Moves.ROUTES:
				f=mini(f,Combat.Cels.FORMS_FIRST+16*g.chain.variant+13)
			return f
		match g.attack:
			"normal": return Combat.frame_at(g.get('weapon') if g.mode!='demo' else 0,maxi(0,g.combo-1),k)
			"heavy": return 256+roundi(k*23)
			"counter": return g.Arts.Duel.counter_frame(g)
			"art": return 168+roundi(k*23)
			"ultimate": return 192+roundi(k*23)
			_: return 144+roundi(k*23)
	if g.mode=="demo": return idle
	if g.guard.active: return 216+mini(8,int(g.guard.age*90))
	if g.ward_time>0 and g.grounded and absf(g.vel.x)<6: return 216+clampi(int(16-g.ward_time*37),0,15)
	if !g.grounded:
		if g.weapon<6 and g.air.follow>0: return 312
		return 32+roundi(15*clampf((g.vel.y+337.0*g.AirCombat.JUMP_SCALE)/(670.0*g.AirCombat.JUMP_SCALE),0,1))
	if g.crouch: return 52+int(t*6)%4
	if g.landing>0: return 48+clampi(4-ceili(g.landing*4/0.19),0,3)
	if absf(g.vel.x)>6: return 16+int(g.gait)%16
	return idle

static func draw(a,h,p,dir,scale,tint,preview=false,try_kind=-1,finish=-1):
	var g=a.g
	var w: int=g.gear.weapon(h) if try_kind<0 else try_kind
	var f:=frame(g,a.t,preview)
	p+=Combat.Cels.root_delta(w,f)
	if !preview:
		if g.hurt>0: tint=Color(1.55,0.62,0.7)
		if g.mode!="demo" and g.chain.running() and g.chain.variant>=0:
			g.chain.Moves.paint(a,g,g.chain.variant,f,p,dir)
		elif w<6 and g.mode!="demo" and !g.air.active and g.attack=="normal" and g.combo==Combat.TEMPO[w].size():
			g.chain.Moves.finish_light(a,g,f,p,dir)
		elif f>=80 and f!=312 and (g.mode=="demo" or !g.guard.active): effects(a,w,f,p,dir,g)
	if try_kind<0:
		finish=g.gear.equipped(h,0).get("skin",-1)
	var spr=a.armed[h if try_kind<0 else 0]
	spr.display(w,f,finish,p,1 if f==312 else dir,scale,tint,a.t)

static func boss_frame(g) -> int:
	if g.mode=="win": return 72+mini(7,int(g.end_time*13))
	var k:=clampf(1-g.timer/g.span,0,1)
	if g.phase=="open": return 64+roundi(k*7)
	if g.phase=="shift": return 192+roundi(k*23)
	if g.phase in ["charge","active"]:
		var first: int={"弹":144,"柱":232,"光":192,"冲":168}[g.move]
		var split: int={"弹":7,"柱":10,"光":10,"冲":8}[g.move]
		return first+(roundi(k*split) if g.phase=="charge" else split+roundi(k*(23-split)))
	if g.bhurt>0: return 64+clampi(8-int(g.bhurt*83),0,7)
	return int(g.clock*11)%16

static func effects(a,w,f,p,dir,g):
	var col: Color=Combat.INK[w]
	var tip:=Combat.anchor(w,f)
	var center: Vector2=p+tip*Vector2(dir,1)
	if f>=280:
		var at: int=f-(296 if f>=296 else 280)
		var alpha:=0.52 if g.phase in ["active","charge"] else 0.86
		if at>=6 and at<=12:
			if Combat.RANGE[w]:
				a.draw_set_transform(p,0,Vector2(dir,1))
				if w in [2,5]:
					a.draw_line(Combat.anchor(w,f,true),tip+Vector2(11,0),Color(col,alpha*0.72),1.4)
				else:
					ribbon(a,w,f-at,f,col,alpha*(1.0-smoothstep(9,13,at)))
				a.draw_set_transform(Vector2.ZERO)
			else:
				a.light(center,14,Color(col,alpha*0.58))
		return
	if f>=256:
		var phase:=clampf(g.swing/g.duration,0,1)
		var release: float=Combat.HEAVY_HIT[w]
		if phase<release:
			for i in range(5):
				var d:=Vector2.from_angle(i*TAU/5+phase*3)
				var q:=center+d*(21*(1-phase/release)+4)
				a.draw_line(q,q+d*4,Color(col,phase/release),1.5)
		elif Combat.RANGE[w]:
			a.draw_set_transform(p,0,Vector2(dir,1))
			ribbon(a,w,256,f,col,1-smoothstep(release+0.07,0.95,phase))
			a.draw_set_transform(Vector2.ZERO)
		return
	if f>=216:
		if w<3:
			var q:=Vector2(7*dir,-23)+Vector2(p)
			var start:=0.0 if dir>0 else PI
			a.draw_arc(q,25,start-1.1,start+1.1,18,Color("ffde96"),2)
		elif w<6:
			for i in 3: a.draw_arc(p-Vector2(0,21),23+i*4,a.t*11+i*2,a.t*11+i*2+1.6,20,col,1)
		else: a.sigil(p-Vector2(0,24),20,col)
		return
	var k: float=g.swing/g.duration
	if w in [6,7]:
		a.light(center,29,Color(col,0.68))
		a.sigil(center,7+4*sin(PI*k),col)
		if g.mode!="demo" and (g.attack=="skill" or (g.combo==3 and w==6)): a.sigil(Vector2(g.boss.x,32),25,col)
	elif w in [3,4]:
		a.light(center,19,Color(col,0.48))
	else:
		var first: int=f-f%16 if f<144 else 144+int((f-144)/24)*24
		var r: float=Combat.RELEASE[w] if f<144 else (0.34 if f<192 else 0.54)
		if w<6 and f>=168 and f<192: r=g.Arts.Duel.STEPS[w][0]
		if k<r-0.09 or k>0.86: return
		a.draw_set_transform(p,0,Vector2(dir,1))
		var power:=1.0-smoothstep(r+0.12,0.84,k)
		if w==2 and g.combo!=2 and f<144:
			a.draw_line(Combat.anchor(w,f,true),tip+Vector2(23,0),Color(col,power),2)
		else:
			ribbon(a,w,first,f,col,power)
		a.draw_set_transform(Vector2.ZERO)

# Follow the baked edge in polar space. Ignore the preparation and the
# reversal at the end of the cut, to avoid a disconnected loop above the head.
static func ribbon(a,w,first,f,col,power):
	var pivot:=Vector2(1,-23)
	var edge:=Combat.anchor(w,f)-pivot
	var direction:=0.0
	var last:=edge+pivot
	var length:=0.0
	for j in range(1,mini(f-first,6)+1):
		var prev:=Combat.anchor(w,f-j)-pivot
		var angle:=edge.angle_to(prev)
		if absf(angle)<0.018: continue
		if direction==0: direction=signf(angle)
		if angle*direction<=0 or absf(angle)>2.8: break
		var segments:=maxi(3,ceili(absf(angle)*12))
		for n in range(1,segments+1):
			var u:=float(n)/segments
			length+=absf(angle)/segments
			if length>2.55: return
			var opacity: float=power*(1.0-length/2.55)
			var point:=pivot+edge.rotated(angle*u).normalized()*lerpf(edge.length(),prev.length(),u)
			for layer in 3:
				var offset:=1.0-layer*0.074
				var from:=pivot.lerp(last,offset)
				var to:=pivot.lerp(point,offset)
				a.draw_line(from,to,Color(col,opacity*(1.0-layer*0.28)),3.8)
			a.draw_line(last,point,Color(1,1,1,opacity),1.2)
			last=point
		edge=prev
