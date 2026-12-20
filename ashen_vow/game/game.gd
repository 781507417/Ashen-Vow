extends Node2D

const AirCombat=preload("res://game/air_combat.gd")
var air:=AirCombat.new()
const Impact=preload("res://game/impact.gd")
var impact:=Impact.new()
const PRESENTATION="user://combat_display.cfg"
var numbers_mode:=0
var motion_mode:=0
func display_option(index:int):
	if index==0: numbers_mode=(numbers_mode+1)%3
	else: motion_mode=(motion_mode+1)%3
	sound.play("select")
	if testing or DisplayServer.get_name()=="headless": return
	var prefs:=ConfigFile.new()
	prefs.set_value("display","numbers",numbers_mode)
	prefs.set_value("display","motion",motion_mode)
	if prefs.save(PRESENTATION)!=OK: message("显示选项未保存")

# VFX must never advance the combat rolls for evasion or critical hits.
var particles:=RandomNumberGenerator.new()
const Guard=preload("res://game/guard.gd")
var guard:=Guard.new()
const Contact=preload("res://game/contact.gd")
const Encounter=preload("res://game/bosses/encounter.gd")
var encounter:=Encounter.new()
const Clash=preload("res://game/bosses/clash.gd")
const EchoArt=preload("res://game/bosses/echo_art.gd")
var clash:=Clash.new()
var echo:=EchoArt.new()
var rupture=preload("res://game/rupture.gd").new()
const Trials=preload("res://game/bosses/trials.gd")
var trials:=Trials.new()
const Arcade=preload("res://game/arcade.gd")
var arcade:=Arcade.new()
var contact:=Contact.new()
var boss_cap:=2100
var drain_budget:=6.0
var recovery_lock:=0.0
const QuickItems=preload("res://game/quick_items.gd")
var quick:=QuickItems.new()
var heavy_buf:=0.0
const Arts=preload("res://game/arts.gd")
var cast_origin:=Vector2.ZERO
var cast_at:=Vector2.ZERO
var art_cd: Array=[0.0,0.0]
var landing:=0.0
var gait:=0.0
var ward_time:=0.0
const Weapons = preload("res://game/weapons.gd")
const STATIONS := [83,235,427,574]
const SERVICES := ["商人","铁匠","技能祭坛","月蚀圣堂"]
var weapon := 0
var strikes := 0
var potion_cd := 0.0
@onready var pack=$Interface/Backpack
const Sound = preload("res://game/sound.gd")
const FLOOR_Y := 285.0
const MAX_BOSS := 2100
const GOLD := Color("ffcd76")
const MINT := Color("81ffde")
const PINK := Color("ff487e")
const NAMES := ["灰烬骑士","逐风游侠","星辉法师","蚀月圣女"]
const SKILLS := ["焰心突斩","退步连射","群星坠落","陨星散射"]
const START := Rect2(43,580,273,58)
const RUN := Rect2(347,580,282,58)
const Arena=preload("res://game/bosses/arena.gd")
var arena:=Arena.new()
var oaths=preload("res://game/bosses/oaths.gd").new()
const ATTACKS := ["弹","柱","冲","光","柱","弹","光","冲"]
const LABELS := {"弹":"陨星散射","柱":"狱火之柱","光":"蚀月横扫","冲":"残影突袭","变":"血月降临"}
const EXTRA := ["誓约壁垒","迅风猎手","星灵环绕","血羽环绕"]
const COST := [32,30,38,34]
const SECOND_COST := [24,24,30,26]
const BLUE := Color("85cfff")
const ACCENTS := [GOLD,MINT,BLUE,PINK]
const Gear = preload("res://game/gear.gd")
var gear := Gear.new()
var panel := false
var stats := {}
var hunt:=false
var drops:=[]
var relic_cd:={}
var precision_ready:=0.0
var dodge_check:=false
var energy := 0.0
var capacity := 100
var recovery_wait := 0.0
var healing := 0.0
var special_cd := 0.0
var heal_cd := 0.0
var blink_cd := 0.0
var buff := 0.0
var haste_buff := 0.0
var orbs := 0
var crouch := false
var chest := false
var shrine := false
var loot := ""
var note := ""
var note_time := 0.0
var sound := Sound.new()
var mode := "menu"
var hero := 0
var clock := 0.0
var elapsed := 0.0
var end_time := 0.0
var shake := 0.0
var freeze := 0.0
var flash := 0.0
var damage_flash := 0.0
var p := Vector2(103,285)
var vel := Vector2.ZERO
var face := 1
var hp := 120
var max_hp := 120
var jumps := 2
var jumps_used := 0
var grounded := true
var jump_buf := 0.0
var dash_buf := 0.0
var skill_buf := 0.0
var attack_buf := 0.0
var dash := 0.0
var dash_cd := 0.0
var skill_cd := 0.0
var inv := 0.0
var hurt := 0.0
var attack := ""
var swing := 0.0
var duration := 0.0
var combo := 0
const GroundChain=preload("res://game/chain.gd")
var chain:=GroundChain.new()
var fired := 0
var hits := 0
var streak := 0.0
var best := 0
var boss := Vector2(461,267)
var bface := -1
var bhp := MAX_BOSS
var lag_hp := float(MAX_BOSS)
var bhurt := 0.0
var rage := false
var move := ""
var phase := "wait"
var timer := 0.0
var span := 1.0
var turn := 0
var target := Vector2.ZERO
var origin := Vector2.ZERO
var marks := []
var bolts := []
var fx := []
var ghosts := []
var testing := false
var test_axis := 0
var test_fire := false
var test_down := false
var hover := false

func _ready():
	if !testing:oaths.load_times()
	if testing: sound.muted=true
	elif DisplayServer.get_name()!="headless":
		var prefs:=ConfigFile.new()
		if prefs.load(PRESENTATION)==OK:
			numbers_mode=clampi(int(prefs.get_value("display","numbers",0)),0,2)
			motion_mode=clampi(int(prefs.get_value("display","motion",0)),0,2)
	add_child(sound)
	gear.setup(!testing and DisplayServer.get_name()!="headless")
	recalc(true)
	$Stage/Crypt.menu = true
	$Stage/Crypt.queue_redraw()

