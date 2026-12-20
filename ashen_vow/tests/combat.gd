extends SceneTree
# Run with godot --headless --script res://tests/combat.gd
var g
var failed := false
const DT := 1.0/60.0

func _initialize():
	run.call_deferred()

func check(result, label):
	if !result:
		push_error(label)
		failed=true

func key(code):
	var ev := InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	g._input(ev)

func steps(n):
	for i in n: g.step(DT)

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.sound.muted=true
	key(KEY_D)
	key(KEY_ENTER)
	check(g.mode=="haven","enter safe room")
	key(KEY_ENTER)
	check(g.mode=="fight" and g.hero==1,"select elf")
	key(KEY_ESCAPE)
	steps(60)
	check(g.elapsed==0,"pause")
	key(KEY_ESCAPE)
	key(KEY_SPACE)
	steps(61)
	check(g.grounded and g.p.y==225,"one way ledge")
	g.test_down=true
	key(KEY_SPACE)
	steps(30)
	g.test_down=false
	check(g.grounded and g.p.y==285,"drop through")
	key(KEY_R)
	key(KEY_SPACE)
	steps(61)
	key(KEY_SPACE)
	steps(19)
	key(KEY_SPACE)
	steps(8)
	check(g.jumps==0 and g.vel.y < -200 and g.p.y<110,"double jump")
	key(KEY_L)
	steps(4)
	g.damage(12)
	check(g.hp==95 and g.dash_cd>0,"dodge window")
	steps(36)
	g.damage(12)
	g.damage(12)
	check(g.hp==85,"invulnerability after damage")
	key(KEY_R)
	steps(60*70)
	check(g.mode=="lost" and g.hp==0,"defeat")
	key(KEY_TAB)
	check(g.mode=="menu","return")
	key(KEY_A)
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(g.hp==120 and g.bhp==g.MAX_BOSS and g.bolts.is_empty(),"reset")
	g.p.x=405
	key(KEY_J)
	steps(20)
	check(g.bhp==g.MAX_BOSS-29,"single hit per swing")
	key(KEY_O)
	steps(36)
	check(g.skill_cd>0 and g.bhp==g.MAX_BOSS-146,"sword skill and projectile")
	g.hero=1
	g.start()
	g.p.x=320
	key(KEY_O)
	steps(94) # Include hit stop for the initial skill hit and the sixth-hit effect.
	check(g.bhp==g.MAX_BOSS-102 and g.best==6,"six arrow hits")
	g.start()
	var seen := {}
	for i in 2400:
		g.step(DT)
		if g.phase=="active": seen[g.move]=true
	check(seen.size()==4,"all four skills")
	print("Boss skills: ",seen)
	for kind in 9:
		seed(7801+kind)
		var h := 0 if kind<3 else (1 if kind<6 else (2 if kind<8 else 3))
		g.hero=h
		g.gear.books[h].worn[0]=g.gear.CLASSES[h].find(kind)
		g.test_fire=true
		g.start()
		var shift := false
		var rage_acted := false
		for i in 60*100:
			var dx: float=g.boss.x-g.p.x
			# Walk into range before committing. Explicitly turn after the boss passes.
			var melee:bool=g.Weapons.RANGE[kind]>0
			g.test_axis=int(signf(dx)) if (melee and absf(dx)>17) or dx*g.face<0 else 0
			if !h and g.phase not in ["charge","active"] and !g.guard.held.is_empty():
				var up:=InputEventKey.new()
				up.keycode=KEY_L
				g._input(up)
			if g.hp<=42 and g.potion_cd==0: key(KEY_1)
			# Stop committing to new strings as the tell starts. Leave enough
			# time for the last release to settle before jumping or evading.
			g.test_fire=g.phase not in ["charge","shift"] and (!melee or absf(dx)<(35 if kind==5 else 46))
			if h==0 and g.phase=="charge" and g.special_cd<=0 and g.timer<0.44 and g.energy>=35: key(KEY_I)
			if g.phase=="charge":
				g.skill_buf=0
				if g.move=="柱" and absf(g.p.x-g.marks[0])<43: g.test_axis=1 if g.marks[0]<320 else -1
				if g.move=="光" and g.timer<0.19 and g.grounded: key(KEY_SPACE)
				# The new apex is below the rush hitbox. Start earlier and spend
				# the second jump as the boss sets off.
				if g.move=="冲" and g.timer<0.43 and g.grounded and kind!=2: key(KEY_SPACE)
				# Longsword holds the ground for a thrust counter; wait for contact.
				if kind==2 and g.move=="冲" and g.timer<.08:
					g.test_axis=int(signf(dx))
					if absf(dx)<95: key(KEY_L)
				if g.move=="冲" and g.timer<0.10 and !g.grounded and g.jumps>0: key(KEY_SPACE)
				if g.move=="弹" and g.timer<0.08 and (absf(dx)<95 or kind==2):
					key(KEY_L)
				if h>=2 and g.move=="弹" and g.timer<0.36 and g.special_cd==0: key(KEY_I)
				if h==1 and g.move=="柱" and g.timer<0.38 and g.special_cd==0: key(KEY_I)
			if kind==2 and g.phase=="active" and g.move=="冲" and absf(dx)<115 and g.guard.held.is_empty():
				g.test_axis=int(signf(dx))
				key(KEY_L)
			# Use the greatsword ground wave when outside sword reach.
			if kind==1 and g.art_cd[0]<=0 and g.grounded and g.phase=="wait" and 90< absf(dx) and absf(dx)<190: key(KEY_U)
			elif kind==2 and g.art_cd[0]<=0 and g.grounded and g.phase=="wait" and absf(dx)<148: key(KEY_U)
			elif kind==5 and g.art_cd[0]<=0 and g.grounded and g.phase=="wait" and absf(dx)<115: key(KEY_U)
			elif g.art_cd[1]<=0 and g.energy>=60 and g.phase=="wait" and g.grounded and (!melee or absf(dx)<79): key(KEY_P)
			elif g.skill_cd==0 and (h or absf(dx)<133) and g.phase=="wait" and g.grounded: key(KEY_O)
			g.step(DT)
			if g.phase=="shift": shift=true
			if g.rage and g.phase=="active": rage_acted=true
			if g.mode!="fight": break
		print("Weapon ",kind," ",g.mode," hp ",g.hp," boss ",g.bhp," time ",g.elapsed," streak ",g.best)
		check(shift and rage_acted and g.mode=="win","playable victory for hero %d"%h)
		steps(90)
		key(KEY_ENTER)
		check(g.mode=="fight" and !g.rage and g.hits==0,"replay")
	g.queue_free()
	await create_timer(0.16).timeout
	print("FAILED" if failed else "PASS")
	quit(int(failed))
