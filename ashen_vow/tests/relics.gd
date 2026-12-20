extends SceneTree
var g
var fails:=0
func _initialize(): run.call_deferred()
func check(ok,s):
	if !ok:
		fails+=1
		push_error(s)
func key(code):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=true
	g._input(e)
func snap(tag):
	if DisplayServer.get_name()=="headless": return
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/Relic-"+tag+".png"))
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	var gear=g.gear
	await snap("menu")
	var book=gear.books[0]
	book.erase("quality_version")
	var purple=book.bag[1][2]
	var gold=book.bag[2][3]
	purple.rank=2
	gold.rank=3
	var roll=gold.mods.duplicate(true)
	check(gear.migrate() and !gear.migrate() and gold.rank==5 and purple.rank==3 and gold.mods==roll,"migrate once")
	var received:={}
	for id in 4:
		var count:=0
		for j in 2500:
			var loot=gear.boss_loot(0,id)
			if loot.size()==2:
				count+=1
				var it=loot[1]
				check(it.rank==4 and it.relic/2==id,"exclusive")
				received[it.relic]=it
			check(loot[0].rank in [5,6],"ordinary drop")
			loot.reverse()
			for item in loot:
				for group in book.bag:
					if group.back()==item:
						group.pop_back()
						break
		print("Boss ",id," bonuses ",count," / 2500")
		check(count>=425 and count<=575,"rate")
	check(received.size()==8,"all eight")
	gear.focus_slot(0,0)
	for i in 4:
		key(KEY_Y)
		key(KEY_1+i)
		if i==1: await snap("select")
		key(KEY_J)
		check(g.hunt and !g.arcade.active and g.bhp==g.Encounter.HPS[i],"hunt")
		if i==1:
			for j in 115:g.step(1.0/60)
			await snap("ember")
		g.hit_boss(100000,g.boss,true)
		check(g.mode=="win" and g.drops.size() in [1,2] and g.drops[0].rank in [5,6],"normal victory")
		if i==1:
			for frame in 85:g.step(.016)
			await snap("reward")
		key(KEY_R)
		check(g.hunt and g.bhp==g.Encounter.HPS[i] and g.encounter.id==i,"rematch")
		key(KEY_H)
	for i in 8:
		var s=gear.UNIQUE[i][1]
		book.bag[s].append(received[i])
		book.worn[s]=book.bag[s].size()-1
		g.recalc(true)
		check(i in g.stats.relics,"equipped")
	gear.reward(0,1,6)
	g.open_panel()
	g.pack.focus_item(1,book.worn[1])
	await snap("bag")
	key(KEY_B)
	g.start()
	g.stats.evade=0
	g.attack="art"
	g.duration=1
	g.swing=.42
	g.inv=0
	g.damage(20)
	check(g.hp<g.max_hp and g.hurt==0 and g.attack=="art","armored damage")
	g.inv=0
	g.damage(20,null,1,"bypass")
	check(g.hurt>0 and g.attack=="","hazard beats armor")
	g.start()
	g.hit_boss(310,g.boss,false)
	check(g.encounter.tempered>0 and g.encounter.take(g,100)==50,"late burst resistance")
	g.break_boss(1)
	var fracture:int=g.encounter.fracture
	check(fracture>0 and g.encounter.tempered==0 and g.encounter.take(g,100)==100+fracture,"banked damage")
	check(g.encounter.take(g,100)==100,"one payout per fracture")
	g.hero=1
	g.start()
	key(KEY_L)
	g.step(1.0/60)
	g.damage(20)
	check(g.precision_ready>0 and g.hp==g.max_hp and g.dash_cd<=.24,"precise step")
	key(KEY_U)
	for i in 12:g.step(1.0/60)
	check(g.attack=="art","buffered skill")
	print("Relic errors: ",fails)
	quit(fails)