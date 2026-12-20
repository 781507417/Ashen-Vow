extends RefCounted
# Presentation state. Simulation owns damage and hit stop. This clock can
# animate the strike on the frozen contact cel, but respects pause/frame step.
const SHEET=preload("res://art/ui/impact.png")
const KEYS="0123456789-+!.:x"
enum {PHYSICAL, HEAVY, CRIT, MAGIC, SPELL, HURT, HEAL, BLOCK, REFLECT, ARCANE_CRIT, COMBO}
const TAGS=["","","暴击","","","受伤","恢复","格挡","反伤","暴击",""]
const TINT=[Color("fff2d6"),Color("ffc061"),Color("ffe788"),Color("8bdeff"),Color("e3adff"),Color("ff8292"),Color("95ffbf"),Color("9deee6"),Color("ffadd3"),Color("ffc0ff"),Color("ffdc9e")]
var labels:=[]
var cuts:=[]
var recoil:=Vector2.ZERO
var speed:=Vector2.ZERO
var combo_time:=0.0
var total:=0
var hp_trail:=0.0
var hp_delay:=0.0
var wound_side:=1
var last_beat:=-1.0
var shake_floor:=0.0

static func digits(a,s:String,center:Vector2,row:int,scale:float,alpha:=1.0):
	var width:=0.0
	for ch in s: width+=5 if ch in [".",":","!"] else 9
	var x:=center.x-width*scale*0.5
	for ch in s:
		var id:=KEYS.find(ch)
		if id<0: continue
		var dest:=Rect2(roundf(x-2*scale),roundf(center.y-7.5*scale),roundf(14*scale),roundf(16*scale))
		a.draw_texture_rect_region(SHEET,dest,Rect2(id*14,row*16,14,16),Color(1,1,1,alpha))
		x+=scale*(5 if ch in [".",":","!"] else 9)

func tick(g,dt:float):
	combo_time=maxf(0,combo_time-dt)
	hp_delay=maxf(0,hp_delay-dt)
	if hp_trail<g.hp: hp_trail=g.hp
	elif hp_delay<=0: hp_trail=move_toward(hp_trail,g.hp,g.max_hp*dt*0.64)
	for list in [labels,cuts]:
		for i in range(list.size()-1,-1,-1):
			var f=list[i]
			f.age+=dt
			if f.age>=f.life: list.remove_at(i)
	# Damped directional impulse. Clamp the entire wave, even on crowd hits.
	if g.shake>shake_floor+0.01:
		var bump:float=g.shake
		speed=Vector2(0,-27*bump) if bump>=6 else Vector2(g.face*28,-13)*bump
	shake_floor=maxf(0,g.shake-dt*31)
	g.shake=shake_floor
	recoil=(recoil+speed*dt).limit_length(5.0)
	speed+=(-1550.0*recoil-39.0*speed)*dt
	g.get_node("Stage").position=(recoil*[1.0,0.4,0.0][g.motion_mode]).round()

func popup(where:Vector2,text:String,style:int,dir:int,caption:="",small:=false):
	var big:=style in [CRIT,ARCANE_CRIT]
	var personal:=style in [HEAL,HURT,BLOCK]
	var scale:=3.0 if big else (2.5 if !small and style in [HEAVY,SPELL,HURT] else 2.0)
	var end:=0.81 if big or personal else (0.55 if small else 0.64)
	var w:=maxf(46,text.length()*9*scale+12)
	var h:=scale*13+(20 if caption!="" else 0)
	var p:=where
	var best:=INF
	# Screen-space packing. Preserve individual targets on simultaneous hits.
	for offset in [Vector2.ZERO,Vector2(0,-58),Vector2(83,0),Vector2(-83,0),Vector2(0,-116),Vector2(88,-67),Vector2(-88,-67),Vector2(160,0),Vector2(-160,0)]:
		var q:Vector2=(where+offset*Vector2(dir,1)).clamp(Vector2(48+w/2,208),Vector2(1232-w/2,517))
		var score:=0.0
		for f in labels:
			if f.age>f.life-0.08: continue
			var d:Vector2=(f.p-q).abs()
			score+=maxf(0,(w+f.w)*0.5+20-d.x)*maxf(0,(h+f.h)*0.5+21-d.y)
		if score<best:
			p=q
			best=score
		if score==0: break
	if labels.size()>=16: labels.pop_front()
	labels.append({p=p,style=style,text=text,caption=caption,side=dir,scale=scale,age=0.0,life=end,w=w,h=h})

