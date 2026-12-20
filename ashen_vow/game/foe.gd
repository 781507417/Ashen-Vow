extends RefCounted
enum Kind { RAIDER, ARCHER, WARDEN }
enum Act { SPAWN, WALK, WINDUP, STRIKE, RECOVER, STAGGER, DEAD }
const NAMES=["烬斧魔","夜巡弓手","精英 · 赤角督军"]
const Cels=preload("res://game/cels.gd")
var kind:int
var pos:Vector2
var vel:=Vector2.ZERO
var hp:int
var cap:int
var dir:=-1
var act:=Act.SPAWN
var left:=0.0
var span:=0.0
var age:=0.0
var flash:=0.0
var trail_hp:=0.0
var power:int
var pace:float
var pressure:=0
var resolve:=0.0
var released:=false
var aim:=Vector2.ZERO
var source:=Vector2.ZERO
var ledge:=false
var leaping:=false
var moving:=false
var quake:=false
var quake_cd:=0.0
var drop_timer:=0.0

func _init(type:int,x:float,mult:float,delay:float):
	kind=type
	pos=Vector2(x,285)
	cap=roundi([84,61,244][kind]*mult)
	hp=cap
	power=roundi([13,10,22][kind]*sqrt(mult))
	pace=clampf(0.87+mult*0.13,0.8,1.4)
	enter(Act.SPAWN,delay+0.38)

func enter(next:int,time:float):
	act=next
	left=time
	span=time

func body()->Rect2:
	var size:Vector2=[Vector2(22,41),Vector2(20,39),Vector2(34,62)][kind]
	return Rect2(pos-Vector2(size.x*0.5,size.y),size)

func zone()->Rect2:
	var reach:=86 if kind==Kind.WARDEN else 51
	var high:=64 if kind==Kind.WARDEN else 42
	return Rect2(pos.x-(reach if dir<0 else 5),pos.y-high,reach+5,high)

func receive(g,dmg:int,strong:bool,lift:bool):
	trail_hp=maxf(trail_hp,hp)
	hp=maxi(0,hp-dmg)
	flash=0.10
	var away:=1 if pos.x>g.p.x else -1
	if hp<=0:
		enter(Act.DEAD,0.54)
		vel=Vector2(away*95,-86)
		g.arcade.kills+=1
		g.burst(pos-Vector2(0,19),g.GOLD,9)
		return
	if kind==Kind.WARDEN:
		if resolve>0: return
		pressure+=2 if strong else 1
		if pressure>=4:
			pressure=0
			resolve=1.9
			enter(Act.RECOVER,0.17)
			vel=Vector2(away*83,0)
			g.burst(pos-Vector2(0,35),g.PINK,7)
			return
		if act in [Act.WINDUP,Act.STRIKE] and !strong: return
	enter(Act.STAGGER,0.36 if strong else 0.24)
	vel.x=away*(117 if strong else 54)
	if lift:
		ledge=false
		vel.y=-174 if kind==Kind.WARDEN else -273
	elif pos.y<282: vel.y=-108 if !strong else 162

