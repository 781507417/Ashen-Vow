extends SceneTree
const DT=1.0/60
var g
var errors:=0
var gpu:=false
var dir:=""
func _initialize(): run.call_deferred()
func check(ok,msg):
	if !ok:
		errors+=1
		push_error(msg)
func key(code,down:=true):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=down
	g._input(event)
func click(where:Vector2):
	Input.warp_mouse(where)
	var e:=InputEventMouseButton.new()
	e.position=where
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
func tick(n:=1):
	for i in n: g.step(DT)
func snap(id):
	if !gpu: return
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir+"Trial-"+str(id)+".png")
func run():
	dir=ProjectSettings.globalize_path("res://../ashen_build/logs/trials_visual/")
	gpu=DisplayServer.get_name()!="headless"
	if gpu: DirAccess.make_dir_recursive_absolute(dir)
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.sound.monitor=true
	var original=g.gear
	var saved=g.gear.books.duplicate(true)
	seed(22)
	key(KEY_Y)
	check(g.mode=="trials","selector")
	for i in 4:
		key(KEY_1+i)
		tick(25)
		await snap("select"+str(i))
		key(KEY_ENTER)
		check(g.encounter.id==i and g.arcade.training and g.arcade.trial and g.boss_cap==g.Encounter.HPS[i],"trial "+str(i))
		g.hit_boss(100000,g.boss,true)
		check(g.mode=="win" and g.loot.contains("试炼") and g.gear.books[0].gold==saved[0].gold,"no payout")
		tick(30)
		await snap("dead"+str(i))
		key(KEY_R)
		check(g.mode=="fight" and g.bhp==g.boss_cap,"rematch")
		key(KEY_F)
		key(KEY_V)
		check(g.weapon==1 and g.contact.debug,"swap trial weapon")
		key(KEY_R)
		check(g.weapon==1 and g.contact.debug and g.arcade.damage_done==0,"retry keeps loadout")
		key(KEY_N)
		check(g.encounter.id==(i+1)%4 and g.weapon==1 and g.contact.debug,"cycle")
		key(KEY_Y)
	key(KEY_D)
	key(KEY_K)
	key(KEY_U)
	key(KEY_3)
	key(KEY_ENTER)
	tick()
	check(g.phase=="shift" and g.rage and g.bhp==g.boss_cap/2 and g.gear.books[0].skills==[5,5,5] and g.boss_cap>2400,"second phase and buffs")
	key(KEY_G)
	var tm:float=g.timer
	tick(3)
	check(is_equal_approx(g.timer,tm),"freeze")
	key(KEY_PERIOD)
	tick(2)
	check(is_equal_approx(g.timer,tm-DT),"step")
	key(KEY_Y)
	key(KEY_A)
	key(KEY_K)
	key(KEY_U)
	key(KEY_ESCAPE)
	check(g.gear==original and g.gear.books==saved and g.mode=="haven","exit restore")
	await snap("haven")
	for i in range(1,4):
		key(KEY_Y)
		key(KEY_1+i)
		key(KEY_ENTER)
		for stage in 2:
			if stage:
				g.bhp=g.boss_cap/2
				tick(33)
				await snap("shift"+str(i))
				tick(66)
				check(g.rage,"phase 2")
			g.hp=9999
			g.max_hp=9999
			var seen:={}
			var drawn:={}
			var debugged:={}
			g.contact.debug=true
			for n in 1420:
				tick()
				if !g.contact.hazards.is_empty(): debugged[g.move]=true
				if g.phase=="charge" and g.timer/g.span<0.38 and !seen.has(g.move):
					seen[g.move]=true
					await snap("%d-%d-tell-%s"%[i,stage,g.move])
				if g.phase=="active" and g.timer/g.span<0.62 and !drawn.has(g.move):
					drawn[g.move]=true
					await snap("%d-%d-cast-%s"%[i,stage,g.move])
				if !g.enemy_body(null).has_area(): check(i==3 and g.encounter.actor.hidden,"hidden collider")
			print(i," phase ",stage+1," attacks ",drawn," damage ",9999-g.hp)
			check(debugged.size()>=3,"collision overlay "+str(i)+" "+str(stage)+" "+str(debugged))
			check(seen.size()>=3 and drawn.size()>=3 and g.hp<9999,"pressure")
			var family:String=g.Encounter.CUE[i]
			check(g.sound.recorded.has("warning_"+family) and g.sound.recorded.has("release_"+family),"audio cues")
		key(KEY_R)
		g.stats.physical=0
		match i:
			1:
				g.clash.choose(g,"裂城拳")
				g.clash.poise=3
				for j in 4:
					if j==3: g.bhp=g.boss_cap/2+1
					g.hit_boss(32,g.boss,true)
					tick(22)
				check(g.phase=="open" and g.encounter.actor.armor==0,"heavy armor break")
				check(!g.rage and g.timer>1.0,"preserve opening across threshold")
				tick(95)
				check(g.phase=="shift" and g.rage,"shift after opening")
			2:
				for step in 300:
					g.p.x=g.boss.x-46
					tick()
					if g.clash.poise>0:break
				check(g.clash.poise==3 and g.phase!="open","near core after rain")
			3:
				tick(119)
				var hp:int=g.bhp
				g.hit_boss(999,g.boss,true)
				check(g.encounter.actor.hidden and g.bhp==hp and g.hits==0,"submerged")
				g.p.x=g.boss.x-7
				check(g.targets().is_empty() and g.room_ahead(34)>100 and g.approach_step(34,12)==12,"no hidden motion block")
				g.p.x=18
				for step in 590:
					tick()
					if g.clash.poise>=7:break
				check(g.clash.poise>=7 and g.phase!="open","impact wall")
		key(KEY_H)
		key(KEY_T)
		g.arcade.setup=[0,4+i,6,1,1,0]
		key(KEY_ENTER)
		check(g.encounter.id==i and !g.arcade.mob_wave and !g.arcade.trial,"targeted practice")
		g.hit_boss(100000,g.boss,true)
		tick(95)
		check(g.arcade.wave==2 and g.encounter.id==i and g.bhp==g.boss_cap,"targeted repeat")
		key(KEY_H)
	key(KEY_ENTER)
	check(!g.arcade.active and g.boss_cap==2100 and g.encounter.actor==null and g.get_node("Stage/Crypt").arena==0,"original saint")
	print("Trials failures: ",errors)
	quit(errors)
