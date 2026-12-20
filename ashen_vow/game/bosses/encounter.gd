extends RefCounted
# Slot zero keeps the original saint's state machine and frame-based collider.
const SCRIPTS=[null,preload("res://game/bosses/ember.gd"),preload("res://game/bosses/orrery.gd"),preload("res://game/bosses/wyrm.gd")]
const NAMES=["蚀月圣女","熔狱魔君","星轨司钟","噬渊骨螭"]
const PLACES=["月蚀圣堂","熔铁王座","停星天台","埋骨深潭"]
const PHASE=["血月降临","炎心重铸","逆转星轨","碧髓沸腾"]
const TYPE=["弹幕与冲锋","正面护甲","延迟机关","潜地伏击"]
const HPS=[2100,1660,1840,1900]
const COLOR=[Color("e7b8ff"),Color("ff9b58"),Color("73e9ff"),Color("93f7ad")]
const CUE=["","forge","dial","bone"]
var id:=0
var actor=null
var death:=0.0
var pressure:=0.0
var tempered:=0.0

# A burst above the pressure threshold leaves a visible fracture. One
# committed hit in an opening cashes it out, irrespective of hit count.
var fracture:=0

func advance(g,dt:float):
	tempered=maxf(0,tempered-dt)
	pressure=maxf(0,pressure-dt*g.boss_cap*.047)
	if g.phase in ["open","shift"]:
		pressure=0
		tempered=0

func take(g,damage:int)->int:
	if g.phase=="open":
		if fracture>0:
			g.burst(g.boss-Vector2(0,42),g.MINT,10)
			g.sound.play("guard_break",-4)
			damage+=fracture
			fracture=0
		return damage
	var limit:float=g.boss_cap*.105
	var normal:float=0.0 if tempered>0 else maxf(0,limit-pressure)
	var excess:=maxf(0,damage-normal)
	if tempered<=0:
		pressure+=damage
		if pressure>=limit:
			tempered=2.05
			pressure=0
	var reduced:=maxi(1,damage-roundi(excess*.5))
	# Strong individual hits still gain damage, with diminishing returns.
	if reduced>limit: reduced=roundi(limit+(reduced-limit)*.42)
	fracture=mini(roundi(g.boss_cap*.08),fracture+roundi((damage-reduced)*.65))
	return reduced

func reset(g):
	g.clash=g.Clash.new()
	g.echo=g.EchoArt.new()
	g.echo.bind(g)
	g.arena.reset(0)
	fracture=0
	g.rupture.reset()
	actor=null
	id=0
	death=0
	pressure=0
	tempered=0
	var stage=g.get_node("Stage/Crypt")
	stage.arena=0
	stage.queue_redraw()

func spawn(g,index:int,scale:float):
	reset(g)
	id=index
	g.arena.reset(id)
	g.boss_cap=maxi(1,roundi(HPS[id]*scale))
	g.bhp=g.boss_cap
	g.lag_hp=g.bhp
	g.bhurt=0
	g.boss=Vector2(488 if g.p.x<320 else 152,267)
	g.bface=-1 if g.p.x<320 else 1
	g.turn=0
	g.transition("wait",1.35)
	g.get_node("Stage/Crypt").arena=id
	if id>0:
		actor=SCRIPTS[id].new()
		actor.setup(g)

func interrupt(g,seconds:float):
	if g.phase in ["shift","open"] or g.mode!="fight" or g.bhp<=0: return
	pressure=0
	tempered=0
	g.clash.interrupt(g)
	if actor!=null: actor.broken(g)
	g.transition("open",seconds)
	g.marks.clear()
	g.burst(g.boss-Vector2(0,41),g.GOLD,12)

func tick(g,dt:float):
	g.timer-=dt
	var k:=clampf(1-g.timer/g.span,0,1)
	if g.phase!="open" and !g.rage and g.bhp*2<=g.boss_cap and g.bhp>0:
		g.rage=true
		g.get_node("Stage/Crypt").rage=true
		g.get_node("Stage/Crypt").queue_redraw()
		g.bolts.clear()
		g.marks.clear()
		g.origin=g.boss
		g.move=PHASE[id]
		g.transition("shift",1.48)
		g.flash=0.15
		g.sound.play("shift_"+CUE[id])
		actor.shift(g,0.0)
		return
	if g.phase=="shift":
		actor.shift(g,k)
		if g.timer<=0:
			g.shake=4
			g.transition("wait",0.62)
		return
	if g.phase=="open":
		if g.timer<=0: g.transition("wait",0.34)
		return
	var phase:String=g.phase
	actor.step(g,dt,k)
	if g.mode!="fight" or g.bhp<=0 or phase==g.phase: return
	if g.phase=="charge": g.sound.play("warning_"+CUE[id])
	if g.phase=="active": g.sound.play("release_"+CUE[id])
