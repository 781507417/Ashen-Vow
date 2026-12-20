extends Node2D

@onready var g = get_parent()
const GOLD := Color("ffd28b")
const BONE := Color("fff0cf")
const DIM := Color("c8b3ad")
const INK := Color("100d1d")
const MINT := Color("80ffde")
const RED := Color("ff6881")
var title := SystemFont.new()
var face := SystemFont.new()
var latin := SystemFont.new()
var t := 0.0
const Items=preload("res://game/items.gd")

const BRASS=preload("res://art/ui/brass.png")
const SKILLS=preload("res://art/ui/skills.png")
const CLASS_ICONS="res://art/ui/professions.png"
var class_icons: Texture2D
var weapon_icons := []
var used_icons := 0
func _ready():
	# Keep icons for the equipped item and the detail panel beside a full page.
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists(CLASS_ICONS): class_icons=load(CLASS_ICONS)
	for i in preload("res://game/backpack.gd").COUNT+2:
		var icon=Items.create_icon()
		add_child(icon)
		weapon_icons.append(icon)
	title.font_names=["KaiTi","STKaiti","Noto Serif CJK SC","SimSun"]
	face.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	latin.font_names=["Georgia","Cambria","Times New Roman"]
	title.font_weight=700
	face.font_weight=500

