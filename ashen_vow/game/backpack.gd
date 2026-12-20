extends Node2D

const Art=preload("res://game/reliquary.gd")
const Items=preload("res://game/items.gd")
const GOLD=Color("ffd394")
const MINT=Color("80ffcf")
const WHITE=Color("fff0d7")
const DIM=Color("c6b4b3")
const OUTLINE=Color("8f6a55")
const INK=Color("0b0915")
const SUN=Color("fff1ba")
const PAGES={bag="随身背包",buy="流浪商人",sell="流浪商人",enhance="铁匠工坊",reroll="铁匠工坊",forge="铁匠工坊",study="技能祭坛"}
const LABELS={buy="购买",sell="出售",enhance="强化",reroll="重铸词条",forge="打造",study="技能升级",bag="背包"}
const GROUPS=["全部","武器","防具","配饰","补给"]
const NOTES=["恢复 40 点生命","恢复 60 点体力或魔法","用于打造装备或重铸单条属性"]
const COUNT=24
@onready var ui=get_parent()
@onready var g=get_node("../..")
@onready var gear=g.gear
var page := ""
var cursor := 0
var category := 0
var affix := 0
var pending := false
var tip := ""
var rows := []
var hover := Vector2.ZERO
var shimmer := 0.0
var h:int
var book:Dictionary
var demo=preload("res://game/try_on.gd").new()

func _ready():
	add_child(demo)
	demo.position=Vector2(886,233)
	demo.scale=Vector2(1.72,1.72)

func _process(delta):
	if page!="": shimmer+=delta
	demo.position=Vector2(1018,271) if page=="bag" else Vector2(886,233)
	demo.scale=Vector2.ONE*(1.64 if page=="bag" else 1.72)
	if page=="" or rows.is_empty() or rows[cursor].s!=0:
		demo.show_kind(0,-1)
	else:
		demo.show_kind(h,rows[cursor].id,rows[cursor].get('item',{}).get('skin',-1))

func open(id):
	page=id
	g.panel=id=="bag"
	h=g.hero
	book=gear.books[h]
	category=0
	cursor=0
	reset_detail()
	rebuild()
	g.sound.play("select")

func reset_detail():
	pending=false
	tip=""
	affix=0

func focus_item(s,n):
	filter_by(0)
	for i in rows.size():
		if rows[i].s==s and rows[i].n==n:
			choose(i)
			break

func tabs():
	match page:
		"buy","sell": return ["buy","sell"]
		"enhance","reroll","forge": return ["enhance","reroll","forge"]
	return [page]

func rebuild():
	rows.clear()
	if page=="study":
		for i in 3:
			rows.append({s=-2,n=i,id=[16 if h==3 else gear.weapon(h),[1,3,6,16][h],[8,10,7,16][h]][i],name=["武器精通",g.SKILLS[h],g.EXTRA[h]][i],rank=2})
	elif page=="forge":
		for kind in gear.CLASSES[h]:
			rows.append({s=0,n=kind,id=kind,name=gear.TYPES[kind],rank=3})
		for s in range(1,6):
			rows.append({s=s,n=-1,id=s+7,name=gear.SLOTS[s],rank=3})
	else:
		if page=="buy" or (page=="bag" and category in [0,4]):
			for i in 3:
				var amount=book.potions[i] if i<2 else book.shards
				rows.append({s=-1,n=i,id=i+13,name=gear.GOODS[i],rank=[0,1,2][i],qty=amount})
		if page!="buy":
			for s in 6:
				if category!=0 and category!=[1,2,2,3,3,3][s]: continue
				for j in book.bag[s].size():
					var item=book.bag[s][j]
					var entry={s=s,n=j,id=gear.icon_id(s,item),name=item.title,rank=item.rank,item=item}
					if item.get("prism",false) and page=="bag":rows.push_front(entry)
					else:rows.append(entry)
	cursor=clampi(cursor,0,maxi(0,rows.size()-1))

func filters():
	return GROUPS if page=="bag" else GROUPS.slice(0,4)

func is_grid():
	return page in ["bag","sell","enhance","reroll"]

func filter_by(i):
	category=i
	cursor=0
	reset_detail()
	rebuild()

func options(row):
	var out: Array=[]
	if row.has("item"):
		for k in row.item.mods:
			if k in gear.POOLS[row.s]: out.append(k)
	return out

func choose(i):
	if i<0 or i>=rows.size(): return
	cursor=i
	reset_detail()
	g.sound.play("select")

