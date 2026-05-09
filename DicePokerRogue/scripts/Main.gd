extends Node2D

# ═══════════════════════════════════════════════════════════════
# CONSTANTS
# ═══════════════════════════════════════════════════════════════
const CARD_W        = 88
const CARD_H        = 124
const CARD_SPACING  = 98
const HAND_Y        = 572
const HAND_CX       = 760

const ELEMENT_COLORS = {
	"fire":      Color(1.00, 0.40, 0.10),
	"ice":       Color(0.40, 0.82, 1.00),
	"lightning": Color(1.00, 0.92, 0.15),
	"none":      Color(0.52, 0.50, 0.48)
}

const ELEMENT_BONUS_DMG = 15
const MAP_SIDE_W    = 300
const MAP_ROW_H     = 68
const MAP_FLOORS    = 20
const SAVE_PATH     = "user://savegame.cfg"

# ═══════════════════════════════════════════════════════════════
# STATE
# ═══════════════════════════════════════════════════════════════
enum State { MAIN_MENU, MAP, COMBAT, SHOP, CHEST, REST, EVENT,
             RELIC_CHOICE, VICTORY, GAME_OVER, GAME_WIN }
var state: State = State.MAIN_MENU

# Combat
var hand: Array            = []
var selected: Array        = []
var enemy: Dictionary      = {}
var dice_result: Array     = []
var dice_bonus_dmg: int    = 0
var dice_bonus_mult: float = 1.0
var combat_log: Array      = []
var enemy_intent: String   = ""
var elem_stacks: int       = 0
var phoenix_used: bool     = false
var debuff_active: bool    = false
var combat_over_timer: float = 0.0  # delay after enemy dies before transitioning

# UI
var relic_options: Array   = []
var shop_items: Array      = []
var chest_options: Array   = []
var current_event: Dictionary = {}
var map_nodes: Array       = []
var reachable_nodes: Array = []
var map_scroll: float      = 0.0
var map_scroll_t: float    = 0.0
var map_tooltip: String    = ""
var hovered_card: int      = -1

# Animation timers
var anim_t: float          = 0.0
var shake_t: float         = 0.0
var shake_amt: float       = 0.0
var shake_off: Vector2     = Vector2.ZERO

# Card entrance animation
var card_anim_t: float     = 0.0
var card_anim_playing: bool = false

# Enemy hit flash
var enemy_hit_t: float     = 0.0

# Transition flash
var flash_t: float         = 0.0
var flash_col: Color       = Color.WHITE

# Cached pixel art textures
var _sprites: Dictionary   = {}

# Particle system
var _particles: ParticleSystem = null

# Audio
var _sfx: AudioStreamPlayer = null

# ═══════════════════════════════════════════════════════════════
# LIFECYCLE
# ═══════════════════════════════════════════════════════════════
func _ready():
	_sfx = AudioStreamPlayer.new()
	add_child(_sfx)
	_particles = ParticleSystem.new(self)
	_cache_sprites()
	state = State.MAIN_MENU

func _cache_sprites():
	_sprites["sword"]    = PixelArt.sprite_sword()
	_sprites["skull"]    = PixelArt.sprite_skull()
	_sprites["crown"]    = PixelArt.sprite_crown()
	_sprites["chest_icon"] = PixelArt.sprite_chest()
	_sprites["shop_icon"]  = PixelArt.sprite_shop()
	_sprites["fire"]     = PixelArt.sprite_campfire()
	_sprites["question"] = PixelArt.sprite_question()
	_sprites["potion"]   = PixelArt.sprite_potion()
	_sprites["heart"]    = PixelArt.sprite_heart()
	_sprites["coin"]     = PixelArt.sprite_coin()
	_sprites["shield_icon"] = PixelArt.sprite_shield()
	_sprites["goblin"]   = PixelArt.sprite_goblin()
	_sprites["skeleton"] = PixelArt.sprite_skeleton()
	_sprites["dragon"]   = PixelArt.sprite_dragon()
	_sprites["lich"]     = PixelArt.sprite_lich()
	_sprites["void_king"]= PixelArt.sprite_void_king()
	_sprites["card_back"]= PixelArt.sprite_card_back()
	for f in range(1, 7):
		_sprites["dice_%d" % f] = PixelArt.sprite_dice(f)

func _process(delta):
	anim_t += delta
	# Screen shake
	if shake_t > 0:
		shake_t -= delta
		shake_off = Vector2(randf_range(-shake_amt, shake_amt), randf_range(-shake_amt, shake_amt))
		if shake_t <= 0: shake_off = Vector2.ZERO
	# Card entrance
	if card_anim_playing:
		card_anim_t += delta * 2.5
		if card_anim_t >= 1.0: card_anim_t = 1.0; card_anim_playing = false
	# Enemy hit flash
	if enemy_hit_t > 0: enemy_hit_t -= delta
	# Screen flash
	if flash_t > 0: flash_t -= delta
	# Combat over delay
	if combat_over_timer > 0:
		combat_over_timer -= delta
	# Map scroll lerp
	map_scroll = lerp(map_scroll, map_scroll_t, delta * 12.0)
	# Particles
	_particles.update(delta)
	queue_redraw()

# ═══════════════════════════════════════════════════════════════
# INPUT
# ═══════════════════════════════════════════════════════════════
func _input(event):
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:   _handle_click(event.position)
			MOUSE_BUTTON_WHEEL_UP:
				if state == State.MAP: map_scroll_t = max(0.0, map_scroll_t - 72)
			MOUSE_BUTTON_WHEEL_DOWN:
				if state == State.MAP: map_scroll_t = min(_map_max_scroll(), map_scroll_t + 72)
	if event is InputEventMouseMotion:
		_handle_hover(event.position)

func _handle_hover(pos: Vector2):
	map_tooltip = ""
	hovered_card = -1
	if state == State.MAP: _hover_map(pos)
	if state == State.COMBAT: _hover_cards(pos)

func _handle_click(pos: Vector2):
	match state:
		State.MAIN_MENU:    _click_main_menu(pos)
		State.MAP:          _click_map(pos)
		State.COMBAT:       _click_combat(pos)
		State.SHOP:         _click_shop(pos)
		State.CHEST:        _click_chest(pos)
		State.REST:         _click_rest(pos)
		State.EVENT:        _click_event(pos)
		State.RELIC_CHOICE: _click_relic_choice(pos)
		State.VICTORY:      _click_victory(pos)
		State.GAME_OVER:    _click_game_over(pos)
		State.GAME_WIN:     _click_game_win(pos)

# ═══════════════════════════════════════════════════════════════
# DRAW DISPATCH
# ═══════════════════════════════════════════════════════════════
func _draw():
	match state:
		State.MAIN_MENU:    _draw_main_menu()
		State.MAP:          _draw_map()
		State.COMBAT:       _draw_combat()
		State.SHOP:         _draw_shop()
		State.CHEST:        _draw_chest()
		State.REST:         _draw_rest()
		State.EVENT:        _draw_event()
		State.RELIC_CHOICE: _draw_relic_choice()
		State.VICTORY:      _draw_victory()
		State.GAME_OVER:    _draw_game_over()
		State.GAME_WIN:     _draw_game_win()
	# Particles on top of everything
	_particles.draw_all()
	# Screen flash overlay
	if flash_t > 0:
		draw_rect(Rect2(Vector2.ZERO, _vp()), Color(flash_col.r, flash_col.g, flash_col.b, flash_t * 0.5))

# ═══════════════════════════════════════════════════════════════
# DRAW HELPERS
# ═══════════════════════════════════════════════════════════════
func _vp() -> Vector2:        return get_viewport_rect().size
func _cx() -> float:          return _vp().x / 2.0

func _draw_bg(c: Color = Color(0.04,0.03,0.08)):
	draw_rect(Rect2(shake_off, _vp()), c)

func _draw_stars_bg():
	# Pixel starfield — seeded so it's consistent
	var rng = RandomNumberGenerator.new(); rng.seed = 12345
	var vp = _vp()
	for _i in range(120):
		var sx = rng.randf() * vp.x
		var sy = rng.randf() * vp.y
		var br = rng.randf_range(0.2, 0.8)
		var twinkle = abs(sin(anim_t * rng.randf_range(0.5, 2.0) + rng.randf() * TAU))
		var col = Color(br, br, br * 1.2, 0.3 + twinkle * 0.5)
		draw_rect(Rect2(sx, sy, rng.randi_range(1,2), rng.randi_range(1,2)), col)

func _draw_pixel_grid_bg():
	# Dark scrolling grid — gives a dungeon tile feel
	var vp = _vp()
	var off = fmod(anim_t * 8.0, 32.0)
	for x in range(0, int(vp.x) + 32, 32):
		draw_line(Vector2(x - off, 0), Vector2(x - off, vp.y), Color(0.10, 0.09, 0.16, 0.4), 1.0)
	for y in range(0, int(vp.y) + 32, 32):
		draw_line(Vector2(0, y - off), Vector2(vp.x, y - off), Color(0.10, 0.09, 0.16, 0.4), 1.0)

func _draw_panel(rect: Rect2,
		bg: Color     = Color(0.11, 0.09, 0.17),
		border: Color = Color(0.48, 0.36, 0.14),
		bw: float     = 2.0):
	# Pixel-style panel — slightly inset shadow
	draw_rect(rect.grow(2), Color(0,0,0,0.6))
	draw_rect(rect, bg)
	# Pixel border (draw per-side so corners look crisp)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, bw)), border)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - bw), Vector2(rect.size.x, bw)), border)
	draw_rect(Rect2(rect.position, Vector2(bw, rect.size.y)), border)
	draw_rect(Rect2(rect.position + Vector2(rect.size.x - bw, 0), Vector2(bw, rect.size.y)), border)

