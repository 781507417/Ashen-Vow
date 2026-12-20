extends SceneTree
const Pose=preload("res://game/pose.gd")
var errors:=0
var g
func _initialize():
	run.call_deferred()
func check(ok,msg):
	if !ok:
		errors+=1
		push_error(msg)
func key(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	g._input(event)
func step(n:=1):
	for i in n: g.step(1.0/60)
func equip(w:int):
	g.hero=g.Gear.CLASSES.map(func(a): return w in a).find(true)
	g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
	g.start()
	g.p.x=275
	g.test_axis=1
	g.test_fire=false
	g.stats.evade=0
	g.transition("wait",6)
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	for w in 9:
		for press in [KEY_J,KEY_K]:
			equip(w)
			key(KEY_SPACE)
			step(14)
			g.test_axis=-1
			step(2)
			check(g.face==1 and g.vel.x>0,"air inertia "+str(w))
			key(press)
			step(2)
			if w<6: check(Pose.frame(g,0)==312,"transition pose "+str(w))
			step(5)
			check(g.face==-1 and g.air.active,"buffer into turn "+str(w))
			g.test_axis=1
			var shot:=false
			var seen={}
			while g.attack!="" and g.elapsed<2.0:
				var f:=Pose.frame(g,0)
				if w<6:
					check(f>=(280 if press==KEY_J else 296) and f<(296 if press==KEY_J else 312),"correct air track")
					seen[f]=true
				check(g.face==-1,"turn locked during attack")
				for b in g.bolts:
					shot=true
					check(b.v.x<0,"projectile reversed "+str(w))
				step()
			if w<6: check(seen.size()>=9,"motion detail "+str([w,press,seen.size()]))
			check(g.bhp==g.MAX_BOSS,"no back hit")
			if !g.Weapons.RANGE[w]: check(shot,"shot released "+str(w))
			if !g.grounded:
				key(KEY_J)
				step()
				check(g.attack=="","one swing per jump")
			while !g.grounded and g.elapsed<2.0: step()
			check(g.grounded and !g.air.used and Pose.frame(g,0)==48,"settle "+str(w))
			step(25)
			equip(w)
			g.test_axis=0
			g.boss.x=305
			key(KEY_SPACE)
			step(10)
			key(press)
			step(51)
			check(g.best==1,"one contact on target "+str([w,press,g.best]))
		equip(w)
		g.face=-1
		g.test_axis=0
		key(KEY_SPACE)
		step(8)
		key(KEY_O)
		step(12)
		check(g.face==-1 and g.attack=="skill","no O snap "+str(w))
		equip(w)
		g.test_axis=0
		g.face=-1
		key(KEY_SPACE)
		step(8)
		key(KEY_U)
		step(14)
		check(g.face==-1 and g.attack=="art","no U snap "+str(w))
		for code in [KEY_U,KEY_P]:
			equip(w)
			key(KEY_SPACE)
			step(10)
			g.test_axis=-1
			key(code)
			check(!g.attack and g.energy==g.capacity,"turn queue before spend")
			step(10)
			check(g.face==-1 and g.attack==("art" if code==KEY_U else "ultimate"),"buffered turning skill "+str(w))
	equip(3)
	key(KEY_SPACE)
	step(22)
	key(KEY_L)
	step(38)
	g.stats.blink=1
	key(KEY_4)
	key(KEY_L)
	step()
	check(!g.grounded and g.dash<=0 and g.blink_cd<=0,"one dodge incl. blink per flight")
	equip(0)
	key(KEY_J)
	step(13)
	key(KEY_L)
	step()
	check(g.attack=="" and g.guard.active and g.contact.packet.is_empty(),"guard cancels on contact")
	equip(0)
	key(KEY_SPACE)
	step(8)
	key(KEY_J)
	step(39)
	check(g.attack=="" and g.air.used,"single attack spent")
	key(KEY_SPACE)
	step()
	check(!g.air.used and g.vel.y<0,"double jump refresh")
	equip(0)
	g.hp=17
	g.stats.leech=50
	g.stats.recovery=12
	for i in 8: g.hit_boss(48,g.boss,false)
	check(g.hp==23,"burst drain budget")
	g.damage(16)
	var hp=g.hp
	step(132)
	check(hp==g.hp,"passive healing lockout")
	print("Airborne failures: ",errors)
	quit(errors)