func move_page(step):
	var total := ceili(float(rows.size())/COUNT)
	choose(posmod(cursor/COUNT+step,total)*COUNT)

func handle(key,click,mouse):
	if page=="": return
	if key in [KEY_B,KEY_TAB,KEY_ESCAPE] or (click and Rect2(1103,30,130,65).has_point(mouse)):
		page=""
		g.panel=false
		g.sound.play("select")
		return
	if page=="bag" and click:
		for s in 6:
			if Rect2(302,158+s*72,200,65).has_point(mouse):
				focus_item(s,maxi(0,book.worn[s]))
				return
		if Rect2(543,530,62,40).has_point(mouse): move_page(-1); return
		if Rect2(840,530,62,40).has_point(mouse): move_page(1); return
		if Rect2(961,582,272,44).has_point(mouse): action(rows[cursor]); return
	if page=="bag" and key==KEY_G and !rows.is_empty() and rows[cursor].s>=0:
		gear.slot=rows[cursor].s
		if gear.forge(h).is_empty(): tip="月晶不足"
		else:
			focus_item(gear.slot,gear.index)
			tip="已锻造 "+gear.selected(h).title
		return
	var modes: Array=tabs()
	if modes.size()>1:
		if key==KEY_T: open(modes[(modes.find(page)+1)%modes.size()]); return
		if click:
			for i in modes.size():
				if Rect2(313+140*i,34,132,50).has_point(mouse): open(modes[i]); return
	if is_grid():
		if key in [KEY_Q,KEY_E]:
			filter_by(posmod(category+(1 if key==KEY_E else -1),filters().size()))
			return
		if click:
			for i in filters().size():
				if (Rect2(534+i*76,160,72,42) if page=='bag' else Rect2(67+119*i,119,112,49)).has_point(mouse): filter_by(i); return
	if key in [KEY_LEFT,KEY_A]: choose(posmod(cursor-1,rows.size()))
	if key in [KEY_RIGHT,KEY_D]: choose((cursor+1)%rows.size())
	if key in [KEY_UP,KEY_W]: choose(maxi(0,cursor-(6 if is_grid() else (4 if page=="forge" else 1))))
	if key in [KEY_DOWN,KEY_S]: choose(mini(rows.size()-1,cursor+(6 if is_grid() else (4 if page=="forge" else 1))))
	if key==KEY_PAGEUP or click and page!='bag' and Rect2(116,568,80,52).has_point(mouse): move_page(-1)
	if key==KEY_PAGEDOWN or click and page!='bag' and Rect2(537,568,80,52).has_point(mouse): move_page(1)
	if click:
		for j in COUNT:
			var index: int=cursor/COUNT*COUNT+j
			if index>=rows.size(): break
			if cell(j).has_point(mouse):
				choose(index)
				return
	if rows.is_empty(): return
	var row=rows[cursor]
	if page=="reroll":
		var opts=options(row)
		if key==KEY_X and opts.size()>0:
			affix=(affix+1)%opts.size()
			pending=false
			tip=""
		if click:
			for i in row.item.mods.size():
				var n=opts.find(row.item.mods.keys()[i])
				if n>=0 and Rect2(741,313+34*i,451,33).has_point(mouse):
					affix=n
					pending=false
					tip=""
	if key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER] or click and page!='bag' and Rect2(779,543,384,55).has_point(mouse):
		action(row)

func action(row):
	if row.has("item"):
		gear.slot=row.s
		gear.index=row.n
	match page:
		"bag":
			if row.s<0: tip=g.drink(row.n) if row.n<2 else "前往庇护所的铁匠工坊使用"
			else:
				gear.toggle(h)
				tip="已装备 "+row.name if book.worn[row.s]==row.n else "已卸下 "+row.name
		"buy": tip=gear.buy(h,row.n)
		"sell":
			if !pending and book.worn[row.s]!=row.n:
				pending=true
				tip="再次确认将出售 "+row.name
				return
			tip=gear.sell(h)
		"study": tip=gear.learn(h,row.n)
		"enhance": tip=gear.enhance(h)
		"reroll":
			var opts=options(row)
			if opts.is_empty(): tip="此装备只有基础属性"
			elif !pending:
				pending=true
				tip="再次确认将替换「"+gear.FIELDS[opts[affix]][0]+"」"
				return
			else: tip=gear.reroll(h,opts[affix])
		"forge":
			if book.shards<1: tip="月晶不足"
			else:
				book.shards-=1
				var new_item=gear.roll(h,row.s,gear.forge_rank(),row.n)
				book.bag[row.s].append(new_item)
				gear.slot=row.s
				gear.index=book.bag[row.s].size()-1
				gear.save()
				tip="已放入背包 · "+new_item.title
	pending=false
	g.recalc(g.mode in ["menu","haven"])
	rebuild()
	g.sound.play("select")

