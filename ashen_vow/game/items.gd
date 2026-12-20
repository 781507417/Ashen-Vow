extends RefCounted
const PRISM=preload("res://art/bosses/arena.png")
const RELICS=preload("res://art/bosses/ember/regalia.png")
const SCYTHE=preload("res://art/motion/lise/icon.png")
const SCYTHE_RECT=Rect2(58,42,88,88)
const ATLAS=preload("res://art/items.png")
const BOUNDS := [
	Rect2(35,42,244,240),Rect2(328,10,292,300),Rect2(641,3,282,304),Rect2(958,9,289,299),
	Rect2(12,343,298,262),Rect2(341,342,260,261),Rect2(662,317,260,300),Rect2(978,330,249,276),
	Rect2(10,634,291,296),Rect2(331,652,288,244),Rect2(654,664,256,246),Rect2(961,628,262,304),
	Rect2(54,950,204,290),Rect2(360,954,226,280),Rect2(675,951,218,279),Rect2(968,952,261,285)]
static func paint(canvas,id,center,size,tint=Color.WHITE):
	var src: Rect2=SCYTHE_RECT if id==16 else BOUNDS[id]
	var extent := src.size*float(size)/maxf(src.size.x,src.size.y)
	canvas.draw_texture_rect_region(SCYTHE if id==16 else ATLAS,Rect2(center-extent*0.5,extent),src,tint)

# Weapon icons have their own materials so the rest of the HUD is unaffected.
static func create_icon():
	var icon=Sprite2D.new()
	icon.texture=ATLAS
	icon.region_enabled=true
	icon.region_filter_clip_enabled=true
	icon.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/icon.gdshader")
	mat.set_shader_parameter("finishes",preload("res://art/finishes.png"))
	icon.material=mat
	icon.hide()
	return icon

static func equipment(canvas,item,id,center,size):
	if item.get("prism",false):
		var side=Vector2.ONE*size
		canvas.draw_texture_rect_region(PRISM,Rect2(center-side*.5,side),Rect2(0,160,40,40))
		return
	if item.has("relic"):
		var extent:Vector2=Vector2.ONE*size
		canvas.draw_texture_rect_region(RELICS,Rect2(center-extent*.5,extent),Rect2(item.relic*48,288,48,48))
		return
	if !item.has("skin"):
		paint(canvas,id,center,size)
		return
	var icon=canvas.weapon_icons[canvas.used_icons]
	canvas.used_icons+=1
	var rect: Rect2=SCYTHE_RECT if id==8 else BOUNDS[id]
	icon.texture=SCYTHE if id==8 else ATLAS
	icon.region_rect=rect
	icon.position=center
	icon.scale=Vector2.ONE*size/maxf(rect.size.x,rect.size.y)
	icon.material.set_shader_parameter("cell",Vector2(item.skin%4,item.skin/4))
	icon.material.set_shader_parameter("bounds",Vector4(rect.position.x,rect.position.y,rect.size.x,rect.size.y))
	icon.show()
