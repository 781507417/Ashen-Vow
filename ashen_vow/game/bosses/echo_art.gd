extends RefCounted
# A captured crest is spent on a free-standing spectral attack. The wielder
# can continue to move, attack, guard or dodge while it plays out.
const Smith=preload("res://game/bosses/ember.gd")
const Clock=preload("res://game/bosses/orrery.gd")
const Maw=preload("res://game/bosses/wyrm.gd")
const Cels=preload("res://game/cels.gd")
const NAMES=["镜月回镰","熔炉合击","逆时星落","潜渊噬咬"]
const RELEASE=[[.26,.56],[.30,.53],[.28,.37,.46,.55,.64],[.35]]
const POWER=[[57,72],[67,76],[23,23,23,23,30],[149]]
const TONE=[Color("f6a4ff"),Color("ffb359"),Color("7cfbff"),Color("98ffc4")]
const PEARL=Color("ffffe1")
var stored:=-1
var charged:=false
var source:=-1
var origin:=Vector2.ZERO
var target:=Vector2.ZERO
var face:=1
var age:=0.0
var fired:=0
var bonus:=1.0
var glow:=0.0
var catch_from:=Vector2.ZERO
var pending:=false
var released:=0
var inherited:=0

var bound:=false

func bind(g):
	var item:Dictionary=g.gear.equipped(g.hero,3)
	var has_prism:bool=item.get("prism",false)
	if has_prism==bound:return
	bound=has_prism
	stored=item.get("echo",-1) if bound else -1
	charged=stored>=0 and item.get("charged",false)
	pending=false
	glow=0
	catch_from=Vector2.ZERO
	source=-1

# Unspent charges are sealed on victory. Firing a sealed charge consumes
# it even if this attempt ends in defeat. Practice uses its own gear copy.
func seal(g):
	if !bound:return
	var item:Dictionary=g.gear.equipped(g.hero,3)
	if !item.get("prism",false):return
	if item.echo==stored and item.charged==charged:return
	item.echo=stored
	item.charged=charged
	g.gear.save()

func capture(g):
	if !bound:return
	if stored<0: stored=g.encounter.id
	else: charged=true
	catch_from=g.boss-Vector2(0,45)
	glow=.56
	g.precision_ready=maxf(g.precision_ready,1.2)

func invoke(g)->bool:
	if !bound or stored<0 or g.arcade.mob_wave or g.bhp<=0: return false
	pending=true
	return true

func tick(g,dt:float):
	glow=maxf(0,glow-dt)
	if g.phase=="shift" or g.bhp<=0:
		source=-1
		return
	if source<0 and pending and g.hurt<=0 and g.enemy_body(null).has_area() and (g.rage or g.phase=="open" or g.bhp*2>g.boss_cap):
		source=stored
		pending=false
		age=0
		fired=0
		origin=g.p-Vector2(0,31)
		target=g.enemy_body(null).get_center()
		face=1 if origin.x<=target.x else -1
		var cross:bool=source!=g.encounter.id
		bonus=(1.28 if cross else 1.0)*(1.18 if charged else 1.0)
		stored=-1
		charged=false
		seal(g)
		released+=1
		if cross: inherited+=1
		g.sound.play(["resolve_3","release_forge","release_dial","release_bone"][source])
		g.burst(origin,TONE[source],10)
	if source<0:return
	age+=dt
	var body:Rect2=g.enemy_body(null)
	if body.has_area() and (age<.20 or source==2):target=body.get_center()
	while fired<RELEASE[source].size() and age>=RELEASE[source][fired]:
		var n:=fired
		fired+=1
		var half:Vector2=[Vector2(66,36),Vector2(41,49),Vector2(13,22),Vector2(54,68)][source]
		var box:=Rect2(target-half,half*2)
		if g.contact.debug:g.contact.zones.append(box)
		g.sound.play(["swing_8","quake","swing_2","heavy_5"][source],-3)
		if !body.has_area() or !box.intersects(body):continue
		var finish:bool=fired>=RELEASE[source].size()
		g.clash.detached=true
		g.strike(null,roundi(POWER[source][n]*bonus),body.intersection(box).get_center(),finish,false,false,-1,true)
		g.clash.detached=false
		if finish and g.mode=="fight": g.shake=maxf(g.shake,4)
		if g.mode!="fight":return
	if age>.91: source=-1

