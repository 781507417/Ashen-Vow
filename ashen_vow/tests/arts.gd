extends SceneTree
const Pose=preload("res://game/pose.gd")
var g
var errors:=0

func _initialize():
	run.call_deferred()

func key(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	g._input(event)

func check(ok,what):
	if !ok:
		push_error(what)
		errors+=1

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	key(KEY_4)
	key(KEY_ENTER)
	check(g.hero==3 and g.mode=="haven" and g.weapon==8,"select Lise")
	key(KEY_ENTER)
	key(KEY_B)
	check(g.pack.page=="bag" and g.panel,"unified B")
	key(KEY_I)
	check(g.pack.page=="bag" and g.panel,"I ignored in bag")
	key(KEY_B)
	check(!g.panel and g.pack.page=="","close unified")
	for h in 4:
		g.hero=h
		for w in g.gear.CLASSES[h]:
			g.gear.books[h].worn[0]=g.gear.CLASSES[h].find(w)
			g.start()
			var jump_frames={}
			g.p.x=293
			key(KEY_SPACE)
			for j in 82:
				g.step(1.0/60)
				var f=Pose.frame(g,g.clock)
				if f>=32 and f<52: jump_frames[f]=1
			check(jump_frames.size()>=18,"jump and land "+str(w))
			for i in 2:
				g.start()
				g.p.x=406
				g.energy=0
				var code=[KEY_U,KEY_P][i]
				key(code)
				check(g.attack=="" and g.art_cd[i]==0,"resource check")
				g.energy=g.capacity
				key(code)
				check(g.art_cd[i]>0 and g.energy==g.capacity-g.Arts.COST[i],"skill "+str(w))
				var frames={}
				for j in 94:
					g.step(1.0/60)
					if g.attack!="": frames[Pose.frame(g,g.clock)]=1
				check(frames.size()>=18 and g.bhp<g.MAX_BOSS,"cast and damage "+str(w)+" "+str(i))
				var cost=g.energy
				key(code)
				check(g.energy==cost,"cooldown")
		g.start()
		key(KEY_I)
		check(g.ward_time>0 and Pose.frame(g,g.clock)>=216,"ward")
	print("Motion and skill errors: ",errors)
	quit(errors)