func _draw_btn(rect: Rect2, label: String,
		bg: Color     = Color(0.16, 0.11, 0.26),
		border: Color = Color(0.78, 0.60, 0.20),
		tc: Color     = Color(1.00, 0.92, 0.52),
		icon_tex: ImageTexture = null) -> void:
	# Shadow
	draw_rect(rect.grow(3), Color(0,0,0,0.5))
	# Gradient-ish body (two rects)
	draw_rect(rect, bg)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.5)),
	Color(bg.r * 1.25, bg.g * 1.25, bg.b * 1.25, bg.a))
	# Border
	_draw_panel_border(rect, border, 2)
	# Icon + text
	if icon_tex:
		var is_size = Vector2(24, 24)
		var ipos    = Vector2(rect.position.x + 10, rect.get_center().y - 12)
		draw_texture_rect(icon_tex, Rect2(ipos, is_size), false)
		_draw_text_centered(label, rect.get_center() + Vector2(8, 0), 14, tc)
	else:
		_draw_text_centered(label, rect.get_center(), 15, tc)

func _draw_panel_border(rect: Rect2, col: Color, w: float):
	draw_rect(Rect2(rect.position,                                 Vector2(rect.size.x, w)),   col)
	draw_rect(Rect2(rect.position + Vector2(0,rect.size.y - w),   Vector2(rect.size.x, w)),   col)
	draw_rect(Rect2(rect.position,                                 Vector2(w, rect.size.y)),   col)
	draw_rect(Rect2(rect.position + Vector2(rect.size.x - w, 0),  Vector2(w, rect.size.y)),   col)

func _draw_text_centered(text: String, pos: Vector2, size: int = 15, col: Color = Color.WHITE):
	var font = ThemeDB.fallback_font
	var sw   = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, pos - Vector2(sw * 0.5, -size * 0.35), text,
	HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw_text_left(text: String, pos: Vector2, size: int = 13, col: Color = Color.WHITE):
	draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw_text_wrap(text: String, cx: float, y: float, max_w: float, size: int, col: Color):
	var font  = ThemeDB.fallback_font
	var words = text.split(" ")
	var line  = ""; var cy = y
	for word in words:
		var test = (line + " " + word).strip_edges()
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_w and line != "":
			_draw_text_centered(line, Vector2(cx, cy), size, col); cy += size + 4; line = word
		else: line = test
	if line != "": _draw_text_centered(line, Vector2(cx, cy), size, col)

func _draw_hp_bar(rect: Rect2, cur: int, mx: int):
	draw_rect(rect, Color(0.12, 0.05, 0.05))
	var frac = float(cur) / float(mx)
	var col  = Color(0.85, 0.20, 0.20).lerp(Color(0.20, 0.82, 0.22), frac)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x * frac, rect.size.y)), col)
	_draw_panel_border(rect, Color(0,0,0,0.6), 1)

func _draw_sprite(tex: ImageTexture, center: Vector2, scale: float = 1.0, modulate: Color = Color.WHITE):
	if tex == null: return
	var s  = Vector2(tex.get_width(), tex.get_height()) * scale
	var r  = Rect2(center - s * 0.5, s)
	draw_texture_rect(tex, r, false, modulate)

func _btn_hit(rect: Rect2, pos: Vector2) -> bool: return rect.has_point(pos)

func _start_shake(a: float, d: float): shake_amt = a; shake_t = d
func _flash(c: Color, d: float = 0.3):  flash_col = c; flash_t = d

# ═══════════════════════════════════════════════════════════════
# AUDIO
# ═══════════════════════════════════════════════════════════════
func _play_sfx(kind: String):
	var sr  = 22050
	var dur = 0.22
	var buf = int(sr * dur)
	var stream       = AudioStreamWAV.new()
	stream.format    = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate  = sr
	stream.stereo    = false
	var data = PackedByteArray(); data.resize(buf * 2)

	for i in range(buf):
		var t   = float(i) / sr
		var env = pow(1.0 - t / dur, 1.5)
		var s   = 0.0
		match kind:
			"click":
				s = sin(TAU * 520 * t) * env * 0.4
			"card_select":
				s = sin(TAU * 800 * t) * pow(env, 2.5) * 0.5
			"card_play":
				s  = sin(TAU * 294 * t) * 0.25
				s += sin(TAU * 440 * t) * 0.20
				s += sin(TAU * 587 * t) * 0.15
				s *= env
			"discard":
				var noise = randf_range(-1,1)
				s = (sin(TAU * 180 * t) * 0.4 + noise * 0.2) * env
			"dice":
				var noise = randf_range(-1,1)
				s = noise * env * 0.7 * (1.0 if fmod(t * 28,1.0) < 0.25 else 0.08)
			"damage":
				var noise = randf_range(-1,1)
				s = (sin(TAU * 75 * t) * 0.6 + noise * 0.35) * env
			"enemy_atk":
				s = (sin(TAU * 50 * t) * 0.7 + randf_range(-1,1) * 0.3) * pow(env, 0.6)
			"heal":
				s  = sin(TAU * 523 * t) * 0.20
				s += sin(TAU * 784 * t) * pow(env, 2.0) * 0.22
				s += sin(TAU * 1046 * t) * pow(env, 3.0) * 0.18
				s *= env
			"gold":
				var freq = 700 + 500 * (t / dur)
				s = sin(TAU * freq * t) * pow(env, 1.8) * 0.45
			"victory":
				s  = sin(TAU * 523 * t) * 0.22
				s += sin(TAU * 659 * t) * 0.18
				s += sin(TAU * 784 * t) * pow(env, 0.7) * 0.25
				s += sin(TAU * 1046 * t) * pow(env, 2.0) * 0.15
				s *= env
			"level":
				var freq = 330 + 330 * (t / dur)
				s = sin(TAU * freq * t) * env * 0.45
			"buy":
				s  = sin(TAU * 660 * t) * 0.22
				s += sin(TAU * 990 * t) * pow(env, 2.0) * 0.28
				s *= env
			"menu":
				s = sin(TAU * 350 * t) * pow(env, 1.2) * 0.4
			_:
				s = sin(TAU * 440 * t) * env * 0.3

		var val = int(clamp(s, -1.0, 1.0) * 30000)
		data[i*2]   = val & 0xFF
		data[i*2+1] = (val >> 8) & 0xFF

	stream.data    = data
	_sfx.stream   = stream
	_sfx.play()

# ═══════════════════════════════════════════════════════════════
# SAVE / LOAD
# ═══════════════════════════════════════════════════════════════
func _has_save() -> bool: return FileAccess.file_exists(SAVE_PATH)
func _del_save():
	if _has_save(): DirAccess.remove_absolute(SAVE_PATH)

func _save():
	var cfg = ConfigFile.new()
	cfg.set_value("p","hp",   GameData.player_hp)
	cfg.set_value("p","mhp",  GameData.player_max_hp)
	cfg.set_value("p","shld", GameData.player_shield)
	cfg.set_value("p","gold", GameData.gold)
	cfg.set_value("p","floor",GameData.floor_num)
	cfg.set_value("p","elem", GameData.player_element)
	cfg.set_value("p","disc", GameData.max_discards)
	cfg.set_value("p","rolls",GameData.max_rolls)
	cfg.set_value("p","phoenix", phoenix_used)
	cfg.set_value("p","relics", GameData.relics.map(func(r): return r["id"]))
	# Map
	var mdata = []
	for n in map_nodes:
		var nd = n.duplicate()
		nd["px"] = n["pos"].x; nd["py"] = n["pos"].y; nd.erase("pos")
		mdata.append(nd)
	cfg.set_value("m","nodes",   JSON.stringify(mdata))
	cfg.set_value("m","current", GameData.current_map_node)
	cfg.set_value("m","reach",   JSON.stringify(reachable_nodes))
	cfg.save(SAVE_PATH)

func _load() -> bool:
	var cfg = ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK: return false
	GameData.reset_run()
	phoenix_used            = false
	GameData.player_hp      = cfg.get_value("p","hp",    80)
	GameData.player_max_hp  = cfg.get_value("p","mhp",   80)
	GameData.player_shield  = cfg.get_value("p","shld",  0)
	GameData.gold           = cfg.get_value("p","gold",  0)
	GameData.floor_num      = cfg.get_value("p","floor", 0)
	GameData.player_element = cfg.get_value("p","elem",  "none")
	GameData.max_discards   = cfg.get_value("p","disc",  2)
	GameData.max_rolls      = cfg.get_value("p","rolls", 1)
	phoenix_used            = cfg.get_value("p","phoenix",false)
	var rid = cfg.get_value("p","relics",[])
	var all = RelicData.all_relics()
	GameData.relics = []
	for id in rid:
		for r in all:
			if r["id"] == id: GameData.relics.append(r)
	var mstr = cfg.get_value("m","nodes","[]")
	var mp   = JSON.parse_string(mstr)
	map_nodes = []
	if mp is Array:
		for nd in mp:
			nd["pos"] = Vector2(nd.get("px",0), nd.get("py",0))
			nd.erase("px"); nd.erase("py")
			map_nodes.append(nd)
	GameData.map_nodes        = map_nodes
	GameData.current_map_node = cfg.get_value("m","current",-1)
	var rstr = cfg.get_value("m","reach","[]")
	var rp   = JSON.parse_string(rstr)
	reachable_nodes = rp if rp is Array else []
	_scroll_to_floor(GameData.floor_num)
	return true

func _scroll_to_floor(f: int):
	var row = (MAP_FLOORS - 1 - f)
	var y   = row * MAP_ROW_H
	map_scroll_t = max(0.0, y - 320)
	map_scroll   = map_scroll_t