func _input(event):
	if event is InputEventKey and !event.pressed and event.keycode in [KEY_L,KEY_SHIFT]:
		guard.held.erase(event.keycode)
	if event is InputEventKey and event.echo:
		return
	var key = event.keycode if event is InputEventKey and event.pressed else 0
	var click = event is InputEventMouseButton and event.pressed and event.button_index==1
	var mouse := get_global_mouse_position()
	if key==KEY_F11:
		var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if key==KEY_M:
		sound.toggle()
	if pack.page!="":
		pack.handle(key,click,mouse)
		return
	if mode=="pause":
		for i in 2:
			if key==[KEY_F6,KEY_F7][i] or (click and $Interface.option_box(i).has_point(mouse)):
				display_option(i)
				return
	if trials.input(self,key,click,mouse): return
	if arcade.input(self,key,click,mouse): return
	if key==KEY_B and !panel:
		pack.open("bag")
		return
	if mode=="menu":
		hover = START.has_point(mouse)
		var old := hero
		if key in [KEY_A,KEY_LEFT]: hero=posmod(hero-1,4)
		if key in [KEY_D,KEY_RIGHT]: hero=(hero+1)%4
		if key in [KEY_1,KEY_2,KEY_3,KEY_4]: hero=key-KEY_1
		if click or event is InputEventMouseMotion:
			for i in 4:
				if Rect2(38+i*304,181,292,384).has_point(mouse):
					hero=i
					if click: refuge()
		if hero!=old:
			gear.focus_slot(hero,gear.slot)
			recalc(true)
			sound.play("select")
		if click and Rect2(39,647,310,56).has_point(mouse): open_panel()
		if click and Rect2(653,581,278,58).has_point(mouse): arcade.lobby(self)
		if key==KEY_SPACE or (click and RUN.has_point(mouse)): trials.show(self,true)
		elif key in [KEY_ENTER,KEY_KP_ENTER] or (click and hover): refuge()
		return
	if key==KEY_TAB:
		menu()
		return
	if mode=="haven":
		if key==KEY_ESCAPE: menu()
		if key==KEY_ENTER: start()
		if key==KEY_E: visit(station())
		if click:
			for i in 4:
				if Rect2(STATIONS[i]*2-86,218,172,348).has_point(mouse):
					visit(i)
					return
			if Rect2(965,618,298,62).has_point(mouse): start()
			if Rect2(367,618,300,62).has_point(mouse): arcade.lobby(self)
			if Rect2(34,618,300,62).has_point(mouse): open_panel()
		if key in [KEY_W,KEY_SPACE,KEY_UP]: jump_buf=0.14
		if key in [KEY_L,KEY_SHIFT]: dash_buf=0.14
		return
	if key==KEY_H:
		refuge()
		return
	if key==KEY_R:
		retry()
		return
	if mode in ["win","lost"]:
		if end_time>1.04 and (key in [KEY_ENTER,KEY_SPACE] or click): retry()
		return
	if key==KEY_ESCAPE:
		mode="fight" if mode=="pause" else "pause"
		sound.play("select")
		return
	if mode=="pause":
		if key==KEY_ENTER or click: mode="fight"
		return
	if arcade.active and arcade.delay>=0: return
	if key>=KEY_1 and key<=KEY_9: quick.activate(self,key-KEY_1)
	if key==KEY_E and !arena.use(self): interact()
	if key==KEY_U: request_art(0)
	if key==KEY_I: auxiliary()
	if key==KEY_P: request_art(1)
	if key==KEY_K: chain.input(self,"K")
	if key in [KEY_W,KEY_UP,KEY_SPACE]: jump_buf=0.14
	if key in [KEY_L,KEY_SHIFT]:
		if hero==0:
			guard.press(key)
			guard.step(self,0.0)
		else:
			dash_buf=0.14
			try_dash(movement_axis())
	if key==KEY_O or (event is InputEventMouseButton and event.button_index==2 and event.pressed): skill_buf=0.22
	if key==KEY_J or click: chain.input(self,"J")

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and mode=="fight" and !testing:
		guard.reset()
		mode="pause"

func menu():
	oaths.reset()
	hunt=false
	arcade.leave(self)
	encounter.reset(self)
	mode="menu"
	$Stage/Refuge.visible=false
	recalc(true)
	shake=0
	$Stage.position=Vector2.ZERO
	$Stage/Crypt.menu=true
	$Stage/Crypt.rage=false
	$Stage/Crypt.queue_redraw()
	sound.play("select")

func challenge(id:int,mask:=0):
	start()
	hunt=true
	oaths.begin(mask)
	encounter.spawn(self,id,1.0)
	chest=true
	shrine=true
	message(Encounter.PLACES[id]+"  ·  "+("正式挑战" if !mask else oaths.label()))

func retry():
	if hunt: challenge(encounter.id,oaths.mask)
	else: start()

func start(in_arcade:=false):
	oaths.reset()
	hunt=false
	drops.clear()
	relic_cd.clear()
	precision_ready=0
	dodge_check=false
	if !in_arcade: arcade.leave(self)
	encounter.reset(self)
	contact=Contact.new()
	impact=Impact.new()
	$Stage.position=Vector2.ZERO
	boss_cap=MAX_BOSS
	streak=0
	swing=0
	strikes=0
	fired=0
	end_time=0
	air=AirCombat.new()
	guard=Guard.new()
	drain_budget=6.0
	recovery_lock=0
	chain=GroundChain.new()
	jumps_used=0
	quick=QuickItems.new()
	heavy_buf=0
	mode="fight"
	$Stage/Refuge.visible=false
	potion_cd=0
	art_cd=[0.0,0.0]
	landing=0
	ward_time=0
	$Stage/Crypt.menu=false
	$Stage/Crypt.rage=false
	$Stage/Crypt.queue_redraw()
	elapsed=0
	p=Vector2(103,285)
	vel=Vector2.ZERO
	grounded=true
	face=1
	panel=false
	recalc(true)
	recovery_wait=0
	healing=0
	special_cd=0
	heal_cd=0
	blink_cd=0
	buff=0
	haste_buff=0
	orbs=0
	crouch=false
	chest=false
	shrine=false
	loot=""
	note_time=0
	bhp=MAX_BOSS
	lag_hp=bhp
	boss=Vector2(461,267)
	bface=-1
	rage=false
	turn=0
	move=""
	attack=""
	combo=0
	hits=0
	best=0
	attack_buf=0
	jump_buf=0
	dash_buf=0
	skill_buf=0
	dash=0
	dash_cd=0
	skill_cd=0
	inv=0
	hurt=0
	bhurt=0
	shake=0
	freeze=0
	damage_flash=0
	flash=0.16
	bolts.clear()
	marks.clear()
	fx.clear()
	ghosts.clear()
	transition("wait",1.7)
	sound.play("start")
	pack.page=""

