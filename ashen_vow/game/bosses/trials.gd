extends RefCounted
# Training configuration stays independent from the six arcade options.
const TIPS=["散射离手后反弹，躲过接续的火柱。","重锤留下灼地，水幕可以将其熄灭。","星雨停摆时找空隙，收招贴近可削韧。","毒潭净化后远离诱饵，引它撞墙削韧。"]
const SWITCH=Rect2(95,596,376,46)
var oath_page:=false
var bits:=1
const DIFFICULTY=[0.65,1.0,1.48]
const OPEN=Rect2(701,618,256,60)
const SELECT=Rect2(965,506,241,72)
const HUNT=Rect2(550,586,290,65)
const START=Rect2(867,584,335,65)
const STAGE=Rect2(92,537,183,43)
const SKILL=Rect2(290,537,183,43)
var choice:=1
var level:=1
var boost:=false
var phase_two:=false

func show(g,contracts:=false):
	oath_page=contracts
	g.refuge()
	g.mode="trials"
	g.get_node("Stage/Refuge").visible=false
	g.get_node("Stage/Crypt").arena=choice
	g.get_node("Stage/Crypt").queue_redraw()
	g.sound.play("select")

func input(g,key,click,mouse)->bool:
	if key==KEY_Y and (g.mode in ["haven","menu","arcade"] or g.arcade.training or g.hunt):
		show(g,g.oaths.mask!=0)
		return true
	if click and g.mode=="haven" and OPEN.has_point(mouse):
		show(g)
		return true
	if click and g.mode=="menu" and Rect2(957,581,278,58).has_point(mouse):
		show(g)
		return true
	if g.mode!="trials": return false
	var old:=choice
	var old_level:=level
	if key in [KEY_ESCAPE,KEY_H,KEY_Y]:
		g.refuge()
		return true
	if key==KEY_TAB:
		g.menu()
		return true
	if key==KEY_T:
		g.arcade.lobby(g)
		return true
	if key==KEY_C or (click and SWITCH.has_point(mouse)):
		oath_page=!oath_page
		g.sound.play("select")
		return true
	if oath_page:
		for j in 3:
			if key==[KEY_J,KEY_K,KEY_L][j] or (click and Rect2(560,380+j*54,608,46).has_point(mouse)):
				bits^=1<<j
				g.sound.play("select")
				return true
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (click and Rect2(701,578,320,66).has_point(mouse)):
			g.challenge(choice,bits)
			return true
	if key==KEY_J or (click and HUNT.has_point(mouse)):
		g.challenge(choice)
		return true
	if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] or (click and START.has_point(mouse)):
		g.arcade.begin(g,true)
		return true
	if key in [KEY_W,KEY_UP]: choice=posmod(choice-1,4)
	if key in [KEY_S,KEY_DOWN]: choice=(choice+1)%4
	if !oath_page and key in [KEY_A,KEY_LEFT]: level=posmod(level-1,3)
	if !oath_page and key in [KEY_D,KEY_RIGHT]: level=(level+1)%3
	if key>=KEY_1 and key<=KEY_4: choice=key-KEY_1
	if click:
		for i in 4:
			if Rect2(86,149+i*94,392,82).has_point(mouse): choice=i
		if !oath_page and SELECT.has_point(mouse): level=posmod(level+(-1 if mouse.x<1085 else 1),3)
	if !oath_page and (key==KEY_U or (click and SKILL.has_point(mouse))):
		boost=!boost
		g.sound.play("select")
	if !oath_page and (key==KEY_K or (click and STAGE.has_point(mouse))):
		phase_two=!phase_two
		g.sound.play("select")
	if choice!=old or level!=old_level:
		g.sound.play("select")
		g.get_node("Stage/Crypt").arena=choice
		g.get_node("Stage/Crypt").queue_redraw()
	return true

