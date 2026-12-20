extends RefCounted
# Combat-only hotkeys. Cooldowns belong to slots so replacing an item never
# refreshes its active effect. Charm and blink retain their original affix gates.
const LABELS=["红药","蓝药","治疗","短冲","淬锋","护身","踏空","回转","聚气"]
const SLOTS=[-1,-1,4,2,0,1,2,3,5]
const COOLDOWN=[5.0,5.0,12.0,1.2,12.0,14.0,7.0,18.0,15.0]
var cd=[0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var edge:=0.0
var guard:=0.0

func tick(g,dt):
	for i in range(4,9): cd[i]=maxf(0,cd[i]-dt)
	guard=maxf(0,guard-dt) if unlocked(g,5) else 0
	edge=maxf(0,edge-dt) if unlocked(g,4) else 0

func delay(g,i):
	if i==7 and g.echo.bound:return 0.0
	if i<=1: return g.potion_cd
	if i==2: return g.heal_cd
	if i==3: return g.blink_cd
	return cd[i]

func unlocked(g,i):
	if i==2: return g.stats.heal>0
	if i==3: return g.stats.blink>0
	return i<2 or !g.gear.equipped(g.hero,SLOTS[i]).is_empty()

func activate(g,i):
	if g.mode!="fight" or g.pack.page!="" or g.panel: return
	if i<2:
		g.message(g.drink(i))
		return
	if !unlocked(g,i):
		g.message(["需装备主动治疗词条","需装备短冲词条"][i-2] if i<=3 else "需穿戴"+g.gear.SLOTS[SLOTS[i]])
		return
	if i==7 and g.echo.bound:
		if g.arcade.mob_wave:g.message("夺招棱镜仅在首领战生效")
		elif !g.echo.invoke(g):g.message("破势打断首领连招可夺招")
		return
	if delay(g,i)>0:
		g.message(LABELS[i]+"冷却中")
		return
	if i==2:
		g.use_charm()
		return
	if g.hurt>0 or g.dash>0 or g.guard.active: return
	match i:
		3:
			if !g.can_evade() or !g.spend(12): return
			g.cancel_for_defense()
			g.air.dodged=!g.grounded
			g.air.active=false
			g.blink_cd=COOLDOWN[i]
			g.dash=0.115
			g.inv=maxf(g.inv,0.15)
			g.vel=Vector2.ZERO
			g.attack=""
			g.sound.play("dash")
			return
		4: edge=4.0
		5: guard=3.0
		6:
			if g.grounded:
				g.message("在空中使用踏空")
				return
			g.vel.y=-255
			g.sound.play("jump")
		7:
			if maxf(g.skill_cd,g.art_cd[0])<=0:
				g.message("武器技和职业技均已就绪")
				return
			g.skill_cd=maxf(0,g.skill_cd-1.6)
			g.art_cd[0]=maxf(0,g.art_cd[0]-1.6)
		8:
			if g.energy>=g.capacity:
				g.message("资源已满")
				return
			g.energy=minf(g.capacity,g.energy+30)
	cd[i]=COOLDOWN[i]
	g.burst(g.p-Vector2(0,18),g.ACCENTS[g.hero],8)
	g.message(["淬锋  ·  四秒内伤害 +15%","护身  ·  三秒内减伤 35%","踏空","回转  ·  U / O 冷却缩短 1.6 秒","聚气  ·  资源 +30"][i-4])
	g.sound.play("select")