func _physics_process(dt):
	if testing: return
	step(dt)
	$Stage/Actors.queue_redraw()
	$Interface.queue_redraw()

func step(dt):
	if panel or pack.page!="" or mode in ["pause","arcade","gift"]: return
	if arcade.frozen and mode=="fight":
		if !arcade.advance_frame: return
		arcade.advance_frame=false
	if mode=="fight": arcade.apply_commands(self)
	if freeze<=0 or mode=="menu": clock+=dt
	if mode in ["menu","trials"]: return
	if bhp<=0 and encounter.actor!=null: encounter.death+=dt
	impact.tick(self,dt)
	rupture.tick(dt*.35 if freeze>0 else dt)
	flash=maxf(0,flash-dt*1.7)
	damage_flash=maxf(0,damage_flash-dt*1.2)
	if freeze>0:
		freeze-=dt
		return
	for f in fx:
		f.life-=dt
		f.p+=f.v*dt
		if f.type=="spark": f.v.y+=195*dt
	fx=fx.filter(func(f): return f.life>0)
	for ghost in ghosts: ghost.life-=dt
	ghosts=ghosts.filter(func(g): return g.life>0)
	lag_hp=move_toward(lag_hp,bhp,dt*180)
	if mode=="haven":
		energy=capacity
		player_step(dt)
		return
	if mode!="fight":
		end_time+=dt
		if !grounded:
			vel.y+=AirCombat.GRAVITY*dt
			p.y=minf(FLOOR_Y,p.y+vel.y*dt)
			grounded=p.y==FLOOR_Y
		if mode=="win" and end_time<0.85:
			burst(boss+Vector2(particles.randf_range(-28,28),-end_time*90),GOLD,3)
		return
	if arcade.active and arcade.delay>=0:
		if arcade.mob_wave: arcade.tick(self,dt)
		# Allow recovery and landing to finish naturally between waves.
		if attack!="" or !grounded or dash>0 or hurt>0:
			player_step(dt)
		contact.traces.clear()
		contact.zones.clear()
		contact.hazards.clear()
		contact.refresh(self)
		arcade.delay-=dt
		if arcade.delay<=0: arcade.next(self)
		return
	if arcade.mob_wave: arcade.acquire(self)
	elapsed+=dt
	resource_tick(dt)
	bhurt=maxf(0,bhurt-dt)
	# A slow, uninterrupted greatsword string can leave more than 1.7 s
	# between strikes. Count committed swing time, but keep idle grace real.
	streak-=dt*(Weapons.ATTACK_RATE if chain.running() else 1.0)
	if streak<=0: hits=0
	contact.zones.clear()
	contact.hazards.clear()
	if !arcade.mob_wave:
		encounter.advance(self,dt)
		clash.tick(dt)
		arena.tick(self,dt)
		if mode!="fight":return
		oaths.tick(self,dt)
		if mode!="fight":return
	player_step(dt)
	if mode=="fight": contact.update(self,dt)
	if mode=="fight" and !arcade.mob_wave and arcade.delay<0: echo.tick(self,dt)
	if mode=="fight" and arcade.delay<0:
		if arcade.mob_wave: arcade.tick(self,dt*enemy_rate())
		elif clash.stagger<=0: boss_step(dt*enemy_rate())
	if mode=="fight" and arcade.delay<0: projectiles(dt)

func enemy_rate():
	return 0.36 if (hero==1 and ward_time>0) or echo.source==2 or arena.slowed() else 1.0

func forward_aim(source:Vector2,dest:Vector2)->Vector2:
	var gap:=dest-source
	if gap.x*face<0: return Vector2(face,0)
	var slope:=clampf(gap.y/maxf(gap.x*face,5),-1.15,1.25)
	return Vector2(face,slope).normalized()

func can_evade()->bool:
	return !guard.active and dash<=0 and hurt<=0 and hp>0 and (grounded or !air.dodged)

# Cancel only the unfinished portion of an attack. Committed projectiles
# keep their own lifetime and the original skill cost is never refunded.
func cancel_for_defense():
	chain.interrupt(self)
	attack=""
	ward_time=0
	skill_buf=0
	jump_buf=0
	air.active=false
	air.pending_time=0
	air.turn=0
	air.follow=0
	air.committed_turn=false
	crouch=false

func try_dash(axis:int)->bool:
	if dash_buf<=0 or (hero==0 and mode!="haven") or dash_cd>0 or !can_evade(): return false
	if !spend(dash_price()): return false
	dash_buf=0
	dodge_check=inv<=0 or attack!=""
	cancel_for_defense()
	dash=.19
	dash_cd=.50
	air.dodged=!grounded
	inv=maxf(inv,.155)
	if stats.wind: haste_buff=2.0
	if axis!=0: face=axis
	vel=Vector2.ZERO
	sound.play("dash")
	return true

func can_link()->bool:
	return !guard.active and air.ready(self) and contact.allows_link(self)

func movement_axis()->int:
	return test_axis if testing else int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))

func commit_facing():
	var axis:=movement_axis()
	if axis: face=axis
	if arcade.mob_wave: arcade.acquire(self,true)