func tick(g,dt:float,can_commit:bool):
	age+=dt
	flash=maxf(0,flash-dt)
	if flash<=0: trail_hp=move_toward(trail_hp,hp,dt*cap*1.6)
	resolve=maxf(0,resolve-dt)
	left=maxf(0,left-dt)
	var dx:float=g.p.x-pos.x
	drop_timer=maxf(0,drop_timer-dt)
	quake_cd=maxf(0,quake_cd-dt)
	if ledge and (absf(pos.x-108)>50 and absf(pos.x-532)>50 or g.p.y>238 and act==Act.WALK):
		ledge=false
		drop_timer=0.32
	if act in [Act.STAGGER,Act.DEAD] or !ledge and pos.y<285 or absf(vel.x)>0.1 or leaping or drop_timer>0:
		var before:=pos.y
		vel.y+=610*dt
		pos+=vel*dt
		vel.x=move_toward(vel.x,0,dt*282)
		if drop_timer<=0 and before<=209 and pos.y>=209 and (absf(pos.x-108)<=50 or absf(pos.x-532)<=50):
			ledge=true
			pos.y=209
			vel.y=0
			leaping=false
		if pos.y>=285:
			leaping=false
			ledge=false
			if vel.y>180 and hp>0: g.burst(pos,Color("c29c8c"),4)
			vel.y=0
			pos.y=285
		pos.x=clampf(pos.x,17,623)
	match act:
		Act.DEAD: return
		Act.SPAWN,Act.STAGGER,Act.RECOVER:
			if left<=0 and (pos.y>=285 or ledge): enter(Act.WALK,0.05)
		Act.WALK:
			dir=1 if dx>0 else -1
			var archer:=kind==Kind.ARCHER
			if leaping or drop_timer>0: return
			# Follow a player camping on a balcony. The rising body is exposed
			# and cannot attack until it has actually landed on the ledge.
			if !archer and g.grounded and g.p.y==209 and pos.y==285 and absf(dx)<53 and drop_timer<=0:
				if absf(pos.x-108)<49 or absf(pos.x-532)<49:
					vel.y=-335
					leaping=true
					return
				pos.x+=dir*dt*65
				return
			var reach:float=[43,385,74][kind]
			var can_quake:=kind==Kind.WARDEN and !ledge and pos.y>=285 and quake_cd<=0 and absf(dx)>98 and absf(dx)<202
			if (absf(dx)<reach or can_quake) and can_commit and left<=0:
				quake=can_quake
				enter(Act.WINDUP,(1.10 if quake else [0.57,0.83,0.90][kind])/pace)
				released=false
				source=pos+Vector2(dir*21,-18)
				aim=source.direction_to(g.p-Vector2(0,19))
				g.sound.play("warning_"+str(kind))
			else:
				var walk:=1 if absf(dx)>reach*0.82 else 0
				if archer and absf(dx)<116: walk=-1
				moving=walk!=0
				pos.x=clampf(pos.x+dir*walk*dt*[60,48,48][kind]*pace,17,623)
		Act.WINDUP:
			if left<=0:
				enter(Act.STRIKE,0.21)
				if kind==Kind.ARCHER:
					g.shots(source,aim*266*pace,power,false,false,-21)
					g.bolts.back().owner=self
					g.sound.play("enemy_arrow")
				else:
					g.sound.play("enemy_axe")
					if kind==Kind.WARDEN:
						g.shake=3
						g.burst(pos+Vector2(dir*50,-2),g.PINK,10)
						if quake:
							quake_cd=5.0
							g.shots(pos+Vector2(dir*54,-10),Vector2(dir*227,0),power,false,true,-22)
							g.bolts.back().owner=self
		Act.STRIKE:
			if kind!=Kind.ARCHER and !released and zone().intersects(g.contact.body(g)):
				released=true
				g.damage(power,self)
			if left<=0 and act==Act.STRIKE: enter(Act.RECOVER,0.68/pace)