func location(f)->Vector2:
	var k:float=f.age/f.life
	var arc:=1.0-pow(1-k,2)
	return (f.p+Vector2(f.side*17*arc,-35*arc+6*k*k)).round()

func player(g,points:int,style:int,side:int):
	if points<=0 and style!=BLOCK: return
	if style==HURT or style==BLOCK:
		hp_trail=maxf(hp_trail,g.hp+points)
		hp_delay=0.23
		wound_side=side
		speed=Vector2(-side*142,-64) if style==HURT else Vector2(-side*60,0)
		shake_floor=maxf(shake_floor,g.shake)
	var tag:String=TAGS[style] if style==BLOCK else ""
	var text:=("+" if style==HEAL else "-")+str(points)
	if style==BLOCK and points==0: text="0"
	if style==HEAL:
		for f in labels:
			if f.style==HEAL and f.age<0.32:
				f.text="+"+str(int(f.text)+points)
				return
	popup(g.p*2+Vector2(-58*side,-126),text,style,-side,tag)

func hit(g,enemy,point:Vector2,weapon:int,value:int,actual:int,strong:bool,critical:bool,reflected:bool,armor:bool):
	total=(total if g.hits>1 else 0)+actual
	combo_time=0.21
	var magic:bool=g.hero>=2
	var style:=MAGIC if magic else PHYSICAL
	if strong: style=SPELL if magic else HEAVY
	if critical: style=ARCANE_CRIT if magic else CRIT
	if reflected: style=REFLECT
	var tag:String=TAGS[style]
	if tag=="" and g.phase=="open": tag="破绽"
	if tag=="" and armor and strong: tag="重甲"
	var origin:Vector2=g.boss if enemy==null else enemy.pos
	var side:=1 if origin.x>=g.p.x else -1
	var y:float=origin.y*2-212 if enemy==null else (enemy.body().position.y*2-88)
	if armor: y-=18
	popup(Vector2(origin.x*2+side*(68 if enemy==null else 12),y),str(value),style,side,tag,enemy!=null)
	var dir:=Vector2(side,0)
	if weapon in [0,5,8]: dir=Vector2(side,-0.68 if g.hits%2 else 0.76).normalized()
	if weapon==1: dir=Vector2(side*0.24,-1).normalized()
	if weapon in [2,3,4]: dir=Vector2(side,-0.13).normalized()
	if point.y>g.FLOOR_Y-10 and dir.y>0: dir.y=-dir.y
	var col:Color=TINT[style] if critical or reflected else g.Weapons.INK[weapon]
	if armor and !critical: col=Color("ffcc83")
	if cuts.size()>=10: cuts.pop_front()
	cuts.append({p=point.round(),d=dir,c=col,w=weapon,big=strong,critical=critical,age=0.0,life=0.25 if strong else 0.17,magic=magic or reflected,metal=armor})
	if !is_equal_approx(last_beat,g.elapsed):
		last_beat=g.elapsed
		speed=dir*([78,145,96,35,62,44,39,42,84][weapon] if strong else [35,66,41,12,26,21,18,19,36][weapon])
		if critical: speed*=1.2
		shake_floor=g.shake

