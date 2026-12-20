extends SceneTree
# Export the hand-painted pixel atlases with their pixel geometry, so the art can
# be reused outside Godot. Run with godot --headless --script res://tests/export_pixels.gd
const Cels=preload("res://game/cels.gd")
const Moves=preload("res://game/variations.gd")
const Body=preload("res://game/body_data.gd")
const Gear=preload("res://game/gear.gd")
const OUT="res://../ashen_tools/library/pixels/"
const CLIPS={
	idle=[0,15],run=[16,31],air=[32,47],land=[48,51],crouch=[52,55],
	dash=[56,63],hurt=[64,71],fall=[72,79],attack1=[80,95],attack2=[96,111],
	attack3=[112,127],skill=[144,167],weapon_art=[168,191],
	awakening=[192,215],ward=[216,231],boss_pillar=[232,255],heavy=[256,279]
}
const NAMES=[
	"knight/arming","knight/great","knight/long","ranger/bow","ranger/cross",
	"ranger/daggers","mage/staff","mage/orb","lise/scythe",
	"knight/leap","ranger/leap","mage/leap","lise/leap",
	"knight/arming_plus","knight/great_plus","knight/long_plus","ranger/bow_plus","ranger/cross_plus","ranger/daggers_plus",
	"knight/arming_cadence","knight/great_cadence","knight/long_cadence","ranger/bow_cadence","ranger/cross_cadence","ranger/daggers_cadence",
	"knight/arming_flight","knight/great_flight","knight/long_flight","ranger/bow_flight","ranger/cross_flight","ranger/daggers_flight",
	"knight/arming_air_j","knight/great_air_j","knight/long_air_j","ranger/bow_air_j","ranger/cross_air_j","ranger/daggers_air_j",
	"knight/arming_air_k","knight/great_air_k","knight/long_air_k","ranger/bow_air_k","ranger/cross_air_k","ranger/daggers_air_k","common/pivot"
]
const ROWS=["cel 0-3","cel 4-7","cel 8-11","cel 12-15"]

func _initialize():
	export.call_deferred()

func write_json(path:String,content):
	var file=FileAccess.open(ProjectSettings.globalize_path(OUT+path),FileAccess.WRITE)
	file.store_string(JSON.stringify(content,"\t"))
	file.close()

func copy_texture(w:int,rel:String) -> bool:
	var source: String=Cels.SHEETS[w].resource_path
	var bytes: PackedByteArray=FileAccess.get_file_as_bytes(source)
	var file=FileAccess.open(ProjectSettings.globalize_path(OUT+rel+".png"),FileAccess.WRITE)
	if bytes.is_empty() or file==null:
		return false
	file.store_buffer(bytes)
	file.close()
	return true

func export():
	var assets=[]
	for w in Cels.SHEETS.size():
		var rel: String
		if w<Cels.BANK:
			rel=NAMES[w]
		else:
			var group:int=(w-Cels.BANK)/6
			rel=NAMES[(w-Cels.BANK)%6]+"_"+(Moves.ROUTES+["last","ultimate"])[group].to_lower()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT+rel.get_base_dir()))
		if !copy_texture(w,rel):
			push_error("Cannot copy "+rel)
			quit(1)
			return
		var frames=[]
		for f in Cels.FRAMES[w].size():
			var d: Array=Cels.FRAMES[w][f]
			var r:Rect2=Body.BOXES[w][f]
			frames.append({
				index=f,row=f/3 if w==43 else f/4,column=f%3 if w==43 else f%4,
				rect=[int(d[0].position.x),int(d[0].position.y),int(d[0].size.x),int(d[0].size.y)],
				pivot=[d[1].x,d[1].y],
				hurtbox=[r.position.x,r.position.y,r.size.x,r.size.y],
				surface_center=[d[2].x,d[2].y],
				uv_basis=[d[3].x,d[3].y],
				tip=[d[4].x,d[4].y],
				grip=[d[5].x,d[5].y]
			})
		var locate=[]
		var transforms=[]
		var clips={}
		if w<9:
			clips=CLIPS.duplicate(true)
			if w<6:
				clips.pivot=[312,312]
				for i in Moves.ROUTES.size():
					var start:=Cels.FORMS_FIRST+16*i
					clips[Moves.ROUTES[i]]=[start,start+15]
				clips.air_j=[280,295]
				clips.air_k=[296,311]
			if w==1: clips.erase("attack3")
			if w==5: clips.attack4=[128,143]
			if w!=8: clips.erase("boss_pillar")
		if w<9:
			# Only the nine weapon tracks own a combat frame timeline. The
			# supplementary sheets are reached through those tracks.
			for f in (Cels.FRAME_COUNT if w<6 else 280):
				var key: Vector2i=Cels.locate(w,f)
				locate.append([key.x,key.y])
				var placement:=Cels.placement(w,f)
				var pivot:Vector2=placement[2]-Cels.root_delta(w,f)/placement[3]
				transforms.append([pivot.x,pivot.y,placement[3]])
		var info={
			id=w,
			actor=rel.get_slice("/",0),
			weapon=Gear.TYPES[w] if w<9 else rel.get_slice("/",1),
			texture=rel+".png",
			source=Cels.SHEETS[w].resource_path,
			sheet_px=[Cels.SHEETS[w].get_width(),Cels.SHEETS[w].get_height()],
			grid=[3,2] if w==43 else [4,4],
			rows=["knight","ranger"] if w==43 else ROWS,
			convention="rect and hurtbox in sheet pixels, pivot is the sole of the foot, positive y points down. transform[tick] = [sheet origin x, sheet origin y, game units per pixel]",
			body_px=Cels.body_px(w),
			mapping="locate[combat frame from clips] returns [sheet index, cel index]. Sheet indices follow index.json, so all supplementary sheets are reached through the weapon tracks.",
			frames=frames,
			clips=clips,
			transform=transforms,
			locate=locate
		}
		if w<9:
			info.attack_rate=Moves.Combat.ATTACK_RATE
			info.attack_travel=Moves.Combat.ATTACK_TRAVEL
			info.ground_strings={}
			for i in Moves.ROUTES.size():
				var beats:Array=Moves.BEATS[i]
				info.ground_strings[Moves.ROUTES[i]]={
					name=Moves.NAMES[w][i],duration=Moves.duration(w,i)/Moves.Combat.ATTACK_RATE,
					contact=beats,contact_indices=[8,11,13].slice(0,beats.size()),
					ticks=Moves.track(w,i)
				}
		write_json(rel+".json",info)
		assets.append({
			id=w,weapon=info.weapon,actor=info.actor,texture=info.texture,
			metadata=rel+".json",pixels=info.sheet_px,
			sha256=FileAccess.get_sha256(ProjectSettings.globalize_path(OUT+rel+".png"))
		})
	write_json("index.json",assets)
	print("Exported ",assets.size()," pixel atlases to ",ProjectSettings.globalize_path(OUT))
	quit()