func approach_step(stop:float,max_step:float)->float:
	if encounter.actor!=null and !enemy_body(null).has_area(): return max_step
	return clampf((boss.x-p.x)*face-stop,0,max_step)

func room_ahead(stop:float)->float:
	var room:=600.0
	for enemy in targets():
		var gap:float=((boss.x if enemy==null else enemy.pos.x)-p.x)*face
		if gap>=0: room=minf(room,maxf(0,gap-stop))
	return room

func request_art(id:int):
	if dash>0 and art_cd[id]<=0:
		contact.art_buffer=id
		contact.buffer_left=dash+.09
		return
	# Do not spend resources until the action actually starts.
	if grounded and attack!="" and (!can_link() or freeze>0) and hurt<=0 and art_cd[id]<=0:
		contact.art_buffer=id
		contact.buffer_left=0.16
		return
	if !grounded and !air.used and attack=="" and hurt<=0 and dash<=0 and (movement_axis()==-face or air.turn>0 or air.follow>0):
		air.pending_art=id
		air.pending_time=0.18
		return
	Arts.begin(self,id)

func player_step(dt):
	var axis:=movement_axis()
	air.pending_time=maxf(0,air.pending_time-dt)
	var hold := test_fire if testing else Input.is_key_pressed(KEY_J) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var down := test_down if testing else Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	if mode=="haven" or arcade.delay>=0: hold=false
	landing=maxf(0,landing-dt)
	ward_time=maxf(0,ward_time-dt)
	for i in 2: art_cd[i]=maxf(0,art_cd[i]-dt)
	dash_cd=maxf(0,dash_cd-dt)
	skill_cd=maxf(0,skill_cd-dt)
	inv=maxf(0,inv-dt)
	hurt=maxf(0,hurt-dt)
	chain.advance(self,dt)
	if hero==0 and mode=="fight": guard.step(self,dt)
	if contact.buffer_left>0:
		contact.buffer_left-=dt
		if can_link() and hurt<=0 and dash<=0:
			var id:=contact.art_buffer
			contact.buffer_left=0
			Arts.begin(self,id)
	air.steer(self,axis,dt)
	if air.committed_turn: axis=0
	if guard.active:
		vel.x=0
	elif dash<=0 and hurt<=0:
		if !try_dash(axis) and jump_buf>0 and jumps>0 and (attack=="" or can_link()) and air.recovery<=0:
			jump_buf=0
			if chain.running() or chain.route!="": chain.interrupt(self)
			attack=""
			combo=0
			landing=0
			air.used=false
			air.active=false
			if down and grounded and p.y<FLOOR_Y:
				p.y+=3
				vel.y=50
				jumps=1+stats.triple
				jumps_used=1
			else:
				vel.y=AirCombat.jump_velocity(grounded,stats.jump)
				jumps-=1
				jumps_used+=1
				burst(p,ACCENTS[hero],8)
				sound.play("jump")
			grounded=false
		crouch=grounded and down and dash<=0 and attack in ["","normal"] and chain.variant<0
		if dash<=0:
			if air.pending_time>0 and can_link():
				air.pending_time=0
				Arts.begin(self,air.pending_art)
			elif skill_buf>0 and skill_cd<=0 and can_link() and spend(COST[hero]):
				begin_attack(true)
			elif heavy_buf>0 and !(hero==0 and ward_time>0.19) and attack=="" and air.can_swing(self,true):
				if grounded: chain.start(self,"K")
				else: air.begin(self,true)
			elif attack=="" and !(hero==0 and ward_time>0.19) and (hold and grounded and !chain.route.contains("K") or attack_buf>0) and air.can_swing(self,false):
				if grounded: begin_attack(false)
				else: air.begin(self,false)
	if dash>0:
		ghosts.append({p=p,life=0.15,f=face,who=hero})
		p.x+=face*minf(dt,dash)*480
		dash-=dt
	elif hurt<=0 and !guard.active:
		var speed: float=[167,186,158,174][hero]*(1.0+stats.move*0.01+(0.35 if haste_buff>0 else 0.0))
		if crouch: speed*=0.32
		if attack!="":
			if grounded: vel.x=0
			else: vel.x=move_toward(vel.x,0,dt*AirCombat.DRAG*0.32)
			var rate:=Weapons.ATTACK_RATE
			if attack=="normal" and !air.active:
				rate*=minf(1.30,1.0+stats.haste*0.01+(0.30 if hero==1 and buff>0 else 0.0))
			var old:=swing
			swing+=dt*rate
			if chain.running(): chain.travel(self,old/duration,swing/duration)
			attack_step(dt*Weapons.ATTACK_TRAVEL)
			if !grounded: p.x+=vel.x*dt*Weapons.ATTACK_TRAVEL
		else:
			var drive:=1.0 if grounded else AirCombat.DRIVE
			var accel:=1540.0
			if !grounded:
				accel=AirCombat.ACCEL if axis else AirCombat.DRAG
				if axis*vel.x<0: accel=AirCombat.REVERSE
			vel.x=move_toward(vel.x,axis*speed*drive,dt*accel)
			if !grounded and axis==-face and vel.x*axis>0 and air.recovery<=0:
				face=axis
				air.follow=AirCombat.PIVOT_TIME
				air.turn=0
			p.x+=vel.x*dt
	else:
		p.x+=vel.x*dt
	gait+=absf(vel.x)*dt*0.211
	p.x=clampf(p.x,17,623)
	var prev := p.y
	if dash<=0:
		vel.y+=AirCombat.GRAVITY*dt
		p.y+=vel.y*dt
	if p.y<46:
		p.y=46
		vel.y=maxf(vel.y,0)
	var floor_y:=arena.floor_below(self,p.x,prev,true) if vel.y>=0 else FLOOR_Y
	var touched:=!grounded and p.y>=floor_y
	grounded=p.y>=floor_y
	if grounded:
		if touched and vel.y>65:
			landing=0.19
			if vel.y>215: burst(p,Color("b69688"),6)
		if touched: air.landed(self)
		p.y=floor_y
		vel.y=0
		jumps=2+stats.triple
		jumps_used=0
	elif jumps_used==0:
		jumps_used=1
		jumps=1+stats.triple
	if !grounded or dash>0 or hurt>0: crouch=false
	heavy_buf-=dt
	attack_buf-=dt
	jump_buf-=dt
	dash_buf-=dt
	skill_buf-=dt

