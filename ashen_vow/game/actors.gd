extends Node2D

@onready var g = get_node("../..")
@onready var crypt = $"../Crypt"
var art := {}
const Pose=preload("res://game/pose.gd")
var armed := []
var contact:=Node2D.new()
var t := 0.0
const FIRE = preload("res://art/flames.png")
const GOLD := Color("ffd07e")
const MINT := Color("75ffda")
const RED := Color("ff3868")
const VIOLET := Color("c573ff")

func _ready():
	Pose.install(self,5)
	move_child(armed[4],0)
	add_child(contact)
	move_child(contact,1)
	contact.draw.connect(draw_contact)
	var cut:=ShaderMaterial.new()
	cut.shader=preload("res://game/cutout.gdshader")
	material=cut
	for i in range(1,5):
		for prefix in ["torch_","candleA_0","candleB_0"]:
			var key: String = prefix+str(i)
			art[key]=load("res://art/"+key+".png")

func light(p,r,c):
	draw_texture_rect(crypt.glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,c)

func sprite(key,frame,pos,dir=1,size=1.0,tint=Color.WHITE,angle=0.0):
	var tex: Texture2D=art[key]
	var w := 128
	var pivot:=Vector2(64,80)
	var src := Rect2(w*(int(frame)%(tex.get_width()/w)),0,w,tex.get_height())
	draw_set_transform(pos.round(),angle,Vector2(dir*size,size))
	draw_texture_rect_region(tex,Rect2(-pivot,src.size),src,tint)
	draw_set_transform(Vector2.ZERO)

func shadow(pos,r):
	draw_set_transform(pos,0,Vector2(1,0.16))
	draw_circle(Vector2.ZERO,r,Color("060513bb"))
	draw_set_transform(Vector2.ZERO)

func draw_contact():
	# A narrow impact layer sits over the enemy, behind the player. No full
	# weapon trails on this layer, and no bright flash near an incoming tell.
	if g.mode not in ["fight","win","pause"]: return
	if g.weapon==8 and g.contact.traces.size()==5:
		var hook:Array=g.contact.traces[4]
		g.Arts.Duel.lance(contact,hook[0],hook[1],Color("ff779dc0"),2.7)
	g.impact.paint_cuts(contact,g)
	g.rupture.paint(contact,g)

func candles():
	for x in [42,225,415,598]:
		var frame := int(t*9+x)%4
		var pos := Vector2(x,166)
		light(pos,61+4*sin(t*9+x),Color("ff592192"))
		light(pos,28,Color("ff961ab9"))
		draw_texture(art["torch_"+str(frame+1)],pos-Vector2(8,9))
		var f := int(t*17+x)%20
		draw_texture_rect_region(FIRE,Rect2(x-21,129,42,42),Rect2(f%4*96,f/4*96,96,96))
	for x in [29,54,63,179,236,245,396,431,465,568,586,601]:
		var key := ("candleA_0" if x%2 else "candleB_0")+str(int(t*8+x)%4+1)
		var tex: Texture2D=art[key]
		draw_texture(tex,Vector2(x,285-tex.get_height()))
		light(Vector2(x+4,275),21,Color("ff792d80"))
	for i in 82:
		var y := fposmod(i*33.7-t*(8+i%14),299)
		var x := fposmod(i*83+sin(t+i)*4+t*3,644)
		var a := 0.4+0.29*sin(i+t*3)
		draw_rect(Rect2(int(x),int(y),1+i%2,1),Color(1,0.68,0.34,a))
		if i%5==0: light(Vector2(x,y),6,Color(1,0.28,0.08,a*0.6))

