extends RefCounted

var save_path := "user://relics_1.save"
const CLASSES := [[0,1,2],[3,4,5],[6,7],[8]]
# IDs address cells of the shared material atlas. They are independent of animation IDs.
const FINISH := ["霜银","熔岩","鎏金","翡翠","雷晶","赤铜","冰晶","蔷薇","青金","黑曜","日耀","碧潮","龙鳞","翠焰","月华","夜空"]
const DEFAULT_SKIN := [0,1,6,3,5,7,8,4,7]
const TYPES := ["单手剑","巨剑","长剑","长弓","机关弩","双匕首","法杖","水晶球","蚀月镰"]
const CHAINS := ["快斩 · 回挑 · 横切","蓄力重斩 · 裂地震波","前刺 · 横扫 · 双连刺","平射 · 双矢 · 跃空三箭","点射 · 连射 · 爆裂重矢","突刺 · 反手 · 交叉 · 双切","星弹 · 双星 · 陨星","环星 · 回旋 · 三重星链","弧斩 · 双月 · 断魂"]
const GOODS := ["绯红药剂","湛蓝药剂","月晶"]
const PRICES := [22,16,55]
const PRISM:="夺招棱镜"
const SLOTS := ["武器","护甲","鞋履","饰品","幸运符","杂物"]
const COLORS := [Color("f6f5f2"),Color("66ee96"),Color("62afff"),Color("cd94ff"),Color("ff88c6"),Color("ffda66"),Color("ff713c")]
const RANK := ["普通","精良","稀有","史诗","首领专属","传说","暗金"]
const UNIQUE := [
	["蚀月之瞳",3,"暴击时回复 4 资源 · 每秒一次"],
	["血羽印",4,"命中破绽时恢复 5 生命 · 冷却 3 秒"],
	["炉心战铠",1,"技能霸体期间减伤 35%"],
	["裂城指环",3,"重击对蓄力中的首领增伤 25%"],
	["停星沙漏",5,"精准防御或闪避使 U 冷却缩短 2 秒"],
	["逆时吊坠",4,"命中破绽使 P 冷却缩短 1 秒 · 每秒一次"],
	["骨螭疾履",2,"精准防御或闪避后加速 35% · 3 秒"],
	["碧髓护心",1,"生命低于一半时减伤 15%"]
]
const BASE := ["attack","armor","move","damage","heal","regen"]
const PREFIX := ["雾隐","长夜","黎明","秘银","星辰","永霜","绯红","月蚀","远古","幽蓝","曙光"]
const TITLES := ["","胸甲","行靴","指环","护符","沙漏"]
const POOLS := [
	["physical","magic","leech","haste","power","damage"],
	["hp","stamina","mana","reflect","recovery"],
	["triple","blink","wind"],
	["critical","leech","haste","damage","power"],
	["evade","recovery","heal"],
	["regen","cdr","hp","recovery","evade","damage"]
]
# Each stat is expressed in whole points, or percentage points for % units.
const FIELDS := {
	attack=["攻击力",4,12,""], armor=["防御力",2,5,""], move=["移动速度",6,15,"%"],
	jump=["跳跃力",4,10,"%"], hp=["生命上限",12,30,""], stamina=["体力上限",14,32,""],
	mana=["魔法上限",15,40,""], physical=["物理暴击",6,15,"%"], magic=["魔法暴击",6,15,"%"],
	critical=["全系暴击",4,10,"%"], power=["暴击伤害",18,40,"%"], haste=["攻击速度",7,17,"%"],
	damage=["伤害",4,13,"%"], leech=["吸血",2,6,"%"], reflect=["反伤",20,55,"%"],
	evade=["闪避几率",4,10,"%"], recovery=["生命恢复",1,2," / 秒"], heal=["3  主动治疗",20,39,""],
	regen=["资源恢复",8,25,"%"], cdr=["技能冷却缩减",6,16,"%"],
	triple=["解锁三段跳",1,1,""], blink=["4  短距冲刺",1,1,""], wind=["闪避或精准格挡后加速 35% · 2 秒",1,1,""]
}
var books := []
var persistent := false
var slot := 0
var index := 0
var rng := RandomNumberGenerator.new()

func setup(save_enabled: bool):
	persistent=save_enabled
	if !persistent: rng.seed=342
	if persistent and FileAccess.file_exists(save_path):
		var file := FileAccess.open(save_path,FileAccess.READ)
		if file:
			var data=file.get_var(false)
			if data is Array and data.size() in [3,4]:
				books=data
	var before:=books.size()
	for h in range(before,CLASSES.size()):
		var book := {bag=[],worn=[0,0,0,0,0,0],shards=4,quality_version=2}
		for s in 6:
			var initial := {title="旅人"+noun(h,s),rank=0,mods={}}
			initial.mods[BASE[s]]=FIELDS[BASE[s]][1]
			if s==2: initial.mods.jump=4
			var items := [initial]
			for n in 3:
				var item=roll(h,s,1+n%2,CLASSES[h][(n+1)%CLASSES[h].size()] if s==0 else -1)
				if s==2:
					for ability in POOLS[2]: item.mods.erase(ability)
					item.mods[POOLS[2][n]]=1
				items.append(item)
			book.bag.append(items)
		books.append(book)
	if migrate() or before!=books.size(): save()