# ═══════════════════════════════════════════════════════════════
# MAIN MENU
# ═══════════════════════════════════════════════════════════════
func _draw_main_menu():
	_draw_bg(Color(0.04, 0.03, 0.08))
	_draw_stars_bg()
	_draw_pixel_grid_bg()
	var vp = _vp(); var cx = vp.x / 2.0

	# Big logo panel
	var logo_rect = Rect2(cx - 260, 60, 520, 140)
	_draw_panel(logo_rect, Color(0.07, 0.05, 0.14), Color(0.65, 0.48, 0.12), 3)

	# Animated dice sprite
	var dice_face = int(anim_t * 4) % 6 + 1
	if _sprites.has("dice_%d" % dice_face):
		_draw_sprite(_sprites["dice_%d" % dice_face], Vector2(cx - 200, 130), 1.2)

	# Title with drop shadow
	_draw_text_centered("DICE POKER ROGUE", Vector2(cx + 2, 112), 34, Color(0.2, 0.1, 0.0, 0.7))
	_draw_text_centered("DICE POKER ROGUE", Vector2(cx, 110),     34, Color(1.0, 0.88, 0.28))
	_draw_text_centered("roguelike  •  card battler  •  pixel edition", Vector2(cx, 150), 14, Color(0.72, 0.68, 0.55))

	# Buttons
	var new_btn  = Rect2(cx - 115, 240, 230, 52)
	var con_btn  = Rect2(cx - 115, 306, 230, 52)
	var del_btn  = Rect2(cx - 115, 372, 230, 52)

	_draw_btn(new_btn, "▶  NEW GAME",
		Color(0.10, 0.22, 0.08), Color(0.38, 0.80, 0.28), Color(0.78, 1.00, 0.70))

	if _has_save():
		_draw_btn(con_btn, "↩  CONTINUE",
			Color(0.10, 0.16, 0.26), Color(0.32, 0.55, 0.88))
		_draw_btn(del_btn, "✕  DELETE SAVE",
			Color(0.20, 0.06, 0.06), Color(0.65, 0.18, 0.18), Color(0.95, 0.55, 0.55))
	else:
		_draw_btn(con_btn, "❓  HOW TO PLAY",
			Color(0.14, 0.10, 0.22), Color(0.55, 0.40, 0.78))

	# Sprite row decoration
	var sp_list = ["sword","skull","coin","heart","shield_icon","potion"]
	for i in range(sp_list.size()):
		if _sprites.has(sp_list[i]):
			var bob = sin(anim_t * 1.8 + i * 1.1) * 5.0
			_draw_sprite(_sprites[sp_list[i]], Vector2(cx - 175 + i * 72, 480 + bob), 0.65)

	_draw_text_centered("20 floors  •  branching map  •  relics  •  elements", Vector2(cx, 530), 12, Color(0.42, 0.40, 0.36))

	# Scrolling tip at bottom
	var tips = ["Tip: Roll dice before playing for bonus effects!",
	"Tip: Element advantage gives +50% stack damage!",
	"Tip: Elites and minibosses always drop relics!",
	"Tip: The game auto-saves when you enter a node!"]
	var tip_idx = int(anim_t / 4.0) % tips.size()
	_draw_text_centered(tips[tip_idx], Vector2(cx, 565), 12, Color(0.48, 0.45, 0.40))

func _click_main_menu(pos: Vector2):
	var cx   = _cx()
	var new_btn = Rect2(cx - 115, 240, 230, 52)
	var con_btn = Rect2(cx - 115, 306, 230, 52)
	var del_btn = Rect2(cx - 115, 372, 230, 52)
	if _btn_hit(new_btn, pos): _play_sfx("level"); _start_new_game()
	elif _btn_hit(con_btn, pos):
		if _has_save(): _play_sfx("click"); if _load(): state = State.MAP
		else: _play_sfx("click"); _show_howto()
	elif _btn_hit(del_btn, pos) and _has_save(): _play_sfx("click"); _del_save()

func _show_howto():
	combat_log = [
		"── HOW TO PLAY ──",
		"Click cards to select, PLAY to attack",
		"Better poker hands = more damage",
		"ROLL DICE before playing for bonuses",
		"DISCARD swaps cards (limited per combat)",
		"Scroll map & click glowing nodes to move",
		"Fire>Ice, Ice>Lightning, Lightning>Fire",
		"Auto-saves when entering each node",
		"Press any button to start!"
	]

# ═══════════════════════════════════════════════════════════════
# MAP
# ═══════════════════════════════════════════════════════════════
const MAP_COLS = 3
const MAP_OX   = 26   # x origin inside sidebar
const MAP_OY   = 20   # y origin

func _map_max_scroll() -> float:
	return max(0.0, MAP_FLOORS * MAP_ROW_H - 640.0)

func _map_sp(node: Dictionary) -> Vector2:
	var row = (MAP_FLOORS - 1) - node["floor"]
	var col = node["col"]
	var col_w = (MAP_SIDE_W - MAP_OX * 2) / float(MAP_COLS - 1)
	var x = MAP_OX + col * col_w
	var y = MAP_OY + row * MAP_ROW_H - map_scroll
	return Vector2(x, y)

func _draw_map():
	_draw_bg(Color(0.04, 0.03, 0.09))
	_draw_stars_bg()

	# ── Sidebar (map graph) ─────────────────────────────────
	var vp = _vp()
	draw_rect(Rect2(0, 0, MAP_SIDE_W, vp.y), Color(0.06, 0.05, 0.12))
	_draw_panel_border(Rect2(0, 0, MAP_SIDE_W, vp.y), Color(0.50, 0.35, 0.14), 2)

	# Floor labels on left strip
	draw_rect(Rect2(0, 0, 22, vp.y), Color(0.04, 0.03, 0.09))
	for f in range(MAP_FLOORS):
		var row = (MAP_FLOORS - 1) - f
		var y   = MAP_OY + row * MAP_ROW_H - map_scroll
		if y < 0 or y > vp.y: continue
		var is_boss = (f == 19)
		var is_mini = f in [5, 10, 15]
		var fc = Color(1.0,0.80,0.15) if is_boss else (Color(1.0,0.50,0.15) if is_mini else Color(0.38,0.34,0.30))
		_draw_text_left("%d" % f, Vector2(3, y + 5), 10, fc)

	# Connections
	for node in map_nodes:
		for cid in node["connections"]:
			var tgt = _node_by_id(cid)
			if tgt.is_empty(): continue
			var a = _map_sp(node); var b = _map_sp(tgt)
			if a.y < -50 and b.y < -50: continue
			if a.y > vp.y+50 and b.y > vp.y+50: continue
			var c = Color(0.45,0.38,0.62,0.6) if node.get("visited",false) else Color(0.20,0.16,0.30,0.55)
			draw_line(a, b, c, 2.0)

	# Nodes
	for node in map_nodes:
		var sp = _map_sp(node)
		if sp.y < -50 or sp.y > vp.y + 50: continue
		_draw_map_node(node, sp)

	# Scroll arrows
	if map_scroll_t > 5:
		_draw_text_centered("▲", Vector2(MAP_SIDE_W/2.0, 14), 14, Color(0.6,0.55,0.5,0.7))
	if map_scroll_t < _map_max_scroll() - 5:
		_draw_text_centered("▼", Vector2(MAP_SIDE_W/2.0, vp.y - 8), 14, Color(0.6,0.55,0.5,0.7))

	# Tooltip strip
	if map_tooltip != "":
		draw_rect(Rect2(0, vp.y - 28, MAP_SIDE_W, 28), Color(0.06, 0.05, 0.14, 0.92))
		_draw_text_centered(map_tooltip, Vector2(MAP_SIDE_W/2.0, vp.y - 12), 11, Color(1.0,0.90,0.55))

	# ── Info panel (right side) ─────────────────────────────
	_draw_map_info(vp)

func _draw_map_node(node: Dictionary, sp: Vector2):
	var ntype     = node.get("type","combat")
	var visited   = node.get("visited",false)
	var reachable = reachable_nodes.has(node["id"])
	var is_cur    = (node["id"] == GameData.current_map_node)

	var r = 18.0
	if ntype == "elite":    r = 20.0
	if ntype == "miniboss": r = 23.0
	if ntype == "boss":     r = 27.0

	var border_col: Color; var icon_sprite: ImageTexture = null
	match ntype:
		"combat":   border_col = Color(0.82,0.28,0.28); icon_sprite = _sprites.get("sword")
		"elite":    border_col = Color(0.90,0.22,0.52)
		"miniboss": border_col = Color(1.00,0.52,0.10); icon_sprite = _sprites.get("skull")
		"boss":     border_col = Color(1.00,0.85,0.10); icon_sprite = _sprites.get("crown")
		"shop":     border_col = Color(0.28,0.82,0.42); icon_sprite = _sprites.get("shop_icon")
		"chest":    border_col = Color(0.32,0.62,1.00); icon_sprite = _sprites.get("chest_icon")
		"rest":     border_col = Color(0.72,0.55,0.32); icon_sprite = _sprites.get("fire")
		"event":    border_col = Color(0.72,0.40,0.90); icon_sprite = _sprites.get("question")
		_:          border_col = Color(0.5,0.5,0.5)

	if visited:
		draw_circle(sp, r, Color(0.07,0.06,0.12))
		draw_arc(sp, r, 0, TAU, 24, Color(border_col.r*0.3,border_col.g*0.3,border_col.b*0.3), 1.5)
		if icon_sprite:
			_draw_sprite(icon_sprite, sp, r / 40.0, Color(0.3,0.3,0.3,0.5))
		return

	# Pulse for reachable
	if reachable:
		var pulse = abs(sin(anim_t * 3.2)) * 0.6 + 0.4
		draw_circle(sp, r + 9 + pulse * 5, Color(border_col.r,border_col.g,border_col.b,0.12*pulse))
		draw_circle(sp, r + 4, Color(border_col.r*0.5,border_col.g*0.5,border_col.b*0.5,0.3))

	# Shadow
	draw_circle(sp + Vector2(2,3), r, Color(0,0,0,0.5))
	# Body gradient
	draw_circle(sp, r, Color(border_col.r*0.15, border_col.g*0.15, border_col.b*0.18))
	draw_circle(sp, r * 0.75, Color(border_col.r*0.22, border_col.g*0.22, border_col.b*0.28))
	# Border
	draw_arc(sp, r, 0, TAU, 32, border_col, 2.5 if reachable else 1.8)

	# Icon sprite inside
	if icon_sprite:
		var sc = (r - 3) / 40.0
		_draw_sprite(icon_sprite, sp, sc)
	else:
		# Fallback emoji text
		var emoji = {"combat":"⚔","elite":"☠","miniboss":"💀","boss":"👑",
		"shop":"🏪","chest":"📦","rest":"🛖","event":"❓"}
		_draw_text_centered(emoji.get(ntype,"?"), sp + Vector2(0,1), int(r), Color.WHITE)

	# Current marker
	if is_cur:
		draw_arc(sp, r + 7, 0, TAU, 32, Color(1.0,1.0,0.3,0.9), 2.5)