func paint_numbers(a):
	if a.g.numbers_mode==2: return
	for f in labels:
		if a.g.numbers_mode==1 and f.style in [PHYSICAL,MAGIC]: continue
		var k:float=f.age/f.life
		var p:=location(f)
		var alpha:=1.0-smoothstep(0.68,1.0,k)
		var scale:float=f.scale*(1.0+0.18*sin(PI*minf(f.age/0.12,1.0)))
		if f.caption!="":
			var color:Color=TINT[f.style]
			color.a=alpha
			a.txt(f.caption,p.x,p.y-roundf(6*scale)-4,16,color,a.face,HORIZONTAL_ALIGNMENT_CENTER,roundi(alpha*4))
		digits(a,f.text,p,f.style,scale,alpha)
		if f.style in [CRIT,ARCANE_CRIT] and k<0.55:
			for s in [-1,1]:
				var x:float=p.x+s*(f.w*0.48+8*k)
				var y:float=p.y-6*s
				var arm:=roundf(6*(1.0-k/0.55))
				var col:=Color(TINT[f.style],alpha)
				a.draw_rect(Rect2(x-1,y-arm,2,2*arm),col)
				a.draw_rect(Rect2(x-arm*.6,y-1,arm*1.2,2),col)

func paint_cuts(a,g):
	var safety:=0.52 if g.phase in ["charge","active"] else 1.0
	for f in cuts:
		var k:float=f.age/f.life
		var full:float=(1.0-k*k)*safety
		var grow:=1-pow(1-k,3)
		var d:Vector2=f.d
		var n:=d.orthogonal()
		var p:Vector2=f.p
		var reach:float=(43 if f.big else 25)*(0.48+0.62*grow)
		var c:=Color(f.c,full)
		var white:=Color("fffbd5",full)
		if f.big:
			var r:=reach*(0.46+0.44*grow)
			for j in 3:
				var start:=d.angle()+j*TAU/3.0+0.8*k
				a.draw_arc(p,r,start,start+1.32,12,Color(f.c,full*0.76),1.4)
				a.draw_arc(p,r+2,start+0.55,start+1.55,8,Color("fff2d3",full*0.59),0.95)
		if f.critical:
			for s in [-1,1]:
				var v:Vector2=d.rotated(0.78)*reach*1.21*s
				g.Arts.Duel.lance(a,p+v*k,p+v,Color("ff942c",full),3*full)
				a.draw_line((p+v*k).round(),(p+v*.9).round(),white,1.2)
		if f.magic:
			for j in 4:
				var theta:=j*PI*.5+k*.8
				a.draw_arc(p,reach*.68,theta,theta+1.16,9,c,1.4)
				var v:=Vector2.from_angle(theta)
				g.Arts.Duel.lance(a,p+v*reach*k,p+v*reach,c,2.3*full)
		else:
			for s in [-1,1]:
				var tip:Vector2=p+d*reach*s*(0.55 if s<0 else 1.14)
				g.Arts.Duel.lance(a,p.lerp(tip,k),tip,c,5*full)
				g.Arts.Duel.lance(a,p,tip,white,1.35*full)
				g.Arts.Duel.lance(a,p+n*reach*.49*s,p,c,1.9*full)
			if f.w==1:
				for s in [-1,1]:
					var foot:=p+Vector2(s*reach*0.81,-4)
					g.Arts.Duel.lance(a,p,foot,c,1.6*full)
					g.Arts.Duel.lance(a,foot,foot+Vector2(7*s,-14*full),white,2*full)
		for j in (10 if f.big else 5):
			var v:=d.rotated((j-2.0)*1.37+0.18)*(.55+.12*(j%5))
			var end:=p+v*reach*grow*1.64+Vector2(0,k*k*11)
			if end.y>g.FLOOR_Y: continue
			var tint:=white if j%3==0 else c
			a.draw_line(end.round(),(end-v*full*(11 if f.metal else 7)).round(),tint,1.5)
			a.draw_rect(Rect2(end.round(),Vector2(2,2)),tint)
		if k<0.42:
			a.draw_circle(p,3+3*full,Color(f.c,full*.44))
			a.draw_rect(Rect2(p-Vector2(2,2),Vector2(4,4)),white)
