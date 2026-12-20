extends RefCounted
# 0..279 legacy combat clock. 280..295 airborne J, 296..311 airborne K, 312 pivot.
# Branch frames occupy 313..440. The uninterrupted light-string endings
# and ultimate still use the public clip clocks, with their own new sheets.
const Forms=preload("res://game/form_data.gd")
const FORMS_FIRST=313
const FRAME_COUNT=441
const BANK=44
const LAST=[112,96,112,112,112,128]
# Key 6/8/10/11/13 = the contact pose selected for each weapon's strike.
const CADENCE=[
	[0,1,2,3,4,6,8,8,9,10,11,12,13,14,14,15],
	[0,1,2,3,4,5,6,7,8,8,9,10,10,11,13,15],
	[0,1,2,3,4,5,6,8,9,10,11,12,13,13,14,15],
	[0,1,2,3,4,5,6,8,8,9,10,10,10,11,13,15],
	[0,1,2,3,4,6,8,8,9,10,11,12,13,13,14,15],
	[0,1,2,3,4,6,7,8,9,10,11,11,12,13,14,15]]
const AWAKEN=[
	[0,1,2,3,4,5,6,7,8,9,10,10,11,11,12,12,13,13,13,13,13,14,14,15],
	[0,1,2,3,4,5,6,7,8,8,8,8,9,9,10,10,11,11,12,13,13,14,15,15]]
const Pivot=preload("res://game/pivot.gd")
const Motion=preload("res://game/motion_data.gd")
const Data=preload("res://game/pixel_data.gd")
static var SHEETS: Array=[
	preload("res://art/poses/tempered/0.png"),
	preload("res://art/poses/tempered/1.png"),
	preload("res://art/poses/tempered/2.png"),
	preload("res://art/poses/bow.png"),
	preload("res://art/poses/cross.png"),
	preload("res://art/poses/daggers.png"),
	preload("res://art/poses/staff.png"),
	preload("res://art/poses/orb.png"),
	preload("res://art/poses/scythe.png"),
	preload("res://art/poses/leaps/knight.png"),
	preload("res://art/poses/leaps/ranger.png"),
	preload("res://art/poses/leaps/mage.png"),
	preload("res://art/poses/leaps/lise.png"),
	preload("res://art/poses/tempered/13.png"),
	preload("res://art/poses/tempered/14.png"),
	preload("res://art/poses/tempered/15.png"),
	preload("res://art/poses/stride/bow.png"),
	preload("res://art/poses/extra/cross.png"),
	preload("res://art/poses/stride/daggers.png"),
	preload("res://art/poses/tempered/19.png"),
	preload("res://art/poses/tempered/20.png"),
	preload("res://art/poses/tempered/21.png"),
	preload("res://art/poses/cadence/bow.png"),
	preload("res://art/poses/cadence/cross.png"),
	preload("res://art/poses/cadence/daggers.png")
]+Motion.SHEETS+[Pivot.TEX]+Forms.SHEETS
static var FRAMES: Array=Data.FRAMES+Motion.FRAMES+[Pivot.FRAMES]+Forms.FRAMES
const BODY=[246,230,240,244,255,270,242,268,250,265,284,285,242,257,230,245,257,274,260,235,212,216,246,267,263]
const HERO=[0,0,0,1,1,1,2,2,3]
const ROW=[0,4,8,0,4,8,0,4,0]
# The contact cels coincide with gameplay's release ticks. For the first six
# weapons, O/U/P/I use SPECIAL. Repeated cels are holds.
const SEQ=[
	[
	[0,56,40,44,5,45,6,46,47,7,61,61,62,63,38,0],
	[36,38,47,7,7,42,9,10,11,11,58,57,41,40,38,36],
	[40,12,12,5,13,43,43,14,14,46,47,7,15,38,0,0],[]],
	[
	[36,40,4,44,5,41,42,59,60,43,61,62,47,63,38,36],
	[36,8,44,41,9,9,42,10,11,43,12,13,14,14,15,36],[],[]],
	[
	[36,56,40,58,41,59,42,60,61,61,62,43,4,63,38,36],
	[38,40,8,9,10,10,11,11,46,46,10,43,9,4,36,36],
	[0,44,12,41,13,45,45,14,14,15,46,46,14,12,4,0],[]],
	[
	[44,56,57,59,4,60,5,6,6,63,7,4,57,56,45,44],
	[44,57,4,8,9,9,10,11,8,9,10,10,11,7,56,44],
	[44,48,58,12,13,13,14,12,13,14,12,13,13,14,15,55],[]],
	[
	[36,4,5,5,6,7,7,6,6,39,38,37,36,36,0,0],
	[4,43,3,8,9,10,10,9,10,10,9,10,11,40,3,36],
	[36,4,40,12,13,13,14,14,14,46,46,15,47,12,4,36],[]],
	[
	[44,56,57,58,58,60,60,6,61,61,62,63,55,57,56,44],
	[57,58,59,59,61,61,11,13,13,14,15,61,60,55,57,44],
	[55,48,40,58,58,60,62,62,41,42,43,63,55,57,56,44],
	[44,57,58,13,13,15,15,61,61,13,14,15,15,55,57,44]],
	[
	[0,4,4,5,6,7,7,7,7,6,6,6,5,5,0,0],
	[0,8,8,9,10,11,11,11,10,10,11,11,11,9,8,0],
	[0,12,12,13,14,15,15,15,15,15,14,14,13,13,12,0],[],
	[8,9,10,15,15,14,15,14,13,0],[4,5,6,7,11,10,11,9,8,0],[0,8,9,13,14,15,15,14,13,12,0]],
	[
	[0,4,4,5,6,7,7,7,7,6,6,5,5,4,0,0],
	[4,8,8,9,9,10,10,11,11,10,10,10,11,11,4,0],
	[0,12,12,13,13,14,14,14,14,14,14,15,15,15,12,0],[],
	[4,12,13,14,14,14,15,15,12,0],[8,9,10,7,11,13,10,11,0],[0,4,12,13,14,14,15,15,12,0]],
	[
	[0,4,4,5,5,6,7,7,7,8,8,8,9,9,0,0],
	[8,8,9,9,10,10,11,11,10,10,11,11,9,9,8,0],
	[12,12,13,13,14,14,15,15,15,15,14,14,13,13,12,0],[],
	[12,13,20,21,22,23,23,22,20,0],[4,5,25,26,26,27,7,8,9,0],[12,13,20,21,23,31,31,15,14,12,0]]
]

