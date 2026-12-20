extends RefCounted
# One air action per take-off. Direction changes and contact use physics time,
# independent of the video sample rate. Returns to the common landing pose.
const TIME_J=[0.44,0.62,0.48,0.51,0.46,0.38,0.45,0.46,0.51]
const TIME_K=[0.61,0.79,0.65,0.69,0.72,0.53,0.69,0.72,0.73]
const CONTACT_J=[0.39,0.51,0.4,0.47,0.4,0.36,0.40,0.38,0.41]
const CONTACT_K=[0.44,0.51,0.45,0.56,0.54,0.4,0.50,0.51,0.50]
const PIVOT_TIME:=0.042
const GRAVITY:=628.0
const JUMP_SCALE:=0.96
const DRIVE:=0.81
const ACCEL:=480.0
const DRAG:=235.0
const REVERSE:=710.0

static func jump_velocity(from_floor:bool,bonus:float)->float:
	return (-331.0 if from_floor else -303.0)*JUMP_SCALE*(1.0+bonus*0.01)

static func launch_y(speed:float,charged:bool)->float:
	if !charged: return speed
	return speed*(0.65 if speed<0 else 0.85)

var turn:=0.0
var follow:=0.0
var committed_turn:=false
var used:=false
var dodged:=false
var active:=false
var heavy:=false
var contact:=0.0
var recovery:=0.0
var pending_art:=0
var pending_time:=0.0

func landed(g):
	pending_time=0
	if active and g.attack in ["normal","heavy"]:
		g.landing=0.19
		recovery=0.135 if heavy else 0.085
		g.attack=""
		g.combo=0
		g.vel.x*=0.60
		if heavy and g.fired>0 and g.Weapons.RANGE[g.weapon]:
			g.burst(g.p+Vector2(12*g.face,-3),g.Weapons.INK[g.weapon],7)
	elif g.landing>0:
		recovery=0.065
	active=false
	used=false
	dodged=false
	turn=0
	follow=0
	committed_turn=false

func steer(g,axis:int,dt:float):
	recovery=maxf(0,recovery-dt)
	follow=maxf(0,follow-dt)
	if committed_turn and !g.grounded and g.attack=="" and g.hurt<=0 and g.dash<=0:
		if follow>0: return
		committed_turn=false
		if g.attack_buf>0 or g.heavy_buf>0 or pending_time>0 or g.skill_buf>0: return
	committed_turn=false
	if g.attack=="" or g.hurt>0: active=false
	if g.attack!="" or g.hurt>0 or g.dash>0 or recovery>0 or g.guard.active:
		turn=0
		follow=0
	elif g.grounded:
		if axis: g.face=axis
		turn=0
	elif axis==-g.face:
		# Steering alone changes the landing point. Commit a facing change only
		# after braking, or immediately on an explicit reverse attack input.
		var requested:bool=!used and (g.attack_buf>0 or g.heavy_buf>0 or g.skill_buf>0 or pending_time>0)
		if requested or g.vel.x*axis>=0:
			g.face=axis
			committed_turn=requested
			if requested and g.vel.x*axis<0: g.vel.x=0
			follow=PIVOT_TIME
			turn=0
		else:
			turn=dt
	else:
		turn=0

func ready(g)->bool:
	return recovery<=0 and (g.grounded or (!used and follow<=0))

func can_swing(g,is_heavy:bool)->bool:
	if !ready(g): return false
	if g.grounded: return true
	# A very late press is buffered into the grounded attack. Do not cut a
	# half-finished attack to a single-frame hit on touching the floor.
	var w:int=g.weapon
	var time:float=(TIME_K[w]*CONTACT_K[w] if is_heavy else TIME_J[w]*CONTACT_J[w])
	# The action clock is slower than gravity. Predict the release with the
	# same vertical speed the heavy attack actually starts with.
	time/=g.Weapons.ATTACK_RATE
	var initial_y:=launch_y(g.vel.y,is_heavy)
	var floor_y:float=g.arena.floor_below(g,g.p.x,g.p.y)
	return g.p.y+time*(initial_y+0.5*GRAVITY*time)<floor_y

func begin(g,is_heavy:bool):
	g.contact.cancel()
	used=true
	active=true
	heavy=is_heavy
	var w:int=g.weapon
	g.attack="heavy" if heavy else "normal"
	g.attack_buf=0
	g.heavy_buf=0
	g.duration=TIME_K[w] if heavy else TIME_J[w]
	contact=CONTACT_K[w] if heavy else CONTACT_J[w]
	g.combo=1
	g.chain.reset()
	g.swing=0
	g.fired=0
	g.strikes=0
	g.crouch=false
	if heavy:
		g.sound.play("prep_"+str(w),-3)
		g.vel.y=launch_y(g.vel.y,true)

func frame(g)->int:
	var w:int=g.weapon
	var k:=clampf(g.swing/g.duration,0,1)
	if w>=6:
		return 256+roundi(k*23) if heavy else 80+roundi(k*15)
	var tick:=mini(7,roundi(8*k/contact)) if k<contact else 8+roundi(7*(k-contact)/(1-contact))
	return (296 if heavy else 280)+tick

func tick(g):
	var w:int=g.weapon
	var k:float=g.swing/g.duration
	if k<contact or g.fired: return
	var melee:bool=g.Weapons.RANGE[w]>0
	if !g.strikes:
		g.strikes=1
		g.sound.stroke(w,heavy)
		if melee:
			g.vel.x+=g.face*([66,37,98,0,0,88,0,0,54][w] if heavy else 30)
			if heavy: g.vel.y=maxf(245,g.vel.y)
		else:
			g.vel.x-=g.face*((140 if w==4 else 78) if heavy else 30)
	var raw:int=roundi(g.Weapons.HEAVY_POWER[w]*0.74) if heavy else g.Weapons.HITS[w][0][0]
	if w==5 and heavy: raw=34
	var target:Vector2=g.boss-Vector2(0,40)
	if melee:
		g.contact.open(g,g.ranked(raw,0),heavy)
	else:
		var source:Vector2=g.p+g.Weapons.anchor(w,frame(g))*Vector2(g.face,1)
		var speed:float=[485,660,0,385,348][w-3]*(1.24 if heavy else 1.0)
		g.shots(source,g.forward_aim(source,target)*speed,raw,true,heavy,w)
		g.burst(source,g.Weapons.INK[w],5)
	g.fired=1
