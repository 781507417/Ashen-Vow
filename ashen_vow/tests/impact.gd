extends SceneTree
var g
var errors:=0
func check(ok,label):
	if !ok:
		push_error(label)
		errors+=1
func _initialize(): run.call_deferred()
func tick(n:=1):
	for i in n: g.step(1.0/60)
func key(code):
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g._input(e)
func setup(h:=0):
	g.hero=h
	g.start()
	g.stats.evade=0
	g.stats.magic=0
	g.stats.physical=0
	g.transition("wait",10)
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	var font=g.Impact.SHEET
	check(font.get_size()==Vector2(640,320),"exported glyphs")
	for h in 4:
		setup(h)
		g.hit_boss(20,g.boss,false)
		check(g.impact.labels.back().style==(0 if h<2 else 3),"school")
		g.hit_boss(20,g.boss,true)
		check(g.impact.labels.back().style==(1 if h<2 else 4),"heavy")
		g.stats.physical=100
		g.stats.magic=100
		g.hit_boss(20,g.boss,false)
		check(g.impact.labels.back().style==(2 if h<2 else 9),"crit")
		g.hit_boss(20,g.boss,true,true)
		check(g.impact.labels.back().style==8,"reflection")
		check(g.impact.total==g.boss_cap-g.bhp,"combo damage")
		key(KEY_ESCAPE)
		tick(8)
		check(g.impact.labels[0].age==0,"paused")
		for mode in [1,2,0]:
			key(KEY_F6)
			key(KEY_F7)
			check(g.numbers_mode==mode and g.motion_mode==mode and g.mode=="pause","settings")
		key(KEY_ESCAPE)
		tick(75)
		check(g.impact.cuts.is_empty() and g.impact.labels.is_empty(),"expire")
	setup()
	g.damage(25)
	check(g.impact.labels.back().style==5 and g.impact.hp_trail==g.max_hp,"lost hp")
	var loss:int=g.max_hp-g.hp
	g.restore(1000)
	check(g.impact.labels.back().text=="+"+str(loss) and g.impact.labels.back().style==6,"effective healing")
	g.motion_mode=2
	tick(9)
	check(g.get_node("Stage").position==Vector2.ZERO,"screen shake disabled")
	setup()
	g.motion_mode=0
	key(KEY_L)
	tick(16)
	g.damage(30)
	check(g.impact.labels.back().style==7,"chip")
	setup()
	seed(282)
	var first:=randf()
	seed(282)
	g.burst(g.p,g.MINT,18)
	tick(6)
	check(first==randf(),"effects do not reroll combat")
	g.arcade.setup=[0,1,6,1,1,0]
	g.arcade.begin(g)
	g.area(Rect2(0,0,640,320),12,false)
	check(g.impact.labels.size()==6,"six damage numbers")
	var centers:=[]
	for f in g.impact.labels:
		check(!centers.has(f.p),"distinct positions")
		centers.append(f.p)
		check(f.p.x>40 and f.p.x<1240 and f.p.y>180 and f.p.y<550,"clear of HUD")
	g.arcade.next(g)
	check(g.impact.labels.is_empty(),"wave cleanup")
	print("Impact errors: ",errors)
	quit(errors)
