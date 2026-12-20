extends SceneTree
const Pose=preload("res://game/pose.gd")
const Moves=preload("res://game/variations.gd")
const Chain=preload("res://game/chain.gd")
var errors:=0
var g

func _initialize():
	run.call_deferred()

func check(value,label):
	if !value:
		errors+=1
		push_error(label)

func frame(count:=1):
	for i in count: g.step(1.0/60)

func key(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	g._input(event)

func equip(w):
	g.hero=g.Gear.CLASSES.map(func(a):return w in a).find(true)
	g.gear.books[g.hero].worn[0]=g.gear.CLASSES[g.hero].find(w)
	g.start()
	g.test_fire=false
	g.test_axis=0
	g.p.x=265
	g.boss.x=g.p.x+(35 if g.Weapons.RANGE[w] else 144)
	g.stats.physical=0
	g.stats.magic=0
	g.stats.evade=0
	g.transition("wait",12)

func play_string(w:int,path:String):
	equip(w)
	var seen:={}
	var shots:={}
	var phases:={}
	var stage:=""
	var sent:=0
	var final_count:=0
	var tag:="%d %s"%[w,path]
	for i in 360:
		if sent<path.length() and (!sent or (g.chain.route==path.left(sent) and g.swing/g.duration>0.43)):
			key(KEY_J if path[sent]=="J" else KEY_K)
			sent+=1
		frame()
		if g.chain.route!=stage:
			stage=g.chain.route
			check(path.begins_with(stage),"wrong route "+tag+" "+stage)
		if stage==path:
			phases[g.chain.phase]=true
			if g.chain.running():
				var f=Pose.frame(g,0)
				seen[Pose.Combat.Cels.locate(w,f)]=true
				if g.fired>final_count:
					check(g.swing/g.duration>=Moves.BEATS[g.chain.variant][final_count],"early strike "+tag)
					final_count=g.fired
				if g.fired: shots[g.fired]=true
			if g.chain.phase==Chain.Phase.LINK: break
	var id:=Moves.ROUTES.find(path)
	check(stage==path and g.chain.variant==id,"missing "+tag)
	check(final_count==Moves.BEATS[id].size() and shots.size()==final_count,"packets "+tag)
	check(phases.size()==4,"startup, active, recovery and link "+tag)
	check(seen.size()>=4,"poses "+tag+" "+str(seen.size()))
	check(g.energy==g.capacity,"basic attacks should not spend "+tag)
	frame(48)
	check(!g.chain.route and g.chain.phase==Chain.Phase.IDLE,"reset "+tag)
	check(g.best>=path.length(),"contact "+tag+" "+str(g.best))

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	for w in 9:
		for path in Moves.ROUTES: play_string(w,path)
		equip(w)
		g.test_fire=true
		var longest:=0
		for i in 248:
			frame()
			check(!g.chain.route.contains("K"),"auto J introduced a heavy")
			longest=maxi(longest,g.chain.route.length())
		check(longest==g.Weapons.TEMPO[w].size(),"unchanged pure J sequence "+str(w))
	equip(0)
	key(KEY_J)
	for i in 30:
		frame()
		if g.freeze>0: break
	check(g.freeze>0,"hit stop reached")
	key(KEY_K)
	frame(24)
	check(g.chain.route=="JK","buffered during hit stop")
	key(KEY_L)
	frame()
	check(g.guard.active and !g.chain.route and !g.chain.pending,"guard clears")
	equip(0)
	key(KEY_J)
	frame(46)
	check(g.chain.phase==Chain.Phase.LINK,"grace period")
	key(KEY_K)
	frame()
	check(g.chain.route=="JK","late follow up")
	key(KEY_J)
	g.damage(20)
	frame(30)
	check(!g.chain.route and !g.chain.pending and g.attack=="","hurt clears")
	equip(0)
	key(KEY_K)
	frame(101)
	key(KEY_J)
	frame()
	check(g.chain.route=="J","expired heavy")
	key(KEY_K)
	g.gear.books[0].worn[0]=1
	g.recalc()
	check(g.attack=="" and !g.chain.pending and !g.chain.route,"weapon swap clears")
	equip(0)
	key(KEY_J)
	frame(32)
	key(KEY_K)
	key(KEY_U)
	frame(3)
	check(g.attack=="art" and !g.chain.route and !g.chain.pending,"skill wins over queued branch")
	equip(1)
	key(KEY_K)
	frame(10)
	key(KEY_K)
	key(KEY_ESCAPE)
	var before:float=g.swing
	frame(50)
	check(g.swing==before and g.chain.pending=="K","pause keeps input")
	key(KEY_ESCAPE)
	frame(92)
	check(g.chain.route=="KK","resume second heavy")
	equip(3)
	g.test_axis=1
	key(KEY_SPACE)
	frame(29)
	var limit:float=186*1.06*0.81
	check(absf(g.vel.x-limit)<0.1,"ranger air speed")
	print("Ground chain paths: ",9*Moves.ROUTES.size(),". Failures: ",errors)
	quit(errors)
