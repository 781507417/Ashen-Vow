extends Node2D
## Standalone asset lab: importing or running it never changes the game entry point.
const Armed = preload("res://game/armed.gd")
const Crypt = preload("res://game/crypt.gd")
const BANK = "res://art/third_party/chapel_lab/"
const FLOOR = 285.0
const BOSS_X = 466.0
const LANE = Vector2(352, FLOOR)
const GOLD = Color("ffd09a")
const VIOLET = Color("e486ff")
const MIST = Color("bcb0d2")
const CastCycle = 1.55

var hero: Sprite2D
var built_in_room: Node2D
var fog := {}
var metadata: Dictionary = {}
var player_x := 163.0
var jump_y := 0.0
var velocity_y := 0.0
var clock := 0.0
var slash := 0.0
var cycle := 0.0
var flash := 0.0
var hits := 0
var display_anchor := true
var use_external := true
var loadout := 0
var heading := 1
var walking := false
var spell_hits := 0

func _ready() -> void:
	built_in_room = Crypt.new()
	built_in_room.menu = false
	built_in_room.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(built_in_room)
	built_in_room.z_index = -3
	hero = Armed.new()
	add_child(hero)
	hero.z_index = 2
	var path := BANK + "chapel_assets.json"
	if FileAccess.file_exists(path):
		var candidate = JSON.parse_string(FileAccess.get_file_as_string(path))
		if candidate is Dictionary:
			metadata = candidate
	for key: String in ["church_bg", "church_foreground", "wizard_idle", "wizard_attack", "telegraph", "hit",
			"church_wizard_idle", "church_wizard_attack", "church_impact"]:
		var tex := preview_texture(BANK + key + ".png")
		if tex != null:
			fog[key] = tex
	materialize_hero()
	if "--chapel-smoke" in OS.get_cmdline_user_args():
		run_smoke.call_deferred()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--chapel-preview="):
			run_preview.call_deferred(arg.trim_prefix("--chapel-preview="))

func preview_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path, "Texture2D"):
		var resource := ResourceLoader.load(path, "Texture2D") as Texture2D
		if resource != null:
			return resource
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	return null if image == null or image.is_empty() else ImageTexture.create_from_image(image)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or not event is InputEventKey:
		return
	match event.keycode:
		KEY_SPACE:
			if jump_y >= 0.0:
				velocity_y = -220.0
		KEY_J:
			swing_now()
		KEY_K:
			cast_now()
		KEY_TAB:
			loadout = 1 - loadout
		KEY_F:
			use_external = not use_external
		KEY_G:
			display_anchor = not display_anchor
		KEY_R:
			player_x = 163.0
			jump_y = 0.0
			velocity_y = 0.0
			cycle = 0.0
			slash = 0.0
			flash = 0.0
			hits = 0
			spell_hits = 0

func swing_now() -> void:
	if slash > 0.0:
		return
	slash = 0.32
	if absf(BOSS_X - player_x) < 58.0 and jump_y > -25.0:
		flash = 0.25
		hits += 1

func cast_now() -> void:
	if cycle <= 0.0:
		cycle = CastCycle

func _process(dt: float) -> void:
	var move := int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))
	move -= int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	step_lab(dt, move)
	materialize_hero()
	queue_redraw()

func step_lab(dt: float, move: int) -> void:
	clock += dt
	walking = move != 0
	if walking:
		heading = move
		player_x = clampf(player_x + move * dt * 155.0, 31.0, 609.0)
	if velocity_y != 0.0 or jump_y < 0.0:
		jump_y += velocity_y * dt
		velocity_y += 650.0 * dt
		if jump_y >= 0.0:
			jump_y = 0.0
			velocity_y = 0.0
	var before := cycle
	cycle = maxf(0.0, cycle - dt)
	if before > 0.42 and cycle <= 0.42 and absf(player_x - LANE.x) < 65.0 and jump_y > -18.0:
		spell_hits += 1
	slash = maxf(0.0, slash - dt)
	flash = maxf(0.0, flash - dt)

func materialize_hero() -> void:
	var frame := int(clock * 10) % 16
	if slash > 0.0:
		frame = 80 + clampi(int((1.0 - slash / 0.32) * 16), 0, 15)
	elif jump_y < 0.0:
		frame = 38
	elif walking:
		frame = 16 + int(clock * 17) % 16
	hero.display(0 if loadout == 0 else 6, frame, -1, Vector2(player_x, FLOOR + jump_y), heading, 1.15, Color.WHITE)