func cell(i):
	if page=="bag": return Rect2(535+63*(i%6),225+73*(i/6),58,65)
	if page=="forge": return Rect2(82+144*(i%4),190+145*(i/4),126,120)
	if page in ["buy","study"]: return Rect2(76,184+i*119,578,102)
	return Rect2(76+97*(i%6),183+95*(i/6),86,84)

func button(r,label,on=false):
	var hot: bool=r.has_point(hover)
	var mid: Vector2=r.get_center()
	var id: String
	match int(r.size.x):
		72: id="filter"
		62: id="page"
		120,133: id="back"
		272: id="equip"
		132: id="tab"
		112: id="tabSmall"
		80: id="spage"
		_: id="action"
	var mode:=2 if on else (1 if hot else 0)
	var region: Rect2=Art.REGION[id+str(mode)]
	Art.paint(ui,id+str(mode),mid.x-region.size.x,mid.y-region.size.y,Color(1.15,1.1,1) if hot else Color.WHITE)
	ui.txt(label,mid.x,mid.y+6,17 if id=="filter" else 18,Color("ffedbc") if on or hot else WHITE)

func frame(id,r,rank,active):
	if rank<0:
		Art.paint(ui,id+"5",r.position.x,r.position.y)
		return
	if id in ["bag","wear","service"]:
		gear_frame(r,rank,active,id=="wear")
		return
	var hover_color:=Color(1.5,1.42,1.23) if !active and r.has_point(hover) else Color.WHITE
	Art.paint(ui,id+str(4 if active else 0),r.position.x,r.position.y,hover_color)
	var color:Color=gear.COLORS[rank]
	ui.draw_rect(r.grow(-4),Color(color,.12 if active else .045))
	ui.draw_rect(r.grow(-4),Color(color,.95 if active else .66),false,2)

# Rounded in whole pixel steps so badges and frames remain crisp at 1x.
func plate(r:Rect2,ink:Color):
	ui.draw_rect(Rect2(r.position.x+2,r.position.y,r.size.x-4,r.size.y),ink)
	ui.draw_rect(Rect2(r.position.x,r.position.y+2,2,r.size.y-4),ink)
	ui.draw_rect(Rect2(r.end.x-2,r.position.y+2,2,r.size.y-4),ink)

func gear_frame(r:Rect2,rank:int,active:bool,worn_slot:bool):
	var c:Color=gear.COLORS[rank]
	var hot:=r.has_point(hover)
	var shine:=c.lerp(Color.WHITE,.52)
	var inner:=INK.lerp(c,.2 if active else .16 if hot else .11)
	plate(r,INK)
	plate(r.grow(-1),c.darkened(.45))
	plate(r.grow(-2),c)
	plate(r.grow(-4),INK)
	plate(r.grow(-5),inner)
	# A lightly tinted upper facet leaves a dark silhouette behind each item.
	ui.draw_rect(Rect2(r.position+Vector2(6,5),Vector2(r.size.x-12,5)),Color(c,.10))
	ui.draw_rect(Rect2(r.position+Vector2(6,10),Vector2(r.size.x-12,6)),Color(c,.05))
	ui.draw_rect(Rect2(r.position+Vector2(5,2),Vector2(r.size.x-10,1)),shine)
	if rank>=3:
		var edge:=Color("ffdb65") if rank==6 else shine
		for x in [r.position.x+4,r.end.x-10]:
			ui.draw_rect(Rect2(x,r.position.y+4,6,2),edge)
			ui.draw_rect(Rect2(x,r.end.y-6,6,2),edge)
			var side_x:float=x if x<r.get_center().x else x+4
			ui.draw_rect(Rect2(side_x,r.position.y+4,2,6),edge)
			ui.draw_rect(Rect2(side_x,r.end.y-10,2,6),edge)
	if rank==6:
		plate(r.grow(-5),Color("6f2017"))
		plate(r.grow(-7),Color("ffcb5a"))
		plate(r.grow(-8),inner)
	if active or hot:
		# External corner brackets are independent of rarity and the worn mark.
		var bright:=SUN if active else Color("efd3a989")
		var extent:=14 if active else 10
		var bold:=3 if active else 2
		for x in [r.position.x-2,r.end.x+2-extent]:
			for y in [r.position.y-2,r.end.y+2-extent]:
				var leg_x:float=x if x<r.get_center().x else x+extent-bold
				var leg_y:float=y if y<r.get_center().y else y+extent-bold
				ui.draw_rect(Rect2(x,leg_y,extent,bold),bright)
				ui.draw_rect(Rect2(leg_x,y,bold,extent),bright)
		if active and !worn_slot:
			# An ivory cursor keeps a selected white or gold item unmistakable.
			var x:=roundi(r.get_center().x)
			var y:=r.position.y-5
			for i in 5:
				var half:=9-2*i
				ui.draw_rect(Rect2(x-half-2,y+i*2,half*2+4,4),INK)
				ui.draw_rect(Rect2(x-half,y+i*2,half*2,2),SUN if i<2 else GOLD)
	if !worn_slot:
		# One to seven notches encode quality without relying on hue.
		var count:=rank+1
		var w:=count*6-2
		var left:=roundf(r.get_center().x)-w*.5
		var y:=r.end.y-10
		ui.draw_rect(Rect2(left-3,y-2,w+6,7),INK)
		for n in count:
			var x:=left+6*n
			ui.draw_rect(Rect2(x,y,4,4),c)
			ui.draw_rect(Rect2(x,y,4,1),Color("ffe57b") if rank==6 else shine)

