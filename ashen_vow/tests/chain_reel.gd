extends SceneTree
# Play at normal speed. Send the same pressed events as the keyboard handler.
const SHOW=[[0,"JKJ"],[0,"JJK"],[1,"JKK"],[2,"KJK"],[3,"JK"],[4,"KK"],[5,"KKJ"],[6,"KJ"],[7,"JKK"],[8,"JJK"]]
var g
var errors:=0

func _initialize():
	run.call_deferred()

func key(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)

func draw_frame():
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func snap(path:String):
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/chain_"+path+".png"))

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	seed(238)
	for pair in SHOW:
		var w:int=pair[0]
		var path:String=pair[1]
		g.hero=g.Gear.CLASSES.map(func(a):return w in a).find(true)
		g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
		g.start()
		g.boss.x=420
		g.p.x=420-[60,80,89,223,198,42,219,173,72][w]
		g.elapsed=7
		g.flash=0
		g.transition("wait",8)
		var sent:=0
		var settle:=0
		var captured:=false
		for n in 200:
			if n>=7 and sent<path.length() and (!sent or (g.chain.route==path.left(sent) and g.swing/g.duration>0.50)):
				key(KEY_J if path[sent]=="J" else KEY_K)
				sent+=1
			for i in 2: g.step(1.0/60)
			if DisplayServer.get_name()!="headless": await draw_frame()
			if g.chain.route==path and g.fired>0 and !captured:
				captured=true
				if DisplayServer.get_name()!="headless":
					snap(str(w)+"_"+path)
					if w==0 and path=="JKJ":
						key(KEY_ESCAPE)
						await draw_frame()
						snap("list")
						for j in 45: await process_frame
						key(KEY_ESCAPE)
			if sent==path.length() and !g.attack and g.chain.route==path: settle=1
			if settle:
				settle+=1
				if settle>17: break
		print(w," ",path," completed ",captured," contacts ",g.best," dmg ",g.MAX_BOSS-g.bhp)
		if !captured or g.best<path.length():
			errors+=1
			push_error("Missed route "+path)
	quit(errors)
