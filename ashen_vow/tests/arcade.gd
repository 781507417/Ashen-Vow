extends SceneTree
const STEP=1.0/60
var g
var errors:=0
var gpu:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,msg:String):
	if ok: return
	push_error(msg)
	errors+=1

func press(code):
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g._input(e)

func tick(n:=1):
	for i in n: g.step(STEP)

func snap(id:String):
	if !gpu: return
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/P0-"+id+".png"))

func body_tests():
	for dir in [-1,1]:
		for w in [1,3,4]:
			g.hero=w/3
			g.gear.books[g.hero].worn[0]=w%3
			g.start()
			g.p=Vector2(320,285)
			g.boss.x=g.p.x+dir*147
			g.face=dir
			g.chain.start(g,"K")
			g.chain.variant=6 if w==4 else 5
			g.duration=1.0
			g.swing=0.5 if w==4 else 0.38
			var box:Rect2=g.contact.body(g)
			if w==4:
				check(box.position.y>250,"prone frame")
				g.shots(Vector2(g.p.x-70*dir,247),Vector2(9000*dir,0),20,false,false)
				g.projectiles(STEP)
				check(g.hp==g.max_hp,"high bolt clears prone")
				g.shots(Vector2(g.p.x-70*dir,270),Vector2(9000*dir,0),20,false,false)
				g.projectiles(STEP)
				check(g.hp<g.max_hp,"swept projectile cannot tunnel through torso")
			else:
				check(box.end.y<244,"clearance "+str(w))
				g.move="光"
				g.transition("active",0.59)
				g.boss_step(STEP)
				check(g.hp==g.max_hp,"air clears sweep")
				g.swing=0.97
				g.boss_step(STEP)
				check(g.hp<g.max_hp,"landing vulnerable")
	g.hero=0
	g.gear.books[0].worn[0]=0

func pack_tests():
	var a=g.arcade
	a.setup=[0,1,3,1,1,0]
	a.begin(g)
	g.p.x=240
	for i in 3:
		var e=a.crowd[i]
		e.pos.x=260+9*i
		e.enter(e.Act.RECOVER,3)
	press(KEY_J)
	for i in 40:
		tick()
		if g.hits: break
	check(g.hits==3 and g.freeze<=0.025,"three hits one stop "+str(g.hits))
	tick(30)
	check(g.hits==3,"no duplicate damage")
	press(KEY_R)
	var first=a.crowd[0]
	var last=a.crowd[2]
	first.pos.x=165
	last.pos.x=212
	g.shots(Vector2(100,260),Vector2(10000,0),15,true,false)
	g.projectiles(STEP)
	check(first.hp<first.cap and last.hp==last.cap,"first target intercepted arrow")
	a.setup=[0,3,1,1,1,0]
	a.begin(g)
	var elite=a.crowd[0]
	for i in 4: elite.receive(g,2,false,false)
	check(elite.resolve>0,"elite escapes stagger")
	var hp:int=g.hp
	tick(650)
	check(g.hp<hp,"elite reads, approaches, hits")
	a.setup=[0,1,1,1,1,0]
	a.begin(g)
	g.p=Vector2(108,209)
	tick(295)
	check(a.crowd[0].ledge and g.hp<g.max_hp,"axe pursues on platform")
	a.setup=[0,3,1,1,1,0]
	a.begin(g)
	tick(98)
	check(!g.bolts.is_empty() and g.bolts[0].kind==-22,"elite sends ground shockwave")
	press(KEY_T)
	a.setup=[0,2,6,0,40,0]
	a.begin(g)
	check(a.crowd.size()==6 and a.wave==40,"configure archer group")
	tick(140)
	check(g.hp<g.max_hp or !g.bolts.is_empty(),"archer attacks")
	press(KEY_TAB)
	check(!a.active and g.mode=="menu","training menu exit")