# 0..15 base, 16..31 class, 32..47 weapon-specific motion sheet.
const SPECIAL=[
	[[40,44,5,13,43,14,46,47,7,15,42,0],[38,3,47,7,8,9,10,11,41,40,42,0],[40,41,44,4,5,12,13,45,46,47,7,15,42,0],[38,40,41,41,41,42,40,0]],
	[[40,44,45,46,46,7,43,47,15,0],[40,4,44,41,9,42,59,60,43,61,62,13,14,15,36],[40,44,45,46,8,41,42,10,11,43,47,12,13,14,15,0],[40,4,44,44,44,4,40,0]],
	[[40,41,5,45,6,42,7,43,4,36],[40,4,41,5,42,7,13,45,14,15,46,43,0],[40,41,44,5,42,9,10,46,13,45,14,15,43,4,0],[40,8,9,9,9,8,40,0]],
	[[48,40,4,5,6,9,10,9,10,13,14,13,14,15,55,44],[48,49,50,51,58,12,13,14,15,14,15,54,55,44],[48,49,50,51,58,8,9,10,11,13,14,15,55,44],[44,45,46,47,58,58,57,44]],
	[[44,45,6,7,6,7,6,7,6,7,6,7,46,47,0],[36,11,43,40,8,12,12,13,14,15,47,4,0],[40,41,42,44,45,12,13,14,46,47,11,4,0],[36,39,38,38,38,37,39,36]],
	[[48,40,41,42,43,60,61,13,15,13,15,62,63,44],[48,40,41,42,43,60,61,13,14,15,62,63,44],[48,49,50,51,59,60,61,13,15,62,63,55,44],[44,56,57,58,58,57,56,44]],
]
const RUN=[
	[32,33,37,34,35,1,2,38],[33,34,37,32,35,1,2,38],[33,34,37,32,35,1,2,38],
	[32,33,34,35,36,37,38,39],[32,33,34,35,1,33,2,34],[32,33,34,35,36,37,38,39]
]
# Each bank uses 0..15 for the base, 16..31 for the class, 32..47 for
# mobility and 48..63 for the individual weapon's airborne / heavy poses.
# The first six flight cycles are now on video sheets 25..30.
const HEAVY=[
	[0,56,57,58,58,59,59,60,61,61,47,62,63,0],
	[36,56,44,41,42,42,59,59,60,61,62,62,47,63,36],
	[36,56,57,58,58,59,59,60,61,61,62,43,63,36],
	[44,56,57,58,59,60,61,62,62,63,63,7,57,44],
	[36,56,57,58,59,60,60,60,61,62,63,43,55,36],
	[44,56,57,58,59,59,60,61,13,15,62,63,55,44]
]

static func body_px(i:int) -> float:
	if i>=BANK: return Forms.BODY
	if i==43: return Pivot.BODY
	return BODY[i] if i<BODY.size() else Motion.BODY

