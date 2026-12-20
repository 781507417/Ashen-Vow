extends SceneTree
const Gear = preload("res://game/gear.gd")
var failed := 0
var g

func _initialize():
	run.call_deferred()

func verify(condition,what):
	if !condition:
		push_error(what)
		failed+=1

func key(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	g._input(event)

func station(i):
	g.p.x=g.STATIONS[i]
	key(KEY_E)

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	var gear=g.gear
	var b=gear.books[0]
	key(KEY_ENTER)
	verify(g.mode=="haven","entry")
	for i in 300: g.step(1.0/60)
	verify(g.hp==g.max_hp and g.turn==0 and g.bolts.is_empty(),"safe")
	station(0)
	key(KEY_ENTER)
	verify(b.gold==278 and b.potions==[4,3],"potions")
	key(KEY_T)
	g.pack.choose(4)
	key(KEY_ENTER)
	verify(b.bag[1].size()==4,"confirm before sale")
	key(KEY_ENTER)
	verify(b.bag[1].size()==4,"equipped item protected")
	g.pack.choose(5)
	key(KEY_ENTER)
	key(KEY_ENTER)
	verify(b.bag[1].size()==3 and b.gold==300,"sale")
	gear.slot=1
	gear.index=2
	gear.toggle(0)
	var worn=gear.equipped(0,1)
	gear.index=1
	gear.sell(0)
	verify(gear.equipped(0,1)==worn,"preserve equipped after sale")
	key(KEY_ESCAPE)
	station(1)
	var before=g.stats.attack
	key(KEY_ENTER)
	verify(g.stats.attack==before+2 and gear.equipped(0,0).level==1,"enhance equipped")
	key(KEY_T)
	g.pack.choose(2)
	var item=b.bag[0][2]
	var old=item.mods.duplicate()
	key(KEY_X)
	key(KEY_ENTER)
	verify(item.mods==old,"confirm reforge")
	key(KEY_ENTER)
	verify(item.mods!=old and item.mods.attack==old.attack and b.shards==3,"reforge one")
	key(KEY_T)
	g.pack.choose(1)
	key(KEY_ENTER)
	verify(b.bag[0][-1].kind==1 and b.shards==2,"targeted forge")
	key(KEY_ESCAPE)
	station(2)
	for i in 3:
		key(KEY_ENTER)
		key(KEY_DOWN)
	verify(b.skills==[1,1,1] and g.ranked(100,0)==112 and g.ranked(100,1)==112,"training")
	key(KEY_ESCAPE)
	key(KEY_B)
	key(KEY_PAGEDOWN)
	verify(g.pack.cursor==24,"page two")
	key(KEY_E)
	verify(g.pack.rows.size()==b.bag[0].size(),"weapon filter")
	key(KEY_D)
	key(KEY_ENTER)
	verify(g.weapon==1,"switch greatsword")
	key(KEY_B)
	station(3)
	verify(g.mode=="fight","exit portal")
	g.hp=42
	key(KEY_1)
	g.energy=0
	key(KEY_2)
	verify(g.hp==82 and b.potions==[3,3] and g.energy==0,"shared cooldown")
	g.potion_cd=0
	key(KEY_2)
	verify(g.energy==60 and b.potions==[3,2],"resource potion")
	key(KEY_I)
	verify(g.buff>2.79,"trained guard")
	g.hit_boss(3000,g.boss,true)
	var gold=b.gold
	verify(g.mode=="win" and b.shards==4,"victory reward")
	key(KEY_H)
	verify(g.mode=="haven" and b.gold==gold,"return")
	var upgraded=Gear.new()
	upgraded.setup(false)
	for h in 3:
		var book=upgraded.books[h]
		book.erase("gold")
		book.erase("skills")
		book.erase("potions")
		for row in book.bag:
			for it in row:
				it.erase("level")
				it.erase("kind")
		if h==0:
			for it in book.bag[0]: it.title="古老大剑"
	var old_mods=upgraded.books[0].bag[0][0].mods.duplicate()
	verify(upgraded.migrate() and !upgraded.migrate(),"one-way migration")
	verify(upgraded.books[0].bag[0][0].mods==old_mods and upgraded.weapon(0)==1,"preserve old sword")
	for h in 3:
		for w in gear.CLASSES[h]:
			verify(upgraded.books[h].bag[0].any(func(it): return it.kind==w),"migrate all categories")
	print("Haven tests failed: ",failed)
	quit(failed)