func render(a,g):
	var accent:Color=g.Encounter.COLOR[choice]
	a.draw_rect(Rect2(0,0,1280,720),Color("070712ba"))
	a.plaque(640,361,1180,638,Color("986343"),Color("0e0b1bce"))
	for x in [65,1215]:
		for y in [53,668]: a.stamp(x,y,536,0,36,36)
	a.draw_rect(Rect2(503,87,1,544),Color("87664c"))
	a.rule(282,94,172,102)
	a.txt("誓 约 挑 战" if oath_page else "首 领 试 炼",282,106,34,a.BONE,a.title)
	a.txt(g.NAMES[g.hero]+"   /   "+g.gear.TYPES[g.weapon],282,136,16,g.ACCENTS[g.hero])
	for i in 4:
		var y:=190+i*94
		var hot:=i==choice
		var c:Color=g.Encounter.COLOR[i]
		var hover:=Rect2(86,y-41,392,82).has_point(a.get_local_mouse_position())
		a.plaque(282,y,392,82,c if hot else a.GOLD if hover else Color("604552"),Color("1e172b").lerp(c,0.13) if hot else Color("161321"))
		var center:=Vector2(149,y)
		a.draw_circle(center,34,Color("0a0913"))
		a.draw_arc(center,34,0,TAU,40,Color(c,.88 if hot else .39),1.5)
		for side in [-1,1]: a.diamond(149+side*50,y,3,c)
		portrait(a,g,i,center,.49 if i==0 else .43,0.18)
		a.txt(g.Encounter.NAMES[i],291,y-1,24,a.BONE if hot else a.DIM,a.title)
		a.txt(g.Encounter.TYPE[i],291,y+25,15,c)
		a.keycap(str(i+1),434,y,28)
		if hot:
			for d in [-1,1]: a.diamond(282+d*195,y,5,c)
	a.plaque(283,619,376,43,a.GOLD if SWITCH.has_point(a.get_local_mouse_position()) else Color("876444"),Color("221a29"))
	a.txt("C    切换到首领试炼" if oath_page else "C    切换到誓约挑战",283,626,18,a.GOLD)
	a.txt("W / S  选择    Esc  返回" if oath_page else "W / S  选择    A / D  练习难度    Esc  返回",282,666,15,a.DIM)
	if oath_page:
		contracts(a,g,accent)
		return
	for i in 2:
		var r:Rect2=[STAGE,SKILL][i]
		var p:=r.get_center()
		var enabled:=phase_two if i==0 else boost
		a.plaque(p.x,p.y,r.size.x,r.size.y,a.GOLD if enabled or r.has_point(a.get_local_mouse_position()) else Color("886657"),Color("2c1d30"))
		a.txt(("K   二阶段开场" if phase_two else "K   全程战斗") if i==0 else ("U   满级技能" if boost else "U   当前技能"),p.x,p.y+6,17,a.GOLD if enabled else a.BONE)
	a.rule(862,97,286,118,accent)
	a.txt(g.Encounter.PLACES[choice],862,108,30,a.BONE,a.title)
	var p:=Vector2(862,276)
	a.draw_texture_rect(g.get_node("Stage/Crypt").glow,Rect2(p-Vector2(238,200),Vector2(476,400)),false,Color(accent,0.32))
	for radius in [129,136]:
		a.draw_arc(p,radius,0,TAU,144,Color(accent,0.32),1.3)
	for i in 48:
		var v:=Vector2.from_angle(i*TAU/48+g.clock*.073)
		a.draw_line(p+v*132,p+v*(146 if i%6==0 else 137),Color(accent,0.67),2)
	for i in 32:
		var v:=Vector2.from_angle(i*2.4+g.clock*.12)
		a.draw_rect(Rect2((p+v*(118+i%5*12)).round(),Vector2(2,2)),Color(accent,0.75))
	portrait(a,g,choice,p,2.0,g.clock)
	for j in 2:
		var slot:=choice*2+j
		var x:=613 if j==0 else 1111
		var center:=Vector2(x,273)
		a.draw_circle(center,35,Color("180e21"))
		a.draw_arc(center,36,0,TAU,40,Color("a65976"),1.5)
		a.Items.equipment(a,{"relic":slot},0,center,61)
		a.txt(g.gear.UNIQUE[slot][0],x,336,18,g.gear.COLORS[4])
		a.txt(g.gear.SLOTS[g.gear.UNIQUE[slot][1]],x,359,15,a.DIM)
	a.txt("E   "+g.arena.GUIDE[choice],862,459,20,a.MINT)
	a.txt(TIPS[choice],862,493,19,a.DIM)
	a.txt("练习生命  %d"%roundi(g.Encounter.HPS[choice]*DIFFICULTY[level]),649,551,19,accent)
	a.txt(g.Encounter.PHASE[choice]+"  ·  半血",852,551,17,a.DIM)
	a.plaque(1082,544,215,42,Color("9f7653"),Color("171123"))
	a.txt("‹     "+g.arcade.LEVEL[level]+"     ›",1082,551,20,a.GOLD)
	a.plaque(695,618,282,54,a.GOLD if HUNT.has_point(a.get_local_mouse_position()) else Color("b97b4f"),Color("352131"))
	a.txt("J    正式挑战",695,625,22,a.GOLD,a.title)
	a.txt("标准 · 满血 · 20% 专属掉落",695,661,15,Color("ff98c8"))
	a.txt("临时背包 · 可调参数 · 无掉落",1033,661,15,a.DIM)
	a.stamp(1033,618,138,111 if START.has_point(a.get_local_mouse_position()) else 76,144,32)
	a.txt("Enter    自由练习",1033,625,22,a.GOLD,a.title)

