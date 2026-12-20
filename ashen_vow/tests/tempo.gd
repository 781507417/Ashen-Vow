extends SceneTree
# Real-time regression checks. Measure world travel, not the unscaled carry velocity.
const DT:=1.0/60
var g
var errors:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,msg:String):
	if !ok:
		push_error(msg)
		errors+=1

func near(a:float,b:float,msg:String,tol:=0.002):
	check(absf(a-b)<tol,"%s: %.5f vs %.5f"%[msg,a,b])

func tap(code):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func tick(n:=1):
	for i in n: g.step(DT)

func equip(w:int):
	g.hero=g.Gear.CLASSES.map(func(items):return w in items).find(true)
	g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
	g.start()
	g.p=Vector2(260,285)
	g.boss.x=570
	g.test_fire=false
	g.test_axis=0
	g.stats.haste=0
	g.transition("wait",10)

func attack_clocks(w:int):
	for code in [KEY_J,KEY_K,KEY_O,KEY_U,KEY_P]:
		equip(w)
		tap(code)
		tick(6)
		var tag:="%d/%d"%[w,code]
		check(g.attack!="","attack started "+tag)
		near(g.swing,0.075,"player clock "+tag)
		near(g.timer,9.9,"boss clock "+tag)
		var frames:=6
		while g.attack!="" and frames<180:
			tick()
			frames+=1
		check(g.attack=="","complete "+tag)
		near(g.elapsed,g.duration/0.75,"duration "+tag,DT+0.001)
		if w==0 and code==KEY_J: print("Sword J base 0.640 s, measured ",g.elapsed)
		if code in [KEY_U,KEY_P]:
			var index:=0 if code==KEY_U else 1
			near(g.art_cd[index]+g.elapsed,g.Arts.CD[index],"real cooldown "+tag)
	for code in [KEY_J,KEY_K]:
		equip(w)
		tap(KEY_SPACE)
		tick(5)
		tap(code)
		tick(6)
		check(g.air.active,"air attack "+str(w))
		near(g.swing,0.075,"air clock "+str(w))

func travel():
	for dir in [-1,1]:
		for code in [KEY_J,KEY_K,KEY_P]:
			equip(3)
			g.test_axis=dir
			g.boss.x=575 if dir>0 else 30
			tap(code)
			tick(9)
			var x:float=g.p.x
			tick(3)
			near(g.p.x,x,"no ground drive "+str(code),0.01)
		equip(3)
		g.test_axis=dir
		tap(KEY_SPACE)
		tick(12)
		tap(KEY_J)
		var start:float=g.p.x
		tick()
		near(g.p.x-start,g.vel.x*DT*0.70,"air travel")
	equip(0)
	tap(KEY_O)
	tick(14)
	var p0:float=g.p.x
	tick(3)
	near(g.p.x-p0,405*0.70*3*DT,"knight charge")
	equip(0)
	tap(KEY_U)
	tick(6)
	near(g.p.x-260,241*0.70*6*DT,"weapon dash")
	equip(0)
	tap(KEY_J)
	tick(29)
	near(g.p.x-260,5.0,"planted step",0.01)
	equip(3)
	g.stats.haste=18
	tap(KEY_J)
	tick(6)
	near(g.swing,0.075*1.18,"haste")
	equip(3)
	tap(KEY_L)
	tick(5)
	near(g.p.x-260,480*DT*5,"unmodified dodge")

func jump():
	equip(3)
	tap(KEY_SPACE)
	var height:=0.0
	for i in 70:
		tick()
		height=maxf(height,g.FLOOR_Y-g.p.y)
		if g.grounded: break
	check(height>82 and height<86,"starting gear apex")
	print("Ranger apex ",height,", flight seconds ",g.elapsed)
	for x in [108,532]:
		equip(0)
		g.p.x=x
		g.stats.jump=0
		tap(KEY_SPACE)
		tick(56)
		check(g.grounded and g.p.y==(225 if x==108 else 211),"unassisted platform "+str(x))
	equip(3)
	g.test_axis=1
	tap(KEY_SPACE)
	tick(20)
	var speed:float=g.vel.x
	g.test_axis=0
	tick(6)
	near(g.vel.x,speed-23.5,"release drift")
	speed=g.vel.x
	g.test_axis=-1
	tick(5)
	near(g.vel.x,speed-710*5*DT,"reverse resistance")
	tick()
	check(g.face==1 and g.vel.x>0,"brake before pivot")
	while g.vel.x>0 and !g.grounded:
		check(g.face==1,"no turn while still travelling forward")
		tick()
	check(g.face==-1 and g.vel.x<0,"face follows reversal")
	tap(KEY_SPACE)
	tick()
	near(g.vel.y,-303*0.96*1.04+628*DT,"second jump")
	# A late aerial input must not animate a heavy whose hit lies below the floor.
	equip(1)
	tap(KEY_SPACE)
	tick(40)
	tap(KEY_K)
	tick()
	check(!g.air.active and g.heavy_buf>0,"late K buffered")
	tick(28)
	check(g.grounded and g.attack=="heavy" and !g.air.active,"late K becomes grounded")

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	for w in 9: attack_clocks(w)
	travel()
	jump()
	print("Tempo failures: ",errors)
	quit(errors)
