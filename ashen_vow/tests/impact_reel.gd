extends SceneTree
# Scripted showcase. Force the first critical only, using a 100% crit stat.
var g
func _initialize(): run.call_deferred()
func press(code,down:=true):
	var e:=InputEventKey.new()
	e.pressed=down
	e.keycode=code
	g._input(e)
func frame():
	g.step(1.0/60)
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.sound.muted=false
	g.sound._ready()
	seed(3401)
	g.particles.seed=311
	for w in [1,0,4,7]:
		g.arcade.leave(g)
		g.hero=g.Gear.CLASSES.map(func(items):return w in items).find(true)
		g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
		g.test_fire=false
		g.test_axis=0
		g.start()
		if w==4:
			g.arcade.setup=[0,0,3,1,3,0]
			g.arcade.begin(g)
		else:
			g.p.x=278 if w!=7 else 196
			g.boss.x=364 if w==1 else 455
			g.turn=2 if w==0 else 0
			g.transition("wait",0.19 if w==0 else 2.5)
		if w==1:g.stats.physical=100
		for i in (480 if w==4 else 315):
			match w:
				1:
					if i==18: press(KEY_K)
					if i==115:
						g.stats.physical=0
						press(KEY_U)
					if i==236:press(KEY_1)
					if i==255:press(KEY_J)
				0:
					if i==81:press(KEY_L)
					if i==96:press(KEY_L,false)
					if i==130:press(KEY_J)
					if i==151:press(KEY_K)
					if i==184:press(KEY_J)
					if i==244:press(KEY_SPACE)
				4:
					if i==15:press(KEY_O)
					if i==98:press(KEY_U)
					if i==184:press(KEY_P)
					if i>307:g.test_fire=true
				7:
					if i==20:press(KEY_U)
					if i==100:press(KEY_P)
					if i==224:press(KEY_O)
					if i==265:press(KEY_ESCAPE)
			await frame()
		print("weapon ",w," hp ",g.hp," best ",g.best," dmg ",g.arcade.damage_done if w==4 else g.MAX_BOSS-g.bhp)
	g.sound._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
