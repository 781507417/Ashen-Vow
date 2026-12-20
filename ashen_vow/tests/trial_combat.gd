extends SceneTree
func _initialize(): run.call_deferred()
func run():
	var g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	var pilot=preload("res://tests/trial_pilot.gd").new(g)
	var failures:=0
	for id in [1,2,3]:
		for w in 6:
			seed(555+id*10+w)
			pilot.select(w,id)
			pilot.key(KEY_ENTER)
			var frames:=0
			var phase_two:=false
			while g.mode=="fight" and frames<60*100:
				pilot.drive(frames)
				g.step(1.0/60)
				frames+=1
				phase_two=phase_two or g.rage
			print(g.Encounter.NAMES[id]," ",g.gear.TYPES[g.weapon]," ",g.mode," ",frames/60,"s hp ",g.hp," boss ",g.bhp," pots ",99-g.gear.books[g.hero].potions[0])
			if !phase_two or g.weapon!=w or g.mode!="win" or g.bhp>0 or g.trials.level!=1: failures+=1
	print("Trial combat failures: ",failures)
	quit(failures)