func _draw_map_info(vp: Vector2):
	var px  = float(MAP_SIDE_W) + 10.0
	var pw  = vp.x - MAP_SIDE_W - 18.0
	var cy  = 18.0

	# Header
	_draw_text_centered("ADVENTURE MAP", Vector2(MAP_SIDE_W + pw/2.0, cy + 10), 17, Color(1.0,0.88,0.30))
	cy += 36

	# ── Stats card ──
	var sr = Rect2(px, cy, pw, 148)
	_draw_panel(sr)
	var icy = cy + 14

	# HP row
	_draw_sprite(_sprites.get("heart"), Vector2(px + 18, icy + 4), 0.55)
	_draw_text_left("%d / %d" % [GameData.player_hp, GameData.player_max_hp], Vector2(px + 32, icy), 13, Color(0.95,0.42,0.42))
	icy += 16
	_draw_hp_bar(Rect2(px + 10, icy, pw - 20, 9), GameData.player_hp, GameData.player_max_hp)
	icy += 14

	if GameData.player_shield > 0:
		_draw_sprite(_sprites.get("shield_icon"), Vector2(px + 18, icy + 3), 0.45)
		_draw_text_left("Shield: %d" % GameData.player_shield, Vector2(px + 32, icy), 12, Color(0.50,0.72,1.00))
		icy += 16

	# Gold
	_draw_sprite(_sprites.get("coin"), Vector2(px + 18, icy + 3), 0.50)
	_draw_text_left("Gold: %d" % GameData.gold, Vector2(px + 32, icy), 13, Color(1.00,0.85,0.28))
	icy += 16

	_draw_text_left("Floor: %d / 20" % GameData.floor_num, Vector2(px + 10, icy), 12, Color(0.72,0.68,0.52))
	icy += 16

	if GameData.player_element != "none":
		var ec = ELEMENT_COLORS[GameData.player_element]
		var eicons = {"fire":"🔥","ice":"❄","lightning":"⚡"}
		_draw_text_left("%s %s" % [eicons.get(GameData.player_element,"💍"), GameData.player_element.capitalize()],
			Vector2(px + 10, icy), 12, ec)
		icy += 16

	# Limits
	_draw_text_left("🗑 %d discard  🎲 %d roll (max/combat)" % [GameData.max_discards, GameData.max_rolls],
		Vector2(px + 10, icy), 11, Color(0.62, 0.58, 0.48))

	cy = sr.position.y + sr.size.y + 12

	# ── Legend ──
	var legend_items = [
		["sword",    "Combat",   Color(0.82,0.28,0.28)],
		["skull",    "Miniboss", Color(1.00,0.52,0.10)],
		["crown",    "Boss",     Color(1.00,0.85,0.10)],
		["shop_icon","Shop",     Color(0.28,0.82,0.42)],
		["chest_icon","Chest",   Color(0.32,0.62,1.00)],
		["fire",     "Rest",     Color(0.72,0.55,0.32)],
		["question", "Event",    Color(0.72,0.40,0.90)],
	]
	var lh = 12 + legend_items.size() * 22 + 8
	var lr = Rect2(px, cy, pw, lh)
	_draw_panel(lr)
	_draw_text_left("LEGEND", Vector2(px + 10, cy + 13), 11, Color(0.58,0.52,0.38))
	var ly = cy + 26
	for ent in legend_items:
		if _sprites.has(ent[0]):
			_draw_sprite(_sprites[ent[0]], Vector2(px + 20, ly + 4), 0.42, ent[2])
		_draw_text_left(ent[1], Vector2(px + 36, ly), 12, Color(0.82,0.78,0.68))
		ly += 22

	cy = lr.position.y + lr.size.y + 12

	# ── Relics ──
	if not GameData.relics.is_empty():
		var rh = 14 + ceili(GameData.relics.size() / 2.0) * 22 + 10
		var rr = Rect2(px, cy, pw, rh)
		_draw_panel(rr)
		_draw_text_left("RELICS", Vector2(px + 10, cy + 13), 11, Color(0.58,0.52,0.38))
		var rix = px + 10; var riy = cy + 26
		for ri in range(GameData.relics.size()):
			var rel = GameData.relics[ri]
			_draw_text_left(rel["icon"], Vector2(rix, riy), 13, Color.WHITE)
			_draw_text_left(rel["name"], Vector2(rix + 22, riy), 11, Color(0.85,0.80,0.65))
			riy += 20
		cy = rr.position.y + rr.size.y + 12

	# ── Buttons ──
	var save_btn = Rect2(px, vp.y - 96, pw, 40)
	var menu_btn = Rect2(px, vp.y - 50, pw, 40)
	_draw_btn(save_btn, "💾  SAVE", Color(0.08,0.12,0.22), Color(0.30,0.52,0.82))
	_draw_btn(menu_btn, "↩  MENU", Color(0.14,0.08,0.08), Color(0.52,0.22,0.22))

func _hover_map(pos: Vector2):
	if pos.x > MAP_SIDE_W: return
	for node in map_nodes:
		var sp = _map_sp(node)
		if sp.distance_to(pos) < 26:
			var nt = node.get("type","?")
			if node.get("visited",false):
				map_tooltip = "%s (visited)" % nt.capitalize()
			elif reachable_nodes.has(node["id"]):
				map_tooltip = "Click → %s  (Floor %d)" % [nt.capitalize(), node["floor"]]
			else:
				map_tooltip = "%s — not reachable yet" % nt.capitalize()
			return

func _update_reachable():
	reachable_nodes = []
	if GameData.current_map_node == -1:
		for node in map_nodes:
			if node["floor"] == 0: reachable_nodes.append(node["id"])
		return
	var cur = _node_by_id(GameData.current_map_node)
	if not cur.is_empty():
		for cid in cur["connections"]: reachable_nodes.append(cid)

func _node_by_id(id: int) -> Dictionary:
	for node in map_nodes:
		if node["id"] == id: return node
	return {}

func _click_map(pos: Vector2):
	var vp = _vp()
	var px = float(MAP_SIDE_W) + 10.0; var pw = vp.x - MAP_SIDE_W - 18.0
	if _btn_hit(Rect2(px, vp.y - 96, pw, 40), pos): _play_sfx("click"); _save(); return
	if _btn_hit(Rect2(px, vp.y - 50, pw, 40), pos): _play_sfx("click"); _save(); state = State.MAIN_MENU; return
	if pos.x > MAP_SIDE_W: return
	for node in map_nodes:
		if not reachable_nodes.has(node["id"]): continue
		if node.get("visited",false): continue
		if _map_sp(node).distance_to(pos) < 28:
			_play_sfx("level")
			_particles.emit_stars(_map_sp(node), 10)
			_enter_node(node); return

func _enter_node(node: Dictionary):
	GameData.current_map_node = node["id"]
	GameData.floor_num        = node["floor"]
	node["visited"]           = true
	_update_reachable()
	_save()
	match node["type"]:
		"combat","elite","miniboss","boss": _start_combat(node["type"])
		"shop":   _enter_shop()
		"chest":  _enter_chest()
		"rest":   _enter_rest()
		"event":  _enter_event()

func _start_new_game():
	GameData.reset_run()
	phoenix_used = false; elem_stacks = 0; debuff_active = false
	map_nodes          = MapGenerator.generate()
	GameData.map_nodes = map_nodes
	GameData.current_map_node = -1
	_update_reachable()
	map_scroll_t = _map_max_scroll()
	map_scroll   = map_scroll_t
	state        = State.MAP

# ═══════════════════════════════════════════════════════════════
# COMBAT
# ═══════════════════════════════════════════════════════════════
func _start_combat(etype: String):
	enemy           = EnemyData.get_enemy(etype, GameData.floor_num)
	elem_stacks     = 0
	debuff_active   = false
	enemy_hit_t     = 0.0
	GameData.discards_used = 0
	GameData.rolls_used    = 0
	dice_result     = []; dice_bonus_dmg = 0; dice_bonus_mult = 1.0
	selected        = []
	combat_log      = ["⚔  VS  %s  (Floor %d)" % [enemy["name"], GameData.floor_num]]

	if GameData.has_relic("iron_heart"):
		GameData.player_shield += 12
		combat_log.append("🛡  Iron Heart: +12 shield")

	hand = GameData.draw_cards(5)
	if GameData.has_relic("ace_sleeve"): hand[0] = {"rank":"A","suit":"♠"}
	_play_card_enter_anim()
	_enemy_prep_intent()
	state = State.COMBAT

func _play_card_enter_anim():
	card_anim_t = 0.0; card_anim_playing = true

func _enemy_prep_intent():
	var p = enemy["pattern"]
	enemy_intent = p[enemy["pattern_index"] % p.size()]

func _enemy_sprite_key() -> String:
	match enemy.get("icon","?"):
		"👺": return "goblin"
		"💀": return "skeleton"
		"🐉": return "dragon"
		"☠️","☠": return "lich"
		"👑": return "void_king"
		_: return "skull"

