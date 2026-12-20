extends RefCounted
# Test pilot. Drive ordinary commands only, leaving all fight state to gameplay.
var g
func _init(scene):
	g=scene

func key(code,pressed:=true):
	var e:=InputEventKey.new()
	e.keycode=code
	e.pressed=pressed
	g._input(e)

func select(w:int,id:int):
	g.arcade.leave(g)
	g.hero=w/3
	g.gear.books[g.hero].worn[0]=w%3
	g.test_axis=0
	g.test_fire=false
	g.trials.show(g)
	key(KEY_1+id)

func drive(n:int):
	g.test_fire=false
	g.test_axis=0
	if g.mode!="fight":return
	var x:float=g.boss.x-g.p.x
	var gap:float=absf(x)
	var bow:bool=g.weapon in [3,4]
	if g.hp<=g.max_hp-38 and g.potion_cd<=0: key(KEY_1)
	if n%60==9 and g.quick.cd[4]<=0: key(KEY_5)
	if g.hurt>0 or g.freeze>0 or g.dash>0:return
	if g.phase=="charge" and g.move in ["潜渊噬咬","陨铁重锤","蚀骨毒沼"] and g.timer/g.span<0.62:
		var at:float=g.encounter.actor.anvil if g.move=="陨铁重锤" else g.encounter.actor.aim
		if absf(at-g.p.x)<69:
			g.test_axis=1 if at<320 else -1
			return
	if g.phase=="active" and g.move=="裂岩突进" and gap<165 and g.grounded:
		key(KEY_SPACE)
		return
	if gap>(248 if bow else 34) or g.face*x<0: g.test_axis=signi(roundi(x))
	if g.phase=="shift" or g.targets().is_empty() or x*g.face<0: return
	if g.grounded and g.attack=="":
		if g.art_cd[0]<=0 and g.energy>=22 and (bow or gap<85):
			key(KEY_U)
			return
		if g.art_cd[1]<=0 and g.energy>=48 and (bow or gap<80):
			key(KEY_P)
			return
		if g.skill_cd<=0 and g.energy>=35 and (bow or gap<69):
			key(KEY_O)
			return
	g.test_fire=gap<(416 if bow else 52)