func atmosphere(id:int):
	var hue:Color=g.Encounter.COLOR[id]
	var pulse:=.5+.5*sin(t*2.1)
	if id==1:
		light(Vector2(320,116),66,Color("ff6d21",.22+.08*pulse))
		for x in [23,209,431,617]:
			for d in [-1,1]:
				var y:=85+int(fposmod(t*47+x*59+d*75,150))
				draw_rect(Rect2(x+d*8,y,1,7),Color(hue,.52))
			light(Vector2(x,164),36,Color(hue,0.17))
	elif id==2:
		for i in 3:
			var u:=t*.17+TAU*i/3
			var point:=Vector2(320,134)+Vector2(cos(u)*117,sin(u)*37).rotated(-.34)
			light(point,15,Color(hue,.5))
			draw_circle(point.round(),2.5,Color("bbdfeb"))
			draw_circle(point.round()+Vector2(0,1),2,Color("355278"))
	else:
		for j in 14:
			var u:=fposmod(t*.4+j*.357,1)
			var p:=Vector2(21+43*j,250+j%4*7)
			draw_arc(p,4+8*u,0,TAU,16,Color(hue,.26*(1-u)),1)
			light(p,24,Color(hue,.13*(1-u)))
	for j in 68:
		var u:=t*(.7 if id==2 else 1.0)
		var y:=fposmod(278-j*47.5-u*(11+j%23),275)
		var p:=Vector2(fposmod(j*53+8*sin(u+j),639),y).round()
		var c:=Color(hue,.29+.22*sin(j+u*2.1))
		draw_rect(Rect2(p,Vector2(1,2 if id==1 else 1)),c)
		if j%7==0: light(p,7,c)