func begin_attack(special):
	if !special:
		chain.start(self,"J")
		return
	chain.interrupt(self)
	if grounded: commit_facing()
	else: air.used=true
	attack="skill"
	swing=0
	fired=0
	strikes=0
	attack_buf=0
	skill_buf=0
	skill_cd=skill_delay()
	crouch=false
	duration=Weapons.SKILL_LENGTH[hero]
	burst(p-Vector2(0,18),MINT if hero else GOLD,14)
	sound.play("class_"+str(hero))

func attack_step(travel_dt:float):
	var release: float=Weapons.SKILL_START[hero]+fired*Weapons.SKILL_GAP[hero]
	if air.active:
		air.tick(self)
	elif attack in ["normal","heavy"]:
		chain.tick(self)
		return
	elif attack=="counter":
		Arts.Duel.counter(self,travel_dt)
	elif attack in ["art","ultimate"]:
		Arts.tick(self,travel_dt)
	elif hero==3:
		if fired<5 and swing>=release:
			var source:=p+Vector2(17*face,-28)
			shots(source,forward_aim(source,boss-Vector2(0,42)).rotated((fired-2)*0.079)*487,20,true,true)
			fired+=1
			sound.stroke(weapon)
	elif hero==2:
		if fired<5 and swing>=release:
			var source := Vector2(clampf(boss.x+(fired-2)*47,10,630),15)
			shots(source,source.direction_to(boss-Vector2(0,43))*510,23,true,true)
			fired+=1
			sound.stroke(weapon)
	elif hero==1:
		if swing<0.29: p.x-=face*travel_dt*172
		if swing>=release and fired<6:
			var pos := p+Weapons.anchor(weapon,144+roundi(swing/duration*23))*Vector2(face,1)
			var aim := forward_aim(pos,boss-Vector2(0,40))
			shots(pos,aim.rotated((fired%2*2-1)*0.065)*(650 if weapon==4 else 491),13,true,fired==5,[-7,-10,-11][weapon-3])
			sound.stroke(weapon)
			fired+=1
	else:
		if swing>=0.13 and swing<0.41:
			if swing<0.13+0.135*Weapons.ATTACK_RATE and !(phase=="active" and move in ["光","柱"]): inv=maxf(inv,0.025)
			ghosts.append({p=p,life=0.14,f=face,who=hero})
			p.x+=face*travel_dt*405
		if swing>=release and fired==0:
			fired=1
			sound.stroke(weapon,true)
			shots(p-Vector2(0,27),Vector2(face*410,0),32,true,true)
		if fired==1 and swing<duration*0.78:
			area(Rect2(p.x-(92 if face<0 else 26),p.y-74,118,78),ranked(64,1),true,true)
	if swing>=duration:
		attack=""
		air.active=false

func ranked(value,id):
	return roundi(value*(1+0.12*gear.books[hero].skills[id]))

func shots(pos,v,dmg,friendly,strong,kind=-1):
	if friendly and kind!=-2: dmg=ranked(dmg,0 if kind>=0 else 1)
	bolts.append({p=pos,v=v,dmg=dmg,friend=friendly,strong=strong,age=0.0,kind=kind,origin_weapon=weapon,skill=attack in ["skill","art","ultimate","counter"] and kind!=-2})

func targets()->Array:
	if arcade.mob_wave: return arcade.living()
	if encounter.actor!=null and !enemy_body(null).has_area(): return []
	return [null]

func enemy_body(enemy)->Rect2:
	if enemy!=null: return enemy.body()
	var body:Rect2=encounter.actor.body(self) if encounter.actor!=null else contact.boss_body(self)
	body.position+=clash.displacement(self)
	return body

func area(zone:Rect2,dmg:int,strong:bool,once:=false,lift:=false):
	contact.zones.append(zone)
	for enemy in targets():
		if once and contact.field_hits.has(enemy): continue
		var r:=enemy_body(enemy)
		if !zone.intersects(r): continue
		if once: contact.field_hits[enemy]=true
		strike(enemy,dmg,zone.intersection(r).get_center(),strong,false,lift)

func projectiles(dt):
	for b in bolts:
		if b.get("dispelled",false):
			b.age=9
			continue
		var travel: float=dt if b.friend else dt*enemy_rate()
		if !b.friend and arena.reflects(self,b):travel=dt
		b.age+=travel
		if b.has("gravity"): b.v.y+=b.gravity*travel
		elif b.kind==7 and (boss.x-b.p.x)*b.v.x>0:
			var aim: Vector2=b.p.direction_to(boss-Vector2(0,41))
			b.v=b.v.lerp(aim*345,dt*6)
		var prev:Vector2=b.p
		# The arrow already spans a short segment on its release cel. Test
		# that shaft too, so the tip cannot spawn beyond a close target.
		if b.age==travel and (b.kind in [3,4,-6,-7,-10,-21]):
			prev-=b.v.normalized()*21
		b.p+=b.v*travel
		if b.friend:
			var nearest:=INF
			var victim=null
			var pt:=Vector2.ZERO
			for enemy in targets():
				var r:=enemy_body(enemy).grow(8 if b.strong else 5)
				var point=Contact.sweep(r,prev,b.p)
				if point==null: continue
				var gap:=prev.distance_squared_to(point)
				if gap<nearest:
					nearest=gap
					victim=enemy
					pt=point
			if nearest<INF:
				if b.kind==4 and b.strong: burst(pt,GOLD,12)
				if b.kind==-6 and phase=="charge" and move!="光":
					if arcade.mob_wave:Arts.Duel.broken(self,0.83)
					else:
						clash.strain(self,4)
						message("破咏  ·  削韧 +4")
				strike(victim,b.dmg,pt,b.strong,false,false,b.origin_weapon,b.get("skill",false))
				b.age=9
		else:
			var r:=contact.body(self).grow(9 if b.strong else 6)
			if Contact.sweep(r,prev,b.p)!=null:
				damage(b.dmg,b.get("owner"),-int(signf(b.v.x)),"bypass" if b.kind==-22 else "normal")
				b.age=9
		if mode!="fight" or arcade.delay>=0: return
	bolts=bolts.filter(func(b):return b.age<4 and Rect2(-30,-45,700,360).has_point(b.p))

