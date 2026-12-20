extends SceneTree
# Scripted demo using normal game input, fixed 60 Hz physics, and actual combat sprites.
var g
func _initialize():
	run.call_deferred()

func key(code):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=code
	g._input(ev)

func frame(photo=""):
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	if photo!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/"+photo+".png"))

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	seed(99)
	for h in 4:
		g.hero=h
		g.start()
		g.p.x=211
		for n in 160:
			g.test_axis=1 if n<29 else 0
			g.test_fire=n>=32 and n<63
			if n==1: key(KEY_SPACE)
			if n==75: key(KEY_U)
			if n>=104 and n<=125 and g.art_cd[1]==0: key(KEY_P)
			for j in 2: g.step(1.0/60)
			var tag: String={13:"jump",39:"swing",82:"weapon_art",134:"awakening"}.get(n,"")
			if n==134 and g.attack!="ultimate": push_error("Missed cast "+str(h))
			await frame(tag+str(h) if tag!="" else "")
		if h==3:
			g.pack.open("bag")
			g.pack.filter_by(1)
			await frame()
			await frame("lise_bag")
	quit()
