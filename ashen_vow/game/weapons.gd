extends RefCounted

# Authored attack seconds advance on a player-only clock. Travel scales
# horizontal displacement in real time, independently of the animation rate.
const ATTACK_RATE:=0.75
const ATTACK_TRAVEL:=0.70

# Durations, release instants and damage packets share one timeline with the renderer.
const TEMPO := [
	[0.48,0.54,0.68], [0.98,1.16], [0.59,0.66,0.84], [0.61,0.75,0.89],
	[0.63,0.78,1.02], [0.39,0.42,0.46,0.57], [0.45,0.54,0.65], [0.50,0.57,0.68],[0.44,0.55,0.69]
]
const HITS := [
	[[24],[26],[39]], [[50],[54,18]], [[29],[33],[24,27]], [[19],[13,13],[12,12,12]],
	[[24],[12,12,12],[44]], [[15],[16],[19],[15,17]], [[26],[16,16],[43]], [[27],[18,18],[15,15,15]],[[30],[19,17],[52]]
]
const RELEASE := [0.38,0.56,0.39,0.46,0.37,0.36,0.36,0.32,0.37]
const RANGE := [72,98,124,0,0,49,0,0,86]
const INK := [Color("ffce75"),Color("ff6336"),Color("88e8ff"),Color("77feb9"),Color("ffbf6e"),Color("ff4975"),Color("86dfff"),Color("d991ff"),Color("ff5481")]

const Cels=preload("res://game/cels.gd")
const SKILL_START=[0.18,0.17,0.16,0.20]
const SKILL_GAP=[0.0,0.106,0.096,0.065]
const SKILL_LENGTH=[0.63,0.82,0.67,0.65]

static func beat(w,c,i) -> float:
	return RELEASE[w]+i*(0.21 if HITS[w][c].size()==3 else 0.28)

static func frame_at(_w,c,k,skill=false) -> int:
	if skill: return 144+roundi(clampf(k,0,1)*23)
	return 80+c*16+roundi(clampf(k,0,1)*15)

static func anchor(w,f,grip=false) -> Vector2:
	return Cels.anchor(w,f,grip)

static func launch(w,c,i) -> Vector2:
	return anchor(w,frame_at(w,c,beat(w,c,i)))

const HEAVY_TIME=[0.82,1.27,0.96,1.01,1.12,0.74,0.94,1.03,1.06]
const HEAVY_HIT=[0.53,0.62,0.55,0.67,0.60,0.46,0.56,0.58,0.59]
const HEAVY_POWER=[53,98,66,49,69,25,55,51,71]

static func heavy(g):
	var w: int=g.weapon
	var k: float=g.swing/g.duration
	var n: int=g.fired
	if n>=(2 if w==5 else 1) or k<HEAVY_HIT[w]+0.21*n: return
	g.fired+=1
	var t: Vector2=g.boss-Vector2(0,40)
	var p: Vector2=g.p-Vector2(0,23)
	var damage: int=HEAVY_POWER[w]
	var dir: int=g.face
	g.sound.stroke(w,true)
	if RANGE[w]:
		if w==1:
			g.shake=3
			g.burst(g.p+Vector2(dir*41,-4),INK[w],13)
		g.contact.open(g,g.ranked(damage,0),w!=5 or n==1)
	else:
		var source: Vector2=g.p+anchor(w,256+roundi(k*23))*Vector2(dir,1)
		var aim: Vector2=g.forward_aim(source,t)
		g.shots(source,aim*([774,865,0,478,422][w-3]),damage,true,true,w)
		g.burst(source,INK[w],6)

static func tick(g):
	var w: int=g.weapon
	var c: int=g.combo-1
	var k: float=g.swing/g.duration
	var hits: Array=HITS[w][c]
	var finisher: bool=g.combo==TEMPO[w].size()
	if g.fired>=hits.size(): return
	var contact:=beat(w,c,g.fired)
	if k<contact: return
	var i: int=g.fired
	var raw: int=hits[i]
	var strong: bool=finisher and i==hits.size()-1
	if g.strikes<=i:
		g.strikes+=1
		g.sound.stroke(w,strong)
		if RANGE[w]:
			if w==1:
				g.shake=3
				g.burst(g.p+Vector2(39*g.face,0),INK[w],14)
	if RANGE[w]:
		if w==1 and i==1:
			g.shots(g.p+Vector2(g.face*27,-10),Vector2(g.face*371,0),raw,true,true,w)
		else:
			g.contact.open(g,g.ranked(raw,0),strong or w==1)
	else:
		var source: Vector2=g.p+launch(w,c,i)*Vector2(g.face,1)
		var aim: Vector2=g.boss-Vector2(0,40)
		var speed: float=[0,0,0,485,675,0,380,325][w]
		if w==6 and finisher: source=Vector2(g.boss.x+60*g.face,13)
		if w==7:
			if finisher: source=g.boss+Vector2.from_angle(-PI*0.82+i*0.94)*108-Vector2(0,35)
			source=source.clamp(Vector2(8,16),Vector2(630,280))
		var dir: Vector2=source.direction_to(aim) if w>=6 and finisher else g.forward_aim(source,aim)
		if w==3: dir=dir.rotated((i-(hits.size()-1)/2.0)*0.066)
		g.shots(source,dir*speed,raw,true,strong,w)
		g.burst(source,INK[w],4)
	g.fired+=1
