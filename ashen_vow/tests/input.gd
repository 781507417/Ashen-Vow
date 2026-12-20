extends SceneTree
var g
var errors := 0

func _initialize():
	run.call_deferred()

func send(code,down):
	var ev := InputEventKey.new()
	ev.keycode=code
	ev.physical_keycode=code
	ev.pressed=down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(code):
	send(code,true)
	send(code,false)

func expect(value,label):
	if !value:
		errors+=1
		push_error(label)

func run():
	g=load("res://game/main.tscn").instantiate()
	root.add_child(g)
	await physics_frame
	tap(KEY_D)
	tap(KEY_ENTER)
	expect(g.mode=="haven","enter haven")
	tap(KEY_ENTER)
	expect(g.hero==1 and g.mode=="fight","input on menu")
	send(KEY_D,true)
	for n in 25: await physics_frame
	var takeoff:float=g.p.x
	send(KEY_J,true)
	for n in 20: await physics_frame
	expect(absf(g.p.x-takeoff)<0.01,"bow planted while holding D")
	for n in 62: await physics_frame
	send(KEY_D,false)
	send(KEY_J,false)
	expect(g.p.x>160 and g.bhp<g.MAX_BOSS,"run and shoot")
	# Wait for recovery of the second arrow volley before dodging.
	for i in 50:
		if g.can_evade(): break
		await physics_frame
	tap(KEY_L)
	for n in 6: await physics_frame
	expect(g.dash_cd>0,"dash from actual keyboard event")
	tap(KEY_TAB)
	tap(KEY_A)
	tap(KEY_ENTER)
	expect(g.mode=="haven","enter haven")
	tap(KEY_ENTER)
	tap(KEY_O)
	for n in 15: await physics_frame
	expect(g.hero==0 and g.skill_cd>0 and g.p.x>114,"knight skill from keyboard")
	print("Input errors: ",errors)
	quit(errors)