static func locate(w,f) -> Vector2i:
	if w<6:
		if f>=FORMS_FIRST:
			var offset:int=f-FORMS_FIRST
			return Vector2i(BANK+6*(offset/16)+w,offset%16)
		if f>=LAST[w] and f<LAST[w]+16: return Vector2i(BANK+48+w,CADENCE[w][f-LAST[w]])
		if f>=192 and f<216: return Vector2i(BANK+54+w,AWAKEN[HERO[w]][f-192])
		if f==312: return Vector2i(43,w)
		if f>=280: return Vector2i((31 if f<296 else 37)+w,(f-280)%16)
		if f>=32 and f<48: return Vector2i(25+w,f-32)
	var n:=0
	var leap: int=ROW[w]+16
	if f>=256:
		var seq: Array=HEAVY[w] if w<6 else SEQ[w][2]
		n=seq[mini(seq.size()-1,int((f-256)*seq.size()/24.0))]
	elif w<6 and f>=144 and f<232:
		var track: int=mini(3,(f-144)/24)
		var seq: Array=SPECIAL[w][track]
		n=seq[int((f-144)%24*seq.size()/float(16 if track==3 else 24))]
	elif f<16:
		# Feet, grip and body collider stay on the same authored pose. The
		# alternate poses have different foot spacing and crossbow elevations.
		# Armed samples just the eyelids from their corresponding blink cels.
		if w in [3,5]: n=44
		elif w==4: n=36
		elif w<3: n=0 if w==0 else 36
	elif w<6 and f<32: n=RUN[w][(f-16)/2]
	elif w<6 and f<52: n=[54,54,55,44 if w in [3,5] else (0 if w==0 else 36)][f-48]
	elif w<6 and f<56: n=54 if w in [3,5] else 3
	elif w in [3,5] and f<64: n=[48,40,41,42,43,54,55,44][f-56]
	elif w<3 and f<64: n=[48,32,33,34,35,53,54,55][f-56]
	elif w==4 and f<64: n=[40,44,45,45,46,46,47,36][f-56]
	elif f<32: n=[1,1,2,2,leap,leap,2,1][(f-16)/2]
	elif f<48: n=leap+(0 if f<37 else (1 if f<42 else 2))
	elif f<52: n=[leap+3,3,3,0][f-48]
	elif f<56: n=3
	elif f<64: n=([24,25,26,26,26,26,27,0] if w==8 else [3,1,leap,leap+1,leap+1,2,leap+3,3])[f-56]
	elif f<72: n=28 if f<69 else 3
	elif f<80: n=28 if f==72 else (29 if f<76 else 30)
	elif f<216:
		var index: int=(f-80)/16 if f<144 else 4+(f-144)/24
		var sequence: Array=SEQ[w][index]
		if sequence.size()>0:
			n=sequence[f%16 if f<144 else mini(sequence.size()-1,int((f-144)%24*sequence.size()/24.0))]
	elif f<232: n=[3,3,31,31,31,31,3,0][(f-216)/2]
	elif w==8: n=[12,13,20,21,23,22,22,14,13,0][int((f-232)*10/24.0)]
	if n>=48: return Vector2i(19+w,n-48)
	if n>=32: return Vector2i(13+w,n-32)
	return Vector2i(w,n) if n<16 else Vector2i(9+HERO[w],n-16)

static func placement(w,f) -> Array:
	var key:=locate(w,f)
	var data: Array=FRAMES[key.x][key.y]
	var ratio: float=49.0/body_px(key.x)
	var origin: Vector2=data[1]
	# Lift tucked legs without pulling the whole character down at the apex.
	if w<3 and f<16:
		ratio*=1.0+0.014*sin(f*TAU/16)
	if w<6 and f>=16 and f<32:
		origin.y+=[0,1,2,1,0,1,2,1][(f-16)/2]*4
	if w>=6 and f>=32 and f<48:
		origin.y+=maxf(0,body_px(key.x)-data[0].size.y)*0.57
	if w==3 and f>=168 and f<187:
		origin.y+=sin((f-168)*PI/19.0)*105
	return [key.x,data,origin,ratio]

# The jump translates the entire actor, separate from local blade length.
static func root_delta(w:int,f:int)->Vector2:
	if w in [1,3] and f>=FORMS_FIRST+80 and f<FORMS_FIRST+96:
		var tick:int=f-FORMS_FIRST-80
		var lift:=smoothstep(1,6,tick)*(1.0-smoothstep(7,11,tick))
		return Vector2(0,-lift*(25.0 if w==1 else 21.0))
	return Vector2.ZERO

static func anchor(w,f,grip=false) -> Vector2:
	var p:=placement(w,f)
	return (p[1][5 if grip else 4]-p[2])*p[3]
