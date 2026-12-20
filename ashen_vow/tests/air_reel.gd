extends SceneTree
# Render at 30fps, one 60Hz gameplay tick per frame for half-speed review.
const Pose=preload("res://game/pose.gd")
var g
func _initialize():
	run.call_deferred()
func key(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	g._input(event)
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	seed(7801)
	for w in 6:
		for heavy in [false,true]:
			g.hero=w/3
			g.gear.books[g.hero].worn[0]=w%3
			g.start()
			g.p.x=([426,414,395,217,205,448][w] if !heavy else [284,293,310,426,440,260][w])
			g.boss.x=240 if heavy else 461
			g.turn=1
			g.transition("wait",0.86)
			g.elapsed=6.0
			var dir=-1 if heavy else 1
			var tags={}
			for i in 92:
				g.test_axis=0
				if i<9: g.test_axis=-dir
				elif i<47: g.test_axis=dir
				if i==5: key(KEY_SPACE)
				if i==12: key(KEY_K if heavy else KEY_J)
				g.step(1.0/60.0)
				g.get_node("Stage/Actors").queue_redraw()
				g.get_node("Interface").queue_redraw()
				if DisplayServer.get_name()!="headless": await process_frame
				var f=Pose.frame(g,g.clock)
				var tag=""
				if f==312: tag="pivot"
				if f in [286,302]: tag="windup"
				if f in [288,304]: tag="release"
				if f==48: tag="land"
				if tag!="" and !tags.has(tag):
					tags[tag]=true
					if DisplayServer.get_name()!="headless" and (heavy or w==3):
						await RenderingServer.frame_post_draw
						var path:="res://../ashen_build/preview/sky_%s_%s_%s.png"%[w,"K" if heavy else "J",tag]
						root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
			print(w," K" if heavy else " J"," ",tags," hits=",g.best)
			if g.best!=1 or !tags.has("land") or !tags.has("release") or !tags.has("pivot") or !tags.has("windup"): push_error("Missed keyframe "+str(w))
	quit()
