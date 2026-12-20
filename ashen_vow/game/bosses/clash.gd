extends RefCounted
# The first move uses the encounter's own rotation. A linked move keeps its
# original telegraph, targeting and collider, but skips the long idle.
const LINKS={
	"弹":["柱","冲"], "柱":["冲","光"], "冲":["光","弹"], "光":["弹","柱"],
	"裂城拳":["陨铁重锤","双拳焚地"], "陨铁重锤":["裂城拳","双拳焚地"], "双拳焚地":["裂城拳","陨铁重锤"],
	"停摆星雨":["逆行时针","回溯刻印"], "逆行时针":["回溯刻印","停摆星雨"], "回溯刻印":["停摆星雨","逆行时针"],
	"潜渊噬咬":["蚀骨毒沼","骨刺扫地"], "蚀骨毒沼":["骨刺扫地","裂岩突进"], "骨刺扫地":["潜渊噬咬","裂岩突进"], "裂岩突进":["骨刺扫地","潜渊噬咬"]
}
var route:Array=[]
var index:=-1
var poise:=0
const ENDURANCE=[12,14,12,13]
var cap:=12
var pulse:=0.0
var drift:=0.0
var strength:=0.0
var stagger:=0.0
var seal:=0.0
var last_hit:=-1.0
var last_flash:=-1.0
var last_kind:=0
var earned:=0
var detached:=false

func live()->bool:
	return index>=0 and index<route.size()

func more()->bool:
	return live() and index+1<route.size()

func clear():
	route.clear()
	index=-1
	poise=0

func choose(g,opener:String)->String:
	if more():
		index+=1
	else:
		route=[opener,LINKS[opener][0]]
		if g.rage: route.append(LINKS[opener][1])
		index=0
		cap=ENDURANCE[g.encounter.id]+(4 if g.rage else 0)+mini(4,earned*2)
		poise=mini(poise,cap-1)
	return route[index]

func timing(g,next:String,seconds:float)->float:
	if next=="shift":
		clear()
		drift=0
		stagger=0
		strength=0
	if !live(): return seconds
	if next=="charge" and index>0:
		return maxf(.62,seconds*(.78 if g.rage else .83))
	if next in ["recover","wait"] and g.phase in ["active","recover"]:
		if more():
			return .13 if next=="recover" else .09
		if next=="wait":
			# Keep pressure between volleys. Slow weapons get more than one
			# sequence to reach a break, without banking a full bar.
			route.clear()
			index=-1
			poise=maxi(0,poise-2)
			return seconds+.19
	return seconds

func tick(dt:float):
	pulse=maxf(0,pulse-dt)
	stagger=maxf(0,stagger-dt)
	seal=maxf(0,seal-dt)
	var k:=1-pulse/.27
	drift=strength*sin(k*PI*1.53)*(1-k)*(1-k)*2.05 if pulse>0 else 0.0

func displacement(g)->Vector2:
	if g.bhp<=0:return Vector2.ZERO
	return Vector2(roundf(drift),roundf(-absf(drift)*.34))

func react(g,point:Vector2,kind:int,side:int):
	if kind!=4 and g.elapsed-last_flash<.16 and kind!=3:return
	last_flash=g.elapsed
	last_kind=kind
	pulse=.27
	strength=[0,6,5,8,11][kind]*side
	if g.phase=="active": strength*=.45
	g.rupture.hit(g,point,kind,side)
	g.freeze=maxf(g.freeze,[0.0,.058,.038,.062,.085][kind])
	g.shake=maxf(g.shake,[0,3,2,4,5][kind])
	# Brief flinch outside released attacks. Never move the tell ahead of its box.
	if kind!=4 and g.phase in ["wait","charge","recover"] and seal<=0:
		stagger=[0.0,.082,.05,.115][kind]
		seal=.85

func strain(g,points:int)->bool:
	if !live() or g.bhp<=0 or g.phase in ["shift","open"] or g.mode!="fight":return false
	poise=mini(cap,poise+points)
	if poise<cap:return false
	g.break_boss(1.52 if !g.rage else 1.28)
	return true

func score_hit(g,point:Vector2,dmg:int,hard:bool,critical:bool,skill:bool,borrowed:bool,side:int):
	var chain:bool=g.hits%6==0
	var kind:=3 if chain else 1 if critical and dmg>=32 else 2 if skill or dmg>=82 else 0
	# Attack weight and timing drive poise. Gear damage and critical rolls
	# affect HP and feedback, never the weight of the same weapon swing.
	if live() and !borrowed and (g.elapsed-last_hit>=.16 or chain):
		last_hit=g.elapsed
		var force:=2 if hard or skill else 1
		if hard and g.phase=="charge" and g.timer<=.32:force+=1
		if chain:force+=1
		if strain(g,force):return
	if kind and (g.elapsed-last_flash>.32 or chain or critical or dmg>=80):
		react(g,point,kind,side)

func interrupt(g):
	if !live():return
	var side:=1 if g.boss.x>=g.p.x else -1
	var mid:Vector2=g.enemy_body(null).get_center()
	if !g.enemy_body(null).has_area():mid=g.boss-Vector2(0,38)
	clear()
	earned+=1
	g.oaths.cancel_mark()
	stagger=0
	for b in g.bolts:
		if !b.friend: b.dispelled=true
	react(g,mid,4,side)
	if !detached: g.echo.capture(g)