func enhancement(r:Rect2,level:int):
	var x:=r.end.x-24
	var y:=r.position.y+3
	plate(Rect2(x-2,y-1,24,18),INK)
	plate(Rect2(x-1,y,22,16),Color("3c2630"))
	ui.draw_rect(Rect2(x+1,y,18,1),GOLD)
	ui.txt("+%d"%level,x+10,y+13,14,SUN,ui.face,HORIZONTAL_ALIGNMENT_CENTER,0)

func rank_badge(x:float,y:float,rank:int):
	var c:Color=gear.COLORS[rank]
	var text:String=gear.RANK[rank]
	var w:=14+14*text.length()
	var r:=Rect2(x-w,y-15,w,20)
	plate(r,INK)
	plate(r.grow(-1),c)
	ui.txt(text,r.get_center().x,y,14,INK,ui.face,HORIZONTAL_ALIGNMENT_CENTER,0)

func gear_info(item:Dictionary,desc:String,x:float,y:float):
	var width:float=ui.face.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var edge:float=x+(14+14*gear.RANK[item.rank].length()-width)*.5-5
	rank_badge(edge,y,item.rank)
	ui.txt(desc,edge+10,y,16,DIM,ui.face,HORIZONTAL_ALIGNMENT_LEFT)

func affix_line(item:Dictionary,k:String,x:int,y:int,right:int):
	var field:Array=gear.FIELDS[k]
	if field[1]==field[2]:
		Art.paint(ui,"tick",x+8,y-13)
		ui.txt(field[0],x+39,y,14 if k=="wind" else 16,WHITE,ui.face,HORIZONTAL_ALIGNMENT_LEFT)
		return
	var grade:int=gear.grade(item,k)
	var c:Color=gear.COLORS[grade]
	plate(Rect2(x,y-16,29,21),c)
	ui.txt(["Ⅰ","Ⅱ","Ⅲ","Ⅳ"][grade],x+14,y,15,INK,ui.face,HORIZONTAL_ALIGNMENT_CENTER,0)
	ui.txt(field[0],x+39,y,16,WHITE,ui.face,HORIZONTAL_ALIGNMENT_LEFT)
	ui.txt("+%d%s"%[gear.effective(item,k),field[3]],right,y,17,c,ui.face,HORIZONTAL_ALIGNMENT_RIGHT)

func ground():
	Art.paint(ui,"field",0,0)
	Art.paint(ui,"coin",820,44)
	ui.txt("金币  %d"%book.gold,853,64,17,GOLD,ui.face,HORIZONTAL_ALIGNMENT_LEFT)
	Items.paint(ui,15,Vector2(973,58),33)
	ui.txt("月晶  %d"%book.shards,993,64,17,WHITE,ui.face,HORIZONTAL_ALIGNMENT_LEFT)
	button(Rect2(1104,33,133,48),"Esc  返回")