func save():
	if !persistent: return
	var file := FileAccess.open(save_path,FileAccess.WRITE)
	if file: file.store_var(books)
	else: push_error("无法写入装备存档")

func noun(h,s):
	return TYPES[CLASSES[h][0]] if s==0 else TITLES[s]

func roll(h,s,rank,kind=-1):
	if s==0 and kind<0: kind=CLASSES[h][rng.randi_range(0,CLASSES[h].size()-1)]
	var title: String=PREFIX[rng.randi_range(0,PREFIX.size()-1)]+(TYPES[kind] if s==0 else TITLES[s])
	var item := {title=title,rank=rank,mods={},kind=kind,level=0}
	var keys := []
	if s<3: keys.append(BASE[s])
	var pool: Array=POOLS[s].duplicate()
	if s==2: keys.append("jump")
	if s==0: pool.erase("physical" if h>=2 else "magic")
	if s==1: pool.erase("stamina" if h>=2 else "mana")
	var count := mini(pool.size(),mini(rank,3)+int(s>=3))
	if s==2: count=1
	for i in count: keys.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	for key in keys:
		var f: Array=FIELDS[key]
		var floor_ratio:float=[0.0,0.0,0.12,0.22,0.32,0.42,0.66][rank]
		var low:=roundi(lerpf(f[1],f[2],floor_ratio))
		item.mods[key]=rng.randi_range(low,f[2])
	if s==0 and h<books.size(): stamp(books[h],item)
	return item

func stamp(book,item):
	# Prefer an unused finish within this weapon class. A repeated drop must
	# never change the appearance of the items already in the inventory.
	var available := range(FINISH.size())
	var last := -1
	for old in book.bag[0]:
		if old.kind==item.kind and old.has("skin"):
			last=old.skin
			available.erase(last)
	var id: int=DEFAULT_SKIN[item.kind]
	if last>=0:
		if available.is_empty():
			available=range(FINISH.size())
			available.erase(last)
		id=available[posmod(hash(item.title+str(book.bag[0].size())),available.size())]
	item.skin=id

func migrate() -> bool:
	var changed := false
	for h in books.size():
		var book=books[h]
		if !book.has("quality_version"):
			for group in book.bag:
				for item in group:
					item.rank=[0,1,3,5][item.rank]
			book.quality_version=2
			changed=true
		if book.has("gold"): continue
		changed=true
		book.gold=300
		book.potions=[3,3]
		book.skills=[0,0,0]
		var found := []
		for s in 6:
			for item in book.bag[s]:
				item.level=0
				if s==0:
					if !item.has("kind"):
						item.kind=1 if h==0 and item.title.ends_with("大剑") else CLASSES[h][0]
					found.append(item.kind)
				else: item.kind=-1
		for kind in CLASSES[h]:
			if !kind in found: book.bag[0].append(roll(h,0,1,kind))
	for book in books:
		# Append only: the existing equipped indices must remain valid.
		if !book.bag[3].any(func(it):return it.get("prism",false)):
			book.bag[3].append({title=PRISM,rank=3,kind=-1,level=0,prism=true,echo=-1,charged=false,mods={damage=7,critical=6}})
			changed=true
		for item in book.bag[0]:
			if !item.has("skin"):
				stamp(book,item)
				changed=true
	return changed

func weapon(h):
	return equipped(h,0).get("kind",CLASSES[h][0])

func effective(item,k):
	if FIELDS[k][1]==FIELDS[k][2]: return item.mods[k]
	var boost := 2 if k in ["attack","hp","mana","stamina","heal"] else 1
	return item.mods[k]+item.level*boost

func icon_id(s,item):
	return item.kind if s==0 else s+7

func describe(key,value):
	var f: Array=FIELDS[key]
	if f[1]==f[2]: return f[0]
	return "%s  +%d%s"%[f[0],value,f[3]]

func equipped(h,s):
	var book=books[h]
	return book.bag[s][book.worn[s]] if book.worn[s]>=0 else {}

func selected(h):
	return books[h].bag[slot][index]

func browse(h,ds,di):
	var old := slot
	slot=posmod(slot+ds,6)
	var book=books[h]
	if old!=slot: index=maxi(book.worn[slot],0)
	index=posmod(index+di,book.bag[slot].size())

func focus_slot(h,s):
	slot=s
	index=maxi(0,books[h].worn[s])

