extends RefCounted
# One parry opportunity per press. Holding through counter recovery only
# resumes ordinary defense. A block consumes stamina on contact, not on raise.
const COST=[13,21,17]
const WINDOW=[0.17,0.145,0.115]
const CHIP=[0.14,0.05,0.24]
const REWARD=[18,19,25]
var held:={}
var buffer:=0.0
var active:=false
var age:=0.0
var lock:=0.0
var precise:=false
var impact:=0.0
var broken:=0.0

func press(key):
	if held.is_empty(): buffer=0.14
	held[key]=true

func reset():
	active=false
	held.clear()
	buffer=0
	precise=false

func cost(g)->int:
	return maxi(4,roundi((COST[g.weapon]-3*g.arcade.perks[2])*(0.55 if g.buff>0 else 1.0)))

func window(g)->float:
	return WINDOW[g.weapon]+(0.045 if g.buff>0 else 0.0)

func step(g,dt):
	impact=maxf(0,impact-dt)
	lock=maxf(0,lock-dt)
	broken=maxf(0,broken-dt)
	buffer=maxf(0,buffer-dt)
	if g.hurt>0 or g.dash>0 or broken>0 or g.hp<=0:
		active=false
		return
	if active:
		age+=dt
		if age>window(g): precise=false
		if held.is_empty() and age>=0.09: active=false
	# Only a new press may cancel an attack. The original held key must
	# never eat an automatic riposte, even if it is still depressed.
	if !active and (buffer>0 or (!held.is_empty() and g.attack=="")):
		var fresh:=buffer>0 and lock<=0
		g.cancel_for_defense()
		g.commit_facing()
		g.crouch=false
		g.vel.x=0
		active=true
		precise=fresh
		buffer=0
		age=0
		lock=0.32
		g.sound.play("guard_raise")
	if active:
		g.attack_buf=0
		g.heavy_buf=0
		g.skill_buf=0

func intercept(g,raw:float,attacker,side:int,rule:String)->bool:
	if !active or side!=g.face or rule=="bypass": return false
	if precise and age<=window(g):
		active=false
		precise=false
		impact=0.24
		if attacker!=null and attacker.hp>0:
			g.arcade.focus=attacker
			g.boss=attacker.pos+Vector2(0,18)
		g.Arts.Duel.parry(g,attacker)
		g.precision(false)
		if g.stats.wind: g.haste_buff=maxf(g.haste_buff,2.0)
		return true
	if rule=="perfect": return false
	var price:=cost(g)
	if g.energy<price:
		g.energy=0
		g.recovery_wait=0.95
		broken=0.68
		reset()
		g.sound.play("guard_break")
		g.message("破防  ·  体力耗尽")
		return false
	g.energy-=price
	g.recovery_wait=0.62
	impact=0.15
	g.inv=0.20
	g.freeze=maxf(g.freeze,0.035)
	g.shake=maxf(g.shake,2)
	var chip:=maxi(0,roundi((raw-g.stats.armor)*CHIP[g.weapon]*(0.3 if g.buff>0 else 1.0)*(0.65 if g.quick.guard>0 else 1.0)))
	chip=mini(chip,g.hp)
	g.hp-=chip
	g.impact.player(g,chip,g.Impact.BLOCK,side)
	g.burst(g.p+Vector2(19*g.face,-26),g.GOLD,9)
	g.sound.play("block_"+str(g.weapon))
	if !g.hp: g.finish(false)
	elif g.buff>0 and (attacker!=null or !g.arcade.mob_wave):
		var target:Rect2=g.enemy_body(attacker)
		if absf(target.get_center().x-g.p.x)<94: g.strike(attacker,15,target.get_center(),true,true)
	return true

func draw(a,g):
	if !active and impact<=0: return
	var p:Vector2=g.p+Vector2(g.face*4,-24)
	var spin:=0.0 if g.face>0 else PI
	var c:Color=g.Weapons.INK[g.weapon]
	var r:=24.0+minf(age*20,3.0)-3.0*sin(PI*clampf(impact/0.15,0,1))
	var fade:=clampf(impact/0.24,0,1)
	if active:
		var hue:=Color.WHITE if precise else c
		var lip:=p+Vector2(g.face*r,0)
		# Faceted silhouette leaves the fighter's hands and head clear.
		var edge:=PackedVector2Array()
		for v in [Vector2(-12,-22),Vector2(-4,-16),Vector2(0,-4),Vector2(0,6),Vector2(-5,16),Vector2(-12,22)]:
			edge.append((lip+v*Vector2(g.face,1)).round())
		a.draw_colored_polygon(edge,Color(c,0.15+fade*0.3))
		a.draw_polyline(edge,Color(c,0.30),4)
		a.draw_polyline(edge,hue,1.4)
		for s in [-1,1]:
			var v:=lip+Vector2(-g.face*7,0)
			g.Arts.Duel.lance(a,v,v+Vector2(-g.face*2,s*11),hue,2.7)
			g.Arts.Duel.lance(a,v,v+Vector2(g.face*s*9,0),hue,1.8)
		if g.buff>0: a.draw_arc(p,r+4,spin-1.06,spin+1.06,24,g.GOLD,1.5)
	if fade>0:
		var point:=p+Vector2(g.face*r,0)
		a.draw_arc(point,3+19*(1-fade),0,TAU,22,Color(c,fade),1.5)
		for i in 6:
			var d:=Vector2.from_angle(i*TAU/6+0.26)
			g.Arts.Duel.lance(a,point,point+d*fade*(38 if i%3==0 else 22),Color("fffbd3",fade),2.5)
