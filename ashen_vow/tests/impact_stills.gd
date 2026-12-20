extends SceneTree
var g
var folder:=""
func _initialize(): run.call_deferred()
func capture(id):
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder+id+".png")

func prep(w,x=300):
	g.arcade.leave(g)
	g.hero=g.Gear.CLASSES.map(func(items):return w in items).find(true)
	g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
	g.start()
	g.elapsed=22
	g.clock=3
	g.flash=0
	g.p.x=x
	g.boss.x=360
	g.hp-=24
	g.energy=67
	g.bhp=1420
	g.lag_hp=1540
	g.transition("wait",8)
	g.stats.physical=0
	g.stats.magic=0

func tap(code):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)
func tick(n):
	for i in n:g.step(1.0/60)
func run():
	folder=ProjectSettings.globalize_path("res://../ashen_build/preview/")+("Prior-" if "prior" in OS.get_cmdline_user_args() else "Impact-")
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	seed(572)
	prep(1)
	g.hits=7
	g.streak=1.6
	g.stats.physical=100
	g.art_cd[0]=1.2
	g.skill_cd=2.0
	tap(KEY_K)
	for n in 112:
		tick(1)
		if g.hits>7:break
	tick(7)
	await capture("Critical")
	g.mode="pause"
	await capture("Pause")
	prep(0)
	g.transition("wait",0.01)
	g.turn=1
	tick(29)
	g.guard.press(KEY_L)
	tick(3)
	g.hit_boss(25,g.boss-Vector2(14,37),false)
	tick(8)
	await capture("Warning")
	prep(4,202)
	g.arcade.setup=[0,1,5,1,3,0]
	g.arcade.begin(g)
	g.p.x=205
	tick(87)
	tap(KEY_U)
	tick(54)
	g.area(Rect2(0,0,640,300),17,false)
	tick(7)
	await capture("Crowd")
	prep(7,193)
	g.rage=true
	g.buff=1.3
	g.quick.guard=1
	g.haste_buff=2
	g.quick.edge=2
	g.hp=18
	g.hits=12
	g.streak=1
	g.special_cd=4.8
	tap(KEY_U)
	tick(51)
	await capture("Magic")
	prep(8,307)
	g.damage(29)
	tick(6)
	await capture("Hurt")
	tick(25)
	g.drink(0)
	tick(13)
	await capture("Heal")
	quit()