func _draw():
	contact.queue_redraw()
	Pose.reset(self)
	t=g.clock
	if g.mode=="trials": return
	if g.mode in ["haven","arcade"]:
		player()
		return
	if g.encounter.id>0: atmosphere(g.encounter.id)
	else: candles()
	if g.mode=="menu":
		selection()
		return
	g.arena.paint(self,g)
	if !g.arcade.active and !g.hunt: objects()
	for m in g.ghosts:
		var enemy: bool=m.who==4
		var col: Color=RED if enemy else g.ACCENTS[m.who]
		var w: int=8 if enemy else m.get("weapon",g.weapon)
		var f: int=Pose.boss_frame(g) if enemy else m.get('frame',Pose.frame(g,t))
		var cel:=Pose.Armed.Cels.placement(w,f)
		var rect: Rect2=cel[1][0]
		draw_set_transform(m.p+Pose.Combat.Cels.root_delta(w,f),0,Vector2(m.f,1)*cel[3]*(1.94 if enemy else 1.0))
		draw_texture_rect_region(Pose.Armed.SHEETS[cel[0]],Rect2(rect.position-cel[2],rect.size),rect,Color(col,m.life*2.1))
		draw_set_transform(Vector2.ZERO)
	if g.arcade.mob_wave:
		for e in g.arcade.crowd: e.paint(self)
	elif g.encounter.actor!=null: g.encounter.actor.paint(self,g)
	else: draw_boss()
	player()
	if g.hero==0: g.guard.draw(self,g)
	if g.armored() or g.precision_ready>0:
		var col:Color=g.GOLD if g.armored() else g.MINT
		for s in [-1,1]:
			var at:Vector2=g.p+Vector2(s*16,-5)
			draw_line(at,at+Vector2(-6*s,3),col,2)
			draw_line(at,at+Vector2(3*s,-9),col,1)
	g.Arts.paint(self,g)
	if g.hero<2: g.Arts.Duel.performance(self,g)
	if !g.arcade.mob_wave: g.echo.paint(self,g)
	for b in g.bolts:
		if b.get("dispelled",false): continue
		var n: Vector2=b.v.normalized()
		if b.friend:
			var c: Color = g.Weapons.INK[b.kind] if b.kind>=0 else g.ACCENTS[g.hero]
			if b.kind==-8 and b.get("finish_weapon",3)!=3:
				var source:int=b.finish_weapon
				var tint:Color=g.Weapons.INK[source]
				var soft:=0.55 if g.phase in ["active","charge","shift"] else 1.0
				if source==4:
					g.Arts.Duel.arrow(self,b.p,n,tint,soft,true)
					g.Arts.Duel.lance(self,b.p-n*53,b.p-n*9,Color(tint,0.65*soft),2)
				else:
					var side:=n.orthogonal()
					g.Arts.Duel.lance(self,b.p-n*22,b.p,Color(tint,soft),3.2)
					g.Arts.Duel.lance(self,b.p-n*14+side*6,b.p-n*14-side*6,Color(GOLD,soft),1.6)
					draw_line(b.p-n*39,b.p-n*13,Color(tint,soft*0.46),1.6)
				continue
			if b.get("wave",false):
				var glow:=0.64 if g.phase in ["active","charge"] else 0.92
				var left:float=n.angle()
				draw_arc(b.p,16,left-1.12,left+1.12,13,Color(c,glow),4)
				draw_arc(b.p,17,left-1.04,left+1.04,13,Color(1,1,1,glow),1.4)
				for side in [-1,1]:
					var q:Vector2=b.p+n.orthogonal()*side*10
					g.Arts.Duel.lance(self,q-n*17,q+n*11,Color(c,glow),1.3)
				continue
			if b.kind==-11:
				for side in [-1,1]:
					var d:Vector2=Vector2.from_angle(b.age*23)*side
					g.Arts.Duel.lance(self,b.p-d*2,b.p+d*12,Color("ff7899"),3)
					draw_arc(b.p,9,d.angle()-1.5,d.angle(),10,Color("fc6599",0.7),1)
				continue
			if b.kind in [-5,-6,-7,-8,-10,3]:
				c=GOLD if b.kind in [-6,-10] else MINT
				light(b.p,16,Color(c,0.64))
				g.Arts.Duel.arrow(self,b.p,n,c,1.0,b.kind==-6)
				if b.kind in [-5,-8,-6,-10]:
					draw_line(b.p-n*46,b.p-n*17,Color(c,0.42),1)
					for s in [-1,1]:
						var tail:Vector2=b.p-n*24
						var start:Vector2=tail+n.orthogonal()*s*5
						g.Arts.Duel.lance(self,start,tail-n*(23+8*sin(b.age*24)),Color(c,0.62),1.8)
						if b.kind==-6: draw_line(start,b.p+n.orthogonal()*3*s,c,1)
				continue
			draw_line(b.p-n*34,b.p,Color(c,0.5),3 if b.strong else 1)
			light(b.p,27,c)
			if b.kind in [-3,-4]:
				c=g.ACCENTS[g.hero] if b.kind==-3 else g.Arts.COLOR[g.weapon]
				draw_line(b.p-n*39,b.p,Color(c,0.8),6)
				draw_line(b.p-n*25,b.p,Color.WHITE,2)
				draw_circle(b.p,6,c)
				draw_circle(b.p,3,Color.WHITE)
				sigil(b.p,11,c)
			elif b.kind==7:
				draw_circle(b.p,7,c)
				draw_circle(b.p,4,Color.WHITE)
				draw_arc(b.p,13,t*8,t*8+4.7,24,c,2)
			elif b.kind==4:
				draw_line(b.p-n*22,b.p,c,4)
				draw_line(b.p-n*16,b.p,Color.WHITE,2)
				if b.strong: draw_circle(b.p,6,c)
			elif g.hero>=2:
				var r := 8 if b.strong else 5
				draw_line(b.p,b.p-n*28,Color("615bffc8"),r)
				draw_circle(b.p,r,Color("ff3b74") if g.hero==3 else Color("8972ff"))
				draw_circle(b.p,r*0.66,Color("caffff"))
				draw_arc(b.p,r+3,t*14,t*14+4.4,18,c,1.5)
				if b.strong:
					draw_line(b.p-Vector2(13,0),b.p+Vector2(13,0),Color.WHITE,1)
					draw_line(b.p-Vector2(0,13),b.p+Vector2(0,13),Color.WHITE,1)
			elif g.hero==1:
				g.Arts.Duel.arrow(self,b.p,n,c,1.0)
			else:
				draw_arc(b.p,24,n.angle()-1.48,n.angle()+1.48,28,GOLD,6)
				draw_arc(b.p,26,n.angle()-1.38,n.angle()+1.38,28,Color.WHITE,2)
		else:
			if b.kind==-22:
				light(b.p,24,Color("ff5826bc"))
				for j in 4:
					var base:Vector2=b.p+Vector2(-n.x*j*6,10)
					var peak:=base+Vector2(n.x*7,-20+4*j)
					g.Arts.Duel.lance(self,base,peak,Color("ff6342"),4)
					draw_line(base,peak,GOLD,1.3)
				continue
			if b.kind==-21:
				g.Arts.Duel.arrow(self,b.p,b.v,RED,1.0,true)
				continue
			var c := RED if g.rage else VIOLET
			for i in 7: draw_circle(b.p-n*i*4,8-i,Color(c,0.7-i*0.1))
			light(b.p,26,c)
			draw_circle(b.p,10 if b.strong else 7,Color("4a1048"))
			draw_arc(b.p,8,t*10,t*10+4,22,c,2)
			draw_circle(b.p,4,Color("fff0ff"))
	for f in g.fx:
		if f.type=="spark":
			draw_line(f.p,f.p-f.v*0.048,Color(f.c,minf(1,f.life*6)),2 if f.life>0.18 else 1)

	# Warning zones are drawn last on the effects canvas. Character sprites
	# are children above this pass, keeping hands and silhouettes visible.
	if g.mode in ["fight","pause"]:
		if g.arcade.mob_wave:
			for e in g.arcade.crowd: e.warning(self)
		elif g.encounter.actor!=null:
			if g.bhp>0: g.encounter.actor.warning(self,g)
		else: telegraph()
		g.oaths.paint(self,g)