func hit_boss(dmg,pos,strong,reflected=false):
	strike(arcade.focus if arcade.mob_wave else null,dmg,pos,strong,reflected)

func strike(enemy,dmg,pos,strong,reflected=false,lift=false,projectile_weapon:=-1,from_skill:=false):
	if phase=="shift" or mode!="fight" or arcade.delay>=0: return
	if enemy!=null and enemy.hp<=0: return
	var life:int=bhp if enemy==null else enemy.hp
	if phase=="open": dmg=roundi(dmg*1.20)
	var critical := false
	if !reflected:
		if quick.edge>0: dmg=roundi(dmg*1.15)
		critical=randf()*100<(stats.magic if hero>=2 else stats.physical)
		var base:float=[24,18,26,23][hero]
		var power:=float(stats.attack)-base
		var factor:float=(base+minf(power,4)+maxf(0,power-4)*0.66)/base*(1+stats.damage*0.01)
		if enemy==null and factor>1.38:
			factor=1.38+0.65*(1-exp(-(factor-1.38)/0.65))
		if enemy==null and strong and phase=="charge" and 3 in stats.relics: factor*=1.25
		if precision_ready>0:
			factor*=1.22
			precision_ready=0
		var crit_power:float=stats.power*.01
		if enemy==null and crit_power>1.85: crit_power=1.85+(crit_power-1.85)*.45
		dmg=maxi(1,roundi(dmg*factor*(crit_power if critical else 1.0)))
	if enemy==null and encounter.actor!=null:
		dmg=encounter.actor.modify(self,dmg,strong,reflected)
		if dmg<=0: return
	if arcade.active: dmg=maxi(1,roundi(dmg*(1.0+0.18*arcade.perks[0])))
	if enemy==null: dmg=encounter.take(self,dmg)
	if !reflected:
		if critical and trigger_relic(0,1.0): energy=minf(capacity,energy+4)
		if phase=="open":
			if trigger_relic(1,3.0): restore(5)
			if trigger_relic(5,1.0): art_cd[1]=maxf(0,art_cd[1]-1)
		var leeched:=minf(drain_budget,mini(life,dmg)*stats.leech*0.01)
		if hp<max_hp:
			restore(leeched)
			drain_budget-=leeched
		if hero>=2 and !strong: energy=minf(capacity,energy+5)
	if arcade.active:
		arcade.damage_done+=mini(life,dmg)
	var hard:bool=strong
	strong=strong or critical
	if enemy==null:
		bhp=maxi(0,bhp-dmg)
		bhurt=0.081
	else:
		enemy.receive(self,dmg,strong,lift)
		if !enemy.hp: restore(4*arcade.perks[1])
	var w:=weapon if projectile_weapon<0 else projectile_weapon
	var armor_hit:bool=(enemy!=null and enemy.kind==Arcade.Foe.Kind.WARDEN) or (encounter.id==1 and phase!="open" and encounter.actor.armor>0 and (p.x-boss.x)*bface>=0 and !reflected)
	contact.feedback(self,strong,projectile_weapon<0 and Weapons.RANGE[w]>0 and !reflected,w,armor_hit,critical)
	hits+=1
	best=maxi(best,hits)
	streak=1.7
	impact.hit(self,enemy,pos,w,dmg,mini(life,dmg),strong,critical,reflected,armor_hit)
	if enemy==null and !reflected:
		var technique:bool=from_skill or (projectile_weapon<0 and attack in ["skill","art","ultimate","counter"])
		clash.score_hit(self,pos,dmg,hard,critical,technique,clash.detached,1 if boss.x>=p.x else -1)
	if enemy==null and bhp==0:
		if arcade.active and !arcade.trial: arcade.cleared(self)
		else: finish(true)

func damage(amount,attacker=null,source_side:=0,rule:="normal"):
	if mode!="fight": return
	if arcade.active:
		if arcade.delay>=0: return
		if !arcade.mob_wave: amount=roundi(amount*sqrt(arcade.difficulty()))
		amount=roundi(amount*pow(0.88,arcade.perks[3]))
	if inv>0:
		if dodge_check and dash>=.065:
			dodge_check=false
			precision(true)
		return
	var source_x:float=boss.x if attacker==null else attacker.pos.x
	var side:=source_side if source_side else (1 if source_x>=p.x else -1)
	if hero==0 and guard.intercept(self,amount,attacker,side,rule): return
	if guard.broken<=0 and randf()*100<stats.evade:
		inv=0.65
		message("幸运闪避")
		burst(p,MINT,14)
		return
	var guarding := hero==0 and buff>0 and guard.broken<=0
	guard.reset()
	amount=maxi(1,roundi((amount-minf(stats.armor,3+0.48*stats.armor))*(0.58 if guarding else 1.0)*(0.65 if quick.guard>0 else 1.0)))
	if 7 in stats.relics and hp*2<max_hp: amount=maxi(1,roundi(amount*.85))
	var brace:=armored() and rule!="bypass"
	if brace and 2 in stats.relics: amount=maxi(1,roundi(amount*.65))
	var lost_hp:=mini(hp,amount)
	hp=maxi(0,hp-amount)
	if lost_hp>0 and oaths.wound():
		lost_hp+=hp
		hp=0
	recovery_lock=2.8
	if brace and hp>0:
		inv=.38
		burst(p-Vector2(0,22),GOLD,8)
		sound.play("armor")
		impact.player(self,lost_hp,Impact.HURT,side)
		message("霸体 · 承伤 %d"%lost_hp)
		shake=maxf(shake,2)
	else:
		chain.interrupt(self)
		attack=""
		dash=0
		air.active=false
		hits=0
		inv=0.80
		hurt=maxf(0.22,guard.broken)
		vel=Vector2(-side*125,-109)
		contact.state=Contact.State.HURT
		skill_buf=0
		air.pending_time=0
		shake=7
		damage_flash=0.28
		impact.player(self,lost_hp,Impact.HURT,side)
		freeze=0.05
		burst(p-Vector2(0,20),PINK,20)
		sound.play("hurt")
	if hp==0: finish(false)
	elif stats.reflect>0 or guarding:
		var reflected:=ceilf(amount*stats.reflect*0.01)+(15 if guarding and absf(p.x-source_x)<96 else 0)
		if reflected>0: strike(attacker,reflected,enemy_body(attacker).get_center(),true,true)

