extends Node
var sounds := {}
var muted := false
var closing := false
const IMPACT=["cut","crush","pierce","arrow","bolt","knife","frost","orb","moon"]
var warning_left:=0.0
var voices:=[]
var rng:=RandomNumberGenerator.new()
var last_event:=""
var monitor:=false
var recorded:=[]

func load_bank():
	for id in ["switch_bell","switch_sluice","switch_clock","switch_bait","warning_tide","oath_spear"]:
		sounds[id]=load("res://art/bosses/voices/"+id+".wav")
	for id in ["rupture_crit","rupture_skill","rupture_chain","rupture_break"]:
		sounds[id]=load("res://art/bosses/impact/"+id+".wav")
	for boss in ["forge","dial","bone"]:
		for cue in ["warning_","release_","shift_"]:
			var id:String=cue+boss
			sounds[id]=load("res://art/bosses/voices/"+id+".wav")
	for name in ["armor","crit","finisher","guard_raise","guard_break","quake","kick","enemy_axe","enemy_arrow","boss_release"]:
		load_stem(name)
	var families:={"swing":9,"heavy":9,"prep":9,"art":9,"block":3,"parry":3,"ward":4,"class":4,"awaken":4,"resolve":4,"warning":7}
	for family in families:
		for i in families[family]: load_stem(family+"_"+str(i))
	for name in IMPACT: load_stem("hit_"+name)

func load_stem(id:String):
	sounds[id]=load("res://art/combat_audio/"+id+".wav")

func stroke(w:int,heavy:=false):
	play(("heavy_" if heavy else "swing_")+str(w))

func impact(w:int,armor:bool,critical:bool,heavy:bool):
	play("hit_"+IMPACT[w])
	if armor: play("armor",-6)
	if critical: play("crit",-2)
	elif heavy: play("finisher",-3)

func _process(dt):
	if warning_left<=0: return
	warning_left=maxf(0,warning_left-dt)
	if warning_left<=0:
		for v in voices:
			if is_instance_valid(v) and v.has_meta("level"): v.volume_db=v.get_meta("level")


func _ready():
	if muted or DisplayServer.get_name()=="headless": return
	get_tree().auto_accept_quit=false
	load_bank()
	for spec in [
		["select",680,1040,0.13,0.01],["jump",210,480,0.14,0.06],
		["dash",390,80,0.19,0.68],["power",130,740,0.39,0.32],
		["hurt",165,43,0.31,0.55],
		["roar",87,48,1.46,0.45],["start",147,294,1.25,0.02],
		["lost",147,55,1.55,0.13],["win",293,587,1.82,0.01]]:
		sounds[spec[0]]=make(spec[1],spec[2],spec[3],spec[4])
	var music := AudioStreamPlayer.new()
	add_child(music)
	music.stream=score()
	music.volume_db=-15
	music.play()

func pcm(data):
	var wav := AudioStreamWAV.new()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate=22050
	wav.data=data
	return wav

func make(a,b,d,noisy):
	var bytes := PackedByteArray()
	var count := int(d*22050)
	bytes.resize(count*2)
	var noise := 0.0
	var phase := 0.0
	for i in count:
		var k := float(i)/count
		phase+=TAU*lerpf(a,b,k)/22050.0
		noise=lerpf(noise,randf_range(-1,1),0.42)
		var sample := lerpf(sin(phase)*0.55+sin(phase*2.003)*0.24+sin(phase*1.5)*0.18,noise*1.8,noisy)
		bytes.encode_s16(i*2,int(clampf(sample,-1,1)*26000*minf(i/95.0,1)*pow(1-k,1.5)))
	return pcm(bytes)

func score():
	var bytes := PackedByteArray()
	var beat := 11025
	var notes := [293.66,440,587.33,440,349.23,293.66,220,261.63,233.08,349.23,440,523.25,440,349.23,293.66,220,261.63,392,523.25,587.33,392,329.63,261.63,220,220,329.63,440,523.25,415.3,329.63,277.18,220]
	bytes.resize(beat*notes.size()*2)
	for n in notes.size():
		var root := float(notes[n/8*8])/4
		for i in beat:
			var t := i/22050.0
			var u := (n%8)*0.5+t
			var bass := sin(TAU*root*u)+0.48*sin(TAU*root*1.501*u)
			var bell := sin(TAU*notes[n]*t)+0.33*sin(TAU*notes[n]*2.002*t)
			var sample := bass*minf(1,minf(u,4-u)*3)*0.35+bell*sin(PI*t*2)*exp(-5*t)*0.58
			if n%2==0: sample+=sin(314*t+5*sin(24*t))*exp(-14*t)*0.7
			bytes.encode_s16((n*beat+i)*2,int(sample*18000))
	var wav=pcm(bytes)
	wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
	wav.loop_end=bytes.size()/2
	return wav

func play(id:String,trim:=0.0):
	last_event=id
	if monitor: recorded.append(id)
	if closing or muted or !sounds.has(id): return
	voices=voices.filter(func(v):return is_instance_valid(v) and v.playing)
	var alert:=id.begins_with("warning_") or id.begins_with("shift_") or id in ["guard_break","roar"]
	var priority:=3 if alert else (2 if id.begins_with("rupture_") or id.begins_with("release_") or id.begins_with("parry_") or id in ["hurt","crit","boss_release"] else 1)
	if alert:
		warning_left=0.47
		for v in voices:
			if v.has_meta("level"): v.volume_db=v.get_meta("level")-6
	if voices.size()>=11:
		var index:=-1
		for i in voices.size():
			if voices[i].get_meta("priority")<=priority:
				index=i
				break
		if index<0: return
		var oldest=voices.pop_at(index)
		oldest.stop()
		oldest.queue_free()
	var voice:=AudioStreamPlayer.new()
	voice.stream=sounds[id]
	voice.pitch_scale=1.0 if alert else rng.randf_range(0.956,1.047)
	var level:float=(-7.0 if priority>1 else -10.0)+trim
	if priority==1:
		voice.set_meta("level",level)
		if warning_left>0: level-=6.0
	voice.volume_db=level
	voice.set_meta("priority",priority)
	add_child(voice)
	voices.append(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

func toggle():
	muted=!muted
	AudioServer.set_bus_mute(0,muted)

func _notification(what):
	if what!=NOTIFICATION_WM_CLOSE_REQUEST or closing or !is_inside_tree(): return
	closing=true
	for voice in get_children():
		voice.stop()
		voice.stream=null
		voice.queue_free()
	sounds.clear()
	# The audio thread runs on real time even when the fixed-step movie
	# recorder advances many game frames in one mixer cycle.
	var deadline:=Time.get_ticks_msec()+240
	await get_tree().process_frame
	while Time.get_ticks_msec()<deadline:
		await get_tree().process_frame
	get_tree().quit()
