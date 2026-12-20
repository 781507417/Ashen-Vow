extends SceneTree
var g
var errors:=0
func _initialize(): run.call_deferred()
func check(ok,label):
	if !ok:
		push_error(label)
		errors+=1

func key(code,pressed:=true):
	var ev:=InputEventKey.new()
	ev.pressed=pressed
	ev.keycode=code
	g._input(ev)

func tick(frames:=1):
	for i in frames: g.step(1.0/60)

func equip(w:int,dir:=1):
	g.hero=g.Gear.CLASSES.map(func(items):return w in items).find(true)
	g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
	g.start()
	g.test_axis=0
	g.p.x=315
	g.boss.x=315+50*dir
	g.face=dir
	g.stats.evade=0
	g.energy=45
	g.transition("wait",10)
	g.sound.recorded.clear()

func defense(w,dir):
	var code:=KEY_L if dir==1 else KEY_SHIFT
	equip(w,dir)
	key(code)
	tick(15)
	check(g.guard.active and !g.guard.precise,"hold")
	g.damage(30,null,dir)
	check(g.hp>g.max_hp-9 and g.energy==45-g.guard.cost(g) and g.attack=="","block %s"%w)
	check(g.sound.recorded.has("block_"+str(w)),"block sound")
	key(code,false)
	tick(6)
	check(!g.guard.active,"release")
	equip(w,dir)
	key(code)
	tick(2)
	g.damage(30,null,dir)
	check(g.hp==g.max_hp and g.energy==45+g.guard.REWARD[w] and g.attack=="counter","parry")
	check(g.sound.recorded.has("parry_"+str(w)),"parry sound")
	tick(75)
	check(g.bhp<g.MAX_BOSS and g.guard.active and !g.guard.precise,"riposte and ordinary re-guard %s"%w)
	equip(w,dir)
	key(KEY_I)
	tick(2)
	g.damage(30,null,dir)
	check(g.buff>0 and g.hp<g.max_hp and g.attack!="counter","ward alone")
	equip(w,dir)
	g.energy=1
	key(code)
	tick(15)
	g.damage(30,null,dir)
	check(g.energy==0 and g.guard.broken>0.64 and g.hurt>0 and !g.guard.active and g.sound.recorded.has("guard_break"),"break")
	for rule in ["rear","bypass","perfect"]:
		equip(w,dir)
		key(code)
		tick(15 if rule=="perfect" else 2)
		g.damage(30,null,-dir if rule=="rear" else dir,rule)
		check(g.hp<g.max_hp and g.attack!="counter","unguarded "+rule)

func motion(w:int,dir:int,code:int):
	var baseline:=[]
	for input in [0,-dir,dir]:
		equip(w,dir)
		g.boss.x=g.p.x-170*dir
		g.vel.x=156*dir
		key(code)
		var trace:=[]
		for i in 130:
			tick()
			trace.append(g.p.x)
			check(g.face==dir,"facing locked %s"%w)
			g.test_axis=input
			if g.attack=="": break
		check(trace.size()>9 and g.attack=="","completed")
		if input==0: baseline=trace
		else: check(baseline==trace,"drift %s"%w)
		check(g.bhp==g.MAX_BOSS,"target behind")
		check(!g.sound.recorded.any(func(id): return id.begins_with("hit_")),"whiff")
		check(g.sound.recorded.has(("swing_" if code==KEY_J else "heavy_")+str(w)),"stroke %s %s %s"%[w,code,g.sound.recorded])
	equip(w,dir)
	key(code)
	tick(105)
	check(g.sound.recorded.has("hit_"+g.sound.IMPACT[w]),"impact %s %s %s"%[w,code,g.sound.recorded])

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.sound.load_bank()
	g.sound.monitor=true
	check(g.sound.sounds.size()==97,"sound count")
	for id in g.sound.sounds:
		var stem=g.sound.sounds[id]
		check(stem is AudioStreamWAV and stem.get_length()>0.02,"stem "+id)
	for dir in [1,-1]:
		for w in 3: defense(w,dir)
		for w in 9:
			for code in [KEY_J,KEY_K]: motion(w,dir,code)
		equip(3,dir)
		g.test_axis=dir
		key(KEY_SPACE)
		tick(12)
		g.test_axis=-dir
		key(KEY_J)
		tick()
		check(g.face==-dir and g.vel.x*dir<=0,"reverse takeoff")
		g.test_axis=dir
		tick(4)
		tick(10)
		check(g.air.active and g.face==-dir,"locked air attack")
	print("Combat feel errors: ",errors)
	quit(errors)
