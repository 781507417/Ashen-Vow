extends SceneTree
const Gear=preload("res://game/gear.gd")
const Combat=preload("res://game/weapons.gd")
var failures := 0
func _initialize():
	run.call_deferred()

func check(ok,label):
	if !ok:
		failures+=1
		push_error(label)

func run():
	var g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	var gear=g.gear
	var actors=g.get_node("Stage/Actors")
	var demo=g.pack.demo
	for h in 4:
		g.hero=h
		g.start()
		var book=gear.books[h]
		for it in book.bag[0]: it.erase("skin")
		var old=book.duplicate(true)
		check(gear.migrate() and !gear.migrate(),"idempotent skin migration")
		for i in book.bag[0].size():
			var copy=book.bag[0][i].duplicate(true)
			copy.erase("skin")
			check(copy==old.bag[0][i],"migration preserves attributes")
		for w in Gear.CLASSES[h]:
			for c in Combat.TEMPO[w].size():
				for i in Combat.HITS[w][c].size():
					var instant=Combat.beat(w,c,i)
					var frame_id=Combat.frame_at(w,c,instant)
					check(frame_id>=80+c*16 and frame_id<96+c*16,"combo row")
					check(Combat.anchor(w,frame_id).is_finite(),"effect anchor")
				for j in 101:
					for special in [true,false]:
						var frame=Combat.frame_at(w,c,j/100.0,special)
						check(frame>=80 and frame<168,"frame range")
			var first=book.bag[0].filter(func(it):return it.kind==w)[0]
			var second=gear.roll(h,0,2,w)
			book.bag[0].append(second)
			check(second.skin!=first.skin,"available skins should not repeat")
			book.worn[0]=book.bag[0].find(first)
			g.recalc(true)
			g.begin_attack(false)
			g.swing=g.duration*0.54
			g.face=1
			actors.queue_redraw()
			await RenderingServer.frame_post_draw
			var spr=actors.armed[h]
			var current=spr.pose
			var tex=spr.texture
			var rect=spr.region_rect
			check(spr.kind==w and spr.skin==first.skin,"wear first")
			gear.focus_slot(h,0)
			gear.index=book.bag[0].size()-1
			gear.toggle(h)
			g.recalc()
			g.face=1
			actors.queue_redraw()
			await RenderingServer.frame_post_draw
			check(spr.skin==second.skin and tex==spr.texture and spr.pose==current and spr.region_rect==rect and g.attack=="normal","keep swing on skin swap")
			demo.show_kind(h,w,first.skin)
			demo._process(0.14)
			var time=demo.clock
			demo.show_kind(h,w,second.skin)
			check(time==demo.clock and demo.skin==second.skin,"preview playback")
			var id=second.skin
			gear.enhance(h)
			gear.reroll(h,second.mods.keys()[1])
			check(second.skin==id and second.level==1,"preserve finish through upgrade")
			g.begin_attack(true)
			g.swing=g.duration*0.45
			g.face=-1
			actors.queue_redraw()
			await RenderingServer.frame_post_draw
			check(spr.kind==w and spr.skin==id and spr.scale.x<0,"skill uses current weapon")
	var path="user://test_skin_%d.save"%Time.get_ticks_usec()
	gear.save_path=path
	gear.persistent=true
	gear.save()
	var restored=Gear.new()
	restored.save_path=path
	restored.setup(true)
	check(restored.books==gear.books,"finish persistence")
	var old_save=gear.books.slice(0,3)
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_var(old_save)
	file.close()
	var upgrade=Gear.new()
	upgrade.save_path=path
	upgrade.setup(true)
	check(upgrade.books.size()==4 and upgrade.books.slice(0,3)==old_save and upgrade.weapon(3)==8,"migrate 3 heroes without changes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("Skin and animation errors: ",failures)
	quit(failures)
