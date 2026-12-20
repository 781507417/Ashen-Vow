extends RefCounted
# Ground strings own the input history. g.combo only selects a pure-J pose
# row. The clock and the last scheduled strike govern every transition.
const Moves=preload("res://game/variations.gd")
enum Phase {IDLE, STARTUP, ACTIVE, RECOVERY, LINK}
const GRACE:=0.40
var phase:=Phase.IDLE
var route:=""
var pending:=""
var remaining:=0.0
var echo:=-1
var variant:=-1
var events:=1
var first:=0.0
var last:=0.0
var forward_limit:=0.0
var planted:=false

func reset():
	phase=Phase.IDLE
	route=""
	pending=""
	variant=-1
	remaining=0

func interrupt(g):
	g.contact.cancel()
	reset()
	g.combo=0
	g.attack_buf=0
	g.heavy_buf=0

func running()->bool:
	return phase in [Phase.STARTUP,Phase.ACTIVE,Phase.RECOVERY]

func advance(g,dt:float):
	if !running() and g.attack_buf<=0 and g.heavy_buf<=0: pending=""
	if phase==Phase.LINK:
		remaining-=dt
		if remaining<=0 or !g.grounded or g.attack!="":
			reset()
			g.combo=0

func next(g,button:String)->String:
	var candidate:=route+button
	if candidate in Moves.ROUTES: return candidate
	if !candidate.contains("K") and candidate.length()<=g.Weapons.TEMPO[g.weapon].size(): return candidate
	return button

func title_for(g,path:String)->String:
	var id:=Moves.ROUTES.find(path)
	if id>=0: return Moves.NAMES[g.weapon][id]
	return "重击" if path=="K" else "轻击 "+str(path.length())

func input(g,button:String):
	# Explicit taps always win over auto-J. Keep exactly one upcoming command,
	# including taps during hit stop. Another tap revises it until commitment.
	if g.grounded and running():
		pending=button
	elif g.grounded and g.attack=="" and (g.attack_buf>0 or g.heavy_buf>0):
		pending=button
	elif button=="K":
		g.heavy_buf=0.32 if g.grounded else 0.46/g.Weapons.ATTACK_RATE
		g.attack_buf=0
	else:
		g.attack_buf=0.24 if g.grounded else 0.34/g.Weapons.ATTACK_RATE
		g.heavy_buf=0

func start(g,button:String):
	g.contact.cancel()
	var w:int=g.weapon
	var committed:=running()
	var following:=committed or phase==Phase.LINK
	route=next(g,button) if following else button
	echo=-1
	variant=Moves.ROUTES.find(route)
	if committed: pending=""
	phase=Phase.STARTUP
	remaining=0
	g.combo=route.length() if !route.contains("K") else 0
	g.attack="heavy" if button=="K" else "normal"
	g.swing=0
	g.fired=0
	g.strikes=0
	g.heavy_buf=0
	g.attack_buf=0
	# Sample direction only at a new move. Facing stays committed mid-swing.
	g.commit_facing()
	g.vel.x=0
	planted=g.crouch and button=="J" and variant<0
	forward_limit=g.room_ahead(16.0)
	if variant>=0:
		events=Moves.BEATS[variant].size()
		first=Moves.BEATS[variant][0]
		last=Moves.BEATS[variant][-1]
		g.duration=Moves.duration(w,variant)
	elif button=="K":
		events=2 if w==5 else 1
		first=g.Weapons.HEAVY_HIT[w]
		last=first+0.21*(events-1)
		g.duration=g.Weapons.HEAVY_TIME[w]
	else:
		var c:int=g.combo-1
		events=g.Weapons.HITS[w][c].size()
		first=g.Weapons.beat(w,c,0)
		last=g.Weapons.beat(w,c,events-1)
		g.duration=g.Weapons.TEMPO[w][c]
	if button=="K" or w in [3,4]: g.sound.play("prep_"+str(w),-3)
	if button=="K" or variant>=0: g.crouch=false

# Root travel is the difference of two samples on the move's clock.
# A faster animation reaches its plant sooner without changing stride length.
func offset(g,k:float)->float:
	if planted: return 0.0
	var w:int=g.weapon
	var heavy:bool=g.attack=="heavy"
	var length:float=[12,26,34,0,0,19,0,0,14][w] if heavy else [5,15,21,0,0,11,0,0,8][w]
	var retreat:=0.0
	var start:=first-0.19
	var end:=first+0.055
	if variant==Moves.RETREAT:
		length=0
		retreat=23.0
	elif variant==Moves.CHASE:
		length=38 if w!=4 else 19
		start=0.2
		end=first
	elif variant==Moves.BREAKER:
		start=0.16
		end=0.54
		length=24 if w in [1,3,5] else 15
	elif variant==Moves.RISE and w in [3,4]:
		length=10
	elif variant>=0 and length>0:
		length*=0.78
	if w==2 and length>0: retreat=minf(minf(length,forward_limit)*0.37,10)
	var step:=minf(forward_limit,length)*smoothstep(start,end,k)
	step-=retreat*smoothstep(first+0.035,0.74,k) if variant==Moves.RETREAT else retreat*smoothstep(0.76,0.94,k)
	if w in [3,4]:
		for i in events:
			if variant>=0 and Moves.kick(w,variant,i): continue
			var beat:float=Moves.BEATS[variant][i] if variant>=0 else (first if heavy else g.Weapons.beat(w,g.combo-1,i))
			var kick:=0.0
			if w==4: kick=10.0 if heavy else 2.2
			elif heavy: kick=4.0
			step-=kick*smoothstep(beat,beat+0.09,k)
	return step

func travel(g,old:float,k:float):
	g.p.x+=g.face*(offset(g,k)-offset(g,old))

func can_cancel(g,limit:float)->bool:
	var recovery:float=[0.0,0.09,0.03,0.0,0.055,-0.04,0.0,0.0,0.03][g.weapon]
	if g.attack=="heavy": recovery+=0.055
	return running() and g.fired>=events and g.swing>=g.duration*maxf(limit+recovery,last+0.055)

func tick(g):
	if variant>=0: Moves.tick(g,variant)
	elif g.attack=="normal": g.Weapons.tick(g)
	else: g.Weapons.heavy(g)
	if g.mode!="fight" or !running(): return
	var k:float=g.swing/g.duration
	if k>=first: phase=Phase.ACTIVE
	if g.fired>=events and k>=last+0.055: phase=Phase.RECOVERY
	# Even a buffered branch shows the recovery pose. A terminal move must
	# finish its full duration before a fresh sequence can start.
	if g.grounded and pending!="" and phase==Phase.RECOVERY and k>=maxf(0.91,last+0.06) and next(g,pending).length()>1:
		start(g,pending)
	elif k>=1.0:
		if g.grounded and pending!="":
			start(g,pending)
		else:
			g.attack=""
			phase=Phase.LINK
			remaining=GRACE
			pending=""
			if !g.grounded: reset()