func _draw_combat():
	_draw_bg(Color(0.04, 0.03, 0.09))
	_draw_pixel_grid_bg()

	# Subtle vignette
	var vp = _vp()
	var vig = Gradient.new()
	vig.add_point(0.0, Color(0,0,0,0.0))
	vig.add_point(1.0, Color(0,0,0,0.45))

	_draw_combat_enemy_panel(vp)
	_draw_combat_player_bar(vp)
	_draw_hand()
	_draw_combat_buttons(vp)
	if not dice_result.is_empty(): _draw_dice_panel(vp)
	_draw_combat_log(vp)

func _draw_combat_enemy_panel(vp: Vector2):
	var cx = vp.x / 2.0
	# Panel
	var panel = Rect2(cx - 250, 10, 500, 215)
	_draw_panel(panel, Color(0.09,0.07,0.15), Color(0.55,0.40,0.15), 2.5)

	# Enemy sprite with bob + hit flash
	var sp_key = _enemy_sprite_key()
	var tex    = _sprites.get(sp_key)
	var bob    = sin(anim_t * 1.4) * 5.0
	var hit_col = Color.WHITE
	if enemy_hit_t > 0:
		var hf  = enemy_hit_t / 0.25
		hit_col = Color(1.0, 1.0 - hf * 0.8, 1.0 - hf * 0.8)
	_draw_sprite(tex, Vector2(cx - 170, 112 + bob), 1.4, hit_col)

	# Element aura around sprite
	var elem = enemy.get("element","none")
	if elem != "none":
		var ec = ELEMENT_COLORS[elem]
		var pulse = abs(sin(anim_t * 2.5)) * 0.35
		draw_circle(Vector2(cx - 170, 112 + bob), 42 + pulse * 8,
			Color(ec.r, ec.g, ec.b, 0.12 + pulse * 0.1))
		draw_arc(Vector2(cx - 170, 112 + bob), 42 + pulse * 8, 0, TAU, 32,
			Color(ec.r, ec.g, ec.b, 0.3), 1.5)

	# Name + description
	_draw_text_left(enemy["name"], Vector2(cx - 80, 34), 22, Color(1.0,0.88,0.48))
	_draw_text_left(enemy.get("description",""), Vector2(cx - 80, 56), 12, Color(0.62,0.58,0.50))

	# Element badge
	if elem != "none":
		var ec = ELEMENT_COLORS[elem]
		draw_rect(Rect2(cx - 80, 65, 72, 16), Color(ec.r,ec.g,ec.b,0.22))
		_draw_panel_border(Rect2(cx - 80, 65, 72, 16), ec, 1)
		_draw_text_centered(elem.to_upper(), Vector2(cx - 44, 76), 11, ec)

	# HP bar
	_draw_text_left("HP: %d / %d" % [enemy["hp"], enemy["max_hp"]], Vector2(cx - 80, 88), 13, Color(0.9,0.35,0.35))
	_draw_hp_bar(Rect2(cx - 80, 98, 292, 11), enemy["hp"], enemy["max_hp"])

	# Shield
	if enemy.get("shield",0) > 0:
		_draw_sprite(_sprites.get("shield_icon"), Vector2(cx + 185, 88), 0.42)
		_draw_text_left("%d" % enemy["shield"], Vector2(cx + 195, 88), 12, Color(0.5,0.72,1.0))

	# Elem stacks on enemy
	if elem_stacks > 0:
		var ec2 = ELEMENT_COLORS.get(GameData.player_element, Color.WHITE)
		_draw_text_left("🔥 %dx stacks (+%d dmg each)" % [elem_stacks, ELEMENT_BONUS_DMG],
			Vector2(cx - 80, 116), 12, ec2)

	# Intent bar
	var ib = Rect2(panel.position.x + 8, 145, panel.size.x - 16, 36)
	draw_rect(ib, Color(0.06,0.05,0.11))
	_draw_panel_border(ib, Color(0.45,0.32,0.12), 1.5)
	_draw_text_centered("NEXT TURN:  %s" % _intent_label(), Vector2(cx, 166), 13, Color(1.0,0.82,0.35))

	# Debuff warning
	if debuff_active:
		_draw_text_centered("⬇  DEBUFFED  — next hand deals -20 dmg", Vector2(cx, 195), 12, Color(0.88,0.35,0.88))

func _intent_label() -> String:
	match enemy_intent:
		"attack": return "⚔  Attack  (%d dmg)" % _enemy_atk()
		"defend": return "🛡  Defend  (+%d shield)" % enemy["block_amt"]
		"buff":   return "⬆  Power Up  (ATK +25%%)"
		"debuff": return "⬇  Debuff Player"
		_:        return "?"

func _enemy_atk() -> int:
	return int(enemy["attack_dmg"] * enemy.get("attack_mult",1.0))

func _draw_combat_player_bar(vp: Vector2):
	var r = Rect2(10, 10, 225, 110)
	_draw_panel(r)
	var iy = 27
	_draw_sprite(_sprites.get("heart"), Vector2(22, iy + 3), 0.52)
	_draw_text_left("%d / %d" % [GameData.player_hp, GameData.player_max_hp], Vector2(36, iy), 13, Color(0.95,0.42,0.42))
	iy += 15
	_draw_hp_bar(Rect2(14, iy, 213, 9), GameData.player_hp, GameData.player_max_hp)
	iy += 14
	if GameData.player_shield > 0:
		_draw_sprite(_sprites.get("shield_icon"), Vector2(22, iy + 3), 0.42)
		_draw_text_left("Shield: %d" % GameData.player_shield, Vector2(36, iy), 12, Color(0.5,0.72,1.0))
		iy += 14
	_draw_sprite(_sprites.get("coin"), Vector2(22, iy + 3), 0.46)
	_draw_text_left("Gold: %d" % GameData.gold, Vector2(36, iy), 13, Color(1.0,0.85,0.28))
	iy += 14
	var dl = GameData.max_discards - GameData.discards_used
	var rl = GameData.max_rolls    - GameData.rolls_used
	_draw_text_left("🗑×%d  🎲×%d  remaining" % [dl, rl], Vector2(14, iy), 11,
		Color(0.72,0.65,0.48))
	iy += 14
	# Relics row
	var rx = 14.0
	for rel in GameData.relics:
		_draw_text_left(rel["icon"], Vector2(rx, iy), 13, Color.WHITE)
		rx += 20
		if rx > 200: break

func _hover_cards(pos: Vector2):
	var n = hand.size()
	var tw = (n - 1) * CARD_SPACING
	var sx = HAND_CX - tw / 2.0
	for i in range(n):
		var cx2 = sx + i * CARD_SPACING
		var cr  = Rect2(cx2 - CARD_W/2.0, HAND_Y - CARD_H/2.0 - 20, CARD_W, CARD_H + 20)
		if _btn_hit(cr, pos): hovered_card = i; return

func _draw_hand():
	var n  = hand.size()
	var tw = (n - 1) * CARD_SPACING
	var sx = HAND_CX - tw / 2.0
	for i in range(n):
		var card   = hand[i]
		var is_sel = selected.has(i)
		var is_hov = (hovered_card == i)
		var cx2    = sx + i * CARD_SPACING
		# Card entrance animation
		var anim_off = 0.0
		if card_anim_playing or card_anim_t < 1.0:
			var t = clamp(card_anim_t - float(i) * 0.08, 0.0, 1.0)
			anim_off = (1.0 - _ease_out(t)) * 120.0
		var cy2 = HAND_Y - (16.0 if is_sel else 0.0) - (6.0 if is_hov and not is_sel else 0.0) + anim_off
		_draw_card(card, Vector2(cx2, cy2), is_sel, is_hov)

func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)

func _draw_card(card: Dictionary, center: Vector2, sel: bool, hov: bool):
	var rect    = Rect2(center.x - CARD_W/2.0, center.y - CARD_H/2.0, CARD_W, CARD_H)
	var is_red  = card["suit"] in ["♥","♦"]
	var suit_c  = Color(0.82,0.10,0.10) if is_red else Color(0.06,0.06,0.10)
	var bg      = Color(0.97,0.95,0.90) if not sel else Color(1.0,0.97,0.78)

	# Shadow
	draw_rect(rect.grow(4), Color(0,0,0,0.45))
	# Card body
	draw_rect(rect, bg)
	# Top-left gradient hint
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.45)),
	Color(bg.r * 1.05, bg.g * 1.05, bg.b * 1.05, bg.a))
	# Border
	_draw_panel_border(rect, Color(0.28,0.20,0.16), 1.5)
	if sel:
		_draw_panel_border(rect.grow(2), Color(1.0,0.85,0.20), 2.0)
	elif hov:
		_draw_panel_border(rect.grow(1), Color(0.65,0.55,0.78), 1.5)

	# Rank top-left
	_draw_text_left(card["rank"], rect.position + Vector2(5,17), 15, suit_c)
	_draw_text_left(card["suit"], rect.position + Vector2(5,31), 12, suit_c)

	# Large suit center
	_draw_text_centered(card["suit"], rect.get_center() + Vector2(0, 3), 30, suit_c)

	# Rank bottom-right (upside down in real cards, we just mirror)
	_draw_text_left(card["rank"], rect.position + Vector2(rect.size.x - 20, rect.size.y - 8), 12, suit_c)

