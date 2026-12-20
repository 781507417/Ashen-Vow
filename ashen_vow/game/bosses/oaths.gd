extends RefCounted
# Optional modifiers for formal hunts. Every subset has its own clear time.
const FILE="user://hunt_oaths.cfg"
const NAMES=["追魂","暗潮","残灯"]
const TIPS=["每招放出后，1 秒后落枪追击原位置","每 9 秒暗潮漫过地面，跳上高处避开","第三次直接受伤即败，格挡余伤不计"]
const COLORS=[Color("ff91bc"),Color("9eaaff"),Color("ffc079")]
var records:=ConfigFile.new()
var mask:=0
var lives:=3
var spear:=-1.0
var target:=0.0
var tide:=0.0
var tide_hit:=false
var record:=""

func load_times():
	if FileAccess.file_exists(FILE):records.load(FILE)

func reset():
	mask=0
	lives=3
	spear=-1
	tide=0
	tide_hit=false
	record=""

func begin(bits:int):
	reset()
	mask=bits

func label()->String:
	var words:=PackedStringArray()
	for j in 3:
		if mask&(1<<j):words.append(NAMES[j])
	return " · ".join(words)

func key(hero:int,boss:int,bits:int)->String:
	return "%d_%d_%d"%[hero,boss,bits]

func best(hero:int,boss:int,bits:int)->float:
	return records.get_value("times",key(hero,boss,bits),0.0)

func total(hero:int)->int:
	var n:=0
	for id in 4:
		for bits in range(1,8):
			if best(hero,id,bits)>0:n+=1
	return n

func complete(g):
	if !mask:return
	var id:int=g.encounter.id
	var previous:=best(g.hero,id,mask)
	var fresh:bool=previous<=0 or g.elapsed<previous
	if fresh:
		records.set_value("times",key(g.hero,id,mask),g.elapsed)
		if !g.testing and records.save(FILE)!=OK:
			record="本次通关 · 纪录写入失败"
			return
	record=("首次立誓" if previous<=0 else "刷新纪录" if fresh else "誓约达成")+"    最快 %.2f 秒    职业印记 %d / 28"%[best(g.hero,id,mask),total(g.hero)]

func wound()->bool:
	if !(mask&4):return false
	lives=maxi(0,lives-1)
	return lives==0

func mark(g):
	if mask&1:
		target=clampf(g.p.x,25,615)
		spear=1.0
		g.sound.play("oath_spear",-1)

func cancel_mark():
	spear=-1

func tick(g,dt:float):
	if !mask:return
	if g.phase=="shift":
		spear=-1
		tide=0
		tide_hit=false
		return
	if spear>-.24:
		var old:=spear
		spear-=dt
		if old>0 and spear<=0:
			g.sound.play("quake",-6)
			g.burst(Vector2(target,282),COLORS[0],7)
			if g.contact.incoming(g,Rect2(target-22,46,44,239)):
				g.damage(17,null,0,"bypass")
				if g.mode!="fight":return
	if !(mask&2):return
	var old_tide:=tide
	tide=fmod(tide+dt,9.0)
	if tide<old_tide:tide_hit=false
	if old_tide<5.7 and tide>=5.7:g.sound.play("warning_tide",-4)
	if tide>=7.2 and !tide_hit and g.contact.incoming(g,Rect2(0,255,640,30)):
		tide_hit=true
		g.damage(21,null,0,"bypass")

func paint(a,g):
	if !mask or g.mode not in ["fight","pause"] or g.phase=="shift":return
	if mask&2 and tide>=5.7:
		var k:=clampf((tide-5.7)/1.5,0,1)
		var c:Color=COLORS[1]
		a.draw_rect(Rect2(0,255,640,30),Color(c,.39 if k>=1 else .11))
		a.draw_dashed_line(Vector2(0,255),Vector2(640,255),Color(c,.75),1,5)
		for x in range(0,640,4):
			var y:=roundf(285-k*30+1.6*sin(.14*x+g.clock*9))
			a.draw_rect(Rect2(x,y,4,286-y),Color("5447bf",.55))
			a.draw_rect(Rect2(x,y,4,2),c)
			if x%32==0:a.draw_line(Vector2(x,y),Vector2(x+3,y-4),Color.WHITE)
	if mask&1 and spear>-.24:
		var x:=target
		var k:=clampf(1-spear,0,1)
		var c:Color=COLORS[0]
		a.draw_rect(Rect2(x-22,46,44,239),Color(c,.08+.11*k))
		for s in [-1,1]:
			a.draw_line(Vector2(x+22*s,46),Vector2(x+22*s,285),Color(c,.75))
			a.draw_line(Vector2(x+22*s*k,280),Vector2(x,280),c,3)
		var tip:=Vector2(x,96+189*smoothstep(.77,1,k))
		g.Arts.Duel.lance(a,tip-Vector2(0,63),tip,c,9)
		a.draw_line(Vector2(x,58),tip,Color("fff9da"),2)
		if spear<=0:a.draw_rect(Rect2(x-22,46,44,239),Color(c,(.24+spear)*2))

func hud(a,g):
	if !mask:return
	a.txt(label(),122,82,16,a.GOLD)
	if mask&4:
		for j in 3:a.diamond(103+j*19,101,6,COLORS[2] if j<lives else Color("69404a"),j<lives)
	if mask&2:
		a.txt("暗潮  %.1f"%maxf(0,7.2-tide) if tide<7.2 else "暗潮涌起",122,129,15,COLORS[1])
