extends RefCounted
# Combat and rendering resolve the same sampled cel, including the mirrored
# origin. A beat owns its own target set, independent of the number of ticks.
const Pose=preload("res://game/pose.gd")
const Cels=preload("res://game/cels.gd")
const Data=preload("res://game/body_data.gd")
enum State { FREE, STARTUP, ACTIVE, RECOVERY, EVADE, HURT, LAND, GUARD, DOWN }
var state:=State.FREE
var packet:={}
var last_edge:=Vector2.ZERO
var field_hits:={}
var last_sound:=-1.0
var debug:=false
var traces:=[]
var art_buffer:=-1
var buffer_left:=0.0
var zones:=[]
var hazards:=[]
var state_time:=0.0

# Earliest point of a swept projectile or edge inside a rectangle.
static func sweep(r:Rect2,a:Vector2,b:Vector2):
	var d:=b-a
	var lo:=0.0
	var hi:=1.0
	for i in 2:
		if is_zero_approx(d[i]):
			if a[i]<r.position[i] or a[i]>r.end[i]: return null
			continue
		var u:float=(r.position[i]-a[i])/d[i]
		var v:float=(r.end[i]-a[i])/d[i]
		lo=maxf(lo,minf(u,v))
		hi=minf(hi,maxf(u,v))
		if hi<lo: return null
	return a+d*lo

static func bounds(w:int,f:int,pos:Vector2,dir:int,scale_factor:=1.0)->Rect2:
	var loc:=Cels.locate(w,f)
	var cel:=Cels.placement(w,f)
	var raw:Rect2=Data.BOXES[loc.x][loc.y]
	var scale:float=cel[3]*scale_factor
	var delta:Vector2=(raw.position-cel[2])*scale
	var size:=raw.size*scale
	if dir<0: delta.x=-delta.x-size.x
	return Rect2((pos+Cels.root_delta(w,f)).round()+delta,size)

func incoming(g,zone:Rect2)->bool:
	if debug: hazards.append(zone)
	return body(g).intersects(zone)

static func body(g)->Rect2:
	var f:=Pose.frame(g,g.clock)
	return bounds(g.weapon,f,g.p,1 if f==312 else g.face)

static func boss_body(g)->Rect2:
	# The boss is drawn at almost 2x. Include the ankle pixels excluded by
	# the lower silhouette quantile, especially during the idle hover.
	return bounds(8,Pose.boss_frame(g),g.boss,g.bface,1.94).grow_individual(1,0,1,5)

func cancel():
	packet.clear()
	traces.clear()
	buffer_left=0
	art_buffer=-1
	field_hits.clear()
	zones.clear()

func open(g,dmg:int,strong:bool,lift:=false):
	var k:float=g.swing/g.duration
	packet={damage=dmg,strong=strong,lift=lift,seen={},until=k+(0.17 if g.air.active else 0.12),start=g.attack}
	var f:=Pose.frame(g,g.clock)
	last_edge=g.p+Cels.root_delta(g.weapon,f-1)+Cels.anchor(g.weapon,f-1)*Vector2(g.face,1)
	field_hits.clear()

func refresh(g):
	var next:=State.FREE
	if g.mode=="lost": next=State.DOWN
	elif g.hurt>0: next=State.HURT
	elif g.dash>0: next=State.EVADE
	elif g.attack!="":
		if !packet.is_empty(): next=State.ACTIVE
		elif g.chain.running():
			match g.chain.phase:
				g.chain.Phase.STARTUP: next=State.STARTUP
				g.chain.Phase.RECOVERY: next=State.RECOVERY
				_: next=State.ACTIVE
		elif g.fired==0: next=State.STARTUP
		elif g.swing>g.duration*0.8: next=State.RECOVERY
		else: next=State.ACTIVE
	elif g.guard.active: next=State.GUARD
	elif g.air.recovery>0: next=State.LAND
	if state!=next:
		state_time=0
		state=next

# Offensive links follow recovery windows. Defensive input is immediate
# and is resolved by Guard.step / try_dash, even during hit stop.
func allows_link(g)->bool:
	refresh(g)
	if state in [State.FREE,State.GUARD,State.LAND]: return true
	return state==State.RECOVERY and !g.air.active and g.chain.running() and g.chain.can_cancel(g,0.68)

func update(g,dt:float):
	traces.clear()
	state_time+=dt
	if g.attack=="" or (!packet.is_empty() and (packet.start!=g.attack or g.swing>g.duration*packet.until)):
		packet.clear()
	refresh(g)
	if state!=State.ACTIVE or packet.is_empty(): return
	var f:=Pose.frame(g,g.clock)
	var flip:=Vector2(g.face,1)
	var root:Vector2=g.p+Cels.root_delta(g.weapon,f)
	var grip:Vector2=root+Cels.anchor(g.weapon,f,true)*flip
	var edge:Vector2=root+Cels.anchor(g.weapon,f)*flip
	var shoulder:=body(g).get_center()
	# Include the visible thrust glint; sweeping between the last two samples
	# covers a fast rotation without extending the entire arc into recovery.
	if g.weapon==2 and g.attack=="normal" and g.combo!=2 and f<144: edge.x+=g.face*23
	var width:=7.0 if g.weapon==1 else 5.0
	traces=[[shoulder,grip],[grip,edge],[last_edge,edge],[grip,last_edge]]
	if g.weapon==8:
		# Crescent head extends back from the tip on the outside of the shaft.
		var tangent:Vector2=grip.direction_to(edge).orthogonal()*g.face
		var hook:Vector2=edge+tangent*19+(edge-grip).normalized()*4
		traces.append([edge,hook])
	last_edge=edge
	for enemy in g.targets():
		if packet.is_empty() or packet.seen.has(enemy): continue
		var r:Rect2=g.enemy_body(enemy)
		if (r.get_center().x-g.p.x)*g.face < -9: continue
		for ray in traces:
			var point=sweep(r.grow(width),ray[0],ray[1])
			if point==null: continue
			packet.seen[enemy]=true
			g.strike(enemy,packet.damage,point,packet.strong,false,packet.lift)
			break

func feedback(g,strong:bool,melee:bool,w:int,armor:bool,critical:bool):
	# One sound and the longest stop per simultaneous group, never additive.
	var stop:=0.056 if strong else 0.024
	if !melee: stop=0.027 if strong else 0.0
	if g.elapsed-last_sound>0.072:
		g.sound.impact(w,armor,critical,strong)
		g.freeze=maxf(g.freeze,stop)
		last_sound=g.elapsed
	elif is_equal_approx(last_sound,g.elapsed):
		g.freeze=maxf(g.freeze,stop)
	g.shake=maxf(g.shake,(3 if strong else 1) if melee else (1 if strong else 0))

func draw(a,g):
	if !debug: return
	a.draw_rect(body(g),Color("71ffd0"),false,1)
	for enemy in g.targets():
		a.draw_rect(g.enemy_body(enemy),Color("ff6d88"),false,1)
	for bolt in g.bolts:
		var radius:=9 if bolt.strong else 6
		a.draw_arc(bolt.p,radius,0,TAU,16,Color("ffd787" if bolt.friend else "ff6d88"))
	for r in hazards: a.draw_rect(r,Color("ff637a"),false,1)
	for r in zones: a.draw_rect(r,Color("ffd787"),false,1)
	for ray in traces:
		a.draw_line(ray[0],ray[1],Color("ffe88f"),2)
