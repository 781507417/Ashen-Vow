extends SceneTree
# Godot --write-movie ...avi --fixed-fps 60 --script res://tests/arcade_reel.gd
# Scripted training showcase. Same input path, physics and damage as the game.
var g
func _initialize(): run.call_deferred()

func press(code):
	var e:=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	g._input(e)

func frame():
	g.step(1.0/60)
	g.get_node("Stage/Actors").queue_redraw()
	g.get_node("Interface").queue_redraw()
	await process_frame

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.sound.muted=false
	g.sound._ready()
	seed(104)
	for w in [1,3,0]:
		g.arcade.leave(g)
		g.hero=w/3
		g.gear.books[g.hero].worn[0]=w%3
		g.refuge()
		g.arcade.setup=[0,0,3,1,3 if w==3 else (4 if w==0 else 1),0]
		g.test_axis=0
		g.test_fire=false
		press(KEY_T)
		if w==1:
			for i in 78: await frame()
		press(KEY_ENTER)
		for i in (522 if w!=0 else 381):
			if w==1:
				var gap:float=g.boss.x-g.p.x
				g.test_axis=int(signf(gap)) if absf(gap)>39 else 0
				if i==34: press(KEY_U)
				if i>112: g.test_fire=true
				if i>178 and g.skill_cd<=0 and absf(gap)<99: press(KEY_O)
				if i>279 and g.arcade.wave==2 and g.art_cd[1]==0: press(KEY_P)
			elif w==3:
				if i==8: press(KEY_U)
				if i==77: press(KEY_I)
				if i>106 and g.art_cd[1]==0: press(KEY_P)
				if i>224 and g.skill_cd<=0: press(KEY_O)
				if i>294: g.test_fire=true
				if i==336: press(KEY_SPACE)
				if i==351: press(KEY_J)
			else:
				g.test_axis=1 if i<58 else 0
				if i==50: press(KEY_O)
				if g.phase=="charge" and g.timer<0.14 and g.special_cd<=0: press(KEY_I)
				if i>195: g.test_fire=true
				if i>251 and g.art_cd[0]<=0: press(KEY_U)
			await frame()
		print("Training clip ",w," wave ",g.arcade.wave," kills ",g.arcade.kills," damage ",g.arcade.damage_done)
	g.sound._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
