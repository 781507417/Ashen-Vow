extends SceneTree
# 30 fps. Each weapon starts at a repeatable distance. Real combat inputs drive
# the animation, movement, boss telegraphs, cancels, damage and cooldowns.
var g
func _initialize():
	run.call_deferred()

func key(code):
	var ev=InputEventKey.new()
	ev.pressed=true
	ev.keycode=code
	g._input(ev)

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	seed(151)
	for w in 6:
		g.hero=w/3
		g.gear.books[g.hero].worn[0]=w%3
		g.start()
		g.p.x=[300,273,256,125,148,325][w]
		g.turn=[1,1,2,1,0,1][w]
		g.transition("wait",[2.5,4.6,3.4,4.85,2.8,4.6][w])
		var done={}
		for n in 207:
			g.test_axis=int(n<17)
			if n==3: key(KEY_SPACE)
			if n==41: key(KEY_J)
			if n==(88 if w==1 else (79 if w in [2,3,4] else 72)): key(KEY_K)
			if w==0 and g.phase=="charge" and g.timer<0.15 and g.special_cd<=0: key(KEY_I)
			if n>=(117 if w==0 else 104) and g.art_cd[0]<=0: key(KEY_U)
			if n>=150 and w in [0,1,3,5] and g.art_cd[1]<=0: key(KEY_P)
			if w==2 and g.phase=="charge" and g.timer<0.095 and g.dash_cd<=0: key(KEY_L)
			if n==156 and w in [2,4]: key(KEY_O)
			if n==150 and w==4: key(KEY_I)
			for j in 2: g.step(1.0/60)
			g.get_node("Stage/Actors").queue_redraw()
			g.get_node("Interface").queue_redraw()
			await process_frame
			var tag: String=""
			if n==19: tag="air"
			if n==12: tag="stride"
			if g.attack!="":
				var u:float=g.swing/g.duration
				if g.attack=="heavy" and u>g.Weapons.HEAVY_HIT[w]: tag="power"
				if g.attack=="art" and u>[0.54,0.68,0.58,0.51,0.38,0.49][w]: tag="duel"
				if g.attack=="counter": tag="parry"
				if g.attack=="ultimate" and u>0.405: tag="final"
				if g.attack=="skill" and u>0.52: tag="special"
			if tag!="" and !done.has(tag):
				done[tag]=true
				await RenderingServer.frame_post_draw
				var file: String=tag+"_"+str(w)+".png"
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/"+file))
		if !done.has("power") or !done.has("duel") or (w==0 and !done.has("parry")): push_error("missed action "+str(w))
		print(w," ",done.keys()," damage ",g.MAX_BOSS-g.bhp)
	quit()