func toggle(h):
	var worn=books[h].worn
	worn[slot]=-1 if worn[slot]==index else index
	save()

func forge_rank()->int:
	return 5 if rng.randf()<0.12 else rng.randi_range(1,3)

func forge(h):
	var book=books[h]
	if book.shards<1: return {}
	book.shards-=1
	return reward(h,slot,forge_rank())

# Attribute grade follows the unenhanced roll. Fixed abilities have a single tier.
func grade(item,k)->int:
	var f=FIELDS[k]
	if f[1]==f[2]: return 0
	return clampi(roundi(3.0*(item.mods[k]-f[1])/(f[2]-f[1])),0,3)

func affix_text(item,k)->String:
	var t:=grade(item,k)
	return (["Ⅰ ","Ⅱ ","Ⅲ ","Ⅳ "][t] if FIELDS[k][1]!=FIELDS[k][2] else "")+describe(k,effective(item,k))

func boss_loot(h,id):
	var normal=reward(h,rng.randi_range(0,5),6 if rng.randf()<0.10 else 5,false)
	var result=[normal]
	if rng.randf()<0.20:
		var uid:int=id*2+rng.randi_range(0,1)
		var unique=reward(h,UNIQUE[uid][1],4,false)
		unique.title=UNIQUE[uid][0]
		unique.relic=uid
		result.append(unique)
	save()
	return result

func reward(h,s,rank,persist:=true):
	var item=roll(h,s,rank)
	var bag=books[h].bag[s]
	bag.append(item)
	slot=s
	index=bag.size()-1
	if persist: save()
	return item

func stats(h,preview=false):
	var a := {relics=[]}
	for key in FIELDS: a[key]=0
	for s in 6:
		var item=equipped(h,s)
		if preview and s==slot:
			item=selected(h) if index!=books[h].worn[s] else {}
		if !item.is_empty():
			if item.has("relic"): a.relics.append(item.relic)
			for k in item.mods: a[k]+=effective(item,k)
	a.hp+=[120,95,86,101][h]
	a.stamina+=100
	a.mana+=120
	a.power+=150
	a.physical+=a.critical
	a.magic+=a.critical
	a.attack+=[24,18,26,23][h]
	return a

func cost(item):
	return 35+item.level*20

func enhance(h):
	var item=selected(h)
	var book=books[h]
	if item.level>=5: return "已达到强化上限"
	if book.gold<cost(item): return "金币不足"
	book.gold-=cost(item)
	item.level+=1
	save()
	return "强化成功 · "+item.title+" +%d"%item.level

func reroll(h,k):
	var item=selected(h)
	var pool: Array=POOLS[slot].duplicate()
	if !k in pool or !item.mods.has(k): return "基础属性不能重铸"
	if books[h].shards<=0: return "月晶不足"
	if slot==0: pool.erase("physical" if h>=2 else "magic")
	if slot==1: pool.erase("stamina" if h>=2 else "mana")
	for other in item.mods:
		if other!=k: pool.erase(other)
	if pool.size()>1: pool.erase(k)
	var next=pool[rng.randi_range(0,pool.size()-1)]
	var f=FIELDS[next]
	var n := rng.randi_range(f[1],f[2])
	if next==k and n==item.mods[k]: n=f[1] if n==f[2] else n+1
	var updated := {}
	for field in item.mods:
		if field==k: updated[next]=n
		else: updated[field]=item.mods[field]
	item.mods=updated
	books[h].shards-=1
	save()
	return "重铸成功 · "+FIELDS[next][0]

func buy(h,id):
	var b=books[h]
	if b.gold<PRICES[id]: return "金币不足"
	b.gold-=PRICES[id]
	if id==2: b.shards+=1
	else: b.potions[id]+=1
	save()
	return "已购入 "+GOODS[id]

func price(item):
	return 12+item.rank*10+item.level*12

func sell(h):
	if selected(h).get("prism",false): return "夺招棱镜为绑定饰品"
	var b=books[h]
	if b.worn[slot]==index: return "请先卸下这件装备"
	if b.bag[slot].size()<=1: return "每个部位至少保留一件"
	if slot==0:
		var kind=selected(h).kind
		if b.bag[0].filter(func(i): return i.kind==kind).size()<=1:
			return "已保留该武器类型的最后一件"
	var n=price(selected(h))
	b.gold+=n
	b.bag[slot].remove_at(index)
	if b.worn[slot]>index: b.worn[slot]-=1
	focus_slot(h,slot)
	save()
	return "售出成功 · 金币 +%d"%n

func learn(h,id):
	var b=books[h]
	var lv=b.skills[id]
	if lv>=5: return "已达到技能上限"
	if b.gold<45+25*lv: return "金币不足"
	b.gold-=45+25*lv
	b.skills[id]+=1
	save()
	return "研习成功 · 等级 %d"%b.skills[id]
