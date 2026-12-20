extends SceneTree
const Cels=preload("res://game/cels.gd")
const Pose=preload("res://game/pose.gd")
var g
var errors:=0
func _initialize():
	run.call_deferred()
func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g._input(e)
func steps(n):
	for j in n: g.step(1.0/60)
func check(ok,label):
	if !ok:
		push_error(label)
		errors+=1
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	key(KEY_I)
	check(g.pack.page=="" and !g.panel,"I on menu")
	g.refuge()
	key(KEY_I)
	check(g.pack.page=="" and !g.panel,"I in haven")
	var owners={}
	for h in 4:
		g.hero=h
		for w in g.gear.CLASSES[h]:
			g.gear.books[h].worn[0]=g.gear.CLASSES[h].find(w)
			g.start()
			g.p.x=420
			var cells={}
			for i in (Cels.FRAME_COUNT if w<6 else 280):
				var cell=Cels.locate(w,i)
				if w<6 and (i<64 or i>=80 and i<232 or i>=256):
					check(!owners.has(cell) or owners[cell]==w,"shared "+str([w,i,cell]))
					owners[cell]=w
				if i>=256 and i<280: cells[cell]=true
				var geom:=Cels.placement(w,i)
				var area:Rect2=geom[1][0]
				check(area.encloses(Rect2(geom[1][1],Vector2.ONE)) and Cels.anchor(w,i).length()<90,"anchor "+str([w,i]))
			key(KEY_K)
			steps(1)
			check(g.attack=="heavy" and g.dash==0 and Pose.frame(g,g.clock)>=256,"heavy input")
			var duration:float=g.duration/g.Weapons.ATTACK_RATE
			steps(int(duration*g.Weapons.HEAVY_HIT[w]*60)-2)
			check(g.hits==0,"no damage during windup")
			steps(82)
			print(w," heavy ",cells.size()," cells, ",duration," seconds, hits ",g.best)
			check(g.attack=="" and g.best==(2 if w==5 else 1),"one heavy press "+str(w))
			g.start()
			key(KEY_K)
			steps(5)
			key(KEY_L)
			steps(1)
			check((g.guard.active if h==0 else g.dash>0) and g.attack=="" and !g.skill_cd,"defense cancel")
			g.start()
			key(KEY_I)
			check(g.buff>0 and !g.panel,"I auxiliary")
			g.start()
			key(KEY_P)
			check(g.attack=="ultimate" and g.mode=="fight","P awakening")
	g.hero=0
	g.start()
	g.hp=43
	key(KEY_1)
	check(g.hp==83 and g.potion_cd>0,"hp potion")
	g.start()
	g.energy=0
	key(KEY_2)
	check(g.energy==60 and g.potion_cd>0,"second potion")
	g.start()
	g.hp=40
	key(KEY_3)
	check(g.hp>40 and g.heal_cd>0,"charm")
	g.stats.blink=1
	key(KEY_4)
	check(g.blink_cd>0,"blink")
	g.start()
	key(KEY_5)
	key(KEY_6)
	check(g.quick.edge>0 and g.quick.guard>0,"weapon armor")
	key(KEY_7)
	check(!g.quick.cd[6],"no wasted air step")
	key(KEY_SPACE)
	steps(22)
	key(KEY_7)
	check(g.quick.cd[6]>0 and g.vel.y==-255,"air step")
	key(KEY_U)
	key(KEY_8)
	check(g.quick.cd[7]>0 and g.art_cd[0]<2,"refresh")
	g.energy=0
	key(KEY_9)
	check(g.energy==30,"restore")
	key(KEY_B)
	key(KEY_1)
	key(KEY_I)
	check(g.pack.page=="bag" and !g.buff,"inventory consumes keys")
	print("Cadence failures: ",errors)
	quit(errors)