func txt(s,x,y,size,c=BONE,font=face,align=HORIZONTAL_ALIGNMENT_CENTER,edge=4):
	var w := font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var point := Vector2(roundf(x-w*(0.5 if align==HORIZONTAL_ALIGNMENT_CENTER else (1 if align==HORIZONTAL_ALIGNMENT_RIGHT else 0))),y)
	if edge:
		draw_string_outline(font,point+Vector2(0,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,edge,Color("0b0715de"))
	draw_string(font,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func diamond(x,y,r,c,solid=true):
	var points := PackedVector2Array([Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r),Vector2(x-r,y),Vector2(x,y-r)])
	if solid: draw_colored_polygon(points,c)
	else: draw_polyline(points,c,1.5,true)

func rule(x,y,extent,gap,c=GOLD):
	for d in [-1,1]:
		draw_line(Vector2(x+d*gap,y),Vector2(x+d*extent,y),c,1)
		diamond(x+d*gap,y,3,c)
		diamond(x+d*extent,y,3,c,false)

func plaque(x,y,w,h,c,fill):
	var a := Vector2(x-w*0.5,y-h*0.5)
	var b := Vector2(x+w*0.5,y+h*0.5)
	var n := minf(11,h*0.35)
	var poly := PackedVector2Array([a+Vector2(n,0),Vector2(b.x-n,a.y),Vector2(b.x,a.y+n),b-Vector2(0,n),b-Vector2(n,0),Vector2(a.x+n,b.y),Vector2(a.x,b.y-n),a+Vector2(0,n),a+Vector2(n,0)])
	draw_colored_polygon(poly,fill)
	draw_polyline(poly,c,1.5,true)

func keycap(s,x,y,w=32):
	draw_rect(Rect2(x-w/2,y-13,w,26),Color("1a1424f4"))
	draw_rect(Rect2(x-w/2,y-13,w,26),Color("c09970"),false,1)
	txt(s,x,y+6,16,GOLD,face,HORIZONTAL_ALIGNMENT_CENTER,0)

func _draw():
	for i in used_icons: weapon_icons[i].hide()
	used_icons=0
	t=g.clock
	if g.pack.page!="":
		g.pack.render()
		return
	if g.mode=="trials":
		g.trials.render(self,g)
		return
	if g.mode=="arcade":
		arcade_menu()
		return
	if g.mode=="gift":
		gift_menu()
		return
	if g.mode=="haven":
		haven()
		return
	if g.mode=="menu":
		menu()
		return
	if g.mode!="pause" and (g.mode not in ["win","lost"] or g.end_time<=1.04): hud()
	if g.mode=="pause": overlay("暂 停","P A U S E","继续战斗")
	if g.mode in ["win","lost"] and g.end_time>1.04:
		var win: bool=g.mode=="win"
		overlay(("誓 约 达 成" if g.oaths.mask else "封 印 解 除") if win else "誓 约 破 碎","V I C T O R Y" if win else "D E F E A T","再次挑战")
	

# All brass resources are painted at half viewport resolution. Keep the
# animated fills snapped to the same grid as the hand-drawn frame.
func stamp(x:int,y:int,u:int,v:int,w:int,h:int,tint:=Color.WHITE):
	draw_texture_rect_region(BRASS,Rect2(x-w,y-h,2*w,2*h),Rect2(u,v,w,h),tint)

func menu():
	for i in 126:
		draw_rect(Rect2(0,452+i*2,1280,2),Color(0.038,0.029,0.069,smoothstep(0,56,i)*0.95))
	for y in 148:
		draw_rect(Rect2(0,y,1280,1),Color("0c0919",.91*(1-smoothstep(62,148,y))))
	rule(640,67,354,196,Color("b58151"))
	for d in [-1,1]:
		stamp(640+d*148,67,536,0,36,36)
	txt("烬月之誓",640,84,53,BONE,title)
	txt("A S H E N     V O W",640,117,16,GOLD,latin)
	for i in 4:
		var x:=184+i*304
		var active: bool=g.hero==i
		var color: Color=g.ACCENTS[i] if active else Color("e7d2bc")
		if active:
			var yy:=176+roundi(sin(t*3)*2)*2
			stamp(x,yy,[184,92,138,0][i],265,45,32)
			for side in [-1,1]:
				var a: int=x+side*(41+roundi(cos(t*3)*3))
				draw_rect(Rect2(a-1,yy-3,2,6),color)
				draw_rect(Rect2(a-3,yy-1,6,2),color)
		var yy:=516 if active else 520
		stamp(x,yy,0,127 if active else 76,136,49)
		txt(g.NAMES[i],x,yy-2,31,color,title)
		txt(g.gear.TYPES[g.gear.weapon(i)]+"   ·   "+g.SKILLS[i],x,yy+28,17,BONE if active else DIM)
		if active:
			stamp(x,yy+46,290,290,9,14)
	var mouse:=get_local_mouse_position()
	for i in 4:
		var x:=184+i*304
		var hover:=Rect2(x-138,581,276,58).has_point(mouse)
		var ink:Color=MINT if i==2 else GOLD
		if i==1:
			stamp(x,610,138,111 if hover else 76,144,32)
			txt("空格    誓约挑战",x,618,24,BONE if hover else GOLD,title)
		else:
			plaque(x,610,272,56,ink if hover else Color("966746"),Color("362338") if hover else Color("171321"))
			keycap(["Enter","","T","Y"][i],x-89,610,60 if !i else 34)
			txt(["庇护所","","无限街机","首领试炼"][i],x+15,618,24,ink,title)
			diamond(x+111,610,4,ink)
	draw_rect(Rect2(48,650,1184,1),Color("503344"))
	keycap("B",74,680,32)
	txt("行装",119,686,16,GOLD)
	keycap("A",204,680)
	keycap("D",243,680)
	txt("选角",291,686,16,DIM)
	txt("自选誓约，收集职业印记    ·    B 行装可装备夺招棱镜",663,686,17,BONE)
	txt("M   声音       F11   全屏",1110,686,16,DIM)

const PROFESSION_ROWS=[0,312,610,915,1254]
func profession_region(column:int,row:int) -> Rect2:
	var w:=class_icons.get_width()*0.25
	var y:int=PROFESSION_ROWS[row]
	return Rect2(column*w,y,w,PROFESSION_ROWS[row+1]-y).grow(-5.0)

func skill_icon(id:int,pos:Vector2,tint:Color,slot:int,extent=46):
	var atlas: Texture2D=SKILLS
	var size:=atlas.get_size()*0.25
	var source:=Rect2(Vector2(id%4,id/4)*size,size).grow(-5.0)
	if class_icons and slot in [1,2,3]:
		atlas=class_icons
		source=profession_region(g.hero,[2,0,1][slot-1])
	draw_texture_rect_region(atlas,Rect2(pos-Vector2.ONE*extent*0.5,Vector2.ONE*extent),source,tint)

const PLATE=preload("res://art/ui/impact.png")
const CELS=preload("res://game/cels.gd")

func piece(x:int,y:int,u:int,v:int,w:int,h:int,tint:=Color.WHITE):
	draw_texture_rect_region(PLATE,Rect2(x-w,y-h,w*2,h*2),Rect2(u,v,w,h),tint)

func vitality(x:int,y:int,row:int,value:float,cap:float,trail:float):
	var width:=214
	var half:=8 if row==0 else 7
	piece(x+115,y,232,71 if row==0 else 87,115,half+6)
	var left:=x+8
	draw_rect(Rect2(left,y-half,width,half*2),Color("201326"))
	var pixels:=clampi(roundi(width*value/cap),0,width)
	if trail>value:
		draw_rect(Rect2(left,y-half,clampf(roundf(width*trail/cap),0,width),half*2),Color("f7b572"))
	if pixels>0:
		draw_texture_rect_region(PLATE,Rect2(left,y-half,pixels,half*2),Rect2(232,row*10,pixels*0.5,half))
		draw_rect(Rect2(left+pixels-2,y-half+1,2,2*half-2),Color("ffefcb"))
	for i in range(1,5): draw_rect(Rect2(left+roundf(width*i/5.0),y-half,2,half*2),Color("1f0b294f"))
	if row==0 and value<cap*0.25:
		draw_rect(Rect2(left,y-half,pixels,half*2),Color(1.0,0.72,0.56,0.13+0.11*sin(t*9)))
	piece(x+1,y,56+16*row,264,15,15)
	txt(["生命","体力","魔法"][row],x+17,y+5,13,BONE,face,HORIZONTAL_ALIGNMENT_LEFT,2)
	txt(str(int(value)),x+273,y+6,17,BONE,face,HORIZONTAL_ALIGNMENT_RIGHT,1)
	txt("/"+str(int(cap)),x+279,y+6,14,DIM,face,HORIZONTAL_ALIGNMENT_LEFT,1)

func portrait(x:int,y:int):
	# Sample the native head of a neutral cel. A stepped circular aperture
	# prevents shoulder and weapon pixels escaping the medallion.
	var w:int=[0,3,6,8][g.hero]
	var cel:=CELS.placement(w,0)
	var frame:Rect2=cel[1][0]
	var sheet:Texture2D=CELS.SHEETS[cel[0]]
	var center:Vector2=cel[2]+Vector2([1,0,0,0][g.hero],-37)/float(cel[3])
	var scale:float=cel[3]*3.1
	draw_circle(Vector2(x,y),40,Color("241e36"))
	draw_circle(Vector2(x,y),33,Color(g.ACCENTS[g.hero],0.18))
	for j in range(-38,38,2):
		var dx:=roundf(sqrt(38*38-(j+1)*(j+1)))
		var r:=Rect2(center+Vector2(-dx,j)/scale,Vector2(dx*2,2)/scale).intersection(frame)
		if !r.has_area(): continue
		draw_texture_rect_region(sheet,Rect2(Vector2(x,y)+(r.position-center)*scale,r.size*scale),r)
	piece(x,y,0,236,49,49)

func hotbar():
	var accent:Color=g.ACCENTS[g.hero]
	var stock:Array=g.gear.books[g.hero].potions
	var quiet:=Color("beafb0")
	for i in 44:
		draw_rect(Rect2(0,588+i*3,1280,3),Color(0.038,0.023,0.064,smoothstep(0,32,i)*0.98))
	piece(220,664,0,180,214,52)
	piece(640,664,216,180,204,52)
	piece(1062,664,422,180,218,52)
	portrait(61,664)
	txt(g.NAMES[g.hero],112,643,20,BONE,title,HORIZONTAL_ALIGNMENT_LEFT,2)
	txt(g.gear.TYPES[g.weapon],211,642,15,accent,face,HORIZONTAL_ALIGNMENT_LEFT,1)
	var status: Array=[]
	if g.buff>0: status.append("%.1fs"%g.buff)
	if g.haste_buff>0: status.append("疾行")
	if g.quick.edge>0: status.append("淬锋")
	if g.quick.guard>0: status.append("护身")
	if !status.is_empty(): txt(" ".join(status),414,642,13,accent,face,HORIZONTAL_ALIGNMENT_RIGHT,1)
	elif g.hp<g.max_hp*.25: txt("濒危",410,642,15,RED,face,HORIZONTAL_ALIGNMENT_RIGHT)
	elif g.chain.route!="": txt("第 %d 段"%g.chain.route.length(),410,642,14,quiet,face,HORIZONTAL_ALIGNMENT_RIGHT)
	vitality(104,662,0,g.hp,g.max_hp,g.impact.hp_trail)
	vitality(104,690,2 if g.hero>=2 else 1,g.energy,g.capacity,0)
	var cds: Array=[g.art_cd[0],g.special_cd,g.skill_cd,g.art_cd[1]]
	var cycle:Array=[g.Arts.CD[0],6.0,g.skill_delay(),g.Arts.CD[1]]
	var costs: Array=[g.Arts.COST[0],g.SECOND_COST[g.hero],g.COST[g.hero],g.Arts.COST[1]]
	var names: Array=[g.Arts.NAMES[g.weapon],g.EXTRA[g.hero],g.SKILLS[g.hero],g.Arts.FINALS[g.hero]]
	var focus: String=""
	for i in 4:
		var x:=512+i*94
		var active:bool=g.buff>0 if i==1 else g.attack==["art","","skill","ultimate"][i]
		var ready:bool=cds[i]<=0 and g.energy>=costs[i]
		var hovered:=Rect2(x-51,620,86,83).has_point(get_local_mouse_position())
		var level:=2 if active or hovered else (1 if ready else 0)
		piece(x,651,56+28*level,236,26,26)
		skill_icon([g.weapon,2,0,9+g.hero][i],Vector2(x,651),Color("e8dcce") if ready or active else Color("766884"),[4,3,2,5][i],38)
		if cds[i]>0:
			var h:=roundi(38*clampf(cds[i]/cycle[i],0,1))
			draw_rect(Rect2(x-19,670-h,38,h),Color("0c0818b0"))
			if h>0:draw_rect(Rect2(x-19,670-h,38,1),Color("dfc3f0a3"))
			txt("%.1f"%cds[i],x,657,17,BONE)
		if active:
			for side in [-1,1]: diamond(x+side*23,651,4,accent)
		txt("UIOP"[i],x-37,649,18,GOLD if ready else quiet,face,HORIZONTAL_ALIGNMENT_CENTER,1)
		txt(str(costs[i]),x-37,669,14,RED if g.energy<costs[i] else quiet,face,HORIZONTAL_ALIGNMENT_CENTER,1)
		txt(names[i],x-10,697,15,accent if active else DIM,face,HORIZONTAL_ALIGNMENT_CENTER,1)
		if hovered:
			focus=g.Arts.Duel.TIPS[g.weapon] if i==0 and g.weapon<6 else names[i]+"  ·  "+("魔法" if g.hero>=2 else "体力")+str(costs[i])
	for i in 9:
		var x:=882+45*i
		var wait:float=g.quick.delay(g,i)
		var unlocked:bool=g.quick.unlocked(g,i)
		var enabled:bool=unlocked and wait<=0 and (i>=2 or stock[i]>0)
		var prism:bool=i==7 and g.echo.bound
		if prism:enabled=g.echo.stored>=0 and !g.arcade.mob_wave
		var hover:=Rect2(x-21,621,42,84).has_point(get_local_mouse_position())
		piece(x,662,144+22*(2 if hover else (1 if enabled else 0)),236,20,20)
		var tint:=Color("e8dada") if enabled else Color("6e627c")
		if prism:draw_texture_rect_region(Items.PRISM,Rect2(x-16,646,32,32),Rect2(0,160,40,40),tint)
		elif i in [2,3]: skill_icon(12+i,Vector2(x,662),tint,0,29)
		else:
			var icon:int=[13,14,0,0,16 if g.weapon==8 else g.weapon,8,9,10,12][i]
			Items.paint(self,icon,Vector2(x,662),30,tint)
		txt(str(i+1),x,638,14,GOLD if hover else quiet if unlocked else Color("856f80"),face,HORIZONTAL_ALIGNMENT_CENTER,1)
		if wait>0: txt(str(ceili(wait)),x,668,16,BONE)
		elif i<2: txt(str(stock[i]),x+8,679,13,BONE)
		txt(("回敬" if enabled else "夺招") if prism else g.quick.LABELS[i] if unlocked else "—",x,700,13,MINT if prism and enabled else quiet if unlocked else Color("9c8067"),face,HORIZONTAL_ALIGNMENT_CENTER,1)
		if hover:
			focus=["恢复 40 生命","恢复 60 战斗资源","幸运符 · 主动治疗","鞋 · 短距冲刺","武器 · 4 秒增伤 15%","护甲 · 3 秒减伤 35%","鞋 · 空中再跳一次","饰品 · U 和 O 冷却缩短 1.6 秒","杂物 · 恢复 30 战斗资源"][i]
			if prism:focus="夺招接力  ·  打断后按 8 回敬"
			if !unlocked: focus+=" · 未解锁"
	if !focus.is_empty(): txt(focus,1070,603,15,BONE)
	if g.guard.active:
		if g.guard.precise:
			txt("迎击  ·  格挡成功回复 %d 体力"%g.guard.REWARD[g.weapon],205,607,16,MINT)
		else:
			var price:int=g.guard.cost(g)
			txt("正面防御  ·  受击消耗 %d 体力"%price if g.energy>=price else "体力不足  ·  受击将破防",205,607,16,GOLD if g.energy>=price else RED)
	elif g.guard.broken>0:
		txt("破防  ·  %.1f"%g.guard.broken,205,607,16,RED)
	elif !g.grounded and g.mode=="fight":
		var hint: String="空中已出招  ·  再跳或落地恢复" if g.air.used else "J 空中轻击     K 空中重击"
		if g.air.follow>0: hint="回身"
		txt(hint,230,607,15,quiet)
	elif g.chain.route!="":
		var path:String=g.chain.route
		var can_continue:bool=g.chain.phase in [g.chain.Phase.LINK,g.chain.Phase.RECOVERY]
		for i in path.length():
			var x:=61+i*24
			var c:Color=accent if path[i]=="J" else GOLD
			draw_rect(Rect2(x-9,591,19,20),Color("211622"))
			draw_rect(Rect2(x-9,591,19,20),Color(c,0.75),false)
			txt(path[i],x,607,14,c)
		if g.chain.pending!="":
			txt(g.chain.pending,61+path.length()*24,607,14,DIM)
		txt(g.chain.title_for(g,path),205,607,16,GOLD if can_continue else BONE,title)
		var remaining:float=g.chain.remaining/g.chain.GRACE if g.chain.remaining>0 else clampf(g.swing/g.duration,0,1)
		draw_rect(Rect2(260,600,79,3),Color("523e49"))
		draw_rect(Rect2(260,600,roundf(remaining*79),3),GOLD if can_continue else accent)
		txt("L 防" if g.hero==0 else ("L %.1f"%g.dash_cd if g.dash_cd>0 else "L"),373,607,14,quiet)
	elif g.hero==0: txt("J 轻击    K 重击    L 按住防御 · 迎击格挡",225,607,15,quiet)
	else: txt("J 轻击     K 重击     L 闪避"+("  %.1f"%g.dash_cd if g.dash_cd>0 else ""),230,607,15,quiet)

func header():
	for j in 38:
		draw_rect(Rect2(0,j*3,1280,3),Color(0.037,0.021,0.068,0.96*(1.0-smoothstep(0,38,j))))
	txt("%02d  :  %02d"%[int(g.elapsed)/60,int(g.elapsed)%60],91,43,19,BONE,face)
	rule(91,37,68,47,Color("9d795d"))
	keycap("B",1121,36,26)
	txt("行装",1157,41,14,DIM)
	keycap("Esc",1202,36,34)
	txt("暂停",1245,41,14,DIM)

func boss_hud():
	var id:int=g.encounter.id
	var c:Color=RED if g.rage else g.Encounter.COLOR[id]
	rule(640,24,161,113,Color("9d795d"))
	txt(g.Encounter.NAMES[id] if id>0 else "蚀月圣女  ·  莉瑟",640,31,23,BONE,title)
	txt("第二阶段" if g.rage else "第一阶段",389,31,15,c)
	txt("%d  /  %d"%[g.bhp,g.boss_cap],879,31,16,BONE,face)
	piece(640,54,232,54,372,14)
	var width:=clampi(roundi(336.0*g.bhp/g.boss_cap)*2,0,672)
	var tail:=clampi(roundi(336.0*g.lag_hp/g.boss_cap)*2,0,672)
	draw_rect(Rect2(304,46,672,16),Color("24152b"))
	draw_rect(Rect2(304,46,tail,16),Color("d1744e"))
	draw_rect(Rect2(304,47,tail,5),Color("ffc584"))
	if width>0:
		draw_texture_rect_region(PLATE,Rect2(304,46,width,16),Rect2(232,40 if g.rage else [30,0,20,10][id],width/2,8))
		draw_rect(Rect2(302+width,46,2,16),Color("fff2de"))
	for j in range(1,10):
		var x:=304+roundi(67.2*j)
		draw_rect(Rect2(x,46,2,16),Color("1d092964"))
		if j==5: diamond(x,46,4,GOLD)
	for x in [268,1012]:
		piece(x,53,312 if g.rage else [232,312,472,392][id],126,80,30)

func combo():
	var hit:int=g.hits
	if hit<2 or g.mode!="fight":return
	var gold:=Color("ffdb8e")
	var a:float=smoothstep(0,0.34,g.streak)
	var k:float=g.impact.combo_time/0.21
	var shade:=2 if hit>=10 else 0
	var key:=Vector2(93,169)
	var scale:=3.0+0.5*sin(k*PI)
	g.Impact.digits(self,str(hit),key,shade,scale,a)
	var edge:=roundi(a*3)
	txt("连 击",93,208,17,Color(gold,a),title,HORIZONTAL_ALIGNMENT_CENTER,edge)
	for side in [-1,1]:
		draw_rect(Rect2(93+side*35-8,200,16,2),Color(gold,0.55*a))
		diamond(93+side*45,201,3,Color(gold,a))
	draw_rect(Rect2(44,217,98,3),Color("1f1128",a))
	draw_rect(Rect2(44,217,roundf(98*g.streak/1.7),2),Color(gold,a))
	if g.arcade.training: txt("伤害  %d"%g.impact.total,93,241,15,Color(BONE,a),face,HORIZONTAL_ALIGNMENT_CENTER,edge)

func alert():
	if g.mode!="fight" or g.arcade.mob_wave: return
	var boss=g.encounter.actor
	if g.bhp<=0: return
	if g.oaths.mask:g.oaths.hud(self,g)
	elif g.hunt: txt("正式挑战   ·   Y 换敌",130,79,16,GOLD)
	if g.encounter.fracture>0:
		var tag:String="破绽首击" if g.phase=="open" else "减伤 · 裂痕" if g.encounter.tempered>0 else "裂痕"
		txt(tag+" +%d"%g.encounter.fracture,375,119,15,MINT if g.phase=="open" else Color("ffbd7c"))
	if boss!=null:
		var status:String=boss.status(g)
		if !status.is_empty(): txt(status,375,94,16,g.Encounter.COLOR[g.encounter.id])
	if g.clash.live():
		var seq=g.clash
		var linked:bool=g.phase in ["recover","wait"]
		if linked: txt("连招追击",640,104,20,GOLD,title)
		var x:=870
		var label:String="末击" if !seq.more() else "接 "+g.LABELS.get(seq.route[seq.index+1],seq.route[seq.index+1])
		txt("%d/%d  "%[seq.index+1,seq.route.size()]+label,x,94,16,BONE)
		if seq.cap-seq.poise in [1,2]:txt("重击可破",x,143,14,MINT)
	if g.clash.live() or g.clash.poise>0:
		var seq=g.clash
		var tone:=MINT if seq.poise>=seq.cap-2 else GOLD
		var x:=870
		for i in seq.cap:
			var left:=roundi(148.0*i/seq.cap)
			var right:=roundi(148.0*(i+1)/seq.cap)
			var r:=Rect2(x-74+left,102,right-left-2,7)
			draw_rect(r.grow(1),Color("100a1a"))
			draw_rect(r,tone if i<seq.poise else Color("4b3744"))
		txt("破势  %d / %d"%[seq.poise,seq.cap],x,126,14,tone)
	if g.phase not in ["charge","open","active"]:return
	var opening:bool=g.phase=="open"
	var u:float=g.timer/g.span if opening else 1-g.timer/g.span
	var hue:=GOLD if opening else Color("ff9282")
	var label:String="破绽 +20%" if opening else g.LABELS.get(g.move,g.move)
	if g.phase=="active": u=1-u
	piece(640,99,232,102,126,19)
	txt(label,640,105,21,hue,title)
	for s in [-1,1]:
		draw_rect(Rect2(640 if s>0 else 640-90*u,113,90*u,2),hue)
		diamond(640+s*100,99,4+roundi(u*2),hue)
	if !opening and boss!=null:
		txt(boss.hint(g),640,141,17,GOLD)
	elif !opening and g.hero==0 and g.move in ["柱","光"]:
		txt("不可防 · 离开火柱" if g.move=="柱" else "跳起或精准格挡",640,137,16,GOLD)

func vignette():
	if g.flash>0: draw_rect(Rect2(0,0,1280,720),Color(1,0.83,0.67,g.flash*[.69,.28,.10][g.motion_mode]))
	if g.damage_flash<=0 and g.hp>g.max_hp*0.25: return
	var pulse:=.05+.04*sin(t*6) if g.hp<=g.max_hp*.25 else 0.0
	for side in [-1,1]:
		var alpha:float=(g.damage_flash*(2.3 if g.impact.wound_side==side else .74)+pulse)*[1.0,0.66,0.34][g.motion_mode]
		for i in 36:
			var edge:=1-i/36.0
			draw_rect(Rect2(4*i if side<0 else 1276-4*i,0,4,720),Color(0.87,0.03,0.17,alpha*edge*edge*edge))

func hud():
	if g.phase=="shift" and g.mode=="fight":
		var k: float=1-g.timer/g.span
		var h := 90*smoothstep(0,0.18,minf(k,1-k))
		draw_rect(Rect2(0,0,1280,h),INK)
		draw_rect(Rect2(0,720-h,1280,h),INK)
		rule(640,612,230,126,RED)
		txt(g.Encounter.PHASE[g.encounter.id],640,628,43,BONE,title)
		txt("P H A S E   I I",640,679,18,RED,latin)
		return

	vignette()
	header()
	if !g.arcade.mob_wave: boss_hud()
	if g.arcade.active: arcade_hud()
	hotbar()
	var prompt: String=g.nearby()
	var warning:bool=g.phase in ["charge","open"] or (g.encounter.actor!=null and g.phase=="active")
	var echo=g.echo
	if !g.arcade.mob_wave and (echo.stored>=0 or echo.source>=0):
		var id:int=echo.stored if echo.stored>=0 else echo.source
		var hue:Color=echo.TONE[id]
		var x:=1117
		var y:=145 if g.arcade.active else 115
		plaque(x,y,259,52,hue,Color("110d21ea"))
		if echo.stored>=0:
			keycap("8",x-99,y,31)
			txt(("蓄力 " if echo.charged else "夺招 ")+echo.NAMES[id],x+16,y+7,19,hue,title)
			for side in [-1,1]:
				diamond(x+side*127,y,4+roundi(2*echo.glow),hue)
		else: txt("回敬  ·  "+echo.NAMES[id],x,y+7,19,hue,title)
		if echo.stored>=0 and g.note_time<=0:
			var tip:String="8  释放夺来的招式"
			if echo.pending: tip="等待目标现身"
			elif id!=g.encounter.id: tip="跨场借招    ·    伤害 +28%"
			elif g.bhp<g.boss_cap*.21: tip="胜利时保留招式，可跨场增伤"
			txt(tip,640,604,16,hue)
	if g.note_time>0:
		var shift_note:bool=warning or g.clash.live() or (g.arcade.training and g.contact.debug)
		txt(g.note,640,604 if shift_note else 119,16 if shift_note else 19,GOLD)
	elif !prompt.is_empty():
		var px:=clampf(g.p.x*2,150,1130)
		var py:=roundi(g.p.y*2-135) if g.p.y<g.FLOOR_Y else 417
		plaque(px,py,198,33,MINT,Color("120f23e0"))
		txt("E   "+prompt,px,py+6,16,GOLD)
	elif !g.arcade.mob_wave and g.elapsed<6 and echo.stored<0:
		txt("平台交互    E   "+g.arena.GUIDE[g.encounter.id],640,604,15,MINT)
	combo()
	if !g.arcade.active and !g.hunt and g.elapsed<4 and !g.clash.live() and !warning and g.note_time<=0: txt("A D  移动    空格  跳跃    S  蹲下    E  交互",640,109,15,DIM)
	g.impact.paint_numbers(self)
	alert()

func option_box(i:int)->Rect2:
	return Rect2(53,454+i*45,248,38)

func feedback_panel():
	plaque(177,356,292,416,Color("a68054"),Color("110e1df5"))
	txt("战斗反馈",177,191,23,GOLD,title)
	rule(177,208,94,60)
	var styles:=[0,3,1,4,2,9,5,6,7,8]
	var samples:=["24","28","63","86","125","159","-17","+30","-3","12"]
	var desc:=["物理","魔法","重击","强法术","物理暴击","魔法暴击","受伤","治疗","格挡","反伤"]
	for i in 10:
		var y:=239+41*(i/2)
		var x:=82+130*(i%2)
		g.Impact.digits(self,samples[i],Vector2(x,y),styles[i],2.0)
		txt(desc[i],x+64,y+6,14,DIM,face,HORIZONTAL_ALIGNMENT_CENTER,1)
	rule(177,433,117,4,Color("9a6a48"))
	for i in 2:
		var r:=option_box(i)
		var hover:=r.has_point(get_local_mouse_position())
		var y:=r.get_center().y
		draw_rect(r,Color("423049" if hover else "241d30"))
		draw_rect(r,Color("f0be7a" if hover else "634352"),false,1)
		txt(["F6","F7"][i],80,y+6,15,GOLD)
		txt(["伤害数字","镜头震动"][i],148,y+6,16,BONE)
		var value:String=["完整","精简","关闭"][g.numbers_mode] if !i else ["标准","轻微","关闭"][g.motion_mode]
		txt(value+"  ›",249,y+6,16,MINT)

func move_list():
	var moves=g.chain.Moves
	plaque(1103,356,292,416,Color("a68054"),Color("110e1df5"))
	txt(g.gear.TYPES[g.weapon]+" · 连招",1103,191,23,GOLD,title)
	rule(1103,208,94,60)
	for i in moves.ROUTES.size():
		var route:String=moves.ROUTES[i]
		var y:int=239+i*36
		var current:bool=g.chain.route==route
		if current: draw_rect(Rect2(970,y-21,265,31),Color("543747"))
		for j in route.length():
			txt(route[j],986+j*20,y,16,g.ACCENTS[g.hero] if route[j]=="J" else GOLD)
		txt(moves.NAMES[g.weapon][i],1081,y,16,BONE,title)
		var guide:String=moves.GUIDE[i]
		if !i: guide="上挑" if g.Weapons.RANGE[g.weapon] else "弧射"
		txt(guide,1227,y,13,DIM,face,HORIZONTAL_ALIGNMENT_RIGHT)
	txt("轻击 J     重击 K     可预输入一招",1103,536,15,GOLD)

func overlay(label,subtitle,action):
	draw_rect(Rect2(0,0,1280,720),Color("080614b0"))
	var pause: bool=g.mode=="pause"
	if pause:
		move_list()
		feedback_panel()
	plaque(640,356,608,416,Color("c5976c"),Color("110e1df5"))
	stamp(640,149,170,218,84,40)
	for x in [337,943]:
		for y in [157,555]:
			stamp(x,y,536,0,36,36)
	rule(640,207,185,87)
	txt(subtitle,640,214,18,GOLD,latin)
	txt(label,640,284,52,BONE,title)
	if pause:
		txt("A / D  移动      空格  %s      S + 空格  下穿平台"%("三段跳" if g.stats.triple else "二段跳"),640,342,18,DIM)
		txt("J 轻击   K 重击   L %s   U 武器技   I 辅助   O 职业技   P 觉醒"%("防御" if g.hero==0 else "闪避"),640,380,18,DIM)
		txt("Particle FX  ·  Raphael Hatencia   /   Catacombs  ·  Szadi art",640,696,15,DIM,latin)
		txt("%s消耗      L  %s  %d     O  %s  %d     I  %s  %d"%["魔法" if g.hero>=2 else "体力","正面防御" if g.hero==0 else "闪避",g.guard.cost(g) if g.hero==0 else g.dash_price(),g.SKILLS[g.hero],g.COST[g.hero],g.EXTRA[g.hero],g.SECOND_COST[g.hero]],640,596,18,GOLD)
		var extra: int=g.gear.books[g.hero].skills[2]
		txt(["L 迎击瞬间精准格挡并反击    ·    I 强化防御 %.1f 秒，降低格挡消耗"%(2.4+extra*0.4),"迅风持续 %.1f 秒，轻击速度提升 30%%"%(3.5+extra*0.4),"召唤 %d 颗星灵，依次追击敌人"%(3+extra),"召唤 %d 枚血羽，依次追击敌人"%(3+extra)][g.hero],640,628,17,DIM)
	else:
		if g.oaths.mask:
			txt("%s    ·    %.2f 秒    ·    破势 %d 次"%[g.oaths.label(),g.elapsed,g.clash.earned],640,320,18,BONE)
			txt(g.oaths.record if g.mode=="win" else "按 Y 调整誓约，按 R 再战",640,355,17,MINT)
		elif g.arcade.trial:
			txt("%s     %.1f 秒     最高连击 %d     造成伤害 %d"%[g.Encounter.NAMES[g.encounter.id],g.elapsed,g.best,g.arcade.damage_done],640,353,18,DIM)
			if g.mode!="win": txt("调整难度或技能后可以再次挑战",640,393,17,GOLD)
		elif g.arcade.active:
			txt("第 %d 波    击杀 %d    最高连击 %d    总伤害 %d"%[g.arcade.wave,g.arcade.kills,g.best,g.arcade.damage_done],640,353,19,DIM)
			txt("自由训练 · 本波重试" if g.arcade.training else "累计奖励   金币 +%d    月晶 +%d"%[80*g.arcade.prize,g.arcade.prize],640,393,18,GOLD)
		else: txt("战斗用时  %.1f 秒      最高连击  %d      造成伤害  %d"%[g.elapsed,g.best,g.boss_cap-g.bhp],640,353,18,DIM)
	if g.mode=="win":
		if g.drops.is_empty(): txt(g.loot,640,393,17,GOLD)
		else: loot_line(393)
	if pause:
		txt("L 随时收招   ·   E 平台机关   ·   8 饰品技",640,407,16,MINT)
		txt("E   "+g.arena.GUIDE[g.encounter.id]+"    ·    破势后首击引爆裂痕" if !g.arcade.mob_wave else "重击与技能压制敌群",640,667,17,GOLD)
	stamp(640,450,138,76,144,32)
	txt("Enter    "+action,640,456,22,GOLD)
	txt("R   重试        Y   首领试炼        H   庇护所" if g.arcade.trial else "R   重试本波        T   街机设置        H   庇护所" if g.arcade.training else "R   重新挑战        H   庇护所        Tab   返回选角",640,521,17,DIM)

func haven():
	var b=g.gear.books[g.hero]
	for i in 53:
		draw_rect(Rect2(0,i*2,1280,2),Color(0.022,0.014,0.062,0.86*(1-i/53.0)))
		draw_rect(Rect2(0,720-i*3,1280,3),Color(0.022,0.014,0.062,0.94*(1-i/53.0)))
	txt("月 影 庇 护 所",640,61,36,BONE,title)
	rule(640,49,232,147,GOLD)
	for x in [413,867]: stamp(x,49,536,0,36,36)
	txt(g.NAMES[g.hero],42,56,25,g.ACCENTS[g.hero],title,HORIZONTAL_ALIGNMENT_LEFT)
	txt(g.gear.TYPES[g.weapon],171,55,17,DIM,face,HORIZONTAL_ALIGNMENT_LEFT)
	txt("金币  %d"%b.gold,1041,54,18,GOLD)
	Items.paint(self,15,Vector2(1150,47),29)
	txt("月晶  %d"%b.shards,1205,54,18,BONE)
	for i in 4:
		var x: int=g.STATIONS[i]*2
		var focus: bool=g.station()==i or Rect2(x-86,218,172,348).has_point(get_global_mouse_position())
		var y: int=[269,266,267,228][i]
		var col: Color=[MINT,GOLD,Color("ceaeff"),GOLD][i]
		stamp(x,y,505,104 if focus else 77,83,24)
		if class_icons:
			draw_texture_rect_region(class_icons,Rect2(x-68,y-16,32,32),profession_region(i,3))
		txt(g.SERVICES[i],x+(14 if class_icons else 0),y+8,20,col,title)
		if g.station()==i: keycap("E",x-92,y,26)
		diamond(x,y+30+sin(t*3)*3,5,col)
		if focus:
			txt(["补给 · 出售","强化 · 词条锻造","技能研习","挑战圣女"][i],x,y+60,16,BONE)
	stamp(184,647,328,286,146,27)
	txt("B    状态 · 装备 · 背包",184,654,18,BONE)
	stamp(517,647,138,111 if Rect2(367,618,300,62).has_point(get_global_mouse_position()) else 76,144,32)
	txt("T    无限街机",517,655,22,MINT,title)
	stamp(829,647,138,111 if g.trials.OPEN.has_point(get_global_mouse_position()) else 76,144,32)
	txt("Y    首领试炼",829,655,22,GOLD,title)
	txt("A / D   移动       E   交互       Tab   选角",640,699,15,DIM)
	stamp(1114,647,138,111 if Rect2(965,618,298,62).has_point(get_global_mouse_position()) else 76,144,32)
	txt("Enter    挑战蚀月圣女",1114,655,21,GOLD)

func arcade_menu():
	var a=g.arcade
	var opts:Array=a.setup
	var train:bool=!opts[0]
	draw_rect(Rect2(0,0,1280,720),Color("070512ab"))
	plaque(640,354,696,604,Color("c5976c"),Color("100c1df7"))
	for x in [301,979]:
		for y in [60,648]: stamp(x,y,536,0,36,36)
	rule(640,113,228,120)
	txt("无 限 街 机",640,126,40,BONE,title)
	txt(g.NAMES[g.hero]+"    /    "+g.gear.TYPES[g.weapon],640,174,18,g.ACCENTS[g.hero])
	var labels:=["玩法","对手","数量","难度","起始波次","技能等级"]
	var count:String="随波次" if opts[1]==0 else ("单人" if opts[1]>=4 else str(opts[2]))
	var values:=["自由训练" if train else "正式挑战",a.GROUPS[opts[1]],count,a.LEVEL[opts[3]],str(opts[4]),"全部满级" if opts[5] else "当前等级"]
	for i in (6 if train else 1):
		var y:=226+54*i
		var focus:bool=a.row==i
		if focus:
			plaque(640,y,598,46,Color("ab845b"),Color("382335"))
			diamond(369,y,4,GOLD)
			for d in [-1,1]:
				var x:int=729+163*d
				draw_polyline(PackedVector2Array([Vector2(x-6*d,y-6),Vector2(x,y),Vector2(x-6*d,y+6)]),GOLD,2)
		txt(labels[i],447,y+7,19,GOLD if focus else DIM)
		txt(values[i],729,y+8,22,MINT if focus else BONE,title)
	if !train:
		txt("三波魔群    ◆    一场首领战",640,312,27,GOLD,title)
		txt("使用当前装备与药剂，难度逐轮提高。",640,368,19,BONE)
		txt("四位首领轮换，击败后领取金币、月晶与强化。",640,408,18,DIM)
		txt("阵亡后保留奖励，本局强化清空。",640,449,18,DIM)
		rule(640,480,180,8)
	txt("训练不写入存档   ·   F 快速换武   ·   V 查看判定" if train else "挑战将消耗背包中实际使用的药剂",640,540,16,MINT)
	stamp(640,585,138,76,144,32)
	txt("Enter    开始训练" if train else "Enter    开始挑战",640,592,21,GOLD)
	txt("W / S  选择      A / D  调整      Esc  返回庇护所",640,636,16,DIM)

func arcade_hud():
	var a=g.arcade
	var stage:String="第 %02d 波"%a.wave
	var label:String="训练" if a.training else "挑战"
	if a.mob_wave:
		piece(640,34,232,102,126,19)
		for x in [458,822]: piece(x,36,392,126,80,30)
		txt(stage+"  ·  "+label,640,42,22,BONE,title)
		txt("存活  %d     /     击杀  %d"%[a.living().size(),a.kills],640,79,16,GOLD)
	else:
		txt("试炼  ·  "+a.LEVEL[a.trial_level] if a.trial else stage+"  ·  "+label,108,76,17,GOLD)
	if a.training:
		txt("F 换武   V 判定   G 定帧   N 换敌   R 重试   Y 试炼" if a.trial else "F 换武   V 判定   G 定帧   N 跳波   R 重试   T 设置",1071,91,14,DIM)
		if g.contact.debug or a.frozen:
			var text:String=["自由","起手","出招","收招","闪避","受击","落地","格挡","倒地"][g.contact.state]
			var frame:int=g.contact.Pose.frame(g,g.clock)
			txt("%s %d ms   ·   帧 %d"%[text,roundi(1000*g.contact.state_time),frame],133,111,16,MINT)
			if a.frozen: txt("句号键  单步      G  继续",1072,119,16,GOLD)
		if g.contact.debug:
			draw_set_transform(g.get_node("Stage").position,0,Vector2(2,2))
			g.contact.draw(self,g)
			draw_set_transform(Vector2.ZERO)
	else:
		txt("通关 %d 轮    T 返回街机"%a.prize,1120,92,15,GOLD)

func loot_line(y:int):
	var parts:PackedStringArray=g.loot.split("    ＋    ")
	var normal:=parts[0]
	var bonus:="" if parts.size()==1 else "    ＋    "+parts[1]
	var total:=face.get_string_size(normal+bonus,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	var x:=640.0-total/2
	txt(normal,x,y,17,g.gear.COLORS[g.drops[0].rank],face,HORIZONTAL_ALIGNMENT_LEFT)
	if bonus!="":
		txt(bonus,640+total/2,y,17,g.gear.COLORS[4],face,HORIZONTAL_ALIGNMENT_RIGHT)

func gift_menu():
	var a=g.arcade
	draw_rect(Rect2(0,0,1280,720),Color("090615da"))
	rule(640,165,306,166)
	txt("选择本局强化",640,180,43,BONE,title)
	txt("第 %d 波已通过    ·    金币 +80    月晶 +1"%a.wave,640,228,19,GOLD)
	if !g.drops.is_empty(): loot_line(255)
	for i in 3:
		var id:int=a.offers[i]
		var x:=317+i*323
		var select:bool=i==a.choice
		plaque(x,361,305,182,GOLD if select else Color("805d46"),Color("302036" if select else "151123"))
		keycap(str(i+1),x,306)
		txt(a.GIFTS[id],x,365,27,GOLD if select else BONE,title)
		txt("防御消耗减少 3 点" if id==2 and g.hero==0 else a.DESCS[id],x,410,17,MINT)
	txt("1 / 2 / 3  直接选择     A / D  移动     Enter  确认     H  结束挑战",640,521,18,DIM)
	txt("继续挑战时额外恢复 28 生命",640,564,16,GOLD)