func sheet(key: String, region: Rect2, progress: float, default_columns: int, color: Color = Color.WHITE) -> bool:
	var tex := fog.get(key) as Texture2D
	if not use_external or tex == null:
		return false
	var config: Dictionary = metadata.get(key, {}) if metadata.get(key, {}) is Dictionary else {}
	var cols := maxi(1, int(config.get("columns", default_columns)))
	var rows := maxi(1, int(config.get("rows", 1)))
	if tex.get_width() % cols != 0 or tex.get_height() % rows != 0:
		return false
	var count := clampi(int(config.get("frames", cols * rows)), 1, cols * rows)
	var frame := clampi(int(progress * count), 0, count - 1)
	var size := Vector2(float(tex.get_width()) / cols, float(tex.get_height()) / rows)
	var factor := minf(region.size.x / size.x, region.size.y / size.y)
	# Preserve cell proportions and the asset's bottom-center anchor.
	var scaled := (size * factor).round()
	var origin := Vector2(region.get_center().x - scaled.x / 2.0, region.end.y - scaled.y).round()
	draw_texture_rect_region(tex, Rect2(origin, scaled), Rect2(Vector2(frame % cols, floori(float(frame) / cols)) * size, size), color)
	return true

func cover(tex: Texture2D, dest: Rect2, tint: Color) -> void:
	var src_size := tex.get_size()
	var factor := maxf(1.0, ceilf(maxf(dest.size.x / src_size.x, dest.size.y / src_size.y)))
	var shown := dest.size / factor
	var off := Vector2(floorf((src_size.x - shown.x) / 2.0), src_size.y - shown.y)
	draw_texture_rect_region(tex, dest, Rect2(off, shown), tint)

func _draw() -> void:
	var church := fog.get("church_bg") as Texture2D
	if use_external and church != null:
		cover(church, Rect2(0, 35, 640, 250), Color("9c90b6"))
		draw_rect(Rect2(0, 35, 640, 250), Color("100a2088"))
	var front := fog.get("church_foreground") as Texture2D
	if use_external and front != null:
		cover(front, Rect2(0, 35, 640, 250), Color("c8b9d7aa"))

	for x in [111, 526]:
		var torch_frame := (int(clock * 9) + int(x)) % 4
		var torch_sheet: Array[Texture2D] = [
			preload("res://art/torch_1.png"), preload("res://art/torch_2.png"),
			preload("res://art/torch_3.png"), preload("res://art/torch_4.png")]
		draw_circle(Vector2(x, 177), 19, Color("ffb74922"))
		draw_texture(torch_sheet[torch_frame], Vector2(x - 8, 169))

	# Always draw a clear floor edge and center arena mark to establish the anchor.
	draw_line(Vector2(22, FLOOR), Vector2(620, FLOOR), Color("c4a8c078"), 1.0)
	draw_line(Vector2(321, FLOOR - 3), Vector2(321, FLOOR + 3), Color("85668e"), 1.0)
	draw_ellipse_shadow(Vector2(player_x, FLOOR), 19.0)
	draw_ellipse_shadow(Vector2(BOSS_X, FLOOR), 29.0)

	if cycle > 0.42:
		var k := 1.0 - (cycle - 0.42) / (CastCycle - 0.42)
		var shade := Color(0.92, 0.23, 0.63, 0.69 + 0.28 * sin(k * 10.0))
		draw_rect(Rect2(LANE.x - 65, FLOOR - 8, 130, 8), Color("ff409458"))
		draw_line(Vector2(LANE.x - 65, FLOOR - 1), Vector2(LANE.x - 65 + 130 * k, FLOOR - 1), GOLD, 2)
		if not sheet("telegraph", Rect2(LANE.x - 65, FLOOR - 75, 130, 75), k, 1, shade):
			draw_arc(LANE - Vector2(0, 9), 19.0 + k * 24.0, 0, TAU, 28, shade, 1)
	elif cycle > 0.0:
		var k := 1.0 - cycle / 0.42
		var effect_box := Rect2(LANE.x - 46, FLOOR - 85, 92, 85)
		if not sheet("hit", effect_box, k, 1) and not sheet("church_impact", effect_box, k, 9):
			var bang := Color(1.0, 0.52, 0.75, 1.0 - k)
			draw_arc(LANE - Vector2(0, 16), 8 + k * 51, 0, TAU, 24, bang, 3)
			draw_line(LANE - Vector2(0, 6), LANE - Vector2(0, 66), bang, 3)

	var casting := cycle > 0.0
	var key := "wizard_attack" if casting else "wizard_idle"
	var boss_frame := (1.0 - cycle / CastCycle) if casting else fposmod(clock * 1.3, 1.0)
	var tint := Color("fff0eb") if flash == 0.0 else Color("ff8ba2")
	var boss_box := Rect2(BOSS_X - 62, FLOOR - 112, 124, 112)
	var has_primary := sheet(key, Rect2(BOSS_X - 81, FLOOR - 126, 162, 126), boss_frame, 8, tint)
	var church_key := "church_wizard_attack" if casting else "church_wizard_idle"
	if not has_primary and not sheet(church_key, boss_box, boss_frame, 10 if casting else 5, tint):
		var fallback: Texture2D = preload("res://art/boss_cast.png") if casting else preload("res://art/boss_Idle.png")
		var cel := Vector2(128, fallback.get_height())
		var fallback_count := floori(float(fallback.get_width()) / cel.x)
		var frame := clampi(int(boss_frame * fallback_count), 0, fallback_count - 1)
		var width := 112.0 * cel.x / cel.y
		draw_texture_rect_region(fallback, Rect2(BOSS_X - width / 2.0, FLOOR - 112, width, 112), Rect2(Vector2(cel.x * frame, 0), cel), tint)
	if slash > 0.0:
		var origin := Vector2(player_x + 12 * heading, FLOOR + jump_y - 35)
		var a := -1.5 + (1.0 - slash / 0.32) * 2.5
		draw_arc(origin, 28, a if heading > 0 else a + PI, a + 0.95 if heading > 0 else a + PI + 0.95, 12, GOLD, 2)
	if display_anchor:
		anchor(Vector2(player_x, FLOOR + jump_y), GOLD)
		anchor(Vector2(BOSS_X, FLOOR), VIOLET)

	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, 640, 34), Color("0a0819ee"))
	draw_line(Vector2(0, 34), Vector2(640, 34), Color("dfb28a"), 1)
	draw_string(font, Vector2(16, 22), "ASHEN VOW   /   CHAPEL ASSET LAB", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, GOLD)
	draw_string(font, Vector2(426, 22), "GODOT 4   ·   TEST ROOM", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, MIST)
	draw_rect(Rect2(0, 305, 640, 55), Color("0a0819ee"))
	draw_string(font, Vector2(16, 324), "A/D: Move    Space: Jump    J: Strike    K: Boss cast    Tab: Loadout", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MIST)
	draw_string(font, Vector2(16, 344), "F: Compare assets    G: Anchors    R: Reset", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MIST)
	var label := "ART %d/5" % active_count() if use_external else "BASE ART"
	draw_string(font, Vector2(360, 344), "%s   |   STRIKES %d   |   SPELL HITS %d" % [label, hits, spell_hits], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GOLD)

