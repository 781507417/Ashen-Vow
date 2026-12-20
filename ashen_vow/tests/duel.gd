extends SceneTree
const Cels=preload("res://game/cels.gd")
var g
var errors:=0
func _initialize():
	run.call_deferred()

func check(ok,msg):
	if !ok:
		push_error(msg)
		errors+=1

func steps(n):
	for i in n: g.step(1.0/60)

func equip(w,x):
	g.hero=w/3
	g.gear.books[g.hero].worn[0]=w%3
	g.start()
	g.p.x=x
	g.stats.physical=0
	g.stats.evade=0
	g.transition("wait",4.0)

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	g.sound.muted=true
	for w in 6:
		for index in g.Weapons.TEMPO[w].size():
			var drawn={}
			for i in 16: drawn[Cels.locate(w,80+16*index+i)]=true
			check(drawn.size()>=8,"combo cels "+str([w,index,drawn.size()]))
		var counts=[]
		for clip in [[16,32],[32,52],[80,96],[168,192],[192,216],[256,280],[0,Cels.FRAME_COUNT]]:
			var seen={}
			for i in range(clip[0],clip[1]):
				var key=Cels.locate(w,i)
				seen[key]=true
				check(Cels.anchor(w,i).length()<87,"tip "+str([w,i]))
			counts.append(seen.size())
		print(w," distinct run/jump+land/J1/U/P/K/all ",counts)
		check(counts[0]>=6 and counts[1]>=9 and counts[2]>=7 and counts[3]>=9 and counts[4]>=9 and counts[5]>=10,"independent cels "+str(w))
	equip(0,406)
	g.clash.choose(g,"冲")
	g.energy=50
	g.guard.press(KEY_L)
	steps(9)
	g.damage(26)
	check(g.attack=="counter" and g.phase!="open" and g.clash.poise==4 and g.hp==g.max_hp and g.energy==68,"perfect guard")
	steps(39)
	check(g.bhp<g.MAX_BOSS,"riposte")
	steps(65)
	check(g.phase!="open","break recovery")
	equip(0,406)
	g.auxiliary()
	steps(18)
	g.damage(26)
	check(g.hp<g.max_hp and g.phase!="open","ward alone is not a parry")
	equip(1,308)
	g.Arts.begin(g,0)
	steps(28)
	check(g.hits==0,"heavy windup")
	steps(90)
	check(g.hits>0,"distant fissure")
	equip(2,350)
	g.Arts.begin(g,0)
	steps(61)
	check(g.hits==3,"triple thrust")
	equip(3,203)
	g.Arts.begin(g,0)
	g.boss.x=208
	steps(85)
	check(g.hits==0,"fixed rain can miss")
	equip(3,242)
	g.auxiliary()
	g.shots(Vector2(100,100),Vector2(100,0),9,false,false)
	steps(12)
	check(g.bolts[0].p.x<109 and g.timer>3.92,"hunter time")
	g.begin_attack(true)
	steps(14)
	check(absf(g.p.x-(242-172*0.70*14/60))<0.1,"retreat travel per tick")
	for move in ["柱","光"]:
		equip(4,267)
		g.move=g.clash.choose(g,move)
		g.origin=g.boss
		g.transition("charge",1.26)
		g.Arts.begin(g,0)
		steps(59)
		check(g.hits==1 and g.phase=="charge" and (g.clash.poise<4 if move=="光" else g.clash.poise>=4),"silence poise "+move)
	equip(5,404)
	g.Arts.begin(g,0)
	steps(50)
	check(g.hits==2 and g.p.x>g.boss.x and g.face==-1,"cross and turn")
	print("Duel errors: ",errors)
	quit(errors)