func _draw_combat_buttons(vp: Vector2):
	var by   = HAND_Y + CARD_H / 2.0 + 16
	var play = Rect2(HAND_CX - 208, by, 118, 44)
	var disc = Rect2(HAND_CX - 75,  by, 150, 44)
	var roll = Rect2(HAND_CX + 90,  by, 118, 44)

	var can_play = not selected.is_empty()
	var dl       = GameData.max_discards - GameData.discards_used
	var rl       = GameData.max_rolls    - GameData.rolls_used
	var can_disc = dl > 0 and not selected.is_empty()

	_draw_btn(play, "▶  PLAY",
		Color(0.08,0.22,0.08) if can_play else Color(0.07,0.07,0.07),
		Color(0.32,0.82,0.28) if can_play else Color(0.20,0.20,0.20),
		Color(0.70,1.00,0.65) if can_play else Color(0.30,0.30,0.30))

	_draw_btn(disc, "🗑  DISCARD  (%d)" % dl,
		Color(0.24,0.14,0.04) if can_disc else Color(0.07,0.07,0.07),
		Color(0.82,0.52,0.16) if can_disc else Color(0.20,0.20,0.20),
		Color(1.00,0.82,0.48) if can_disc else Color(0.30,0.30,0.30))

	_draw_btn(roll, "🎲  ROLL  (%d)" % rl,
		Color(0.18,0.08,0.28) if rl > 0 else Color(0.07,0.07,0.07),
		Color(0.62,0.35,0.90) if rl > 0 else Color(0.20,0.20,0.20),
		Color(0.88,0.70,1.00) if rl > 0 else Color(0.30,0.30,0.30))

	# Hand eval preview
	if not selected.is_empty():
		var cs = selected.map(func(i): return hand[i])
		var ev = PokerEvaluator.evaluate(cs)
		var td = _preview_dmg(ev, cs.size())
		var pw_box = Rect2(HAND_CX - 160, by - 26, 320, 22)
		draw_rect(pw_box, Color(0,0,0,0.45))
		_draw_text_centered("%s  →  ~%d dmg" % [ev["name"], td], Vector2(HAND_CX, by - 12), 13, Color(1.0,0.92,0.48))

func _preview_dmg(ev: Dictionary, n: int) -> int:
	var dmg = int(ev["base"] * ev["mult"] * dice_bonus_mult) + dice_bonus_dmg
	if GameData.has_relic("card_shark"): dmg += n * 5
	if GameData.has_relic("berserker_axe") and GameData.player_hp < GameData.player_max_hp / 2:
		dmg = int(dmg * 1.15)
	dmg += elem_stacks * ELEMENT_BONUS_DMG
	dmg -= enemy.get("shield",0)
	if debuff_active: dmg -= 20
	return max(0, dmg)

func _draw_dice_panel(vp: Vector2):
	var rect = Rect2(vp.x - 192, 10, 180, 18 + dice_result.size() * 26 + 14)
	_draw_panel(rect)
	_draw_text_left("DICE RESULTS", rect.position + Vector2(10,16), 12, Color(0.9,0.80,0.35))
	var y = rect.position.y + 30
	for idx in range(dice_result.size()):
		var d      = dice_result[idx]
		var face   = clamp(d.get("val",1), 1, 6)
		var die_tx = _sprites.get("dice_%d" % face)
		_draw_sprite(die_tx, Vector2(rect.position.x + 22, y + 8), 0.55)
		_draw_text_left(d["label"], Vector2(rect.position.x + 42, y + 4), 13, Color(0.88,0.84,0.70))
		y += 26

func _draw_combat_log(vp: Vector2):
	var rect = Rect2(10, 128, 226, vp.y - 255)
	_draw_panel(rect, Color(0.05,0.04,0.10,0.88))
	var lines = combat_log.slice(max(0, combat_log.size() - 14))
	var y     = rect.position.y + 12
	for line in lines:
		_draw_text_left(line, Vector2(rect.position.x + 8, y), 11, Color(0.78,0.74,0.62))
		y += 16

func _click_combat(pos: Vector2):
	var by   = HAND_Y + CARD_H / 2.0 + 16
	var play = Rect2(HAND_CX - 208, by, 118, 44)
	var disc = Rect2(HAND_CX - 75,  by, 150, 44)
	var roll = Rect2(HAND_CX + 90,  by, 118, 44)
	if _btn_hit(play, pos) and not selected.is_empty():
		_play_sfx("card_play"); _play_hand(); return
	if _btn_hit(disc, pos) and not selected.is_empty() and GameData.discards_used < GameData.max_discards:
		_play_sfx("discard"); _do_discard(); return
	if _btn_hit(roll, pos) and GameData.rolls_used < GameData.max_rolls:
		_play_sfx("dice"); _do_roll(); return
	# Card clicks
	var n = hand.size(); var tw = (n-1)*CARD_SPACING; var sx = HAND_CX - tw/2.0
	for i in range(n):
		var cx2 = sx + i * CARD_SPACING
		var cr  = Rect2(cx2 - CARD_W/2.0, HAND_Y - CARD_H/2.0 - 20, CARD_W, CARD_H + 20)
		if _btn_hit(cr, pos):
			_play_sfx("card_select")
			if selected.has(i): selected.erase(i)
			else: selected.append(i)
			return

func _do_roll():
	GameData.rolls_used += 1
	dice_result = []; dice_bonus_dmg = 0; dice_bonus_mult = 1.0
	var rng = RandomNumberGenerator.new(); rng.randomize()
	var efx = ["dmg","dmg","mult","heal","gold","draw"]
	for _i in range(3):
		var et  = efx[rng.randi() % efx.size()]
		var low = 4 if GameData.has_relic("lucky_die") else 1
		var val = rng.randi_range(low, 6)
		var lbl = ""
		match et:
			"dmg":
				var b = val*8
				dice_bonus_dmg += b
				lbl = "+%d dmg" % b
			"mult":
				var m = 1.0 + val*0.15
				dice_bonus_mult *= m
				lbl = "x%.1f" % m
			"heal":
				var h = val*3
				GameData.heal(h)
				_play_sfx("heal")
				_particles.emit_heal(Vector2(130, 80), h)
				combat_log.append("❤  Dice: +%d HP" % h)
				lbl = "+%d HP" % h
			"gold":
				var g = val*2*(2 if GameData.has_relic("gold_rush") else 1)
				GameData.gold += g
				_play_sfx("gold")
				_particles.emit_gold(Vector2(130, 80), g)
				combat_log.append("💰  Dice: +%d gold" % g)
				lbl = "+%d G" % g
			"draw":
				hand.append_array(GameData.draw_cards(1))
				combat_log.append("🃏  Dice: drew 1 card")
				lbl = "+1 card"
		dice_result.append({"type":et,"val":val,"label":lbl})

func _do_discard():
	selected.sort(); selected.reverse()
	for i in selected: hand.remove_at(i)
	hand.append_array(GameData.draw_cards(selected.size()))
	selected = []; GameData.discards_used += 1
	if GameData.has_relic("ace_sleeve"): hand[0] = {"rank":"A","suit":"♠"}
	_play_card_enter_anim()
	combat_log.append("🗑  Discarded. (%d left)" % (GameData.max_discards - GameData.discards_used))

func _play_hand():
	var cp  = selected.map(func(i): return hand[i])
	var ev  = PokerEvaluator.evaluate(cp)
	var dmg = int(ev["base"] * ev["mult"] * dice_bonus_mult) + dice_bonus_dmg

	if GameData.has_relic("card_shark"):    dmg += cp.size() * 5
	if GameData.has_relic("berserker_axe") and GameData.player_hp < GameData.player_max_hp/2:
		dmg = int(dmg * 1.15)
	if GameData.has_relic("elemental_ring") and GameData.player_element != "none":
		dmg = int(dmg * 1.25)
	if GameData.has_relic("vampiric"):
		var vh = cp.size() * 3; GameData.heal(vh); _play_sfx("heal")
		_particles.emit_heal(Vector2(130, 80), vh)
		combat_log.append("🩸  Vampiric: +%d HP" % vh)
	if debuff_active:
		dmg = max(0, dmg - 20); debuff_active = false
		combat_log.append("⬇  Debuff consumed: -20 dmg")

	if GameData.player_element != "none":
		elem_stacks += 1
		var sd = elem_stacks * ELEMENT_BONUS_DMG
		if _elem_adv(GameData.player_element, enemy.get("element","none")):
			sd = int(sd * 1.5); combat_log.append("💥  Element advantage!")
		dmg += sd

	var es  = enemy.get("shield",0)
	var abs_dmg = min(es, dmg)
	enemy["shield"] = es - abs_dmg; dmg -= abs_dmg
	enemy["hp"] -= dmg

	# Hit flash
	enemy_hit_t = 0.25
	_particles.emit_explosion(Vector2(_vp().x/2.0 - 170, 112), 14, Color(0.9,0.3,0.1))
	_particles.emit_damage(Vector2(_vp().x/2.0 - 100, 80), dmg)

	combat_log.append("🃏  %s → -%d dmg" % [ev["name"], dmg])

	dice_bonus_dmg = 0; dice_bonus_mult = 1.0; dice_result = []

	selected.sort(); selected.reverse()
	for i in selected: hand.remove_at(i)
	selected = []
	hand.append_array(GameData.draw_cards(cp.size()))
	if GameData.has_relic("ace_sleeve"): hand[0] = {"rank":"A","suit":"♠"}
	_play_card_enter_anim()

	if enemy["hp"] <= 0:
		_play_sfx("victory")
		_particles.emit_stars(Vector2(_vp().x/2.0, 120), 24)
		_flash(Color(1.0,0.9,0.3), 0.4)
		_enemy_defeated(); return

	_enemy_turn()

func _elem_adv(pe: String, ee: String) -> bool:
	return (pe=="fire" and ee=="ice") or (pe=="ice" and ee=="lightning") or (pe=="lightning" and ee=="fire")

func _enemy_turn():
	enemy["pattern_index"] = (enemy["pattern_index"]+1) % enemy["pattern"].size()
	var intent = enemy_intent
	match intent:
		"attack":
			var atk = _enemy_atk()
			GameData.take_damage(atk)
			_play_sfx("enemy_atk"); _start_shake(10.0, 0.30); _flash(Color(1,0.2,0.2), 0.25)
			_particles.emit_pixels(Vector2(130,80), 10, Color(0.9,0.2,0.2), 40)
			_particles.emit_damage(Vector2(130, 80), atk)
			combat_log.append("👾  %s attacks: -%d HP!" % [enemy["name"], atk])
			if GameData.player_hp <= 0:
				if GameData.has_relic("phoenix_feather") and not phoenix_used:
					phoenix_used = true; GameData.player_hp = 1
					combat_log.append("🪶  Phoenix Feather: survived at 1 HP!")
					_flash(Color(1.0,0.8,0.2), 0.5)
				else:
					_game_over(); return
		"defend":
			enemy["shield"] = enemy.get("shield",0) + enemy["block_amt"]
			combat_log.append("🛡  %s defends: +%d shield" % [enemy["name"], enemy["block_amt"]])
		"buff":
			enemy["attack_mult"] = enemy.get("attack_mult",1.0) * 1.25
			combat_log.append("⬆  %s powers up!" % enemy["name"])
		"debuff":
			debuff_active = true
			combat_log.append("⬇  %s debuffs you!" % enemy["name"])
	_enemy_prep_intent()

