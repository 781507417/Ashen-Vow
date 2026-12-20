extends SceneTree
# Offline animation stage. One exposure captures all six lanes at the same beat.
const C=preload("res://game/cels.gd")
const TILE=Vector2i(448,320)
const PIVOT=Vector2(188,261)
const ZOOM=3.5
const BG=Color("00ff00")
const TRACKS=["flight","air_j","air_k"]
const POSES=[
	[[48,49,50,50,51,51,52,53,53],[50,51,40,44,60,61,62,52,53],[50,51,58,59,60,47,61,52,53]],
	[[48,49,49,50,51,51,52,52,53],[50,51,4,44,60,61,56,52,53],[50,51,10,42,60,47,61,52,53]],
	[[48,49,49,50,51,52,52,53,53],[50,51,59,5,14,6,62,52,53],[50,51,58,59,60,61,62,52,53]],
	[[48,49,50,51,51,52,52,52,53],[50,51,58,59,60,61,63,52,53],[50,51,57,5,9,10,7,52,53]],
	[[48,49,50,50,51,51,52,53,53],[50,51,57,4,6,7,58,52,53],[50,51,58,5,6,7,57,52,53]],
	[[48,49,50,51,51,52,52,53,53],[50,51,59,60,6,61,60,52,53],[50,51,60,13,15,61,59,52,53]]
]
# Hip seam above the floor in game units. Exposed leg is drawn from the
# corresponding jump sheet. X,Y are the follow-through of the upper body.
const CUT=[
	[[15,0,0],[16,-1,0],[15,3,0],[12,4,1],[14,1,1]],
	[[18,-1,0],[13,-1,0],[14,2,0],[12,4,1],[13,2,1]],
	[[15,-1,0],[15,1,0],[12,4,0],[13,5,1],[14,1,1]],
	[[17,-1,0],[17,0,0],[17,1,0],[17,0,0],[17,-1,1]],
	[[15,0,0],[17,0,0],[16,2,0],[16,-1,1],[15,0,1]],
	[[16,0,0],[13,-1,0],[13,4,0],[13,3,0],[12,1,1]]
]
const CUT_K=[
	[[16,-2,0],[17,-1,-1],[15,4,0],[11,5,2],[12,2,1]],
	[[16,-2,0],[16,-2,-2],[14,2,0],[10,4,3],[12,3,2]],
	[[16,-2,0],[15,-1,-1],[14,4,0],[12,5,1],[14,2,1]],
	[[17,-1,0],[17,-2,-1],[15,0,-1],[14,-2,0],[17,-1,1]],
	[[15,0,0],[15,0,0],[11,2,0],[11,-2,1],[11,0,1]],
	[[13,-1,0],[15,-1,-1],[13,2,0],[13,4,1],[12,2,1]]
]
var images={}
var output:String

func part(w:int,n:int):
	var id:int=w if n<16 else (w+13 if n<48 else w+19)
	var d:Array=C.Data.FRAMES[id][n%16]
	if !images.has(id):
		images[id]=Image.load_from_file(ProjectSettings.globalize_path(C.SHEETS[id].resource_path))
	var img:Image=images[id].get_region(Rect2i(d[0]))
	var factor:float=49.0*ZOOM/C.BODY[id]
	img.resize(roundi(img.get_width()*factor),roundi(img.get_height()*factor),Image.INTERPOLATE_NEAREST)
	return [img,((d[0].position-d[1])*factor).round(),(d[4]-d[1])*factor,(d[5]-d[1])*factor]

