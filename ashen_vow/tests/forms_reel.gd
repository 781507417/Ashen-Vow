extends SceneTree
# A showcase captured via the keyboard path at native speed, two steps per movie frame.
const SHOW=[["JKJ","KKJ","P"],["JJK","JKK","P"],["KJK","KKJ","P"],["JKJ","JKK","P"],["KJK","JKJ","P"],["KJ","KKJ","P"]]
const OUT="res://../ashen_build/preview/"
var g
var errors:=0
var panel:=Image.create(6*252,6*212,false,Image.FORMAT_RGB8)
var picked:={}

func _initialize():
	run.call_deferred()

func tap(ch:String):
	var e:=InputEventKey.new()
	e.keycode={"J":KEY_J,"K":KEY_K,"P":KEY_P}[ch]
	e.pressed=true
	g._input(e)

func draw_frame():
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw

func show(w:int,path:String,section:int):
	g.hero=w/3
	g.gear.books[g.hero].worn[0]=w%3
	g.start()
	g.boss.x=420
	g.p.x=420-[68,84,100,189,172,46][w]
	g.elapsed=7
	g.flash=0
	g.transition("wait",10)
	var caption:String=g.Gear.TYPES[w]+"   "+path+"    "+(g.Arts.FINALS[g.hero] if path=="P" else g.chain.title_for(g,path))
	g.message(caption)
	g.note_time=3.6
	var sent:=0
	var settle:=0
	var seen:=false
	var captured:=false
	for n in 240:
		if n>=6 and sent<path.length() and (!sent or (g.chain.route==path.left(sent) and g.swing/g.duration>0.48)):
			tap(path[sent])
			g.message(caption)
			g.note_time=3.2
			sent+=1
		for i in 2: g.step(1.0/60)
		await draw_frame()
		if (g.chain.route==path and g.attack!="") or (path=="P" and g.attack=="ultimate"):
			seen=true
			var k:float=g.swing/g.duration
			if section==1:
				for j in 6:
					if k>=[0.09,0.25,0.39,0.51,0.67,0.81][j] and !picked.has([w,j]):
						var img:=root.get_texture().get_image()
						img.convert(Image.FORMAT_RGB8)
						var box:=Rect2i(int(g.p.x*2)-105,373,252,212)
						panel.blit_rect(img,box,Vector2i(j*252,w*212))
						picked[[w,j]]=true
			if !captured and (g.fired>0 if path!="P" else k>=0.43):
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT+"form_%d_%s.png"%[w,path]))
				captured=true
		if sent==path.length() and !g.attack and seen:
			settle+=1
			if settle>17: break
		if g.mode!="fight": break
	print("Show ",w," ",path," hits=",g.best," captured=",captured)
	if !captured or !settle or g.best<=0: errors+=1

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	seed(814)
	for w in 6:
		for section in 3: await show(w,SHOW[w][section],section)
	panel.save_png(ProjectSettings.globalize_path(OUT+"WeaponPoses.png"))
	print("Captured ",picked.size()," samples. Errors: ",errors)
	quit(errors)
