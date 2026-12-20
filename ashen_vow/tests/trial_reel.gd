extends SceneTree
# Record with --write-movie --fixed-fps 60. Only inputs change the battle.
var g
var pilot
var recording:=DisplayServer.get_name()!="headless"
func _initialize(): run.call_deferred()

func frame():
	g.step(1.0/60)
	if !recording:return
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame

func still(tag):
	if !recording:return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/Boss-"+tag+".png"))

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	pilot=preload("res://tests/trial_pilot.gd").new(g)
	g.sound.muted=!recording
	if recording:g.sound._ready()
	g.sound.rng.seed=523
	g.particles.seed=211
	seed(218)
	for id in [1,2,3]:
		pilot.select([0,1,3,2][id],id)
		for i in 70:
			if id==3 and i==23: pilot.key(KEY_K)
			await frame()
			if i==49: await still("Select"+str(id))
		pilot.key(KEY_ENTER)
		var last:=""
		var shots:={}
		for i in [0,673,875,1370][id]:
			if g.mode=="win" and g.end_time>1.25: break
			var name_key:String=g.phase+g.move
			if name_key!=last:
				last=name_key
				print(id," ",i," ",last," hp ",g.hp," boss ",g.bhp)
			if id==1 and i<160:
				g.test_axis=1 if g.p.x<216 else 0
				if i==139: pilot.key(KEY_L)
				if i==159: pilot.key(KEY_L,false)
			elif id==2 and i<211:
				g.test_axis=1 if g.p.x<159 or (i>=104 and g.p.x<202) else 0
				if i==145: pilot.key(KEY_U)
			elif id==2 and g.move=="逆行时针" and g.phase=="charge":
				g.test_fire=false
				g.test_axis=1 if g.p.x<g.boss.x-76 else 0
			elif id==2 and g.move=="逆行时针" and g.phase=="active" and g.encounter.actor.needle_x(g.encounter.actor.track,0)<g.p.x+35:
				g.test_axis=0
				g.test_fire=false
				if g.grounded and g.p.x-g.encounter.actor.needle_x(g.encounter.actor.track,0)<91:pilot.key(KEY_SPACE)
			elif id==3 and (g.phase=="shift" or (i<192 and g.phase=="wait")):
				g.test_axis=1 if g.p.x<268 else 0
				g.test_fire=false
			else: pilot.drive(i)
			await frame()
			if g.phase in ["charge","active","open"] and !shots.has(name_key) and g.timer<=g.span*(0.37 if g.phase=="charge" else 0.63):
				shots[name_key]=true
				await still(str(id)+"-"+name_key)
	g.sound._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