func paint(a,g):
	if g.bhp<=0:return
	if stored>=0:
		var v:Vector2=g.p+Vector2(-g.face*18,-45+sin(g.clock*6)*3)
		var c:Color=TONE[stored]
		if glow>0 and catch_from!=Vector2.ZERO:
			var k:=1-glow/.56
			for j in 3:
				var tip:Vector2=catch_from
				for i in 9:
					var u:=smoothstep(.085,.74,k-i*.018-j*.065)
					var q:=catch_from.lerp(v,u)+Vector2(0,-sin(u*PI)*(40+18*j))
					if i>0: a.draw_line(tip,q,Color(c,(1-i*.095)*.90),1.0)
					else: a.draw_rect(Rect2(q.round(),Vector2(2,2)),PEARL)
					tip=q
		a.light(v,17+5*glow,Color(c,.65))
		for r in (2 if charged else 1):
			a.draw_arc(v,7+r*4,g.clock*3+r*PI,g.clock*3+4.6+r*PI,16,c,1)
		a.draw_colored_polygon(PackedVector2Array([v+Vector2(0,-6),v+Vector2(4,0),v+Vector2(0,6),v+Vector2(-4,0)]),c)
		a.draw_rect(Rect2(v.round()-Vector2.ONE,Vector2(2,2)),PEARL)
	if source<0:return
	var t:=age
	var c:Color=TONE[source]
	var fade:float=smoothstep(0,.12,t)*(1-smoothstep(.62,.91,t))
	var mix:=Color(c,fade*.85)
	if t<.24:
		var k:=clampf(t/.21,0,1)
		var end:=origin.lerp(target,k)-Vector2(0,48*sin(k*PI))
		a.light(end,23,mix)
		for i in 9:
			var j:=maxf(0,k-i*.029)
			var q:=origin.lerp(target,j)-Vector2(0,48*sin(j*PI))
			a.draw_rect(Rect2(q.round(),Vector2(3,2)),Color(c,1-i*.102))
	var ring:=18+smoothstep(.14,.66,t)*45
	for i in 4:
		var angle:=i*PI*.5+t*4
		a.draw_arc(target,ring,angle,angle+1.1,16,Color(c,fade*.58),1)
	match source:
		0:
			# A spectral double lunges through and sweeps back.
			var u:=smoothstep(.09,.41,t)-smoothstep(.43,.69,t)
			var d:=face if t<.42 else -face
			var foot:=target+Vector2((u-.5)*192*face,31-14*sin(PI*u))
			var f:=168+mini(23,int(t*54)) if t<.42 else 192+mini(23,int((t-.42)*63))
			var cel:=Cels.placement(8,f)
			var rect:Rect2=cel[1][0]
			a.draw_set_transform(foot.round(),0,Vector2(d,1)*cel[3]*1.43)
			a.draw_texture_rect_region(Cels.SHEETS[cel[0]],Rect2(rect.position-cel[2],rect.size),rect,Color(1.48,.93,1.62,.82*fade))
			a.draw_set_transform(Vector2.ZERO)
			for j in 2:
				var k:=clampf((t-.15-.29*j)/.28,0,1)
				var start:=k*2.3+PI*j
				a.draw_arc(target,53,start,start+PI*.81,36,Color(c,sin(PI*k)),5)
				a.draw_arc(target,56,start,start+PI*.81,36,Color(PEARL,sin(PI*k)),1.5)
		1:
			Smith.build_iron()
			for s in [-1,1]:
				var d:float=116-96*smoothstep(.12,.30,t)+47*smoothstep(.32,.45,t)-45*smoothstep(.45,.53,t)+56*smoothstep(.56,.9,t)
				var q:=target+Vector2(s*d,-32+32*smoothstep(.11,.30,t))
				a.light(q,44,Color(c,fade*.42))
				for j in 3:
					var h:=q+Vector2(s*12,-12+12*j)
					a.draw_line(h,h+Vector2(s*(d*.4+14),0),mix,2)
				for j in 4:
					var angle:=j*PI*.5+t*6
					a.draw_arc(q,32,angle,angle+1.08,12,Color(PEARL,.85*fade),1.4)
				Smith.gauntlet(a,q,-s,1.55,sin(t*12)*.2,.8,fade,Color(.43,1.68,2.65))
		2:
			for j in 5:
				var k:=smoothstep(.1+.09*j,.28+.09*j,t)
				if k>=1:continue
				var v:=Vector2.from_angle(-PI*.5+(j-2)*.54)
				var q:=target+v*(1-k)*111
				a.draw_line(q,q+v*30,mix,2)
				Clock.part(a,7,q,.94,v.angle()-PI*.5,1.0,Color(1.6,1.9,2.3,fade))
		3:
			var lift:=smoothstep(.07,.35,t)-smoothstep(.5,.85,t)
			for s in [-1,1]:
				var jaw:=target+Vector2(s*(103-78*lift),90-75*lift)
				Maw.render(a,jaw,-s,.67,g.clock,Color(.56,1.32,1.10,.82*fade),.66*(1-smoothstep(.29,.37,t)),.91*(1-lift),0,11,0)
