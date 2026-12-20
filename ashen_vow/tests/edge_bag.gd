extends SceneTree
# UI stress fixture. Keep inventory, upgrades, loot and slot focus confined to a test character.
var g
var failures:=0
func _initialize(): run.call_deferred()

func check(ok,msg):
	if !ok:
		failures+=1
		push_error(msg)

func snap(tag):
	if DisplayServer.get_name()=="headless": return
	g.get_node("Interface").queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var dest:=ProjectSettings.globalize_path("res://../ashen_build/preview/Edge-"+tag+".png")
	check(root.get_texture().get_image().save_png(dest)==OK,"Capture failed")

func run():
	g=load("res://game/main.tscn").instantiate()
	g.testing=true
	root.add_child(g)
	var gear=g.gear
	var pack=g.pack
	check(!gear.persistent,"Testing cannot save equipment")
	var book=gear.books[0]
	# Seven visibly distinct grades. The boss-only rank belongs to armor, not weapons.
	for s in 6:
		var rank:int=[6,4,3,2,1,0][s]
		var item=gear.reward(0,s,rank)
		if s==1:
			item.relic=2
			item.title=gear.UNIQUE[2][0]
		if s==2: item.mods={jump=9,move=10,wind=1}
		item.level=5
		book.worn[s]=book.bag[s].size()-1
	var extra=gear.reward(0,1,5)
	extra.level=4
	g.recalc(true)
	var before=book.duplicate(true)
	g.open_panel()
	pack.focus_item(0,book.worn[0])
	await snap("upgrades")
	pack.focus_item(2,book.worn[2])
	await snap("wind")
	for service in ["enhance","reroll","sell","study","buy","forge"]:
		pack.open(service)
		if pack.is_grid(): pack.focus_item(0,book.worn[0])
		await snap(service)
	check(book==before,"Drawing inventory must not mutate any items")
	for n in 24:
		gear.reward(0,0,[0,1,2,3,5,6][n%6]).level=1+n%5
	g.open_panel()
	pack.filter_by(1)
	pack.choose(21)
	await snap("weapons")
	check(g.get_node("Interface").used_icons<=26,"Icon pool")
	print("Bag errors: ",failures)
	quit(failures)