func _enemy_defeated():
	var cur_node = _node_by_id(GameData.current_map_node)
	if cur_node.get("type","") == "boss": state = State.GAME_WIN; return
	var rng = RandomNumberGenerator.new(); rng.randomize()
	var gr  = enemy.get("reward_gold",[10,20])
	var g   = rng.randi_range(gr[0],gr[1]) * (2 if GameData.has_relic("gold_rush") else 1)
	GameData.gold += g; _play_sfx("gold")
	_particles.emit_gold(Vector2(_vp().x/2.0, 200), g)
	combat_log.append("💰  Earned %d gold!" % g)
	if GameData.has_relic("medic_kit"): GameData.heal(5); _play_sfx("heal"); combat_log.append("💊  Medic Kit: +5 HP")
	var offer = cur_node.get("type","") in ["elite","miniboss"] or GameData.floor_num % 4 == 0
	if offer: _offer_relics()
	else:     state = State.VICTORY

func _game_over():
	state = State.GAME_OVER; _del_save()

# ═══════════════════════════════════════════════════════════════
# VICTORY / GAME OVER / WIN
# ═══════════════════════════════════════════════════════════════
func _draw_victory():
	_draw_bg(Color(0.04,0.08,0.04)); _draw_stars_bg()
	var vp = _vp(); var cx = vp.x/2.0
	_particles.emit_stars(Vector2(cx, 200), 3)
	_draw_text_centered("VICTORY!", Vector2(cx,200), 40, Color(0.35,1.0,0.45))
	_draw_text_centered("Floor %d cleared!" % GameData.floor_num, Vector2(cx,255), 18, Color(0.70,0.92,0.70))
	_draw_text_centered("HP: %d   Gold: %d" % [GameData.player_hp, GameData.gold], Vector2(cx,288), 14, Color(0.80,0.75,0.60))
	_draw_btn(Rect2(cx-115,345,230,52), "🗺  CONTINUE MAP", Color(0.10,0.20,0.10), Color(0.35,0.75,0.28))

func _click_victory(pos: Vector2):
	if _btn_hit(Rect2(_cx()-115,345,230,52),pos): _play_sfx("click"); state = State.MAP

func _draw_game_over():
	_draw_bg(Color(0.09,0.03,0.03)); _draw_stars_bg()
	var vp = _vp(); var cx = vp.x/2.0
	_draw_text_centered("GAME OVER", Vector2(cx,210), 44, Color(0.9,0.18,0.18))
	_draw_text_centered("Reached floor %d" % GameData.floor_num, Vector2(cx,275), 18, Color(0.70,0.60,0.50))
	_draw_btn(Rect2(cx-100,370,200,52),"↩  MAIN MENU",Color(0.22,0.06,0.06),Color(0.65,0.18,0.18))

func _click_game_over(pos: Vector2):
	if _btn_hit(Rect2(_cx()-100,370,200,52),pos): _play_sfx("click"); state = State.MAIN_MENU

func _draw_game_win():
	_draw_bg(Color(0.04,0.04,0.10)); _draw_stars_bg()
	var vp = _vp(); var cx = vp.x/2.0
	_particles.emit_stars(Vector2(cx, vp.y/2.0), 4)
	_draw_sprite(_sprites.get("crown"), Vector2(cx, 145), 2.0)
	_draw_text_centered("YOU WIN!", Vector2(cx,205), 50, Color(1.0,0.90,0.18))
	_draw_text_centered("The Void King is defeated!", Vector2(cx,262), 20, Color(0.90,0.85,0.65))
	_draw_text_centered("Gold collected: %d" % GameData.gold, Vector2(cx,294), 15, Color(0.70,0.65,0.50))
	_draw_btn(Rect2(cx-100,360,200,52),"↩  PLAY AGAIN")

func _click_game_win(pos: Vector2):
	if _btn_hit(Rect2(_cx()-100,360,200,52),pos): _play_sfx("click"); _del_save(); state = State.MAIN_MENU

# ═══════════════════════════════════════════════════════════════
# RELIC CHOICE
# ═══════════════════════════════════════════════════════════════
func _offer_relics():
	var owned = GameData.relics.map(func(r): return r["id"])
	relic_options = RelicData.random_relics(3, owned)
	if relic_options.is_empty(): state = State.VICTORY; return
	state = State.RELIC_CHOICE

func _draw_relic_choice():
	_draw_bg(Color(0.04,0.03,0.10)); _draw_stars_bg(); _draw_pixel_grid_bg()
	var vp = _vp(); var cx = vp.x/2.0
	_draw_text_centered("CHOOSE A RELIC", Vector2(cx,90), 28, Color(1.0,0.85,0.28))
	_draw_text_centered("One reward for your victory", Vector2(cx,122), 13, Color(0.68,0.63,0.52))
	var n = relic_options.size(); var spacing = 240.0
	var sx = cx - (n-1)*spacing/2.0
	for i in range(n):
		var r   = relic_options[i]; var rcx = sx + i*spacing
		var bob = sin(anim_t*1.5 + i*1.2) * 5.0
		var card = Rect2(rcx-110, 148+bob, 220, 310)
		_draw_panel(card, Color(0.12,0.09,0.21), Color(0.68,0.52,0.18), 2.5)
		# Animated top glow
		var glow_col = Color(1.0,0.82,0.20,abs(sin(anim_t*2.0))*0.25)
		draw_rect(Rect2(card.position, Vector2(card.size.x, 6)), glow_col)
		_draw_text_centered(r["icon"], Vector2(rcx, 228+bob), 46, Color.WHITE)
		_draw_text_centered(r["name"], Vector2(rcx, 268+bob), 17, Color(1.0,0.90,0.48))
		_draw_text_wrap(r["desc"], rcx, 292+bob, 190, 12, Color(0.78,0.73,0.62))
		_draw_btn(Rect2(rcx-68,430+bob,136,40),"CHOOSE",Color(0.12,0.22,0.08),Color(0.42,0.78,0.24))
	_draw_btn(Rect2(cx-65,558,130,36),"Skip",Color(0.08,0.08,0.08),Color(0.32,0.28,0.26),Color(0.52,0.50,0.46))

func _click_relic_choice(pos: Vector2):
	var cx = _cx(); var n = relic_options.size(); var spacing = 240.0
	var sx = cx-(n-1)*spacing/2.0
	for i in range(n):
		var rcx = sx+i*spacing
		if _btn_hit(Rect2(rcx-68,430,136,40),pos):
			_play_sfx("level"); _apply_relic(relic_options[i])
			_particles.emit_stars(Vector2(rcx,430),16)
			state = State.VICTORY; return
	if _btn_hit(Rect2(cx-65,558,130,36),pos): _play_sfx("click"); state = State.VICTORY

func _apply_relic(r: Dictionary):
	GameData.relics.append(r)
	if r["id"] == "extra_discard": GameData.max_discards += 1
	if r["id"] == "extra_roll":    GameData.max_rolls    += 1

# ═══════════════════════════════════════════════════════════════
# SHOP
# ═══════════════════════════════════════════════════════════════
func _enter_shop():
	shop_items = ShopData.get_shop_items(GameData.gold); state = State.SHOP

func _draw_shop():
	_draw_bg(Color(0.04,0.07,0.04)); _draw_stars_bg()
	var vp = _vp(); var cx = vp.x/2.0
	_draw_sprite(_sprites.get("shop_icon"), Vector2(cx, 52), 1.5)
	_draw_text_centered("SHOP", Vector2(cx,88), 26, Color(0.38,0.90,0.38))
	_draw_text_left("❤ %d/%d" % [GameData.player_hp,GameData.player_max_hp], Vector2(20,55), 13, Color(0.9,0.4,0.4))
	_draw_text_left("💰 %d gold" % GameData.gold, Vector2(20,72), 13, Color(1.0,0.85,0.28))
	var n = shop_items.size(); var sp2 = min(202.0,(vp.x-80.0)/n)
	var sx = cx-(n-1)*sp2/2.0
	for i in range(n):
		var item = shop_items[i]; var icx = sx+i*sp2
		var afford = GameData.gold >= item["cost"]
		var card = Rect2(icx-92,110,184,230)
		_draw_panel(card,
			Color(0.08,0.12,0.07) if afford else Color(0.07,0.07,0.07),
			Color(0.30,0.55,0.18) if afford else Color(0.20,0.20,0.18))
		_draw_text_centered(item["icon"], Vector2(icx,190), 34, Color.WHITE if afford else Color(0.4,0.4,0.4))
		_draw_text_centered(item["name"], Vector2(icx,222), 14, Color(0.92,0.87,0.60) if afford else Color(0.4,0.4,0.4))
		_draw_text_wrap(item["desc"], icx, 242, 165, 11, Color(0.65,0.60,0.52) if afford else Color(0.3,0.3,0.3))
		_draw_text_centered("%d 💰" % item["cost"], Vector2(icx,300), 14,
			Color(1.0,0.85,0.28) if afford else Color(0.42,0.36,0.26))
		if afford:
			_draw_btn(Rect2(icx-50,312,100,30),"BUY",Color(0.10,0.22,0.08),Color(0.35,0.70,0.18))
	_draw_btn(Rect2(cx-90,vp.y-62,180,46),"🗺  LEAVE SHOP")

