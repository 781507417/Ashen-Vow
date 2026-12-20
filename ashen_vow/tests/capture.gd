extends SceneTree
var g
func _initialize():
	launch.call_deferred()

func snap(name):
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/"+name+".png"))

func launch():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../ashen_build/preview"))
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.clock=0.35
	g.sound.muted=false
	g.hero=2
	g.recalc(true)
	await snap("menu")
	g.refuge()
	await snap("refuge")
	for page in ["bag","buy","sell","enhance","reroll","forge","study"]:
		g.pack.open(page)
		if page=="bag": g.pack.choose(4)
		if page=="reroll": g.pack.choose(2)
		await snap(page)
		g.pack.page=""
	g.menu()
	g.gear.browse(2,0,2)
	g.open_panel()
	await snap("gear")
	g.gear.focus_slot(2,2)
	g.gear.browse(2,0,1)
	g.pack.focus_item(2,1)
	await snap("boots")
	g.gear.focus_slot(2,0)
	g.panel=false
	g.pack.page=""
	g.start()
	g.p.x=181
	g.auxiliary()
	g.skill_buf=0.2
	for i in 32: g.step(1.0/60)
	await snap("mage")
	g.test_down=true
	for i in 21: g.step(1.0/60)
	await snap("crouch")
	g.test_down=false
	g.hero=0
	g.start()
	for i in 130: g.step(1.0/60)
	await snap("fight")
	g.hero=1
	g.start()
	g.p.x=267
	for i in 270: g.step(1.0/60)
	await snap("pillar")
	for i in 65: g.step(1.0/60)
	await snap("fire")
	g.bhp=710
	for i in 55: g.step(1.0/60)
	await snap("rage")
	g.p.x=150
	g.test_fire=true
	for i in 121: g.step(1.0/60)
	await snap("archer")
	g.hero=0
	g.start()
	g.p.x=401
	for i in 8: g.step(1.0/60)
	await snap("knight")
	g.mode="pause"
	await snap("pause")
	g.mode="fight"
	g.hit_boss(3000,g.boss,true)
	for i in 86: g.step(1.0/60)
	await snap("win")
	g.queue_free()
	await process_frame
	await process_frame
	quit()