func trigger_relic(id:int,interval:float)->bool:
	if id not in stats.relics or relic_cd.get(id,0.0)>elapsed: return false
	relic_cd[id]=elapsed+interval
	return true

func precision(dodged:bool):
	precision_ready=1.45
	if 4 in stats.relics: art_cd[0]=maxf(0,art_cd[0]-2)
	if 6 in stats.relics: haste_buff=3.0
	if dodged:
		if !arcade.mob_wave:clash.strain(self,3)
		energy=minf(capacity,energy+9)
		dash_cd=minf(dash_cd,.24)
		dash=minf(dash,.072)
		freeze=maxf(.034,freeze)
		burst(p-Vector2(0,23),MINT,12)
		sound.play("select")
		message("精准闪避 · 追击强化")

func armored()->bool:
	if duration<=0 or mode!="fight":return false
	var u:=swing/duration
	if attack=="ultimate": return u>=.24 and u<=.79
	if attack=="art" and weapon in [0,1,2,4,8]: return u>=.25 and u<=(.84 if weapon==1 else .63)
	return attack=="skill" and hero==0 and u>=.17 and u<=.70

func collect_boss_reward():
	drops=gear.boss_loot(hero,encounter.id)
	loot=gear.RANK[drops[0].rank]+" · "+drops[0].title
	if drops.size()==2: loot+="    ＋    专属 · "+drops[1].title

func finish(win):
	chain.interrupt(self)
	guard.reset()
	mode="win" if win else "lost"
	if win:
		echo.seal(self)
		oaths.complete(self)
	if win and arcade.trial:
		loot="试炼完成  ·  "+Encounter.NAMES[encounter.id]+"     Y  更换首领"
	elif win:
		gear.books[hero].shards+=2
		gear.books[hero].gold+=160
		collect_boss_reward()
		loot+="    月晶 +2   金币 +160"
	end_time=0
	bolts.clear()
	attack=""
	hurt=0
	inv=0
	dash=0
	vel=Vector2.ZERO
	flash=0.42 if win else 0.1
	shake=9
	sound.play(mode)

func transition(next,seconds):
	seconds=clash.timing(self,next,seconds)
	phase=next
	if next=="active":oaths.mark(self)
	timer=seconds
	span=seconds

func break_boss(seconds:float):
	encounter.interrupt(self,seconds)

func boss_step(dt):
	if encounter.actor!=null:
		encounter.tick(self,dt)
		return
	timer-=dt
	var k := clampf(1-timer/span,0,1)
	if phase!="open" and !rage and bhp<=boss_cap/2:
		rage=true
		$Stage/Crypt.rage=true
		$Stage/Crypt.queue_redraw()
		bolts.clear()
		move="变"
		origin=boss
		transition("shift",1.52)
		flash=0.38
		sound.play("roar")
		return
	match phase:
		"open":
			if timer<=0: transition("wait",0.32)
		"shift":
			boss=origin.lerp(Vector2(320,266),smoothstep(0,0.57,k))-Vector2(0,68*sin(k*PI))
			burst(boss-Vector2(0,45),PINK,2)
			if timer<=0:
				shake=8
				flash=0.25
				transition("wait",0.43)
		"wait":
			bface=1 if p.x>boss.x else -1
			boss.y=266+4*sin(clock*3)
			if timer<=0:
				move=clash.choose(self,ATTACKS[turn%ATTACKS.size()])
				turn+=1
				target=p-Vector2(0,18)
				origin=boss
				marks=[clampf(p.x,37,603)]
				for offset in [-122,122,-244,244]:
					if (rage or abs(offset)<200) and p.x+offset>15 and p.x+offset<625: marks.append(p.x+offset)
				if move=="冲":
					target=Vector2(65 if boss.x>320 else 575,267)
					bface=signf(target.x-boss.x)
				transition("charge",(0.86 if rage else 1.05) if move!="光" else 1.26)
				sound.play("warning_"+str(["弹","柱","冲","光"].find(move)+3))
		"charge":
			boss.y=origin.y-sin(k*PI)*(17 if move!="冲" else 8)
			if move=="弹" and k<0.65:
				target=p-Vector2(0,18)
				bface=1 if p.x>boss.x else -1
			if timer<=0:
				transition("active",{"冲":0.52,"弹":0.34,"柱":0.51,"光":0.59}[move])
				shake=5
				if move=="弹":
					var pos := boss-Vector2(0,46)
					var dir := (target-pos).normalized()
					if dir==Vector2.ZERO: dir=Vector2.DOWN
					var count := 4 if rage else 2
					for i in range(-count,count+1):
						shots(pos,dir.rotated(i*0.31)*(194 if rage else 155),14,false,i==0)
				sound.play("boss_release")
		"active":
			match move:
				"冲":
					ghosts.append({p=boss,life=0.19,f=bface,who=4})
					boss=origin.lerp(target,smoothstep(0,1,k))
					if contact.body(self).intersects(Rect2(boss.x-36,187,72,98)): damage(20)
				"光":
					if contact.body(self).intersects(Rect2(0,244,640,42)): damage(22,null,0,"perfect")
				"柱":
					for x in marks:
						if contact.body(self).intersects(Rect2(x-26,88,52,197)): damage(18,null,0,"bypass")
						burst(Vector2(x,277),PINK,1)
			if phase=="active" and timer<=0: transition("wait",0.44 if rage else 0.70)