func selection():
	for i in 4:
		var x := 92+152*i
		var c: Color = g.ACCENTS[i]
		var selected: bool=g.hero==i
		var pos := Vector2(x,226)
		shadow(pos,44)
		light(pos-Vector2(0,48),86,Color(c,0.55 if selected else 0.15))
		if selected:
			var center := pos-Vector2(0,52)
			draw_arc(center,61,0,TAU,96,Color(c,0.72),1)
			draw_arc(center,58,0,TAU,96,Color(c,0.47))
			for a in 32:
				var dir := Vector2.from_angle(a*TAU/32+t*0.13)
				draw_line(center+dir*54,center+dir*(65 if a%4==0 else 58),c,1)
			for j in 11:
				var d := Vector2.from_angle(j*TAU/11-t*0.27)
				draw_circle(center+d*61,1.4,c)
			for s in [-1,1]:
				draw_line(pos+Vector2(s*6,0),pos+Vector2(s*71,0),c,2)
		var color := Color(1.11,1.08,1.05) if selected else Color("d6cbd9")
		Pose.draw(self,i,pos,1 if i<2 else -1,2.32,color,true)

func player():
	var pos: Vector2=g.p
	var dir: int=g.face
	var elf: int=g.hero
	var accent: Color=g.ACCENTS[elf]
	var tint := Color(1.08,1.06,1.04)
	if g.inv>0 and g.attack=="" and int(t*19)%2: tint.a=0.58
	shadow(Vector2(pos.x,g.arena.floor_below(g,pos.x,pos.y) if !g.grounded else pos.y),13)
	if g.buff>0 and g.mode=="fight":
		if elf>=2:
			for i in g.orbs:
				light(g.orbit(i),14,accent)
				draw_circle(g.orbit(i),3,Color.WHITE)
		else:
			if elf==0:
				for s in [-1,1]:
					draw_arc(pos-Vector2(0,22),26,s*PI/2-0.48,s*PI/2+0.48,12,Color(accent,0.7),1)
			else:
				for i in 3:
					var q:=pos+Vector2(-dir*(10+fmod(t*90+14*i,31)), -8-i*10)
					draw_line(q,q+Vector2(dir*9,-3),Color(MINT,0.72),1)
	Pose.draw(self,elf,pos,dir,1.0,tint)

func sigil(center,r,c):
	for n in [0.82,1.0]:
		draw_arc(center,n*r,0,TAU,72,Color(c,0.75),1)
	for j in 6:
		var a := t*0.8+j*TAU/6
		var d := Vector2.from_angle(a)
		draw_line(center+d*r*0.82,center+Vector2.from_angle(a+TAU/3)*r*0.82,Color(c,0.48))
		draw_circle(center+d*r,2,c)

func draw_boss():
	var pos: Vector2=g.boss+g.clash.displacement(g)
	var dir: int=g.bface
	var center := pos-Vector2(0,54)
	var c := RED if g.rage else VIOLET
	if g.mode=="win":
		armed[4].material.set_shader_parameter("contact_flash",0.0)
		if g.end_time<0.92:
			armed[4].display(8,Pose.boss_frame(g),12,pos,dir,1.94,Color(1,1,1,1-g.end_time))
			draw_arc(center,g.end_time*134,0,TAU,96,Color(GOLD,1-g.end_time),2)
		return
	shadow(Vector2(pos.x,285),34)
	light(center,78,Color("251440d4"))
	if g.rage:
		var growth: float=1 if g.phase!="shift" else smoothstep(0.23,0.67,1-g.timer/g.span)
		wings(center,growth)
	sigil(center,46+sin(t*3)*2,c)
	var f:=Pose.boss_frame(g)
	var focus:=pos+Pose.Combat.anchor(8,f,true)*Vector2(dir,1)*1.94
	if g.phase in ["charge","active","shift"]:
		var k: float=1-g.timer/g.span
		light(focus,48,c)
		sigil(focus,8+14*k,c)
		for i in 12:
			var d := Vector2.from_angle(i*2.41+t*2)
			draw_circle(focus+d*fposmod(i*11-t*70,46),1,c)
	var tint:=Color(1.05,1.03,1.10) if !g.rage else Color(1.19,0.92,0.98)
	if g.phase=="charge" and g.timer<0.24:
		var radius: float=10+g.timer*190
		for i in 4:
			var v:=Vector2.from_angle(PI/4+i*PI/2)
			g.Arts.Duel.lance(self,center+v*(radius+13),center+v*radius,GOLD,2.4)
	var pulse:float=smoothstep(0.0,0.081,g.bhurt)
	if g.phase in ["charge","active"]: pulse*=0.44
	armed[4].material.set_shader_parameter("contact_flash",pulse*0.58)
	armed[4].display(8,f,12 if g.rage else 4,pos,dir,1.94,tint)

