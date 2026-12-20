extends Sprite2D
const Cels=preload("res://game/cels.gd")
const Gear=preload("res://game/gear.gd")
static var SHEETS: Array=Cels.SHEETS
var unit := 0.2
var kind := -1
var pose := -1
var skin := -1
# The eye origin is relative to its own planted foot. The last pair gives
# the atlas offset into the corresponding artist-drawn closed-eye cel.
const EYELID=[
	Vector4(26,-162,625,1),
	Vector4(13,-196,620,5),
	Vector4(33,-174,626,3)
]

func _init():
	centered=false
	region_enabled=true
	region_filter_clip_enabled=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://game/armed.gdshader")
	mat.set_shader_parameter("finishes",preload("res://art/finishes.png"))
	material=mat
	hide()

func display(w,f,finish,p,dir,factor,tint,clock:float=-1.0):
	var idle:bool=w>=3 and w<=5 and f<16
	if idle:
		# Independent clocks keep the blink from falling on the same part
		# of every breath. Sampling the game clock also honours hit stop.
		var t:float=clock if clock>=0 else f/11.0
		var angle:=TAU*t/3.25
		var rise:float=1.6*sin(angle-0.18*sin(angle))
		var wind:=5.0*sin(angle-1.08)+1.8*sin(angle*1.7-0.9)
		var blink:=fposmod(t,8.9)
		var closed:bool=(blink>=2.8 and blink<2.92) or (blink>=7.61 and blink<7.72)
		material.set_shader_parameter("rest",Vector4(w,rise,wind,1.0 if closed else 0.0))
	elif kind>=3 and kind<=5 and pose<16:
		material.set_shader_parameter("rest",Vector4.ZERO)
	if kind!=w or pose!=f:
		kind=w
		pose=f
		var cel:=Cels.placement(w,f)
		var data: Array=cel[1]
		unit=cel[3]
		texture=SHEETS[cel[0]]
		region_rect=data[0]
		if idle:
			# Transparent gutters allow the tips of the cape and ponytail to lift.
			region_rect=region_rect.grow(9)
			material.set_shader_parameter("rest_root",cel[2])
			material.set_shader_parameter("eyelid",EYELID[w-3])
		offset=region_rect.position-cel[2]
		material.set_shader_parameter("surface_center",data[2])
		material.set_shader_parameter("basis",data[3])
	var id: int=finish if finish>=0 else Gear.DEFAULT_SKIN[w]
	if id!=skin:
		skin=id
		material.set_shader_parameter("cell",Vector2(id%4,id/4))
	position=p.round()
	scale=Vector2(dir,1)*factor*unit
	self_modulate=tint
	show()
