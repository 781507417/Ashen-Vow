extends Node2D

# Static architecture is cached by CanvasItem. Only the fire and airborne ash redraw.
const STONE = preload("res://art/mainlevbuild.png")
const RELICS = preload("res://art/decorative.png")
var rng := RandomNumberGenerator.new()
var menu := true
var arena:=0
const TRIAL_BACKS=[null,preload("res://art/bosses/foundry.png"),preload("res://art/bosses/zenith.png"),preload("res://art/bosses/ossuary.png")]
var rage := false
var glow: Texture2D

func _ready():
	var img := Image.create(128,128,false,Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var k := maxf(0,1-Vector2(x-63.5,y-63.5).length()/64)
			img.set_pixel(x,y,Color(1,1,1,k*k))
	glow = ImageTexture.create_from_image(img)

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func tile(tex,x,y,w,h,u,v,a,b,tint=Color.WHITE):
	draw_texture_rect_region(tex,Rect2(x,y,w,h),Rect2(u,v,a,b),tint)

func light(p,r,c):
	draw_texture_rect(glow,Rect2(p-Vector2.ONE*r,Vector2.ONE*r*2),false,c)

func _draw():
	rng.seed = 112
	if arena>0 and !menu:
		draw_texture(TRIAL_BACKS[arena],Vector2.ZERO)
		if rage:
			var col:Color=[Color.WHITE,Color("f43816"),Color("7a34c1"),Color("079766")][arena]
			box(0,0,640,285,Color(col,.12))
			light(Vector2(320,135),207,Color(col,.32))
	else:
		cathedral()
	floor_tiles()

func cathedral():
	var dusk := Color("fc9770") if !rage else Color("f54261")
	for y in range(-10,365):
		var c := Color("140f23").lerp(Color("8c435d"),smoothstep(15,155,y))
		c = c.lerp(dusk,smoothstep(118,221,y))
		c = c.lerp(Color("321f3d"),smoothstep(206,280,y))
		box(-12,y,664,1,c)
	for i in 184:
		var x := rng.randi_range(0,640)
		var y := rng.randi_range(5,160)
		box(x,y,1,1,Color(1,0.81,0.65,rng.randf_range(0.13,0.82)))
		if i%18==0:
			box(x-2,y,5,1,Color("ffffff66"))
			box(x,y-2,1,5,Color("ffffff66"))
	var p := Vector2(320,135)
	light(p,207,Color("ff572bd9"))
	light(p,106,Color("ffb357"))
	for r in [79,75,64]:
		draw_arc(p,r,0,TAU,144,Color("ffdc9277"),0.6)
	for i in 48:
		var d := Vector2.from_angle(PI*i/24)
		draw_line(p+d*75,p+d*(84 if i%4==0 else 78),Color("ffe6abaf"))
	draw_circle(p,53,Color("ff9e50"))
	draw_circle(p,50,Color("ffeaab"))
	draw_circle(p+Vector2(0,-3),47.5,Color("2b152a"))
	light(p+Vector2(0,51),64,Color("ffcc70ee"))
	for i in 68:
		var x := rng.randi_range(-65,625)
		var y := rng.randi_range(104,216)
		var w := rng.randi_range(15,92)
		for j in 5:
			box(x+rng.randi_range(-16,16),y+j*2,w*rng.randf_range(0.45,1.1),rng.randi_range(1,3),Color("68254830"))
	for layer in 3:
		var col := [Color("a3535c"),Color("673550"),Color("39243e")][layer] as Color
		for i in 86:
			var x := rng.randi_range(-15,650)
			var y := rng.randi_range(181,230)+layer*16
			var w := rng.randi_range(4,20)
			box(x,y,w,98,col)
			if i%4==0:
				spire(x,y,w,rng.randi_range(9,32),col)
		if layer==0:
			for x in [81,108,162,179,241,391,410,463,545,574]:
				spire(x,rng.randi_range(158,196),15,rng.randi_range(32,58),col)
		if layer==1:
			for x in range(-20,675,38):
				box(x,207,38,6,col)
				box(x,210,6,72,col)
				draw_arc(Vector2(x+22,229),19,PI,TAU,18,col,6)
				box(x+2,201,2,7,col)
	for y in 59:
		box(-10,230+y,660,1,Color(0.12,0.09,0.19,y/64.0))
	for x in [42,225,415,598]:
		pillar(x)
	for bounds in [[42,225],[225,415],[415,598]]:
		arch(bounds[0],bounds[1])
	for x in [5,619]:
		for y in range(0,287,48):
			tile(STONE,x-14,y,45,48,784,208,32,48,Color("8d809d"))
	for x in [76,195,252,388,445,564]:
		chain(x, 95 if x==252 or x==388 else 119+(x%3)*11)
	for x in range(-10,660,24):
		box(x,258,23,32,Color("1e1829"))
		box(x,258,22,1,Color("664357"))
		if x%48==14:
			box(x+5,247,9,14,Color("191628"))
			box(x+3,247,13,3,Color("34233b"))
			box(x+5,246,9,1,Color("935462"))
	for x in [3,195,420,607]:
		tile(RELICS,x,245,36,40,5,165,36,32,Color("aea0c0"))
	for x in [16,48,204,226,400,428,558,612]:
		tile(RELICS,x,225,17,60,0,16,16,48,Color("9884a4"))

func floor_tiles():
	ledge(-12,285,664,80)
	if menu:
		for x in [92,244,396,548]:
			ledge(x-72,226,144,12)
			ledge(x-59,238,118,53)
			light(Vector2(x,199),76,Color("ffad5844"))
	# Combat platforms are drawn from the moving collision layout in Arena.
	for x in [15,625]:
		tile(RELICS,x-11,204,22,81,63,16,16,48)
	for y in 46:
		box(-10,y-9,660,1,Color(0.04,0.025,0.08,0.8*(1-y/46.0)))
	for i in 34:
		for x in [i-9,648-i]:
			box(x,-8,1,376,Color(0.03,0.02,0.08,0.7*(1-i/34.0)))

func spire(x,y,w,h,c):
	box(x,y,w,90,c)
	box(x-2,y,w+4,3,c)
	box(x+w/2,y-h-8,1,12,c)
	draw_colored_polygon(PackedVector2Array([Vector2(x-1,y),Vector2(x+w/2,y-h),Vector2(x+w+1,y)]),c)
	for i in 3:
		if rng.randf()<0.6:
			box(x+2,y+6+i*7,1,3,Color("ffbb7290"))

func pillar(x):
	box(x-19,0,38,286,Color("171425"))
	for i in 3:
		tile(STONE,x-16,74+i*67,32,68,399,112,17,80,Color("aaa1bc"))
		box(x-19,74+i*67,2,59,Color("905261"))
		box(x+17,74+i*67,1,59,Color("bd6e64"))
		box(x-12,74+i*67,24,68,Color("20163185"))
	for y in [56,71,242,255]:
		tile(STONE,x-25,y,50,16,496,128,64,16,Color("d6bac3"))
		box(x-25,y,50,1,Color("865563"))
	tile(RELICS,x-10,89,20,60,86,16,9,32,Color("dbc0cb"))

func arch(a,b):
	var cx = (a+b)*0.5
	var r = (b-a)*0.5-19
	for x in range(a,b):
		var dy = sqrt(maxf(0,r*r-(x-cx)*(x-cx)))
		box(x,-10,1,105-int(dy*0.83),Color("151222"))
	for i in 17:
		var poly := PackedVector2Array()
		for pair in [[i,0],[i+0.96,0],[i+0.96,16],[i,16]]:
			var ang = PI+PI*pair[0]/17
			poly.append(Vector2(cx+cos(ang)*(r+pair[1]),95+sin(ang)*(r*0.83+pair[1])))
		draw_colored_polygon(poly,Color("302338").lightened(rng.randf_range(0,0.046)))
		draw_line(poly[0],poly[1],Color("ba6b5f"),1)
		draw_line(poly[2],poly[3],Color("523544"),1)
	for x in [a+19,b-20]:
		box(x,95,1,147,Color("925565"))

func chain(x,h):
	for y in range(0,h,6):
		draw_rect(Rect2(x-1,y,4,5),Color("1a1323"),false,1)
		box(x,y+3,2,5,Color("241627"))
	box(x-4,h,9,3,Color("29192a"))
	draw_colored_polygon(PackedVector2Array([Vector2(x-5,h+3),Vector2(x+5,h+3),Vector2(x,h+16)]),Color("1a1426"))

func ledge(x,y,w,h):
	box(x,y,w,h,Color("171523"))
	for j in range(13,h,16):
		for i in range(0,w-15,16):
			tile(STONE,x+i,y+j,16,16,736+(i%32),272+(j/16%2)*16,16,16,Color("988da9"))
	for i in range(0,w,32):
		var n := mini(32,w-i)
		tile(STONE,x+i,y,n,14,496+(i%64),128,n,16,Color("ffe0c6"))
		box(x+i+1,y,n-2,1,Color("e59872"))
		box(x+i+1,y+2,n-2,1,Color("80504c"))
		box(x+i,y+12,n,3,Color("090814"))
		if h>20 and i%64==0:
			tile(RELICS,x+i+6,y+13,13,23,96,16,15,33,Color("b49097"))
	if h>50:
		for j in range(0,h):
			box(x,y+j,w,1,Color(0.04,0.03,0.08,smoothstep(6,52,j)))