func _click_shop(pos: Vector2):
	var vp = _vp(); var cx = vp.x/2.0
	if _btn_hit(Rect2(cx-90,vp.y-62,180,46),pos): _play_sfx("click"); state = State.MAP; return
	var n = shop_items.size(); var sp2 = min(202.0,(vp.x-80.0)/n)
	var sx = cx-(n-1)*sp2/2.0
	for i in range(n):
		var item = shop_items[i]; var icx = sx+i*sp2
		if GameData.gold >= item["cost"] and _btn_hit(Rect2(icx-50,312,100,30),pos):
			_play_sfx("buy"); _particles.emit_gold(Vector2(icx,300), item["cost"])
			_buy(item, i); return

func _buy(item: Dictionary, idx: int):
	GameData.gold -= item["cost"]
	match item["id"]:
		"hp_potion":     GameData.heal(25); _play_sfx("heal")
		"max_hp_up":     GameData.player_max_hp += 20; GameData.heal(20); _play_sfx("heal")
		"extra_discard": GameData.max_discards += 1
		"extra_roll":    GameData.max_rolls += 1
		"full_heal":     GameData.player_hp = GameData.player_max_hp; _play_sfx("heal")
		"shield_charm":  GameData.player_shield += 15
		"relic_choice":  _offer_relics(); return
		"remove_limit":  GameData.max_discards += 1; GameData.max_rolls += 1
	shop_items.remove_at(idx)

# ═══════════════════════════════════════════════════════════════
# CHEST
# ═══════════════════════════════════════════════════════════════
func _enter_chest():
	var opts = [
		{"label":"❤  Heal 30 HP","id":"heal"},
		{"label":"💰  +30 Gold","id":"gold"},
		{"label":"🛡  +20 Shield","id":"shield"},
		{"label":"✨  Choose a Relic","id":"relic"},
		{"label":"💖  +15 Max HP","id":"maxhp"},
	]
	opts.shuffle(); chest_options = opts.slice(0,2); state = State.CHEST

func _draw_chest():
	_draw_bg(Color(0.04,0.05,0.10)); _draw_stars_bg()
	var vp = _vp(); var cx = vp.x/2.0
	var bob = sin(anim_t*1.8)*6.0
	_draw_sprite(_sprites.get("chest_icon"), Vector2(cx, 145+bob), 2.0)
	_draw_text_centered("TREASURE CHEST", Vector2(cx,192), 28, Color(0.38,0.68,1.0))
	_draw_text_centered("Choose your reward:", Vector2(cx,225), 14, Color(0.70,0.65,0.55))
	for i in range(chest_options.size()):
		_draw_btn(Rect2(cx-130,268+i*78,260,58),chest_options[i]["label"],
			Color(0.10,0.13,0.22),Color(0.35,0.55,0.88))

func _click_chest(pos: Vector2):
	var cx = _cx()
	for i in range(chest_options.size()):
		if _btn_hit(Rect2(cx-130,268+i*78,260,58),pos):
			_play_sfx("gold")
			match chest_options[i]["id"]:
				"heal":   GameData.heal(30); _play_sfx("heal")
				"gold":   GameData.gold += 30*(2 if GameData.has_relic("gold_rush") else 1)
				"shield": GameData.player_shield += 20
				"relic":  _offer_relics(); return
				"maxhp":  GameData.player_max_hp += 15; GameData.heal(15)
			state = State.MAP; return

# ═══════════════════════════════════════════════════════════════
# REST
# ═══════════════════════════════════════════════════════════════
func _enter_rest(): state = State.REST

func _draw_rest():
	_draw_bg(Color(0.05,0.04,0.03)); _draw_stars_bg()
	var vp = _vp(); var cx = vp.x/2.0
	var bob = sin(anim_t*1.2)*4.0
	_draw_sprite(_sprites.get("fire"), Vector2(cx,145+bob), 1.8)
	_draw_text_centered("REST SITE", Vector2(cx,192), 28, Color(0.85,0.72,0.48))
	_draw_text_centered("HP: %d / %d" % [GameData.player_hp,GameData.player_max_hp], Vector2(cx,222), 13, Color(0.9,0.4,0.4))
	_draw_btn(Rect2(cx-120,248,240,52),"❤  REST  (+30%% Max HP)",Color(0.16,0.08,0.08),Color(0.72,0.28,0.28))
	# Element picker
	_draw_text_left("ELEMENT:", Vector2(cx-122,318), 12, Color(0.60,0.55,0.42))
	var elems = ["none","fire","ice","lightning"]
	var eicons = {"none":"○","fire":"🔥","ice":"❄","lightning":"⚡"}
	for i in range(elems.size()):
		var e   = elems[i]
		var ec  = ELEMENT_COLORS[e]
		var sel = (e == GameData.player_element)
		var br  = Rect2(cx-122+i*64, 330, 58, 36)
		_draw_btn(br, eicons[e],
			Color(ec.r*0.3,ec.g*0.3,ec.b*0.3) if sel else Color(0.07,0.07,0.10),
			ec if sel else Color(0.25,0.22,0.30))
	var ec2 = ELEMENT_COLORS[GameData.player_element]
	_draw_text_centered("Active: %s" % GameData.player_element.capitalize(), Vector2(cx,382), 13, ec2)
	_draw_btn(Rect2(cx-90,404,180,44),"🗺  Continue",Color(0.08,0.08,0.08))

func _click_rest(pos: Vector2):
	var cx = _cx()
	if _btn_hit(Rect2(cx-120,248,240,52),pos):
		_play_sfx("heal"); GameData.heal(int(GameData.player_max_hp*0.30)); state = State.MAP; return
	var elems = ["none","fire","ice","lightning"]
	for i in range(elems.size()):
		if _btn_hit(Rect2(cx-122+i*64,330,58,36),pos):
			_play_sfx("click"); GameData.player_element = elems[i]; return
	if _btn_hit(Rect2(cx-90,404,180,44),pos): _play_sfx("click"); state = State.MAP

# ═══════════════════════════════════════════════════════════════
# EVENT
# ═══════════════════════════════════════════════════════════════
const EVENTS = [
	{"title":"Mysterious Merchant","desc":"A shadowy figure offers a deal...",
	"choices":[{"label":"Pay 20G → +25 Max HP","id":"pay_maxhp"},
	{"label":"Gamble 10 HP for 40G","id":"gamble_hp"},{"label":"Decline","id":"skip"}]},
	{"title":"Ancient Altar","desc":"Runes glow on a stone altar promising power at a cost.",
	"choices":[{"label":"Sacrifice 20 HP → Relic","id":"sacrifice_relic"},
	{"label":"Pray (heal 15 HP)","id":"pray"},{"label":"Leave","id":"skip"}]},
	{"title":"Dice Shrine","desc":"A shrine humming with the gods of chance.",
	"choices":[{"label":"+1 Dice Roll this run","id":"extra_roll"},
	{"label":"+1 Discard this run","id":"extra_discard"},{"label":"Leave","id":"skip"}]},
	{"title":"Cursed Fountain","desc":"Dark water shimmers. Could be divine — or deadly.",
	"choices":[{"label":"Drink (50%: +40HP or -20HP)","id":"gamble_fountain"},
	{"label":"Collect water (+20G)","id":"fountain_gold"},{"label":"Walk away","id":"skip"}]},
	{"title":"Wandering Blacksmith","desc":"A dwarf hammers at a glowing forge.",
	"choices":[{"label":"Pay 15G → +2 Discards","id":"buy_disc"},
	{"label":"Pay 15G → +2 Rolls","id":"buy_rolls"},{"label":"Pass","id":"skip"}]},
]

func _enter_event():
	var rng = RandomNumberGenerator.new(); rng.randomize()
	current_event = EVENTS[rng.randi() % EVENTS.size()]; state = State.EVENT

func _draw_event():
	_draw_bg(Color(0.05,0.04,0.10)); _draw_stars_bg(); _draw_pixel_grid_bg()
	var vp = _vp(); var cx = vp.x/2.0
	_draw_sprite(_sprites.get("question"), Vector2(cx,120), 1.8)
	_draw_text_centered("EVENT", Vector2(cx,162), 20, Color(0.82,0.48,1.00))
	_draw_text_centered(current_event.get("title",""), Vector2(cx,194), 24, Color(1.00,0.90,0.58))
	_draw_text_wrap(current_event.get("desc",""), cx, 220, 520, 14, Color(0.75,0.70,0.60))
	var choices = current_event.get("choices",[])
	for i in range(choices.size()):
		_draw_btn(Rect2(cx-160,268+i*72,320,54),choices[i]["label"],Color(0.10,0.08,0.20),Color(0.55,0.38,0.80))

func _click_event(pos: Vector2):
	var cx = _cx()
	var choices = current_event.get("choices",[])
	for i in range(choices.size()):
		if _btn_hit(Rect2(cx-160,268+i*72,320,54),pos):
			_play_sfx("click"); _resolve_event(choices[i]["id"]); return

func _resolve_event(cid: String):
	var rng = RandomNumberGenerator.new(); rng.randomize()
	match cid:
		"pay_maxhp":
			if GameData.gold>=20: GameData.gold-=20; GameData.player_max_hp+=25; GameData.heal(25)
		"gamble_hp":
			GameData.take_damage(10)
			if rng.randi()%2==0: GameData.gold+=40
		"sacrifice_relic": GameData.take_damage(20); _offer_relics(); return
		"pray":            GameData.heal(15); _play_sfx("heal")
		"extra_roll":      GameData.max_rolls+=1
		"extra_discard":   GameData.max_discards+=1
		"gamble_fountain":
			if rng.randi()%2==0: GameData.heal(40); _play_sfx("heal")
			else:                GameData.take_damage(20)
		"fountain_gold":   GameData.gold+=20; _play_sfx("gold")
		"buy_disc":
			if GameData.gold>=15: GameData.gold-=15; GameData.max_discards+=2
		"buy_rolls":
			if GameData.gold>=15: GameData.gold-=15; GameData.max_rolls+=2
		"skip": pass
	state = State.MAP
