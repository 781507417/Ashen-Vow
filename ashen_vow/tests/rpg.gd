extends SceneTree
var g
var failed := 0
const Gear = preload("res://game/gear.gd")

func _initialize():
	run.call_deferred()

func test(valid,label):
	if !valid:
		failed+=1
		push_error(label)

func key(code,down:=true):
	var ev := InputEventKey.new()
	ev.keycode=code
	ev.pressed=down
	g._input(ev)

func step(n):
	for i in n: g.step(1.0/60)

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	var gear=g.gear
	for h in 3:
		for s in 6:
			var all_mods := {}
			for j in 90:
				var item=gear.roll(h,s,1+j%3)
				for k in item.mods:
					var f=gear.FIELDS[k]
					test(item.mods[k]>=f[1] and item.mods[k]<=f[2],"range "+k)
					all_mods[k]=true
			for k in gear.POOLS[s]:
				if s==0 and k==("physical" if h==2 else "magic"): continue
				if s==1 and k==("stamina" if h==2 else "mana"): continue
				test(k in all_mods,"unreachable "+k)
		g.hero=h
		g.start()
		key(KEY_L)
		step(1)
		var cost:int=0 if h==0 else g.dash_price()
		if h==0: test(g.guard.active and g.energy==g.capacity and !g.dash_cd,"guard raised for free")
		else: test(g.capacity-g.energy==cost and g.dash_cd<0.6,"dash cost")
		key(KEY_L,false)
		step(16)
		key(KEY_O)
		step(1)
		test(g.capacity-g.energy==cost+g.COST[h] and g.skill_cd<3,"skill cost")
		g.start()
		g.energy=0
		key(KEY_L)
		key(KEY_L,false)
		key(KEY_O)
		key(KEY_I)
		step(10)
		test(!g.dash_cd and !g.skill_cd and !g.buff and g.attack=="","reject insufficient resources")
		var standing=g.energy
		g.test_down=true
		step(10)
		test(g.crouch and g.energy-standing>standing*1.65,"crouch regen")
		g.test_down=false
		g.start()
		key(KEY_I)
		test(g.buff>0 and g.energy==g.capacity-g.SECOND_COST[h],"secondary")
		if h==2:
			step(45)
			test(g.orbs==2,"launch orbit")
	g.hero=0
	g.start()
	key(KEY_E)
	test(g.chest and g.panel and gear.index==4,"open chest")
	step(120)
	test(g.elapsed==0,"pause inventory")
	var first=gear.selected(0)
	key(KEY_ENTER)
	test(gear.equipped(0,gear.slot)==first,"equip loot")
	key(KEY_ENTER)
	test(gear.equipped(0,gear.slot).is_empty(),"unequip")
	key(KEY_G)
	test(gear.index==5 and gear.books[0].shards==3,"forge without destroying")
	key(KEY_B)
	key(KEY_TAB)
	key(KEY_3)
	key(KEY_B)
	test(gear.index<4 and g.hero==2,"independent bags")
	key(KEY_B)
	key(KEY_1)
	key(KEY_ENTER)
	key(KEY_ENTER)
	g.p.x=576
	g.hp=35
	g.energy=2
	key(KEY_E)
	test(g.hp==75 and g.energy==g.capacity and g.shrine,"shrine")
	key(KEY_E)
	test(g.hp==75,"once per fight")
	gear.books[0].worn=[0,0,1,0,0,0]
	g.start()
	test(g.jumps==3,"shoes grant triple")
	for i in 3:
		key(KEY_SPACE)
		step(6)
	test(g.jumps==0 and g.jumps_used==3,"triple jump")
	gear.books[0].worn[2]=0
	g.recalc()
	gear.books[0].worn[2]=1
	g.recalc()
	test(g.jumps==0,"swap does not refill jumps")
	gear.books[0].worn[2]=2
	g.start()
	key(KEY_4)
	test(g.dash>0 and g.blink_cd>0 and g.energy==88,"blink footwear")
	gear.books[0].worn[2]=3
	g.start()
	key(KEY_L)
	step(2)
	test(g.haste_buff==0,"no speed on raising guard")
	g.damage(20)
	test(g.haste_buff>1.9,"wind footwear")
	g.start()
	g.hp=50
	key(KEY_3)
	key(KEY_3)
	test(g.hp==70 and g.heal_cd>0,"active charm")
	g.stats.evade=100
	g.damage(20)
	test(g.hp==70,"passive dodge")
	g.start()
	g.stats.reflect=50
	g.damage(20)
	test(g.hp==102 and g.bhp==g.MAX_BOSS-9,"armor and reflection")
	g.start()
	g.hp=50
	g.stats.physical=100
	g.stats.leech=10
	g.hit_boss(24,g.boss,false)
	test(g.hp==54 and g.bhp==g.MAX_BOSS-44,"crit and leech")
	g.hero=2
	g.start()
	g.stats.magic=100
	g.hit_boss(26,g.boss,false)
	test(g.bhp==g.MAX_BOSS-47,"magic crit")
	g.start()
	g.stats.recovery=2
	g.hp=50
	step(61)
	test(g.hp==52,"passive recovery")
	var temp="user://test_relics_%d.save"%Time.get_ticks_usec()
	gear.save_path=temp
	gear.persistent=true
	gear.save()
	var read=Gear.new()
	read.save_path=temp
	read.setup(true)
	test(read.books==gear.books,"read after save")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp))
	print("RPG tests failed: ",failed)
	quit(failed)
