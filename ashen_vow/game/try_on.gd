extends Node2D
# Animation-only playback. Never writes to the live combat or inventory state.
const Pose=preload("res://game/pose.gd")
const Combat=preload("res://game/weapons.gd")
var armed := []
var t := 0.0
var kind := -1
var hero := 0
var g := {mode="demo",hurt=0,dash=0,crouch=false,grounded=true,attack="normal",combo=1,
	swing=0.0,duration=1.0,vel=Vector2.ZERO,boss=Vector2(124,11)}
var origin := Vector2.ZERO
var clock := 0.0

func _ready():
	Pose.install(self,1)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var cut:=ShaderMaterial.new()
	cut.shader=preload("res://game/cutout.gdshader")
	material=cut

var skin := -1
func show_kind(h,id,finish=-1):
	if skin!=finish:
		skin=finish
		queue_redraw()
	if kind!=id:
		g.combo=1
		g.swing=0.0
		g.attack=""
		kind=id
		hero=h
		clock=0
		queue_redraw()

func _process(dt):
	if kind<0: return
	clock+=dt*Combat.ATTACK_RATE
	t+=dt
	var cycle:=0.42
	for duration in Combat.TEMPO[kind]: cycle+=duration
	var current:=fposmod(clock,cycle)
	g.attack=""
	for i in Combat.TEMPO[kind].size():
		var duration: float=Combat.TEMPO[kind][i]
		if current<duration:
			g.combo=i+1
			g.duration=duration
			g.swing=current
			g.attack="normal"
			break
		current-=duration
	queue_redraw()

func _draw():
	Pose.reset(self)
	if kind<0: return
	Pose.draw(self,hero,origin,1,1.0,Color.WHITE,false,kind,skin)
	if g.attack=="" or kind in [0,1,2,5,8]: return
	var k: float = g.swing/g.duration
	var hits: Array=Combat.HITS[kind][g.combo-1]
	for i in hits.size():
		var ratio: float=k-Combat.beat(kind,g.combo-1,i)
		if ratio<0 or ratio>0.45: continue
		var p:=Combat.launch(kind,g.combo-1,i)+Vector2(ratio*155,-12*ratio+(i-1)*ratio*12)
		if kind==6 and g.combo==3: p=Vector2(88-ratio*44,-68+ratio*124)
		if kind==7: p.y+=sin(ratio*9+i)*minf(ratio*100,13)
		draw_line(p-Vector2(13,0),p,Combat.INK[kind],2)
		draw_circle(p,4 if kind>=6 else 1.5,Color.WHITE)

func light(p,r,c):
	draw_circle(p,r*0.45,Color(c,0.16))

func sigil(p,r,c):
	draw_arc(p,r,0,TAU,32,c)
	for i in 6: draw_circle(p+Vector2.from_angle(t*3+i*TAU/6)*r,1.5,c)
