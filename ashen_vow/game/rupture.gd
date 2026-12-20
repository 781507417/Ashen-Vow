extends RefCounted
# One high-priority beat above the normal cut layer. The simulation owns
# hit stop and stagger. Rebuild this sheet and its four stems with rupture.mjs.
const SHEET=preload("res://art/bosses/impact/rupture.png")
enum { NONE, CRIT, SKILL, CHAIN, BREAK }
const AUDIO=["","rupture_crit","rupture_skill","rupture_chain","rupture_break"]
const START=[0,0,16,40,64]
const CELLS=[0,16,24,24,32]
const SIZE=Vector2(192,160)
const LEVEL=[0.0,-2.6,-2.2,-1.6,-0.5]
const FPS=60.0
var kind:=NONE
var side:=1
var point:=Vector2.ZERO
var age:=0.0

func reset():
	kind=NONE
	age=0.0

func hit(g,where:Vector2,event:int,direction:int):
	if event<CRIT or event>BREAK: return
	# Repeated contacts within a skill must not restart the animation or
	# generate a wall of chimes. A severed chain always takes priority.
	if (kind==BREAK and age<.34) or (kind!=NONE and event<=kind and age<.16): return
	var body:Rect2=g.enemy_body(null)
	if !body.has_area():
		if event!=BREAK: return
		# A disappearing target can lose a cast before the next visible cel.
		body=Rect2(where-Vector2.ONE,Vector2(2,2))
	kind=event
	side=1 if direction>=0 else -1
	age=0.0
	var center:=body.get_center()
	var at:=where.clamp(body.position,body.end)
	match kind:
		CRIT:
			point=at
			# A cornered target casts its spray back off the wall.
			if (side==1 and point.x>602) or (side==-1 and point.x<38): side=-side
		BREAK:
			# Keep the split crest clear of the face and damage digits.
			point=center+Vector2(side*39,-5)
			if point.x<29 or point.x>611: point=center+Vector2(-side*39,-18)
		_:
			point=center.lerp(at,.22)
	point=point.clamp(Vector2(12,124),Vector2(628,266 if kind==CRIT else 245)).round()
	var duck:float=3.0 if kind!=BREAK and g.phase in ["charge","active"] else 0.0
	g.sound.play(AUDIO[kind],LEVEL[kind]-duck)

func tick(dt:float):
	if kind==NONE: return
	age+=dt
	if age*FPS>=CELLS[kind]: reset()

func paint(a,g):
	if kind==NONE: return
	var cel:int=START[kind]+mini(CELLS[kind]-1,int(age*FPS))
	var src:=Rect2(Vector2(cel%8,cel/8)*SIZE,SIZE)
	# Don't let fragments seep underneath platforms, the floor or the HUD.
	src.size.y=minf(src.size.y,g.FLOOR_Y-point.y+SIZE.y*.5)
	var dst:=Rect2(-SIZE*.5,src.size)
	var opacity:float=[1.0,.82,.65][g.motion_mode]
	if g.phase in ["charge","active","shift"]: opacity*=.52
	a.draw_set_transform(point,0,Vector2(side,1))
	a.draw_texture_rect_region(SHEET,dst,src,Color(1,1,1,opacity))
	a.draw_set_transform(Vector2.ZERO)
