extends SceneTree
var g
var failures:=0
const DT=1.0/60.0
func _initialize():run.call_deferred()
func check(ok,msg):
	if !ok:
		failures+=1
		push_error(msg)
func key(code,held:=true):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=held
	g._input(e)
func tick(n:=1):
	for i in n:g.step(DT)
func snap(tag):
	if DisplayServer.get_name()=="headless":return
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/Crescent-"+str(tag)+".png"))

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	seed(423)
	g.sound.monitor=true
	await snap("menu")
	var book=g.gear.books[g.hero]
	var slot:int=book.bag[3].find_custom(func(item):return item.get("prism",false))
	check(slot>=0 and !g.echo.bound,"optional prism")
	key(KEY_SPACE)
	check(g.mode=="trials" and g.trials.oath_page,"oath selection")
	key(KEY_K)
	key(KEY_L)
	key(KEY_ENTER)
	check(g.hunt and g.oaths.mask==7,"stacked oaths")
	g.clash.choose(g,"裂城拳")
	g.break_boss(1.2)
	check(g.echo.stored==-1,"no innate capture")
	key(KEY_TAB)
	book.worn[3]=slot
	g.challenge(1)
	g.clash.choose(g,"裂城拳")
	g.break_boss(1.2)
	g.hit_boss(100000,g.boss,true)
	g.challenge(2)
	check(g.echo.stored==1,"victory seals skill")
	key(KEY_E)
	check(!g.echo.pending,"E reserved for scenery")
	key(KEY_8)
	tick(55)
	check(g.echo.inherited==1 and g.bhp<g.boss_cap and book.bag[3][slot].echo==-1,"borrowed hit consumed once")
	key(KEY_TAB)
	for hero in 4:
		g.hero=hero
		for w in g.gear.CLASSES[hero]:
			g.gear.books[hero].worn[0]=g.gear.CLASSES[hero].find(w)
			for cmd in [KEY_J,KEY_K,KEY_U,KEY_P,KEY_O]:
				g.start()
				g.transition("wait",8)
				key(cmd)
				tick(10)
				check(g.attack!="","started "+str([w,cmd]))
				var prior:int=g.fired
				g.freeze=.056
				key(KEY_L)
				check(g.attack=="" and !g.air.active and g.contact.packet.is_empty() and g.chain.pending=="" and (g.guard.active if !hero else g.dash>0),"instant cancel "+str([w,cmd]))
				tick(8)
				check(g.fired==prior,"no future releases")
				key(KEY_L,false)
			g.start()
			key(KEY_SPACE)
			tick(7)
			key(KEY_J)
			tick(3)
			key(KEY_SHIFT)
			check(!g.grounded and !g.air.active and (g.guard.active if !hero else g.dash>0),"air defense")
			key(KEY_SHIFT,false)
	g.hero=0
	g.gear.books[0].worn[0]=0
	for id in 4:
		for second in 2:
			g.challenge(id)
			g.stats.evade=0
			if second:g.bhp=g.boss_cap/2
			var attacks:=[]
			var prev:=""
			for i in 940:
				tick()
				if g.phase=="charge" and prev!="charge":
					attacks.append(g.move)
					check(g.clash.live() and g.clash.index==attacks.size()-1,"sequence counter")
					if attacks.size()==2+second:break
				prev=g.phase
			print("Chain ",attacks)
			check(attacks.size()==2+second,"links")
			g.break_boss(1.48)
			check(g.clash.route.is_empty() and g.echo.stored==id and g.phase=="open","clear route")
			check(g.rupture.kind==4,"break effect")
			if !second:
				tick(9)
				await snap("capture"+str(id))
				key(KEY_8)
				key(KEY_8)
				var health:int=g.bhp
				tick(18)
				await snap("echo"+str(id))
				tick(60)
				check(g.bhp<health and g.echo.released==1 and g.echo.stored<0,"echo spends charge once")
				check(!g.bolts.any(func(b):return !b.friend),"no stale hostile shots")
	g.challenge(0)
	tick(83)
	g.stats.physical=0
	for i in 3:
		g.hit_boss(27,g.boss,true)
		tick(9)
	check(g.phase!="open" and g.clash.poise>0,"three heavy hits cannot break full guard")
	g.clash.strain(g,g.clash.cap-g.clash.poise)
	check(g.phase=="open" and g.echo.stored==0,"full meter interrupts")
	g.start()
	g.stats.physical=100
	g.hit_boss(55,g.boss,true)
	check(g.rupture.kind==1 and g.clash.stagger>0 and g.freeze>0,"crit recoil")
	tick(9)
	await snap("crit")
	g.start()
	g.stats.physical=0
	g.shots(g.boss-Vector2(0,32),Vector2(12,0),31,true,true)
	g.bolts[0].skill=true
	tick()
	check(g.rupture.kind==2,"projectile skill")
	tick(8)
	await snap("skill")
	g.start()
	g.stats.physical=0
	for i in 6:g.hit_boss(14,g.boss,false)
	check(g.rupture.kind==3,"six hits")
	tick(7)
	await snap("chain")
	g.hero=1
	g.challenge(1)
	tick(98)
	key(KEY_L)
	g.damage(20)
	check(g.echo.stored<0 and g.phase!="open" and g.clash.poise==3,"precision dodge pressures")
	print("Crescent failures: ",failures)
	quit(failures)