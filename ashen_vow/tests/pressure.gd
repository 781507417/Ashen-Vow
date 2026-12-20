extends SceneTree
# Identical 30 second runs, plain travel gear. No items, avoidance or healing for pressure. Escape isolates dash throughput.
func _initialize():
	run.call_deferred()

func run():
	var failures:=0
	var g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	for run_type in ["pressure","escape"]:
		for w in 9:
			seed(7801+w)
			g.hero=g.Gear.CLASSES.map(func(a): return w in a).find(true)
			g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
			g.start()
			g.test_fire=run_type=="pressure"
			g.p.x=405
			if run_type=="pressure": print("w",w," ",g.gear.equipped(g.hero,0).mods)
			var covered:=0.0
			var uses:=0
			var prev:=0.0
			for i in 1800:
				if g.test_fire:
					var dx: float=g.boss.x-g.p.x
					g.test_axis=int(signf(dx)) if g.Weapons.RANGE[w] and absf(dx)>48 else 0
					if g.skill_cd<=0: g.skill_buf=0.18
				else:
					g.test_axis=0
					g.dash_buf=0.14
					g.timer=5.0
				g.step(1.0/60)
				if g.inv>0: covered+=1.0/60
				if g.dash>prev: uses+=1
				prev=g.dash
				if g.mode!="fight": break
			if run_type=="escape" and (covered>4.0 or uses>23):
				push_error("Excessive dash protection "+str(w))
				failures+=1
			print(run_type," w",w," ",g.mode," hp=",g.hp," boss=",g.bhp," seconds=%.2f inv=%.2f dashes=%d"%[g.elapsed,covered,uses])
	print("Pressure failures: ",failures)
	quit(failures)