func contracts(a,g,accent):
	var o=g.oaths
	a.txt("职业印记    %d / 28"%o.total(g.hero),282,551,20,a.GOLD)
	for j in range(1,8):
		var won:bool=o.best(g.hero,choice,j)>0
		var x:=146+j*34
		a.diamond(x,576,7,a.GOLD if won else Color("74576a"),won)
		if j==bits:a.diamond(x,576,11,accent,false)
	a.rule(862,95,286,118,accent)
	a.txt(g.Encounter.PLACES[choice],862,107,30,a.BONE,a.title)
	var p:=Vector2(862,224)
	a.draw_texture_rect(g.get_node("Stage/Crypt").glow,Rect2(p-Vector2(220,145),Vector2(440,290)),false,Color(accent,.33))
	for r in [93,100]:a.draw_arc(p,r,0,TAU,104,Color(accent,.45),1.5)
	portrait(a,g,choice,p,1.42,g.clock)
	a.txt("E   "+g.arena.GUIDE[choice],862,359,18,a.MINT)
	for j in 3:
		var y:=403+j*54
		var lit:bool=(bits&(1<<j))!=0
		var color:Color=o.COLORS[j]
		var hover:=Rect2(560,y-23,608,46).has_point(a.get_local_mouse_position())
		a.plaque(864,y,608,46,color if lit else a.GOLD if hover else Color("685164"),Color("1d1228").lerp(color,.12 if lit else .0))
		a.keycap("JKL"[j],594,y)
		a.txt(o.NAMES[j],657,y+7,20,color if lit else a.DIM,a.title)
		a.txt(o.TIPS[j],909,y+6,16,a.BONE if lit else a.DIM)
		a.diamond(1137,y,7,color if lit else a.DIM,lit)
	var best:float=o.best(g.hero,choice,bits)
	a.txt(("此组合最快   %.2f 秒"%best if best>0 else "叠加任意誓约，首胜点亮一枚职业印记") if bits else "未选择誓约，按普通难度挑战",862,564,17,a.GOLD)
	a.stamp(862,610,138,76,144,32)
	a.txt("Enter    开始挑战",862,618,22,a.GOLD,a.title)
	a.txt("正式挑战    ·    消耗实际药剂    ·    专属掉率 20%",862,664,16,a.DIM)

func portrait(a,g,id:int,p:Vector2,scale:float,t:float):
	if id==0:
		var cel:Array=a.CELS.placement(8,int(t*11)%16)
		var rect:Rect2=cel[1][0]
		a.draw_set_transform(p+Vector2(0,58*scale),0,Vector2(-2.5,2.5)*cel[3]*scale)
		a.draw_texture_rect_region(a.CELS.SHEETS[cel[0]],Rect2(rect.position-cel[2],rect.size),rect)
		a.draw_set_transform(Vector2.ZERO)
	else:
		g.Encounter.SCRIPTS[id].emblem(a,p,scale,t)
