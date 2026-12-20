extends RefCounted
const Foe=preload("res://game/foe.gd")
const GROUPS=["连续波次","烬斧魔","夜巡弓手","赤角督军","蚀月圣女","熔狱魔君","星轨司钟","噬渊骨螭"]
const LEVEL=["舒缓","标准","险境"]
const GIFTS=["余烬锋芒","深红回响","月影步","寒星护体","狩猎呼吸","战地补给"]
const DESCS=["所有攻击伤害 +18%","每次击杀恢复 4 生命","闪避消耗减少 3 点","受到伤害降低 12%","体力与魔法恢复 +30%","立即恢复 60 生命"]
var active:=false
var training:=false
var trial:=false
var trial_level:=1
var mob_wave:=false
var wave:=1
var kills:=0
var damage_done:=0
var delay:=-1.0
var crowd:=[]
var row:=0
# mode, group, count, level, starting wave, skills
var setup:=[0,0,3,1,1,0]
var original
var perks:=[0,0,0,0,0,0]
var offers:=[]
var choice:=0
var prize:=0
var focus
var throttle:=0.0
var frozen:=false
var commands:=[]
var advance_frame:=false

func leave(g):
	if original!=null:
		g.gear=original
		g.pack.gear=original
		original=null
	frozen=false
	commands.clear()
	advance_frame=false
	active=false
	trial=false
	mob_wave=false
	training=false
	crowd.clear()
	focus=null
	perks.fill(0)
	delay=-1

func lobby(g):
	leave(g)
	g.refuge()
	g.mode="arcade"
	row=0

func change(delta:int):
	if row==0: setup[0]=1-setup[0]
	else:
		var counts:=[2,GROUPS.size(),6,3,40,2]
		var base:=1 if row in [2,4] else 0
		setup[row]=base+posmod(setup[row]-base+delta,counts[row])

func input(g,key,click,mouse)->bool:
	if g.mode=="arcade":
		if key in [KEY_ESCAPE,KEY_H,KEY_T]: g.refuge()
		elif key==KEY_TAB: g.menu()
		elif key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN]:
			row=posmod(row+(-1 if key in [KEY_W,KEY_UP] else 1),6 if !setup[0] else 1)
		elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			change(-1 if key in [KEY_LEFT,KEY_A] else 1)
		elif key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] or click and Rect2(446,555,388,60).has_point(mouse):
			begin(g)
		elif click and mouse.x>334 and mouse.x<946:
			var slot:=floori((mouse.y-199)/54)
			if slot>=0 and slot<(1 if setup[0] else 6):
				row=slot
				change(1 if mouse.x>640 else -1)
		return true
	if g.mode=="gift":
		if key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
			choice=posmod(choice+(-1 if key in [KEY_LEFT,KEY_A] else 1),3)
		if click and Rect2(156,270,968,182).has_point(mouse): key=KEY_1+int((mouse.x-156)/323)
		if key in [KEY_ENTER,KEY_SPACE]: key=KEY_1+choice
		if key>=KEY_1 and key<=KEY_3:
			var gift:int=offers[key-KEY_1]
			perks[gift]+=1
			if gift==5: g.restore(60)
			g.mode="fight"
			next(g)
		elif key==KEY_H: g.refuge()
		elif key==KEY_T: lobby(g)
		elif key==KEY_TAB: g.menu()
		return true
	if (active or g.mode in ["menu","haven"]) and key==KEY_T:
		lobby(g)
		return true
	if !active: return false
	if key==KEY_R or (g.mode in ["lost","win"] and g.end_time>1.04 and (click or key in [KEY_ENTER,KEY_SPACE])):
		if training: retry_practice(g)
		else: begin(g)
		return true
	if training and g.mode=="fight":
		if key==KEY_F and g.attack=="" and g.dash<=0 and g.hurt<=0:
			var list:Array=g.gear.CLASSES[g.hero]
			var w:int=list[(list.find(g.weapon)+1)%list.size()]
			var book=g.gear.books[g.hero]
			for i in book.bag[0].size():
				if book.bag[0][i].kind==w:
					book.worn[0]=i
					g.recalc()
					g.message(g.gear.TYPES[w])
					break
			return true
		if key==KEY_G:
			frozen=!frozen
			advance_frame=false
			return true
		if key==KEY_PERIOD and frozen:
			advance_frame=true
			return true
		if key==KEY_V:
			g.contact.debug=!g.contact.debug
			return true
		if key==KEY_N:
			if trial:
				g.trials.choice=(g.trials.choice+1)%4
				retry_practice(g)
			else: next(g)
			return true
		if frozen and !advance_frame and (click or key in [KEY_E,KEY_U,KEY_I,KEY_O,KEY_P,KEY_J,KEY_K,KEY_L,KEY_W,KEY_SPACE,KEY_SHIFT,KEY_UP] or (key>=KEY_1 and key<=KEY_9)):
			if commands.size()<8: commands.append(KEY_J if click else key)
			return true
	return false

# Keep this practice loadout and collision overlay until leaving practice.
func retry_practice(g):
	frozen=false
	commands.clear()
	advance_frame=false
	g.gear.books[g.hero].potions=[99,99]
	var old:int=wave
	var debug:bool=g.contact.debug
	if trial:
		damage_done=0
		kills=0
		prize=0
	g.start(true)
	g.contact.debug=debug
	wave=old
	spawn(g)

func apply_commands(g):
	if commands.is_empty(): return
	advance_frame=true
	for code in commands:
		var event:=InputEventKey.new()
		event.pressed=true
		event.keycode=code
		g._input(event)
	commands.clear()
	advance_frame=false

