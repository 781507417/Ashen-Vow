extends SceneTree
const Cels=preload("res://game/cels.gd")
func _initialize():
	render.call_deferred()

func render():
	var board=Node2D.new()
	root.add_child(board)
	RenderingServer.set_default_clear_color(Color("211927"))
	for w in 6:
		for i in 48:
			var col: int=[w,w+13,w+19][i/16]
			var d: Array=Cels.Data.FRAMES[col][i%16]
			var layer=Sprite2D.new()
			layer.centered=false
			layer.region_enabled=true
			layer.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
			layer.texture=Cels.SHEETS[col]
			layer.region_rect=d[0]
			layer.offset=d[0].position-d[1]
			layer.position=Vector2(62+i%8*160,107+i/8*120)
			layer.scale=Vector2.ONE*(75.0/Cels.BODY[col])
			var tag=Label.new()
			tag.position=layer.position+Vector2(-58,-18)
			tag.text=str(i if i<16 else i+16)
			board.add_child(tag)
			board.add_child(layer)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ashen_build/preview/index_%s.png"%w))
		for child in board.get_children(): child.queue_free()
		await process_frame
	quit()
