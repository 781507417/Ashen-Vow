extends SceneTree
const Armed=preload("res://game/armed.gd")
func _initialize():
	render.call_deferred()
func render():
	RenderingServer.set_default_clear_color(Color("140f20"))
	var canvas=Node2D.new()
	root.add_child(canvas)
	for page in ["heavy","landing","light"]:
		var row: Array={"heavy":[0,259,262,265,268,270,272,275,278],"landing":[0,32,34,36,40,44,46,48,50],"light":[0,82,84,85,86,87,89,91,93]}[page]
		for w in 6:
			for i in row.size():
				var spr=Armed.new()
				canvas.add_child(spr)
				spr.display(w,row[i],-1,Vector2(50+142*i,105+119*w),1,1.45 if w==1 else 1.63,Color.WHITE)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/"+page+".png"))
		for spr in canvas.get_children(): spr.queue_free()
		await process_frame
	quit()
