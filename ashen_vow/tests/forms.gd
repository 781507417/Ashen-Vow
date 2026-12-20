extends SceneTree
# Run with --audio-driver Dummy for GPU snapshots, or --headless for geometry.
const Cels=preload("res://game/cels.gd")
const Moves=preload("res://game/variations.gd")
const Combat=preload("res://game/weapons.gd")
const Pose=preload("res://game/pose.gd")
var errors:=0
var g
var all:={}

func check(condition,label):
	if !condition:
		errors+=1
		push_error(label)

func verify_sheet(w:int,i:int):
	var index:=Cels.BANK+6*i+w
	var texture:Texture2D=Cels.SHEETS[index]
	var img:=Image.load_from_file(ProjectSettings.globalize_path(texture.resource_path))
	var rect:=Rect2(Vector2.ZERO,img.get_size())
	var drawings:={}
	for j in 16:
		var data:Array=Cels.FRAMES[index][j]
		check(rect.encloses(data[0]),"sheet bounds "+str([w,i,j]))
		for socket in [1,4,5]:
			check(data[0].has_point(data[socket]),"socket outside cel "+str([w,i,j,socket]))
		var cel:=img.get_region(Rect2i(data[0]))
		var used:=cel.get_used_rect()
		check(used.size.y>72 and used.position.x>=1 and used.position.y>=1 and used.end.x<cel.get_width() and used.end.y<cel.get_height(),"truncated cel "+str([w,i,j]))
		drawings[hash(cel.get_region(used).get_data())]=1
	check(drawings.size()>=5,"too few unique drawings "+str([w,i,drawings.size()]))
	var key:=FileAccess.get_sha256(ProjectSettings.globalize_path(texture.resource_path))
	check(!all.has(key),"identical sheet "+str(index))
	all[key]=1
	if i<8:
		var route:=Moves.track(w,i)
		for j in 16:
			check(Cels.locate(w,route[j])==Vector2i(index,j),"route reuse "+str([w,i,j]))
			check(Cels.anchor(w,route[j]).length()<90,"edge drift "+str([w,i,j]))
		for j in Moves.BEATS[i].size():
			var frame:=Moves.frame(w,i,Moves.BEATS[i][j])
			check(Cels.locate(w,frame).y==[8,11,13][j],"contact offset "+str([w,i,j]))
		if i>=4:
			var parent:int=Moves.ROUTES.find(Moves.ROUTES[i].left(2))
			var before:int=Moves.track(w,parent)[13]
			check(Cels.anchor(w,before).distance_to(Cels.anchor(w,route[0]))<=2.1,"chain handoff "+str([w,i]))
	else:
		var first:int=Cels.LAST[w] if i==8 else 192
		for j in (16 if i==8 else 24):
			check(Cels.locate(w,first+j).x==index,"wrong finisher bank "+str([w,i,j]))

func preview(w:int,i:int,d:int):
	g.hero=w/3
	g.gear.books[g.hero].worn[0]=w%3
	g.start()
	g.p.x=310
	g.boss.x=310+116*d
	g.bface=-d
	g.face=d
	g.move="柱"
	g.marks.assign([246.0,376.0,515.0])
	g.transition("charge",1.0)
	g.timer=0.28
	g.flash=0
	g.elapsed=6
	if i<8:
		g.chain.route=Moves.ROUTES[i].left(-1)
		g.chain.phase=g.chain.Phase.LINK
		g.chain.start(g,Moves.ROUTES[i].right(1))
		g.swing=g.duration*Moves.BEATS[i][-1]
	elif i==8:
		g.attack="normal"
		g.duration=Combat.TEMPO[w][-1]
		g.combo=Combat.TEMPO[w].size()
		g.swing=g.duration*Combat.beat(w,g.combo-1,Combat.HITS[w][-1].size()-1)
	else:
		g.attack="ultimate"
		g.duration=1.31
		g.swing=0.47*g.duration
		g.cast_origin=g.p
	var actors=g.get_node("Stage/Actors")
	var skin:int=(w+i+(1 if d<0 else 0))%16
	g.gear.equipped(g.hero,0).skin=skin
	actors.queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var sprite=actors.armed[g.hero]
	check(sprite.texture==Cels.SHEETS[Cels.BANK+i*6+w] and sprite.skin==skin and signf(sprite.scale.x)==d,"runtime sprite "+str([w,i,d]))
	if d<0 and ((w==4 and i==9) or (w==3 and i==5) or (w==0 and i==4)):
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/tell%d.png"%w))

func _initialize():
	run.call_deferred()

func run():
	var gpu:=DisplayServer.get_name()!="headless"
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	for w in 6:
		for i in 10:
			verify_sheet(w,i)
			if gpu:
				for d in [-1,1]: await preview(w,i,d)
	print("Forms ",all.size()," unique sheets, GPU ",gpu,". Failures: ",errors)
	quit(errors)