func begin(g,single:=false):
	leave(g)
	active=true
	trial=single
	trial_level=g.trials.level
	training=trial or setup[0]==0
	if training:
		# Neither inventory callbacks nor potion use can write the real file.
		original=g.gear
		g.gear=g.Gear.new()
		g.gear.books=original.books.duplicate(true)
		g.pack.gear=g.gear
		var b=g.gear.books[g.hero]
		b.potions=[99,99]
		if (g.trials.boost if trial else setup[5]==1): b.skills=[5,5,5]
	wave=setup[4] if training and !trial else 1
	kills=0
	prize=0
	damage_done=0
	g.start(true)
	spawn(g)

func difficulty()->float:
	return ([0.65,1.0,1.48][trial_level if trial else setup[3]] if training else 1.0)*(1.0+0.19*floori((wave-1)/4.0))

func spawn(g):
	g.impact.labels.clear()
	g.impact.cuts.clear()
	g.impact.hp_trail=g.hp
	crowd.clear()
	focus=null
	delay=-1
	throttle=0.35
	g.rage=false
	g.move=""
	g.marks.clear()
	g.bolts.clear()
	g.ghosts.clear()
	g.get_node("Stage/Crypt").rage=false
	g.get_node("Stage/Crypt").queue_redraw()
	g.chest=true
	g.shrine=true
	g.inv=maxf(0.65,g.inv)
	g.encounter.reset(g)
	var custom:int=4+g.trials.choice if trial else (setup[1] if training else 0)
	var step:=(wave-1)%4
	mob_wave=custom<4 and (custom!=0 or step!=3)
	if !mob_wave:
		var index:int=custom-4 if custom>=4 else ((wave-1)/4)%4
		g.encounter.spawn(g,index,difficulty())
		if index==0: g.turn=(wave/4)%g.ATTACKS.size()
		if trial and g.trials.phase_two:
			g.bhp=g.boss_cap/2
			g.lag_hp=g.bhp
	else:
		g.arena.reset(-1)
		g.transition("pack",1.0)
		var types:Array=[[0,0],[0,1,0],[2,0,1]][step].duplicate() if !custom else []
		if custom:
			for i in setup[2]: types.append(custom-1)
		elif wave>4:
			for i in mini(wave/4,2): types.append(i)
		var slots:=[34,108,192,278,362,448,532,606]
		slots=slots.filter(func(x):return absf(x-g.p.x)>78)
		slots.sort_custom(func(x,y):return absf(x-g.p.x)<absf(y-g.p.x))
		for i in types.size():
			var pick:=slots.size()-1 if types[i]==1 else mini(1,slots.size()-1)
			crowd.append(Foe.new(types[i],slots.pop_at(pick),difficulty(),i*0.105))
		acquire(g)
	if trial: g.message(g.Encounter.PLACES[g.encounter.id]+"  ·  "+g.Encounter.TYPE[g.encounter.id])
	else: g.message("第 %d 波  ·  "%wave+("肃清魔群" if mob_wave else g.Encounter.NAMES[g.encounter.id]))

func acquire(g,committed:=false):
	var best:=INF
	for e in crowd:
		if !e.hp: continue
		var d:float=absf(e.pos.x-g.p.x)
		if (e.pos.x-g.p.x)*g.face<0: d+=1000 if committed or g.attack!="" else 28
		if d<best: best=d; focus=e
	if focus!=null:
		g.boss=focus.pos+Vector2(0,40-focus.body().size.y*0.5)

func living()->Array:
	return crowd.filter(func(e):return e.hp>0)

func tick(g,dt):
	throttle=maxf(0,throttle-dt)
	var busy:=0
	for e in crowd:
		if e.act in [Foe.Act.WINDUP,Foe.Act.STRIKE]: busy+=1
	for e in crowd:
		var old=e.act
		e.tick(g,dt,throttle<=0 and busy<2)
		if g.mode!="fight": return
		if old==Foe.Act.WALK and e.act==Foe.Act.WINDUP: throttle=0.42
		if e.act!=Foe.Act.WALK or e.leaping or e.drop_timer>0: continue
		for other in crowd:
			if e==other or !other.hp: continue
			var gap:float=e.pos.x-other.pos.x
			if absf(gap)<30 and absf(e.pos.y-other.pos.y)<28:
				e.pos.x=clampf(e.pos.x+signf(gap)*minf(30-absf(gap),dt*58),17,623)
	crowd=crowd.filter(func(e):return e.hp>0 or e.left>0)
	if living().is_empty(): cleared(g)

func cleared(g):
	if delay>=0: return
	delay=1.05
	g.bolts.clear()
	g.inv=1.2
	g.chain.pending=""
	g.attack_buf=0
	g.heavy_buf=0
	g.skill_buf=0
	g.contact.buffer_left=0
	if !mob_wave:g.echo.seal(g)
	if !training and !mob_wave:
		var b=g.gear.books[g.hero]
		b.gold+=80
		b.shards+=1
		g.collect_boss_reward()
		prize+=1
		offers=range(GIFTS.size())
		offers.shuffle()
		offers.resize(3)
		choice=0
		g.mode="gift"
	else:
		g.message("第 %d 波  ·  肃清"%wave)

func next(g):
	g.guard.reset()
	frozen=false
	commands.clear()
	advance_frame=false
	wave+=1
	g.chain.interrupt(g)
	g.contact.cancel()
	g.attack=""
	g.air.active=false
	g.skill_buf=0
	g.hurt=0
	g.freeze=0
	if training:
		g.hp=g.max_hp
		g.energy=g.capacity
		g.art_cd=[0.0,0.0]
		g.skill_cd=0
		g.special_cd=0
		g.dash_cd=0
	elif wave%4==1: g.restore(28)
	spawn(g)
