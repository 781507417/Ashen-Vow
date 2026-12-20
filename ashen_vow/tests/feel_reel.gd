extends SceneTree
# In-engine capture, scripted inputs. Use with --write-movie and --fixed-fps 60.
var g
func _initialize(): run.call_deferred()
func key(code,down:=true):
	var ev:=InputEventKey.new()
	ev.keycode=code
	ev.pressed=down
	g._input(ev)

func frame():
	g.step(1.0/60)
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame

func still(id):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/"+id+".png"))

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.sound.muted=false
	g.sound._ready()
	g.sound.monitor=true
	seed(416)
	for clip in [-1,0,1,2,3,4,5]:
		var w:=maxi(0,clip)
		g.hero=w/3
		g.gear.books[g.hero].worn[0]=w%3
		g.test_axis=0
		g.start()
		g.sound.recorded.clear()
		g.p.x=305 if w<3 else (222 if w!=5 else 354)
		g.turn=2
		g.transition("wait",0.19 if w<3 else 8)
		g.energy=70 if w<3 else g.capacity
		for i in (124 if clip<0 else (241 if w<3 else 246)):
			if clip<0:
				if i==45: key(KEY_L)
				if i==100: key(KEY_L,false)
			elif w<3:
				if i==81: key(KEY_L)
				if i==90: key(KEY_L,false)
				if i==142: key(KEY_U)
				if i==84 and w==1: await still("Guard")
				if i==115 and w==1: await still("Riposte")
			elif w==3:
				g.test_axis=1 if i<26 or i==76 else (-1 if i<44 else 0)
				if i==6: key(KEY_SPACE)
				if i==26: key(KEY_J)
				if i==76: key(KEY_K)
				if i==150: key(KEY_U)
			elif w==4:
				if i==13: key(KEY_J)
				if i==53: key(KEY_K)
				if i==130: key(KEY_U)
			else:
				if i==13: key(KEY_J)
				if i==55: key(KEY_U)
				if i==132: key(KEY_P)
			await frame()
		print(w," hp ",g.hp," damage ",g.MAX_BOSS-g.bhp," sounds ",g.sound.recorded)
	g.sound._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
