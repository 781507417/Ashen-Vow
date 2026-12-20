extends SceneTree
const Armed=preload("res://game/armed.gd")
const Gear=preload("res://game/gear.gd")
const Combat=preload("res://game/weapons.gd")
var font:=SystemFont.new()
var board: Node2D

func _initialize():
	run.call_deferred()

func label(text,pos,color,size):
	var l=Label.new()
	l.add_theme_font_override("font",font)
	l.add_theme_font_size_override("font_size",size)
	l.text=text
	l.position=pos
	l.modulate=color
	board.add_child(l)

func render(name):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/"+name+".png"))
	board.queue_free()
	await process_frame

func run():
	font.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	RenderingServer.set_default_clear_color(Color("110f1c"))
	board=Node2D.new()
	root.add_child(board)
	for w in 9:
		for f in 16:
			var spr=Armed.new()
			board.add_child(spr)
			spr.display(w,80+f,-1,Vector2(35+f*80,73+80*w),1,1.2,Color.WHITE)
	await render("poses")
	board=Node2D.new()
	root.add_child(board)
	label("烬月之誓    /    武器外观",Vector2(46,22),Color("ffdfa0"),28)
	var ids=[0,1,3,4,7,10]
	for j in ids.size():
		label(Gear.FINISH[ids[j]],Vector2(202+j*182,80),Color("ddc6b5"),19)
	for row in 4:
		var w: int=[1,3,6,7][row]
		var y:=120+row*148
		var tile=ColorRect.new()
		tile.position=Vector2(34,y)
		tile.size=Vector2(1212,138)
		tile.color=Color("231e32") if row%2==0 else Color("1b172a")
		board.add_child(tile)
		label(Gear.TYPES[w],Vector2(57,y+54),Combat.INK[w],22)
		for j in ids.size():
			var spr=Armed.new()
			board.add_child(spr)
			spr.display(w,[0,84,89,89][row],ids[j],Vector2(202+j*182,y+126),1,2.35,Color.WHITE)
	await render("finishes")
	quit()