func burst(pos,c,n):
	for i in n:
		var v := Vector2.from_angle(particles.randf_range(-PI,0.48))*particles.randf_range(35,154)
		fx.append({type="spark",p=pos,v=v,life=particles.randf_range(0.14,0.4),c=c})

func recalc(full=false):
	if full or grounded: jumps_used=0
	var chosen: int=gear.weapon(hero)
	if chosen!=weapon:
		guard.reset()
		chain.interrupt(self)
		attack=""
		air.active=false
		combo=0
		weapon=chosen
	stats=gear.stats(hero)
	echo.bind(self)
	max_hp=stats.hp
	capacity=stats.mana if hero>=2 else stats.stamina
	hp=max_hp if full else mini(hp,max_hp)
	energy=capacity if full else minf(energy,capacity)
	jumps=maxi(0,2+stats.triple-jumps_used)

func open_panel():
	if gear.index>=gear.books[hero].bag[gear.slot].size(): gear.focus_slot(hero,gear.slot)
	if mode=="menu": recalc(true)
	pack.open("bag")
	pack.focus_item(gear.slot,gear.index)

func message(s):
	note_time=1.35
	note=s

func dash_price():
	return maxi(5,(16 if hero>=2 else 20)-3*arcade.perks[2])

func skill_delay():
	return 2.9*(1.0-stats.cdr*0.01)

func spend(amount):
	if energy<amount:
		message("魔法不足" if hero>=2 else "体力不足")
		return false
	energy-=amount
	recovery_wait=0.55
	return true

func restore(value,show:=true):
	if hp>=max_hp: return
	healing+=value
	var points := floori(healing)
	healing-=points
	points=mini(points,max_hp-hp)
	hp+=points
	if show and points>0 and mode=="fight": impact.player(self,points,Impact.HEAL,face)

func auxiliary():
	if special_cd>0 or hurt>0 or dash>0 or !air.ready(self): return
	if hero==0 and (!grounded or (!guard.active and !can_link())): return
	if !spend(SECOND_COST[hero]): return
	special_cd=6.0*(1.0-stats.cdr*0.01)
	ward_time=0.43
	if hero==0:
		chain.interrupt(self)
		attack=""

	buff=[2.4,3.5,3.0,3.0][hero]+0.4*gear.books[hero].skills[2]
	orbs=3+gear.books[hero].skills[2] if hero>=2 else 0
	burst(p-Vector2(0,18),ACCENTS[hero],24)
	message(EXTRA[hero])
	sound.play("ward_"+str(hero))

func use_charm():
	if !stats.heal:
		message("需装备主动治疗词条")
	elif hp==max_hp: message("生命已满")
	elif heal_cd<=0:
		var old := hp
		restore(stats.heal)
		heal_cd=12
		message("生命 +%d"%(hp-old))
		burst(p,MINT,22)
		sound.play("select")

func resource_tick(dt):
	quick.tick(self,dt)
	precision_ready=maxf(0,precision_ready-dt)
	drain_budget=minf(6.0,drain_budget+dt*2.0)
	for key in ["potion_cd","special_cd","heal_cd","blink_cd","buff","haste_buff","note_time","recovery_wait"]:
		set(key,maxf(0,get(key)-dt))
	if recovery_wait<=0 and !guard.active and guard.buffer<=0:
		var rate := 11.0 if hero>=2 else 18.0
		if attack!="": rate*=0.65
		energy=minf(capacity,energy+dt*rate*(1.0+stats.regen*0.01+0.30*arcade.perks[4])*(1.8 if crouch else 1.0))
	recovery_lock=maxf(0,recovery_lock-dt)
	if recovery_lock<=0: restore(minf(stats.recovery,3.0)*dt,false)
	if orbs and buff<(orbs-0.65)*(3.0+0.4*gear.books[hero].skills[2])/(3+gear.books[hero].skills[2]):
		orbs-=1
		var pos: Vector2 = orbit(orbs)
		shots(pos,(boss-Vector2(0,42)-pos).normalized()*440,22,true,true,-2)
		sound.stroke(weapon)

func orbit(i):
	return p-Vector2(0,26)+Vector2.from_angle(clock*3+i*TAU/(3+gear.books[hero].skills[2]))*24

func nearby():
	var action:=arena.prompt(self)
	if !action.is_empty():return action
	if arcade.active: return ""
	if absf(p.y-285)>10: return ""
	if !chest and absf(p.x-65)<42: return "开启遗物箱"
	if !shrine and absf(p.x-576)<39: return "祈愿 · 恢复生命和资源"
	return ""

func interact():
	if nearby().is_empty(): return
	if p.x<320:
		chest=true
		var item=gear.reward(hero,gear.rng.randi_range(0,5),gear.rng.randi_range(1,2))
		message("获得 "+item.title)
		open_panel()
	else:
		shrine=true
		restore(40)
		energy=capacity
		message("圣泉祝福")
		sound.play("power")
		burst(p,MINT,28)

func refuge():
	start()
	mode="haven"
	p=Vector2(320,285)
	$Stage/Refuge.visible=true
	$Stage.position=Vector2.ZERO
	flash=0

func station():
	for i in 4:
		if absf(p.x-STATIONS[i])<57 and grounded: return i
	return -1

func visit(id):
	if id==3: start()
	elif id>=0: pack.open(["buy","enhance","study"][id])

func drink(id):
	if mode!="fight": return "仅在战斗中使用"
	if potion_cd>0: return "药剂冷却中"
	var b=gear.books[hero]
	if !b.potions[id]: return "药剂不足"
	if id==0:
		if hp==max_hp: return "生命已满"
		restore(40)
	else:
		if energy>=capacity: return "资源已满"
		energy=minf(energy+60,capacity)
	potion_cd=5
	b.potions[id]-=1
	gear.save()
	sound.play("select")
	burst(p,MINT,15)
	return "已使用"+gear.GOODS[id]
