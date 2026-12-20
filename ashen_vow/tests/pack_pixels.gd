extends SceneTree
# Deterministic screen checks for inventory, filter tabs, shop, altar and forge.
var g

func _initialize():
	run.call_deferred()

func snap(name):
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var dest=ProjectSettings.globalize_path("res://../ashen_build/preview/pack_"+name+".png")
	root.get_texture().get_image().save_png(dest)

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.hero=0
	g.refuge()
	g.clock=1
	var pack=g.pack
	for page in ["bag","buy","sell","study","enhance","reroll","forge"]:
		pack.open(page)
		if page=="bag": pack.choose(4)
		if page=="reroll": pack.choose(2)
		await snap(page)
		if page=="bag":
			pack.handle(0,true,Vector2(630,180))
			assert(pack.category==1,"Click weapon category")
			await snap("weapons")
			pack.handle(0,true,Vector2(384,397))
			assert(pack.rows[pack.cursor].s==3,"Click worn accessory")
			await snap("ring")
			pack.handle(KEY_E,false,Vector2.ZERO)
			pack.handle(KEY_E,false,Vector2.ZERO)
			pack.handle(KEY_E,false,Vector2.ZERO)
			pack.handle(KEY_E,false,Vector2.ZERO)
			await snap("goods")
			pack.filter_by(0)
			pack.move_page(1)
			await snap("last")
		pack.page=""
		pack.g.panel=false
	g.hero=3
	g.refuge()
	for n in 22:
		g.gear.reward(3,0,3)
	pack.open("bag")
	pack.filter_by(1)
	pack.choose(21)
	await snap("full")
	assert(g.get_node("Interface").used_icons==26,"Full weapon page + worn and detail icons")
	pack.open("study")
	pack.choose(2)
	await snap("lise")
	print("Inventory render checks complete")
	quit()