func paint(a):
	var ranged:=kind==Kind.ARCHER
	var zoom:=1.52 if kind==Kind.WARDEN else 1.0
	var u:=1.0-left/span
	var clip:=0
	var frame:=int(age*9)
	var tint:=Color("c195ff") if ranged else (Color(1.3,0.73,0.8) if kind==Kind.WARDEN else Color.WHITE)
	match act:
		Act.SPAWN: tint.a=u
		Act.WALK: clip=1 if moving or leaping else 0
		Act.WINDUP:
			clip=2
			frame=mini(1,int(u*2)) if ranged else mini(4,int(u*5))
		Act.STRIKE:
			clip=2
			frame=2+int(u*2) if ranged else 5+int(u*3)
		Act.RECOVER:
			clip=2
			frame=mini(6,4+int(u*3)) if ranged else mini(11,8+int(u*4))
		Act.STAGGER,Act.DEAD:
			clip=3 if hp>0 else 4
			frame=mini(3,int(u*4)) if hp>0 else mini(7,int(u*8))
			if !hp: tint.a=1.0-smoothstep(0.55,1.0,u)
	var pose:int=[frame%16,16+frame%16,80+mini(15,roundi(frame*15.0/(6 if ranged else 11))),64+frame,72+frame][clip]
	var cel:=Cels.placement(3 if ranged else 1,pose)
	var rect:Rect2=cel[1][0]
	if flash>0.04: tint=Color(1.8,1.55,1.55)
	a.shadow(Vector2(pos.x,209 if ledge else 285),14*zoom)
	if kind==Kind.WARDEN:
		a.light(pos-Vector2(0,33),50,Color("ff3d5a65"))
		if act==Act.STRIKE:
			var base:=pos+Vector2(dir*45,0)
			for j in 5:
				var q:=base+Vector2((j-2)*19,0)
				var v:=Vector2((j-2)*8,-(38-7*abs(j-2))*sin(u*PI))
				if v.length()>1: a.g.Arts.Duel.lance(a,q,q+v,Color("ff6147"),4)
			a.draw_arc(base,12+u*32,PI,TAU,20,Color(a.GOLD,1-u),1.5)
	a.draw_set_transform(pos.round(),0,Vector2(dir,1)*zoom*cel[3]*.82)
	a.draw_texture_rect_region(Cels.SHEETS[cel[0]],Rect2(rect.position-cel[2],rect.size),rect,tint)
	a.draw_set_transform(Vector2.ZERO)
	if !hp: return
	var bar:=roundf(12*zoom)
	var x:=clampf(roundf(pos.x),bar+3,637-bar)
	var y:=roundf(pos.y-52*zoom)
	# Track nearby bars above one another when a group closes in.
	var tier:=0
	for foe in a.g.arcade.crowd:
		if foe==self: break
		if foe.hp>0 and absf(foe.pos.x-pos.x)<bar+(21 if foe.kind==Kind.WARDEN else 15) and absf(foe.pos.y-pos.y)<8 and foe.kind==kind:
			tier+=1
	y-=tier*6
	var front:=roundf(2*bar*hp/cap)
	var color:Color=a.GOLD if kind==Kind.WARDEN else Color("ff6072")
	a.draw_rect(Rect2(x-bar-1,y-1,2*bar+2,5),Color("100914"))
	a.draw_rect(Rect2(x-bar,y,2*bar,3),Color("482137"))
	if trail_hp>hp: a.draw_rect(Rect2(x-bar,y,roundf(2*bar*trail_hp/cap),3),Color("ffe9bb"))
	a.draw_rect(Rect2(x-bar,y,front,3),color.darkened(.48))
	a.draw_rect(Rect2(x-bar,y,front,2),color)
	a.draw_rect(Rect2(x-bar,y,front,1),color.lightened(.36))
	for s in [-1,1]:
		a.draw_rect(Rect2(x+s*bar-1,y+1,2,1),Color("cc9969"))
	if resolve>0: a.draw_rect(Rect2(x-bar,y+4,bar*2*resolve/1.9,2),Color("fff2bb"))
	if kind==Kind.WARDEN:
		if act==Act.WINDUP and quake:
			for j in 6:
				var point:=pos+Vector2(-dir*25+cos(2*j+age*3)*16,-28+sin(2*j+age*3)*16)
				a.draw_rect(Rect2(point,Vector2(3,3)),a.GOLD)
		for i in [-1,0,1]:
			var peak:=Vector2(x+5*i,y-4)
			a.draw_line(peak,peak-Vector2(0,5-2*abs(i)),a.GOLD,2)

func warning(a):
	if act not in [Act.WINDUP,Act.STRIKE]: return
	var u:=1.0-left/span
	var c:=Color("ff5669")
	if kind==Kind.ARCHER:
		if act==Act.WINDUP:
			var end:=source+aim*700
			a.draw_dashed_line(source,end,Color(c,0.36+0.42*u),1,6)
			a.draw_circle(source,2+3*u,a.GOLD)
	else:
		var r:=zone()
		if quake and act==Act.WINDUP:
			var trail:=pos+Vector2(dir*54,-10)
			var end:=Vector2(640 if dir>0 else 0,trail.y)
			a.draw_dashed_line(trail,end,Color(c,0.50+0.4*u),1.5,9.0)
			for j in 5:
				var x:=trail+Vector2(dir*(j*31+fposmod(age*64,31)),0)
				a.draw_polyline(PackedVector2Array([x-Vector2(dir*4,4),x,x-Vector2(dir*4,-4)]),a.GOLD,1.5)
		a.draw_rect(r,Color(c,0.07+0.12*u))
		a.draw_line(Vector2(r.position.x,pos.y),r.end,c,2)
		var edge:=Vector2(r.end.x if dir>0 else r.position.x,pos.y)
		a.draw_line(edge,edge-Vector2(0,r.size.y),Color(c,0.75),1)
		if act==Act.WINDUP: a.draw_line(pos, pos.lerp(edge,u),a.GOLD,2)
	if act==Act.WINDUP:
		var mark:=pos-Vector2(0,98 if kind==Kind.WARDEN else 67)
		a.draw_arc(mark,7,-PI/2,TAU*u-PI/2,18,a.GOLD,1.5)
		a.draw_line(mark-Vector2(0,4),mark+Vector2(0,1),c,2)
		a.draw_circle(mark+Vector2(0,4),1,c)