func joint(w:int,action:int,j:int,board:Image):
	var pos:=Vector2i(w%3,w/3)*TILE
	var n:int=POSES[w][action][j]
	var upper=part(w,n)
	var shift:=PIVOT
	var torso:Image=upper[0]
	if action==0 or j<2 or j>=7:
		var altitude:float=([0,3,7,8,10,9,7,4,1] if action==0 else [7,9,0,0,0,0,0,7,4])[j]
		shift.y-=altitude*ZOOM
	else:
		var cut:Array=(CUT if action==1 else CUT_K)[w][j-2]
		var leg_id:int=[52,51,51,52,52][j-2]
		var leg=part(4 if w==5 and n in [13,15,59] else w,leg_id)
		var waist:float=14.0 if w<3 else (13.0 if w==4 else 15.5)
		shift+=Vector2(cut[1],cut[2]+cut[0]-16)*ZOOM
		var foot:=PIVOT+Vector2(cut[1]*0.65-1,cut[2]+waist-18)*ZOOM
		var legs:Image=leg[0]
		var seam:=roundi((PIVOT.y+(cut[2]-18)*ZOOM)-foot.y-leg[1].y)
		var region:=Rect2i(0,seam-7,legs.get_width(),legs.get_height()-seam+7)
		var lower:=legs.get_region(region)
		for x in lower.get_width():
			var dx:float=(x+leg[1].x)/ZOOM
			if dx>(9.7 if w==3 else 13.3) or dx< -10.0:
				lower.fill_rect(Rect2i(x,0,1,lower.get_height()),Color.TRANSPARENT)
		board.blend_rect(lower,Rect2i(Vector2i.ZERO,lower.get_size()),pos+Vector2i(foot+leg[1])+region.position)
		var limit:=roundi(-(cut[0]+3)*ZOOM-upper[1].y)
		for x in torso.get_width():
			var dx:float=(x+upper[1].x)/ZOOM
			for y in range(limit,torso.get_height()):
				var px:=torso.get_pixel(x,y)
				if w<2 and n in [47,56,61] and dx>5 and y<limit+(20 if w==0 else 28): continue
				if w==5 and dx>3 and y<limit+16 and n!=6 and n!=15: continue
				if dx>7 and has_metal(torso,x,y): continue
				if w==3 and dx>9 and px.r<0.13 and px.g<0.14 and px.b<0.17 and y<limit+28: continue
				if dx< -8.0 and y<limit+minf((-dx-7)*4,37): continue
				if y<limit+3 and absf(dx)<8: continue
				torso.set_pixel(x,y,Color.TRANSPARENT)
	board.blend_rect(torso,Rect2i(Vector2i.ZERO,torso.get_size()),pos+Vector2i(shift+upper[1]))
	var tip:Vector2=shift+upper[2]
	var grip:Vector2=shift+upper[3]
	return [n,roundi(tip.x),roundi(tip.y),roundi(grip.x),roundi(grip.y)]

func has_metal(img:Image,x:int,y:int):
	for offset in [Vector2i.ZERO,Vector2i(0,2),Vector2i(0,-2),Vector2i(2,0),Vector2i(-2,0)]:
		var at:=Vector2i(x,y)+Vector2i(offset)
		if at.x<0 or at.x>=img.get_width() or at.y<0 or at.y>=img.get_height(): continue
		var p:=img.get_pixelv(at)
		if minf(p.g,p.b)-p.r>0.07 and p.a>0.45: return true
	return false

func _initialize():
	output=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output+"/keys")
	var aligned:=OS.get_cmdline_user_args().has("aligned")
	var data={grid=[3,2],tile=[TILE.x,TILE.y],pivot=[PIVOT.x,PIVOT.y],scale=ZOOM,tracks=[]}
	for action in 3:
		for w in 6:
			data.tracks.append({weapon=w,cell=w,name=TRACKS[action],start=action*18 if aligned else posmod(action-w%3,3)*18,keys=[],samples=range(15)+[16]})
	# Offset the three columns so the source films different actions at once.
	for block in 3:
		for j in 9:
			var frame:=Image.create(TILE.x*3,TILE.y*2,false,Image.FORMAT_RGBA8)
			frame.fill(BG)
			for w in 6:
				var action:int=block if aligned else (block+w%3)%3
				data.tracks[action*6+w].keys.append(joint(w,action,j,frame))
			frame.convert(Image.FORMAT_RGB8)
			if frame.save_png(output+"/keys/%04d.png"%(block*9+j))!=OK:
				quit(1)
				return
	var file:=FileAccess.open(output+"/take.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(data,"\t"))
	print("Staged 27 keys in 6 lanes")
	quit()