func window(x,y):
	Art.paint(ui,"window",x-148,y-66)
	for j in 10:
		var angle: float=j*4.12+shimmer*.13
		var px:=roundf(x+cos(angle)*(76+(j%3)*19))
		var py:=roundf(y+sin(angle)*(46+(j%2)*11))
		var intensity:=0.46+0.44*sin(shimmer*2.9+j*1.75)
		ui.draw_rect(Rect2(px-1,py-1,2,2),Color(GOLD,intensity))
		if intensity>0.72:
			ui.draw_rect(Rect2(px-4,py-1,8,2),Color(WHITE,intensity*0.55))
			ui.draw_rect(Rect2(px-1,py-5,2,10),Color(WHITE,intensity*0.7))

func study_icon(row,pos,size):
	if row.n==0:
		Items.paint(ui,row.id,pos,size)
		return
	var id: int=([0,3,6,8] if row.n==1 else [2,5,7,4])[h]
	ui.draw_set_transform(pos,0,Vector2.ONE*size/46.0)
	ui.skill_icon(id,Vector2.ZERO,Color.WHITE,row.n+1)
	ui.draw_set_transform(Vector2.ZERO)

func controls(entries):
	var widths: Array=[]
	var total:=0
	for entry in entries:
		var key_width:=ceili(ui.face.get_string_size(entry[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)+22
		var word_width:=ceili(ui.face.get_string_size(entry[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
		widths.append([key_width,word_width])
		total+=key_width+word_width+35
	var x:=roundi((1305-total)*0.5)
	for i in entries.size():
		var w: int=widths[i][0]
		ui.draw_rect(Rect2(x,664,w,29),Color("0a0715"))
		ui.draw_rect(Rect2(x+2,666,w-4,23),Color("402d40"))
		ui.draw_rect(Rect2(x+2,665,w-4,2),Color("98705e"))
		ui.draw_rect(Rect2(x+2,689,w-4,2),Color("745046"))
		ui.txt(entries[i][0],x+w*0.5,684,15,GOLD,ui.face,HORIZONTAL_ALIGNMENT_CENTER,0)
		ui.txt(entries[i][1],x+w+9,684,16,DIM,ui.face,HORIZONTAL_ALIGNMENT_LEFT,0)
		x+=w+widths[i][1]+35

func render():
	if page=="": return
	hover=get_global_mouse_position()
	if page=="bag":
		combined()
		return
	ground()
	ui.txt(PAGES[page],152,70,35,WHITE,ui.title)
	var modes=tabs()
	if modes.size()>1:
		for i in modes.size():
			button(Rect2(313+140*i,34,132,50),LABELS[modes[i]],modes[i]==page)
	else:
		Art.paint(ui,"crest",428,30)
	Art.paint(ui,"stock",50,104)
	Art.paint(ui,"offer",702,104)
	if is_grid():
		for i in filters().size(): button(Rect2(67+119*i,119,112,49),filters()[i],i==category)
	else:
		ui.txt({"forge":"选择打造类型","buy":"补给与材料","study":"研习战技"}[page],364,150,25,GOLD,ui.title)
		ui.rule(364,142,259,115,OUTLINE)
	for i in COUNT:
		var r: Rect2=cell(i)
		var idx: int=cursor/COUNT*COUNT+i
		if idx>=rows.size():
			if page in ["buy","study","forge"]: break
			frame("service",r,-1,false)
			continue
		var cur=rows[idx]
		var active:=idx==cursor
		var col: Color=gear.COLORS[cur.rank]
		var mid:=r.get_center()
		frame("list" if page in ["buy","study"] else ("recipe" if page=="forge" else "service"),r,cur.rank,active)
		if page in ["buy","study"]:
			if page=="study": study_icon(cur,Vector2(133,mid.y),72)
			else: Items.paint(ui,cur.id,Vector2(133,mid.y),71)
			ui.txt(cur.name,196,mid.y+7,23,col,ui.face,HORIZONTAL_ALIGNMENT_LEFT)
			ui.txt("%d 金币"%gear.PRICES[i] if page=="buy" else "Lv.  %d / 5"%book.skills[i],565,mid.y+7,18,GOLD)
		else:
			if page=="forge":
				Items.paint(ui,16 if cur.s==0 and cur.id==8 else cur.id,mid-Vector2(0,13),71)
				ui.txt(cur.name,mid.x,mid.y+45,17,col)
			else: Items.equipment(ui,cur.get("item",{}),cur.id,mid+Vector2(0,3),50)
			if cur.has("qty"): ui.txt(str(cur.qty),mid.x+24,mid.y+32,16,WHITE)
			if cur.has("item"):
				if cur.item.level: enhancement(r,cur.item.level)
				if book.worn[cur.s]==cur.n:
					Art.paint(ui,"mark",mid.x-38,mid.y-36)
	if is_grid():
		button(Rect2(116,573,80,38),"‹")
		button(Rect2(537,573,80,38),"›")
		ui.txt("第 %d / %d 页     ·     共 %d 件"%[cursor/COUNT+1,ceili(rows.size()/24.0),rows.size()],365,599,17,DIM)
	elif page=="forge":
		ui.txt("每次消耗 1 月晶，新装备直接放入背包",364,525,18,DIM)
		ui.txt("精良   /   稀有   /   史诗   /   传说",364,566,19,GOLD)
	else:
		ui.txt("当前角色   ·   "+g.NAMES[h],364,592,18,g.ACCENTS[h])
	if !rows.is_empty(): details(rows[cursor])
	var hints: Array=[["方向键","选择"],["Enter","确认"],["Esc","关闭"]]
	if is_grid(): hints+=[["Q / E","筛选"],["PgUp / PgDn","翻页"]]
	if modes.size()>1: hints.append(["T","切换服务"])
	if page=="reroll": hints.append(["X","选择词条"])
	controls(hints)

func details(row):
	var col: Color=gear.COLORS[row.rank]
	window(966,182)
	if page=="study": study_icon(row,Vector2(966,182),104)
	else: Items.equipment(ui,row.get("item",{}),16 if row.s==0 and row.id==8 and !row.has("item") else row.id,Vector2(1045 if row.s==0 else 966,182),102)
	var name_text: String=row.name
	if row.has("item") and row.item.level: name_text+="  +%d"%row.item.level
	ui.txt(name_text,966,273,27,col,ui.title)
	Art.paint(ui,"divider",822,301)
	var label: String=LABELS[page]
	var desc: String=""
	var line: String=""
	if row.has("item"):
		var item=row.item
		var worn: bool=book.worn[row.s]==row.n
		desc=(gear.TYPES[row.id]+'   ·   '+gear.FINISH[item.skin] if row.s==0 else gear.SLOTS[row.s])+("   ·   已穿戴" if worn else "")
		var opts=options(row)
		for i in item.mods.size():
			var k=item.mods.keys()[i]
			var y:int=337+i*34
			var chosen: bool=page=="reroll" and opts.find(k)==affix
			if chosen: ui.draw_rect(Rect2(742,y-24,448,33),Color("56334b"))
			affix_line(item,k,749,y,1048)
			if page=="enhance" and item.level<5 and gear.FIELDS[k][1]!=gear.FIELDS[k][2]:
				var next=item.duplicate(true)
				next.level+=1
				ui.txt("→  %d"%gear.effective(next,k),1135,y,18,MINT)
			if page=="reroll":
				ui.txt(("重铸" if chosen else "可选") if k in opts else "固定",1138,y,16,GOLD if chosen else DIM)
		if row.s==0: line=gear.CHAINS[item.kind]
		elif item.get("prism",false): line="8  夺招接力 · 破势后回敬首领招式"
		elif item.has("relic"): line=gear.UNIQUE[item.relic][2]
		match page:
			"bag": label="卸下" if worn else "装备"
			"sell": label="出售   ·   %d 金币"%gear.price(item)
			"enhance": label="强化   ·   %d 金币"%gear.cost(item) if item.level<5 else "已满级"
			"reroll":
				line="选择一条属性进行替换，保留强化等级"
				label="重铸   ·   1 月晶" if !opts.is_empty() else "没有可重铸词条"
	elif row.s==-1:
		desc="持有  × %d"%row.qty
		ui.txt(NOTES[row.n],966,363,22,WHITE)
		line="两种药剂共用 5 秒冷却" if row.n!=2 else "铁匠工坊可使用"
		label="购买   ·   %d 金币"%gear.PRICES[row.n] if page=="buy" else ("使用" if row.n<2 else "材料")
	elif page=="study":
		var lv: int=book.skills[row.n]
		desc="等级   %d / 5"%lv
		var effect: String=["所有武器的普攻伤害","主技能伤害",["壁垒持续时间","迅风持续时间","环绕星灵数量","环绕血羽数量"][h]][row.n]
		ui.txt(effect,966,350,21,WHITE)
		var unit: String=["+%d%%","+%d%%",["+%.1f 秒","+%.1f 秒","+%d 颗","+%d 枚"][h]][row.n]
		var mult: float=12 if row.n<2 else (1 if h>=2 else 0.4)
		ui.txt(unit%(lv*mult)+"   →   "+unit%(mini(5,lv+1)*mult),966,414,25,MINT)
		label="研习   ·   %d 金币"%(45+lv*25) if lv<5 else "已满级"
	else:
		desc="随机品质与词条"
		ui.txt(gear.CHAINS[row.id] if row.s==0 else "生成一件新的"+row.name,966,365,20,WHITE)
		label="打造   ·   1 月晶"
	if row.has("item"): gear_info(row.item,desc,966,295)
	else: ui.txt(desc,966,295,16,DIM)
	ui.txt(line,966,477,17,DIM)
	ui.txt(tip,966,516,17,GOLD if pending else MINT)
	button(Rect2(779,543,384,55),"Enter     "+("确认"+label if pending else label),true)

# A single bag cursor drives item details, try-on, and the stat deltas.
const STAT_KEYS=["hp","stamina","attack","armor","physical","power","damage","haste","leech","reflect","evade","recovery","move","jump","regen","cdr"]
func combined():
	var row=rows[cursor]
	var item: Dictionary=row.get("item",{})
	var worn: bool=row.s>=0 and book.worn[row.s]==row.n
	var accent: Color=g.ACCENTS[h]
	var col: Color=gear.COLORS[row.rank]
	var after=g.stats
	if row.s>=0:
		gear.slot=row.s
		gear.index=row.n
		after=gear.stats(h,true)
	ground()
	ui.txt("行 装",90,69,36,WHITE,ui.title)
	ui.txt(g.NAMES[h],226,65,24,accent,ui.title)
	ui.txt(("魔法" if h>=2 else "物理")+"系",326,64,16,DIM)
	Art.paint(ui,"crest",528,29)
	for entry in [[151,"stats","角色状态"],[402,"worn","已穿戴"],[722,"vault","随身背包"],[1097,"info","物品详情"]]:
		var x: int=entry[0]
		var id: String=entry[1]
		Art.paint(ui,id,x-Art.REGION[id].size.x,97)
		ui.txt(entry[2],x,132,22,GOLD,ui.title)
	var keys=STAT_KEYS.duplicate()
	if h>=2:
		keys[1]="mana"
		keys[4]="magic"
	for i in keys.size():
		var k: String=keys[i]
		var y:=174+27*i
		if i%2==0: ui.draw_rect(Rect2(29,y-20,243,26),Color("ffffff07"))
		var label: String=gear.FIELDS[k][0]
		if k=="cdr": label="冷却缩减"
		if k=="regen": label="资源恢复"
		Art.paint(ui,k,34,y-15)
		ui.txt(label,59,y,15,DIM,ui.face,HORIZONTAL_ALIGNMENT_LEFT,0)
		var val: String=str(g.stats[k])+gear.FIELDS[k][3]
		if i==0: val="%d / %d"%[g.hp,g.max_hp]
		if i==1: val="%d / %d"%[int(g.energy),g.capacity]
		ui.txt(val,219,y,15,WHITE,ui.face,HORIZONTAL_ALIGNMENT_RIGHT,0)
		var diff: int=after[k]-g.stats[k]
		if diff: ui.txt("%+d"%diff,267,y,14,MINT if diff>0 else ui.RED,ui.face,HORIZONTAL_ALIGNMENT_RIGHT,0)
	ui.txt("末列显示"+("卸下" if worn else "换装")+"后的变化",151,620,14,DIM)
	for s in 6:
		var it=gear.equipped(h,s)
		var y:=158+s*72
		var active: bool=s==row.s
		var rect:=Rect2(302,y,200,65)
		frame("wear",rect,-1 if it.is_empty() else it.rank,active)
		if !it.is_empty(): Items.equipment(ui,it,gear.icon_id(s,it),Vector2(329,y+32),43)
		ui.txt(gear.SLOTS[s],357,y+25,15,DIM,ui.face,HORIZONTAL_ALIGNMENT_LEFT,0)
		if !it.is_empty(): rank_badge(490,y+26,it.rank)
		ui.txt("未穿戴" if it.is_empty() else it.title,357,y+48,16,DIM if it.is_empty() else gear.COLORS[it.rank].lerp(Color.WHITE,.17),ui.face,HORIZONTAL_ALIGNMENT_LEFT,0)
		if it.get("level",0)>0: ui.txt("+%d"%it.level,486,y+48,16,SUN,ui.face,HORIZONTAL_ALIGNMENT_RIGHT,0)
	var perks: Array=[]
	if g.stats.triple: perks.append("三段跳")
	if g.stats.blink: perks.append("短冲")
	if g.stats.wind: perks.append("疾行")
	if g.stats.heal: perks.append("治疗")
	ui.txt(" · ".join(perks),402,618,13,MINT)
	for i in filters().size():
		button(Rect2(534+i*76,160,72,42),filters()[i],category==i)
	for j in COUNT:
		var r=cell(j)
		var idx: int=cursor/COUNT*COUNT+j
		var mid: Vector2=r.get_center()
		if idx>=rows.size():
			Art.paint(ui,"bag5",r.position.x,r.position.y)
			continue
		var cur=rows[idx]
		var active: bool=idx==cursor
		if cur.s<0:
			Art.paint(ui,"bag4" if active else "bag0",r.position.x,r.position.y)
			Items.paint(ui,cur.id,mid,43)
			ui.txt(str(cur.qty),mid.x+16,mid.y+25,14,WHITE)
		else:
			frame("bag",r,cur.rank,active)
			# Weapon icons are child sprites. Leave room for the upgrade badge above the blade tip.
			var enhanced:bool=cur.item.level>0
			Items.equipment(ui,cur.item,cur.id,mid+Vector2(0,3 if enhanced else -3),34 if enhanced else 40)
			if book.worn[cur.s]==cur.n: Art.paint(ui,"mark",mid.x-28,mid.y-31)
			if cur.item.level: enhancement(r,cur.item.level)
	button(Rect2(543,530,62,40),"‹")
	button(Rect2(840,530,62,40),"›")
	ui.txt("%d / %d     共 %d 件"%[cursor/COUNT+1,ceili(rows.size()/24.0),rows.size()],722,558,16,DIM)
	Art.paint(ui,"mark",560,599)
	ui.txt("已穿戴",607,613,15,MINT)
	ui.txt("G   锻造此部位 · 1 月晶" if row.s>=0 else "选择装备查看穿戴差值",776,613,15,DIM)
	window(1097,217)
	var loc:=Vector2(1175 if row.s==0 else 1097,216)
	Items.equipment(ui,item,row.id,loc,88)
	ui.txt(row.name+(" +%d"%item.level if item.get("level",0)>0 else ""),1097,311,25,col,ui.title)
	var desc: String="持有 × %d"%row.get("qty",0)
	if row.s>=0:
		desc=(gear.TYPES[row.id]+" · "+gear.FINISH[item.skin] if row.s==0 else gear.SLOTS[row.s])+(" · 已穿戴" if worn else "")
		gear_info(item,desc,1097,337)
		for i in item.mods.size():
			var k=item.mods.keys()[i]
			affix_line(item,k,966,381+i*34,1227)
	else:
		ui.txt(NOTES[row.n],1097,394,17,WHITE)
		ui.txt(desc,1097,337,16,DIM)
	Art.paint(ui,"divider",953,344)
	if row.s==0:
		ui.txt(gear.CHAINS[row.id],1097,510,16,DIM)
		ui.txt("U   "+g.Arts.NAMES[row.id]+(" · "+g.Arts.Duel.TIPS[row.id] if row.id<6 else ""),1097,536,16,accent)
	if item.get("prism",false):
		var stored:int=g.echo.stored if worn and g.mode=="fight" else item.echo
		ui.txt("8   夺招接力    ·    "+("未蓄招" if stored<0 else g.echo.NAMES[stored]),1097,477,17,accent)
		ui.txt("打断连招夺技，再次夺招强化 18%",1097,507,15,WHITE)
		ui.txt("胜利后保留，跨首领释放增伤 28%",1097,533,15,MINT)
	if item.has("relic"):
		ui.txt(g.Encounter.NAMES[item.relic/2]+"  ·  专属效果",1097,510,16,gear.COLORS[4])
		ui.txt(gear.UNIQUE[item.relic][2],1097,536,14,gear.COLORS[4])
	ui.txt(tip,1097,566,15,MINT)
	var action_name: String=("卸下" if worn else "装备") if row.s>=0 else ("使用" if row.n!=2 else "查看用途")
	button(Rect2(961,582,272,44),"Enter     "+action_name,true)
	controls([["方向键","选择"],["Q / E","分类"],["PgUp / PgDn","翻页"],["点击穿戴栏","定位物品"],["B","关闭"]])
