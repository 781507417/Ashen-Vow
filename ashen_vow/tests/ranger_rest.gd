extends SceneTree
# Headless checks anchor/hurtbox continuity. Run with a GPU for boot pixel
# comparisons at game, selection and inventory scales and a contact sheet.
const Cels=preload("res://game/cels.gd")
const Pose=preload("res://game/pose.gd")
const Contact=preload("res://game/contact.gd")
const Armed=preload("res://game/armed.gd")
const PREVIEW="res://../ashen_build/preview/Rest-"
const TIMES=[0.0,0.68,1.75,2.83,4.12]
var g
var fails:=0
var gpu:=false

func _initialize():
	run.call_deferred()

func check(ok,label):
	if ok:return
	fails+=1
	push_error(str(label))

func run():
	gpu=DisplayServer.get_name()!="headless"
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.hero=1
	for w in [3,4,5]:
		var book=g.gear.books[1]
		book.worn[0]=g.gear.CLASSES[1].find(w)
		g.start()
		check(g.weapon==w,"loadout")
		check(Cels.locate(w,51)==Cels.locate(w,0),"landing joins rest")
		for dir in [-1,1]:
			g.face=dir
			var fixed:=Contact.body(g)
			var grip:=Cels.anchor(w,0,true)
			for frame in 540:
				g.clock=frame/60.0
				var f:=Pose.frame(g,g.clock)
				check(f>=0 and f<16,"idle clock")
				check(Contact.body(g)==fixed,"hurtbox drift")
				check(Cels.anchor(w,f,true)==grip,"grip drift")
		if gpu: await check_scenes(w)
	if gpu:
		g.visible=false
		await check_raster()
	print("Ranger idle failures: ",fails)
	quit(fails)

func check_scenes(w:int):
	var actors=g.get_node("Stage/Actors")
	for scene in ["menu","haven","fight","bag"]:
		match scene:
			"menu": g.menu()
			"haven": g.refuge()
			"fight": g.start()
			"bag":
				g.pack.open("bag")
				g.pack.focus_item(0,g.gear.books[1].worn[0])
				g.pack._process(0)
				var demo=g.pack.demo
				demo.set_process(false)
				demo.clock=.08
				for d in demo.Combat.TEMPO[w]: demo.clock+=d
				demo.t=2.85
				demo._process(0)
		g.clock=1.75
		actors.queue_redraw()
		g.get_node("Interface").queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var spr=g.pack.demo.armed[0] if scene=="bag" else actors.armed[1]
		check(spr.visible and spr.kind==w and spr.pose<16,[w,scene,"render"])
		check(spr.material.get_shader_parameter("rest").x==w,[w,scene,"rest material"])
		if (w==3 and scene=="menu") or (w==4 and scene in ["bag","haven"]) or (w==5 and scene=="fight"):
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path(PREVIEW+scene+".png"))
		if scene=="bag":
			g.pack.demo.set_process(true)
			g.pack.page=""
			g.panel=false

func check_raster():
	var panel:=Node2D.new()
	root.add_child(panel)
	var bg:=ColorRect.new()
	bg.size=Vector2(1280,720)
	bg.color=Color("151222")
	panel.add_child(bg)
	var sprites:=[]
	for w in [3,4,5]:
		for j in 5:
			var spr:=Armed.new()
			panel.add_child(spr)
			sprites.append(spr)
	var feet:=[]
	var body:=[]
	var moving:={}
	# Sample all scales over a complete blink cycle. The bright hair and
	# cloak may move, but the pixels below the ankles must not change.
	for n in 55:
		for i in sprites.size():
			var p:=Vector2(129+i%5*255,237+237*(i/5))
			var s:float=[2.0,2.0,4.64,1.64,1.72][i%5]
			var t:=n*.167 if n!=17 else 2.85
			sprites[i].display(3+i/5,int(t*11)%16,-1,p,1 if i%5 in [0,2,3] else -1,s,Color.WHITE,t)
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		for i in sprites.size():
			var spr:Sprite2D=sprites[i]
			var w:=floori(50*absf(spr.scale.x))
			var band:=image.get_region(Rect2i(Vector2i(spr.position)-Vector2i(w,w/2),Vector2i(2*w,w/2)))
			var top:=image.get_region(Rect2i(Vector2i(spr.position)-Vector2i(113,232),Vector2i(226,170)))
			if !n:
				feet.append(band.get_data())
				body.append(top.get_data())
			else:
				check(feet[i]==band.get_data(),[i,n,"visible boots shifted"])
				if body[i]!=top.get_data(): moving[i]=true
	check(moving.size()==sprites.size(),"chest, hair, cloak and eyes still animate")
	for i in sprites.size():
		var p:=Vector2(129+i%5*255,237+237*(i/5))
		var t:float=TIMES[i%5]
		sprites[i].display(3+i/5,int(t*11)%16,-1,p,1,3.6,Color.WHITE,t)
		for a in 2:
			var marker:=ColorRect.new()
			marker.position=p-(Vector2(0,215) if a==1 else Vector2(127,0))
			marker.size=Vector2(1,215) if a==1 else Vector2(254,1)
			marker.color=Color(0.9,0.8,0.55,0.55)
			panel.add_child(marker)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(PREVIEW+"After.png"))
	for i in sprites.size():
		var spr:Sprite2D=sprites[i]
		spr.display(3+i/5,80,8,spr.position,1,1.0,Color.WHITE)
		check(spr.material.get_shader_parameter("rest")==Vector4.ZERO,"idle value leaked into attack")
		spr.display(3+i/5,0,8,spr.position,1,1.0,Color.WHITE)
		check(spr.skin==8 and spr.material.get_shader_parameter("rest").x==3+i/5,"finish")
		spr.display(0,0,-1,spr.position,1,1.0,Color.WHITE)
		check(spr.material.get_shader_parameter("rest")==Vector4.ZERO,"idle leaked to another class")
