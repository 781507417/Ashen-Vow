extends SceneTree
const Gear=preload("res://game/gear.gd")
const Try=preload("res://game/try_on.gd")
const Weapons=preload("res://game/weapons.gd")

func _initialize():
	show_all.call_deferred()

func show_all():
	var movie=OS.get_cmdline_user_args().has('video')
	var stage=Node2D.new()
	RenderingServer.set_default_clear_color(Color('100d1d'))
	root.add_child(stage)
	var labels=SystemFont.new()
	labels.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	for i in 9:
		var base=Vector2(426*(i%3),240*(i/3))
		var tile=ColorRect.new()
		tile.position=base+Vector2(5,5)
		tile.size=Vector2(416,230)
		tile.color=Color("1b1729")
		stage.add_child(tile)
		var preview=Try.new()
		stage.add_child(preview)
		preview.position=base+Vector2(152,189)
		preview.scale=Vector2(2.38,2.38)
		preview.show_kind(0 if i<3 else (1 if i<6 else (2 if i<8 else 3)),i)
		for j in 2:
			var text=Label.new()
			text.add_theme_font_override("font",labels)
			text.add_theme_font_size_override("font_size",25 if !j else 17)
			text.position=base+Vector2(0,11 if j==0 else 195)
			text.size=Vector2(426,35)
			text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
			text.modulate=Weapons.INK[i] if !j else Color("ead6c0")
			text.text=Gear.TYPES[i] if !j else Gear.CHAINS[i]
			stage.add_child(text)
	for j in (212 if movie else 125):
		await process_frame
		if movie:
			if j==105:
				for node in stage.get_children():
					if node is Try: node.show_kind(node.hero,node.kind,[1,4,10,7,6,3,12,10,15][node.kind])
			continue
		if j==86:
			for node in stage.get_children():
				if node is Try:
					node.set_process(false)
					node.g.combo=Weapons.TEMPO[node.kind].size()
					node.g.attack="normal"
					node.g.duration=1
					node.g.swing=[0.31,0.58,0.61,0.76,0.42,0.48,0.53,0.78,0.47][node.kind]
					node.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/weapons.png"))
	quit()
