extends SceneTree
# Cover real wave progression using the same commands as the player, including
# point-blank ranged releases, pack targeting and melee recovery.
var g
var failed:=0
func _initialize(): run.call_deferred()
func press(key):
	var event:=InputEventKey.new()
	event.keycode=key
	event.pressed=true
	g._input(event)
func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	for w in 9:
		seed(19+w)
		g.arcade.leave(g)
		g.hero=g.gear.CLASSES.map(func(ids):return w in ids).find(true)
		g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
		g.refuge()
		press(KEY_T)
		press(KEY_ENTER)
		var a=g.arcade
		for i in 60*90:
			if g.mode!="fight" or !a.mob_wave: break
			var gap:float=g.boss.x-g.p.x
			g.test_axis=int(signf(gap)) if absf(gap)>7 else 0
			g.test_fire=(!g.Weapons.RANGE[w] or absf(gap)<39) and a.delay<0
			if g.hp<g.max_hp*0.55: press(KEY_1)
			if a.delay<0 and g.attack=="":
				if g.art_cd[0]<=0 and (absf(gap)<117 or !g.Weapons.RANGE[w]): press(KEY_U)
				elif g.skill_cd<=0 and (absf(gap)<99 or g.hero!=0): press(KEY_O)
			g.step(1.0/60)
		print("weapon ",w," wave ",a.wave," kills ",a.kills," time %.2f"%g.elapsed," hp ",g.hp)
		if a.wave!=4 or a.kills!=8:
			push_error("Mob gauntlet "+str(w))
			failed+=1
		g.test_fire=false
		g.test_axis=0
	quit(failed)