func wings(center: Vector2,growth: float):
	if growth<0.04: return
	# Animate each feather separately so the silhouette also moves between casts.
	for side in [-1,1]:
		for j in 7:
			var base := center+Vector2(side*12,15)
			var tilt := -0.73+j*0.195+sin(t*4.7-j*0.39)*0.13
			var reach := (95-j*6)*growth
			var d := Vector2(side*cos(tilt),sin(tilt))
			var edge: Vector2 = d.orthogonal()*side
			var tip := (base+d*reach).round()
			var mid := base+d*reach*0.54
			var points := PackedVector2Array([base,mid-edge*9,tip,mid+edge*5])
			draw_colored_polygon(points,Color("3a0e2a").lerp(Color("8d153e"),float(j)/8))
			draw_polyline(PackedVector2Array([base,mid-edge*9,tip]),Color("ff4972"),1.3)
			draw_line(mid,tip,Color("ba213e"))
			if j%2==0: light(tip,16,Color("ff285566"))

func telegraph():
	var charge: bool=g.phase=="charge"
	var k: float=clampf(1-g.timer/g.span,0,1)
	var c := RED if g.rage else VIOLET
	var center: Vector2=g.boss-Vector2(0,46)
	if g.phase=="shift":
		draw_rect(Rect2(-10,-10,660,380),Color(0.04,0.01,0.11,sin(k*PI)*0.63))
		sigil(center,55+110*k,RED)
		light(center,177,Color(RED,0.65))
		for i in 42:
			var d := Vector2.from_angle(i*TAU/42+t*0.08)
			var r := 44+fposmod(i*17-t*204,180)
			draw_line(center+d*r,center+d*(r+22),Color(RED,sin(k*PI)*0.57),2)
		if k>0.65:
			var r := (k-0.65)*840
			draw_arc(center,r,0,TAU,128,Color(GOLD,1-k),4)
		return
	if !charge and g.phase!="active": return
	var wave := 0.85+0.12*sin(18*t)
	var warning := Color("ff526a")
	match g.move:
		"柱":
			for x in g.marks:
				if charge:
					draw_rect(Rect2(x-26,88,52,197),Color(warning,0.11+0.12*k))
					for side in [-26,26]:
						draw_line(Vector2(x+side,88),Vector2(x+side,285),Color(warning,wave),2)
						draw_line(Vector2(x+side,257),Vector2(x+side,285),Color("ffead1"),1)
					draw_rect(Rect2(x-26,281,52,4),warning)
					draw_rect(Rect2(x-26*k,276,52*k,3),GOLD)
					for i in 4:
						var y := 280-fposmod(t*58+i*24,96)
						draw_polyline(PackedVector2Array([Vector2(x-7,y),Vector2(x,y-5),Vector2(x+7,y)]),warning,2)
				else:
					pillar_fire(x,k,c)
		"光","冲":
			var rush: bool=g.move=="冲"
			var a: float=187 if rush else 244
			var left: float=minf(g.origin.x,g.target.x)-36 if rush else 0
			var right: float=maxf(g.origin.x,g.target.x)+36 if rush else 640
			if charge:
				draw_rect(Rect2(left,a,right-left,285-a),Color(warning,0.08+0.14*k))
				for y in [a,283]:
					draw_line(Vector2(left,y),Vector2(right,y),Color(warning,wave),2)
				for j in range(0,20):
					var x := left+fposmod(j*34+g.bface*t*85,right-left)
					var y := (a+285)/2
					draw_polyline(PackedVector2Array([Vector2(x,y-6),Vector2(x+g.bface*7,y),Vector2(x,y+6)]),warning,2)
			elif !rush:
				beam(Vector2(0,265),Vector2(640,265),21,k,c)
			else:
				light(center,65,RED)
				draw_arc(center,37,0,TAU,54,RED,4)
		"弹":
			if charge:
				var aim: Vector2=(g.target-center).normalized()
				var n := 3 if g.rage else 2
				for i in range(-n,n+1):
					var d := aim.rotated(i*0.31)
					draw_dashed_line(center,center+d*410,Color(c,0.3+k*0.5),1,5)
					draw_circle(center+d*(64-33*k),3+k*3,c)

