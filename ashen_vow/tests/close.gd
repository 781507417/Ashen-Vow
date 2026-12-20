extends SceneTree
func _initialize():
	run.call_deferred()

func run():
	var g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	await create_timer(0.3).timeout
	g.sound.play("start")
	print("Requesting window close")
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)

func _process(_delta):
	if Engine.get_process_frames()>3000:
		push_error("Window close failed")
		quit(1)
	return false
