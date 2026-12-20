extends SceneTree
var g
func _initialize():
	run.call_deferred()
func capture(name):
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/ui_"+name+".png"))
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.clock=.23
	g.hero=0
	g.recalc(true)
	await capture("menu")
	g.hero=2
	g.recalc(true)
	await capture("menu_mage")
	g.refuge()
	g.p.x=427
	await capture("haven")
	for h in 4:
		g.hero=h
		g.start()
		g.p.x=224
		for i in 60: g.step(1.0/60)
		g.rage=h==2
		g.bhp=1700-h*500
		g.lag_hp=g.bhp+120
		g.energy=g.capacity-h*29
		g.hp=g.max_hp-23*h
		if h==2:
			g.skill_cd=1.3
			g.special_cd=3.8
			g.art_cd[1]=7.6
			g.stats.heal=1
			g.stats.blink=1
			g.buff=1.82
			g.haste_buff=1.2
		await capture("fight"+str(h))
	g.mode="pause"
	await capture("pause")
	g.mode="win"
	g.end_time=1.4
	await capture("victory")
	quit()