func beam(a,b,r,k,c):
	var d: Vector2=(b-a).normalized()
	draw_line(a,b,Color(c,0.26),r*2.6)
	draw_line(a,b,Color(c,0.85),r*2)
	draw_line(a,b,Color("fff2cc"),r*(1.36-k*0.7))
	for i in 23:
		var p: Vector2=a.lerp(b,fposmod(i*0.145+t*3,1))+d.orthogonal()*sin(t*52+i*23)*r*1.18
		draw_line(p,p+d*13,Color.WHITE,2)




func pillar_fire(x: float,k: float,c: Color):
	var rise := smoothstep(0,0.12,k)
	var height := 197*rise
	var w := 26.0*(1-smoothstep(0.79,1,k)*0.54)
	var base := Vector2(x,285)
	light(base-Vector2(0,68),98,c)
	for i in 13:
		var side := (i-6)/6.0
		var h := height*(1-0.36*absf(side)+0.08*sin(35*t+i*17))
		var color := c.lerp(Color("ff843c"),0.55) if absf(side)>0.46 else Color("ffbe60")
		var foot := base+Vector2(side*w,0)
		draw_colored_polygon(PackedVector2Array([
			foot-Vector2(5,0),foot+Vector2(5,0),
			foot+Vector2(4+sin(i+t*19)*6,-h*0.64),
			foot+Vector2(sin(i+t*13)*13,-h),
			foot+Vector2(-4+sin(i+t*19)*6,-h*0.64)
		]),color)
	for i in 14:
		var y := fposmod(i*16+t*265,191)
		var pos := base+Vector2(sin(4*i+t*9)*(26+y*0.07),-y)
		draw_line(pos,pos-Vector2(0,6),GOLD,2)
	var f := int(t*24+x)%20
	draw_texture_rect_region(FIRE,Rect2(x-50,139,100,146),Rect2(f%4*96,f/4*96,96,96),Color(1.5,0.8,1.0,0.6))
	draw_colored_polygon(PackedVector2Array([base-Vector2(w*0.7,0),base+Vector2(w*0.7,0),base+Vector2(sin(t*20)*9,-height*0.83)]),Color("fff6c9"))
	light(base-Vector2(0,31),67,Color("ffb321cc"))

func objects():
	var chest := Vector2(65,285)
	var shrine := Vector2(576,285)
	if !g.chest: light(chest-Vector2(0,14),32,Color("ffb638a0"))
	draw_rect(Rect2(52,272,26,13),Color("24152a"))
	draw_rect(Rect2(54,274,22,9),Color("974933"))
	var y := 263 if !g.chest else 255
	draw_rect(Rect2(52,y,26,9),Color("2d1830"))
	draw_rect(Rect2(54,y+2,22,5),Color("cf7150"))
	for x in [55,72]:
		draw_rect(Rect2(x,273,3,10),GOLD)
		draw_rect(Rect2(x,y+1,3,7),GOLD)
	draw_rect(Rect2(62,270,6,7),GOLD)
	draw_rect(Rect2(64,272,2,3),Color("321a26"))
	for i in 3:
		draw_rect(Rect2(563+i*3,281-i*4,26-i*6,4),Color("53465e"))
		draw_line(Vector2(563+i*3,281-i*4),Vector2(589-i*3,281-i*4),GOLD)
	var center := shrine-Vector2(0,27+sin(3*t)*2)
	var c := MINT if !g.shrine else Color("70627a")
	if !g.shrine:
		light(center,36,Color(MINT,0.7))
		draw_arc(center,14,t*2,t*2+5,36,c)
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-11),center+Vector2(6,0),center+Vector2(0,11),center-Vector2(6,0)]),c)
	draw_line(center-Vector2(0,6),center+Vector2(0,5),Color.WHITE,2)