func run():
	gpu=DisplayServer.get_name()!="headless"
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	body_tests()
	g.refuge()
	var a=g.arcade
	var real_gear=g.gear
	var snapshot=g.gear.books.duplicate(true)
	real_gear.save_path="user://p0_%d.save"%Time.get_ticks_usec()
	real_gear.persistent=true
	real_gear.save()
	var checksum=FileAccess.get_sha256(real_gear.save_path)
	await snap("haven")
	press(KEY_T)
	check(g.mode=="arcade","lobby")
	press(KEY_UP)
	press(KEY_D)
	press(KEY_UP)
	press(KEY_D)
	press(KEY_D)
	await snap("lobby")
	press(KEY_ENTER)
	check(a.training and a.wave==3 and a.crowd.size()==3,"training settings")
	check(!g.gear.persistent and g.pack.gear==g.gear and g.gear.books[0].skills==[5,5,5],"independent clone")
	press(KEY_F)
	check(g.weapon==1,"quick swap")
	g.hp=30
	press(KEY_1)
	check(g.hp>30,"consume temporary potion")
	g.test_axis=1
	tick(57)
	g.test_axis=0
	tick(48)
	await snap("wave")
	press(KEY_R)
	press(KEY_V)
	press(KEY_G)
	var before=g.elapsed
	press(KEY_J)
	tick(13)
	check(g.attack=="" and g.elapsed==before,"frame lock")
	press(KEY_PERIOD)
	tick(8)
	check(g.attack=="normal" and is_equal_approx(g.elapsed,before+STEP),"single input frame")
	press(KEY_G)
	tick(44)
	press(KEY_G)
	await snap("boxes")
	press(KEY_G)
	press(KEY_ESCAPE)
	var time=g.elapsed
	tick(60)
	check(g.elapsed==time,"pause")
	press(KEY_ESCAPE)
	press(KEY_R)
	check(a.wave==3 and g.hp==g.max_hp,"retry wave")
	press(KEY_N)
	check(a.wave==4 and !a.mob_wave,"to boss")
	g.hit_boss(9000,g.boss,true)
	tick(92)
	check(a.wave==5 and a.mob_wave,"boss into next cycle")
	press(KEY_H)
	check(g.gear==real_gear and g.pack.gear==real_gear and g.gear.books==snapshot,"training isolation")
	check(checksum==FileAccess.get_sha256(real_gear.save_path),"training disk save untouched")
	pack_tests()
	check(checksum==FileAccess.get_sha256(real_gear.save_path),"alternate exits preserve disk save")
	g.refuge()
	press(KEY_T)
	press(KEY_D)
	press(KEY_ENTER)
	check(a.active and !a.training and a.wave==1,"formal starts at one")
	var gold:int=g.gear.books[0].gold
	for cycle in 4:
		for step in 3:
			check(a.mob_wave and a.wave==cycle*4+step+1,"mob wave index")
			for e in a.living(): g.strike(e,10000,e.pos,true)
			tick(90)
		check(!a.mob_wave and g.encounter.id==cycle and g.boss_cap==roundi(g.Encounter.HPS[cycle]*a.difficulty()),"rotating boss wave")
		g.hit_boss(99999,g.boss,true)
		check(g.mode=="gift" and a.offers.size()==3 and a.offers[0]!=a.offers[1],"choice")
		if cycle==0: await snap("gift")
		var id:int=a.offers[1]
		var old:int=a.perks[id]
		press(KEY_2)
		check(a.perks[id]==old+1 and g.mode=="fight","perk acquired")
	check(g.gear.books[0].gold==gold+320,"reward once per cycle")
	g.inv=0
	g.damage(100000)
	check(g.mode=="lost","death")
	press(KEY_R)
	check(a.wave==1 and a.perks.max()==0 and g.gear.books[0].gold==gold+320,"perks clear rewards stay")
	press(KEY_H)
	press(KEY_ENTER)
	check(!a.active and !a.mob_wave and g.bhp==2100,"original duel restored")
	var reload=g.Gear.new()
	reload.save_path=real_gear.save_path
	reload.setup(true)
	check(reload.books==g.gear.books,"challenge payout persisted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(real_gear.save_path))
	print("Arcade failures: ",errors)
	quit(errors)