func active_count() -> int:
	var count := 0
	for keys: Array in [["church_bg"], ["wizard_idle", "church_wizard_idle"],
			["wizard_attack", "church_wizard_attack"], ["telegraph"], ["hit", "church_impact"]]:
		for key: String in keys:
			if fog.has(key):
				count += 1
				break
	return count

func anchor(pos: Vector2, color: Color) -> void:
	draw_line(pos - Vector2(5, 0), pos + Vector2(5, 0), color, 1)
	draw_line(pos - Vector2(0, 5), pos + Vector2(0, 5), color, 1)

func draw_ellipse_shadow(pos: Vector2, radius: float) -> void:
	draw_set_transform(pos, 0.0, Vector2(1.0, 0.2))
	draw_circle(Vector2.ZERO, radius, Color("05040bc5"))
	draw_set_transform(Vector2.ZERO)

func test_key(code: int) -> void:
	var press := InputEventKey.new()
	press.keycode = code
	press.pressed = true
	_unhandled_key_input(press)

func run_smoke() -> void:
	set_process(false)
	player_x = 163.0
	step_lab(0.25, 1)
	var moved := is_equal_approx(player_x, 201.75)
	player_x = BOSS_X - 20.0
	test_key(KEY_J)
	var hit := hits == 1 and slash > 0.0
	player_x = LANE.x
	test_key(KEY_K)
	step_lab(1.25, 0)
	var cast := spell_hits == 1 and cycle > 0.0
	test_key(KEY_SPACE)
	step_lab(0.10, 0)
	var jump := jump_y < 0.0
	test_key(KEY_TAB)
	test_key(KEY_F)
	test_key(KEY_G)
	var toggles := loadout == 1 and not use_external and not display_anchor
	test_key(KEY_R)
	var reset := hits == 0 and spell_hits == 0 and player_x == 163.0 and cycle == 0.0
	var expect_external := "--chapel-external" in OS.get_cmdline_user_args()
	var enough := not expect_external or active_count() == 5
	var sheet_ok := true
	var defaults := {"wizard_idle": 8, "wizard_attack": 8, "telegraph": 1, "hit": 1,
		"church_wizard_idle": 5, "church_wizard_attack": 10, "church_impact": 9}
	for key: String in defaults:
		if not fog.has(key):
			continue
		var tex := fog[key] as Texture2D
		var cfg: Dictionary = metadata.get(key, {}) if metadata.get(key, {}) is Dictionary else {}
		var cols := maxi(1, int(cfg.get("columns", defaults[key])))
		var rows := maxi(1, int(cfg.get("rows", 1)))
		sheet_ok = sheet_ok and tex.get_width() % cols == 0 and tex.get_height() % rows == 0
	print("chapel smoke: move=", moved, " strike=", hit, " cast=", cast, " jump=", jump,
		" toggles=", toggles, " reset=", reset, " external=", active_count(), "/5 sheet=", sheet_ok)
	get_tree().quit(0 if moved and hit and cast and jump and toggles and reset and enough and sheet_ok else 1)

# Optional capture for visual QA. Normal F6 runs do not create files.
func run_preview(path: String) -> void:
	set_process(false)
	player_x = 219.0
	cast_now()
	step_lab(0.65, 0)
	materialize_hero()
	queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		push_error("chapel preview: no rendered image")
		get_tree().quit(2)
		return
	var result := image.save_png(path)
	print("chapel preview: ", image.get_size(), " external=", active_count(), "/5 save=", result)
	get_tree().quit(0 if result == OK else 3)
