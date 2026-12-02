extends Node2D

# Cheeno: پازل بلوکی. تخته از ۶×۶ شروع می‌شود و تا ۱۰×۱۰ بزرگ می‌شود.

const PhotoC := preload("res://scripts/photo_cache.gd")
const MIN_N := 6
const MAX_N := 10
const BOARD_PX := 600.0
const LIFT := 110.0
const SCORE_PER_GROW := 30
const SCORE_PER_SHAPE := 10
const LINES_PER_COIN := 12       # هر ۱۲ ردیف پاک‌شده، ۱ سکه
const HINT_COST := 3
const SHUFFLE_COST := 3
const CONTINUE_COST := 6
const UNDO_COST := 2
const ROTATE_COST := 2
const PACKS := [
	{"id": "starter", "name": "بسته شروع (یک‌بار)", "coins": 1000, "price": 25000},
	{"id": "small", "name": "بسته کوچک", "coins": 500, "price": 50000},
	{"id": "medium", "name": "بسته معمولی", "coins": 1200, "price": 100000},
	{"id": "large", "name": "بسته بزرگ", "coins": 3500, "price": 250000},
	{"id": "mega", "name": "بسته ویژه", "coins": 8000, "price": 500000},
]
const UNDO_MOVES := 3

# شکل‌ها از آسان به سخت
const SHAPE_STR := [
	["#"], ["##"], ["###"], ["#", "#", "#"], ["##", "##"], ["#.", "#.", "##"],
	["####"], ["###", ".#."], ["#..", "###"], ["##", ".##"], [".##", "##."],
	["###", "#.#"], ["#", "#", "#", "#"], ["###", "###"], ["##", "#.", "#."],
	["###", "#..", "#.."], ["#####"], [".#.", "###", ".#."], ["###", "###", "###"],
	["##.", ".#.", ".##"], ["#.#", "###", "#.#"], ["####", "#..."], ["#.#", ".#.", "#.#"],
	["#####", "#...."], ["##.", "###", ".##"], ["#...#", "#####"],
]
const START_SHAPES := 6

const SKINS := [
	{"name": "کلاسیک", "cost": 0, "colors": ["#ff6ad5", "#6bd6ff", "#ffd166", "#9ff0c9", "#7b5cff"]},
	{"name": "اقیانوس", "cost": 30, "colors": ["#4cc9f0", "#4895ef", "#4361ee", "#3a0ca3", "#48cae4"]},
	{"name": "آبنبات", "cost": 60, "colors": ["#ff99c8", "#fcf6bd", "#d0f4de", "#a9def9", "#e4c1f9"]},
	{"name": "جنگل", "cost": 100, "colors": ["#95d5b2", "#52b788", "#2d6a4f", "#b7e4c7", "#d8f3dc"]},
	{"name": "آتش", "cost": 150, "colors": ["#ff4800", "#ff7b00", "#ffaa00", "#ffd000", "#d00000"]},
]
const FX := [
	{"name": "موج", "cost": 0}, {"name": "جرقه", "cost": 40}, {"name": "ستاره", "cost": 70},
	{"name": "انفجار", "cost": 100}, {"name": "آتش‌بازی", "cost": 150},
]
const FRAMES := [
	{"name": "ساده", "cost": 0}, {"name": "طلایی دوخطه", "cost": 50}, {"name": "نئون نورانی", "cost": 80},
	{"name": "رنگین‌کمان", "cost": 120}, {"name": "سلطنتی", "cost": 180},
]
var store_tab := 0
const AVATARS := ["#ff6ad5", "#6bd6ff", "#ffd166", "#9ff0c9", "#7b5cff", "#ff7b00"]

var shapes: Array = []
var n := MIN_N
var cell := BOARD_PX / MIN_N
var board_origin := Vector2(60, 260)
var board: Array = []
var hand: Array = []
var drag := -1
var drag_pos := Vector2.ZERO
var score := 0
var game_over := false
var flashes: Array = []
var history: Array = []
var hint := {}
var hint_fails := 0
var photo_zoom := false
var zoom_tex: Texture2D
var msg := ""
var pressed_pos := Vector2(-1, -1)
var time := 0.0
var panel := ""                  # "", skins, sound, profile
var reset_armed := 0.0
var busy := false
var account_name := ""
var account_best := 0
var account_balance := -1:
	set(value):
		if value >= 0 and account_balance >= 0 and value != account_balance:
			if value > account_balance:
				msg = "%d سکه به حساب تو اضافه شد" % (value - account_balance)
				_play("clear")
			else:
				msg = "%d سکه از حساب تو کم شد" % (account_balance - value)
			queue_redraw()
		account_balance = value
var top_off := 0.0
var snd := {}
var rot_mode := false
var boom_mode := false
const BOOM_COST := 50
var records: Array = []
var records_state := ""


var photo_tex: Texture2D
var rec_tex := {}


const INVITE_LINK := "https://game.donitoo.ir/downloads/cheeno.apk"
const INVITE_COPY := Rect2(127, 834, 466, 66)
var invite_copied := false
const INVITE_IMAGE := preload("res://art/invite.webp")
const INVITE_BUTTON := Rect2(68, 276, 584, 64)
var ref_code := ""
var ref_message := ""
var ref_ticket := 0

func _profile_row(n: int) -> Rect2:
	return Rect2(68, 620 + n * 76, 584, 66)

func _open_referral() -> void:
	panel = "referral"
	ref_code = ""
	ref_message = "در حال دریافت کد…"
	ref_ticket += 1
	var ticket := ref_ticket
	var token := Api.token
	var r: Dictionary = await Api.referral_info()
	if ticket != ref_ticket or panel != "referral" or Api.token != token:
		return
	if r.ok:
		ref_code = str(r.data.get("code", ""))
	ref_message = "برای کپی کد لمس کن" if ref_code != "" else "دریافت نشد؛ برای تلاش دوباره لمس کن"
	queue_redraw()
const BUILD_CODE := 8 # Keep equal to Android export version/code.
const RELEASE_URL := "https://game.donitoo.ir/cheeno-release.json"
var release_pending := false
var release_dialog: Window
const SupportChat := preload("res://scripts/support_chat.gd")

func _ready() -> void:
	call_deferred("_check_release")
	if FileAccess.file_exists("user://photo.jpg"):
		var pi := Image.load_from_file("user://photo.jpg")
		if pi:
			photo_tex = ImageTexture.create_from_image(pi)
	randomize()
	for s in SHAPE_STR:
		shapes.append(_parse(s))
	_make_sounds()
	_apply_audio()
	var ut := Timer.new()
	ut.wait_time = 4.0
	ut.autostart = true
	ut.timeout.connect(_poll_unread)
	add_child(ut)
	if not _load_game():
		new_game()
	_handle_launch_uri()
	if Api.token != "":
		await refresh_profile()
	_daily_check()


func _parse(rows: Array) -> Array:
	var out := []
	for y in rows.size():
		for x in (rows[y] as String).length():
			if rows[y][x] == "#":
				out.append(Vector2i(x, y))
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_game()
	elif what == NOTIFICATION_APPLICATION_RESUMED and is_node_ready():
		_check_release()
		if Api.token != "": refresh_profile()


# ---------- وضعیت بازی ----------

func set_size(v: int) -> void:
	var old := board.duplicate()
	var on := n
	n = v
	cell = BOARD_PX / n
	board = []
	board.resize(n * n)
	board.fill(0)
	for r in mini(on, n):
		for c in mini(on, n):
			if old.size() == on * on:
				board[r * n + c] = old[r * on + c]


func new_game() -> void:
	n = MIN_N
	cell = BOARD_PX / n
	board = []
	board.resize(n * n)
	board.fill(0)
	score = 0
	game_over = false
	flashes = []
	history = []
	hint = {}
	hand = _new_hand()
	Save.game = {}
	Save.save()


func _snap() -> Dictionary:
	return {"n": n, "board": board.duplicate(), "hand": hand.duplicate(true), "score": score}


func _restore(s: Dictionary) -> void:
	n = int(s.n)
	cell = BOARD_PX / n
	board = (s.board as Array).duplicate()
	hand = (s.hand as Array).duplicate(true)
	score = int(s.score)
	game_over = false
	hint = {}
	drag = -1


func _save_game() -> void:
	if game_over:
		Save.game = {}
	else:
		Save.game = _snap()
	Save.save()


func _load_game() -> bool:
	var g: Dictionary = Save.game
	if g.is_empty() or not g.has("board") or not g.has("hand") or not g.has("n"):
		return false
	if int(g.n) < MIN_N or int(g.n) > MAX_N or (g.board as Array).size() != int(g.n) * int(g.n):
		return false
	_restore(g)
	return true


func _pool() -> Array:
	return shapes.slice(0, clampi(START_SHAPES + score / SCORE_PER_SHAPE, START_SHAPES, shapes.size()))


func _new_hand() -> Array:
	var h := []
	var pool := _pool()
	var cols: Array = SKINS[Save.skin].colors
	for i in 3:
		h.append({"cells": pool[randi() % pool.size()], "color": randi() % cols.size()})
	return h


func _col(i: int) -> Color:
	return Color((SKINS[Save.skin].colors as Array)[i % 5])


# ---------- مکان‌ها ----------

func cell_pos(c: int, r: int) -> Vector2:
	return board_origin + Vector2(c, r) * cell


func slot_rect(i: int) -> Rect2:
	if wide: return Rect2(1230, 335 + i * 145, 385, 130)
	return Rect2(Vector2(60 + i * 200, 895), Vector2(180, 180))


func top_btn(i: int) -> Rect2:
	if wide: return Rect2(42 + i * 145, 22, 132, 54)
	return Rect2(Vector2(15 + i * 140, 10), Vector2(130, 50))


func hint_rect() -> Rect2:
	if wide: return _tool_row(0)
	return Rect2(Vector2(40, 1084), Vector2(310, 56))


func shuffle_rect() -> Rect2:
	if wide: return _tool_row(1)
	return Rect2(Vector2(370, 1084), Vector2(310, 56))


func support_rect() -> Rect2:
	if wide: return Rect2(45, 630, 188, 60)
	return Rect2(Vector2(370,1216),Vector2(310,56))

func _notice(title_text: String, body: String) -> AcceptDialog:
	var dialog := AcceptDialog.new()
	dialog.title = title_text
	dialog.dialog_text = body
	dialog.ok_button_text = "بستن"
	dialog.exclusive = true
	add_child(dialog)
	dialog.visibility_changed.connect(func():
		if not dialog.visible: dialog.queue_free())
	return dialog

func _support() -> void:
	if Api.token.is_empty():
		_notice("پشتیبانی چینو", "برای دیدن گفت‌وگوی خصوصی پشتیبانی، ابتدا وارد حساب بازی شو.").popup_centered()
		return
	if has_node("SupportChat"): return
	var chat := SupportChat.new()
	chat.name = "SupportChat"
	add_child(chat)
	chat.popup_centered_ratio(0.96)

func _check_release() -> void:
	if release_pending or (is_instance_valid(release_dialog) and release_dialog.visible): return
	release_pending = true
	var req := HTTPRequest.new()
	req.timeout = 6.0
	req.body_size_limit = 8192
	add_child(req)
	if req.request(RELEASE_URL + "?t=" + str(int(Time.get_unix_time_from_system())),PackedStringArray(["Cache-Control: no-cache"])) != OK:
		release_pending = false
		req.queue_free()
		return
	var res: Array = await req.request_completed
	release_pending = false
	req.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200: return
	var parsed = JSON.parse_string(res[3].get_string_from_utf8())
	if not (parsed is Dictionary): return
	var code := int(parsed.get("version_code",0))
	if code <= BUILD_CODE: return
	var apk_url := "https://game.donitoo.ir/downloads/cheeno-%d.apk" % code
	var d := preload("res://scripts/release_card.gd").new()
	release_dialog = d
	add_child(d)
	d.present(code, apk_url)

func boom_rect() -> Rect2:
	if wide: return _tool_row(4)
	return Rect2(Vector2(40, 1216), Vector2(310, 56))


func _board_hit(p: Vector2) -> Vector2i:
	var l := (p - board_origin) / cell
	var c := floori(l.x)
	var r := floori(l.y)
	if c < 0 or r < 0 or c >= n or r >= n:
		return Vector2i(-1, -1)
	return Vector2i(c, r)


func _explode() -> void:
	if game_over or busy:
		return
	if Api.token == "":
		msg = "برای انفجار باید وارد حساب شوی"
		return
	if not await _pay(BOOM_COST, "boom"):
		_need_coins(BOOM_COST)
		return
	var cleared := 0
	for rr in n:
		for cc in n:
			var idx := rr * n + cc
			if board[idx] != 0:
				flashes.append({
					"pos": cell_pos(cc, rr) + Vector2(cell / 2, cell / 2),
					"color": _col(board[idx] - 1),
					"fx": Save.fx,
					"t": 0.0,
				})
				board[idx] = 0
				cleared += 1
	history.clear()
	hint = {}
	msg = "انفجار: کل صفحه پاک شد"
	_play("clear")
	_save_game()
	queue_redraw()


func undo_rect() -> Rect2:
	if wide: return _tool_row(2)
	return Rect2(Vector2(40, 1150), Vector2(310, 56))


func rotate_rect() -> Rect2:
	if wide: return _tool_row(3)
	return Rect2(Vector2(370, 1150), Vector2(310, 56))


func shop_rect() -> Rect2:
	if wide: return Rect2(45, 704, 400, 60)
	return Rect2(Vector2(30, 92), Vector2(200, 56))


func records_rect() -> Rect2:
	if wide: return Rect2(249, 630, 196, 60)
	return Rect2(Vector2(490, 92), Vector2(200, 56))


func pack_rect(i: int) -> Rect2:
	return Rect2(Vector2(70, 400 + i * 100), Vector2(580, 88))


func avatar_center() -> Vector2:
	if wide: return Vector2(1422, 144)
	return Vector2(360, 120)


func panel_rect() -> Rect2:
	if panel == "profile":
		return Rect2(20, 155, 680, 1020)
	if panel == "name":
		return Rect2(Vector2(40, 230), Vector2(640, 860))
	return Rect2(Vector2(40, 280), Vector2(640, 720))


func close_rect() -> Rect2:
	if panel == "profile":
		return Rect2(204, 1184, 312, 64)
	if panel == "name":
		return Rect2(Vector2(220, 1106), Vector2(280, 56))
	return Rect2(Vector2(220, 920), Vector2(280, 56))


func cont_rect() -> Rect2:
	return Rect2(Vector2(110, 640), Vector2(500, 70))


func restart_rect() -> Rect2:
	return Rect2(Vector2(110, 730), Vector2(500, 70))


func skin_rect(i: int) -> Rect2:
	return Rect2(Vector2(70, 340 + i * 110), Vector2(580, 96))


# ---------- حلقه ----------

var native_edit: LineEdit = null
var native_for := ""


func _sync_native() -> void:
	var want := panel in ["name", "newcode"]
	if not want:
		if native_edit:
			native_edit.get_parent().queue_free()
			native_edit = null
			native_for = ""
		return
	if native_edit == null or native_for != panel:
		if native_edit:
			native_edit.get_parent().queue_free()
		var cl := CanvasLayer.new()
		cl.layer = 20
		native_edit = LineEdit.new()
		native_edit.max_length = 12
		native_edit.placeholder_text = "برای تایپ با کیبورد گوشی اینجا بزن"
		native_edit.position = Vector2(110, 340 if panel == "newcode" else 346)
		native_edit.size = Vector2(500, 44)
		native_edit.text_changed.connect(func(t: String): name_text = t)
		cl.add_child(native_edit)
		add_child(cl)
		native_for = panel
	elif native_edit.text != name_text and not native_edit.has_focus():
		native_edit.text = name_text


# Fixed design coordinates for the landscape board. Rendering and pointer input
# use inverse transforms; the original portrait layout stays unchanged.
const WIDE_SIZE := Vector2(1680, 840)
var wide := false
var wide_scale := 1.0
var wide_offset := Vector2.ZERO
var requested_orientation := -1

func _home_only() -> bool:
	if time < 1.5 or panel != "" or game_over or photo_zoom:
		return false
	for child in get_children():
		if child is CanvasLayer or (child is Window and child.visible):
			return false
	return true

func _sync_layout() -> void:
	var home := _home_only()
	var mode := DisplayServer.SCREEN_SENSOR if home else DisplayServer.SCREEN_PORTRAIT
	if OS.get_name() == "Android" and mode != requested_orientation:
		DisplayServer.screen_set_orientation(mode)
		requested_orientation = mode
	var vp := get_viewport_rect().size
	var next := home and get_window().size.x > get_window().size.y
	if next != wide:
		drag = -1
		pressed_pos = Vector2(-1,-1)
		flashes.clear()
	wide = next
	board_origin = Vector2(540, 145) if wide else Vector2(60, 260)
	if wide:
		wide_scale = minf(vp.x / WIDE_SIZE.x, vp.y / WIDE_SIZE.y)
		wide_offset = (vp - WIDE_SIZE * wide_scale) * 0.5
	top_off = 0.0 if wide else clampf((vp.y - 1280.0) * 0.5, 0.0, 90.0)

func _tool_row(i: int) -> Rect2:
	return Rect2(45, 190 + i * 82, 400, 65)

func _process(delta: float) -> void:
	_sync_layout()
	_sync_native()
	time += delta
	for fl in flashes:
		fl["t"] += delta
	flashes = flashes.filter(func(fl): return fl["t"] < 0.5)
	queue_redraw()


func _unhandled_input(ev: InputEvent) -> void:
	if time < 1.5:
		return
	# وقتی چت باز است، هیچ لمس یا کلیدی نباید به صفحه‌ی بازی برسد (مثلاً دکمه‌ی خروج)
	if get_node_or_null("ChatLayer") != null:
		return
	if photo_zoom:
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			photo_zoom = false
			zoom_tex = null
			queue_redraw()
		return
	var event := ev.duplicate()
	if event is InputEventMouse:
		event.position = (event.position - wide_offset) / wide_scale if wide else event.position - Vector2(0, top_off)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_pos = event.position
			_press(event.position)
		else:
			pressed_pos = Vector2(-1, -1)
			_release(event.position)
	elif event is InputEventMouseMotion:
		if drag >= 0:
			drag_pos = event.position
		elif panel == "sound" and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			_slider(event.position)


func _slider_rect() -> Rect2:
	return Rect2(Vector2(100, 560), Vector2(520, 40))


func _slider(p: Vector2) -> void:
	var r := _slider_rect()
	if p.y > r.position.y - 30 and p.y < r.end.y + 30:
		Save.volume = clampf((p.x - r.position.x) / r.size.x, 0.0, 1.0)
		_apply_audio()


func _press(p: Vector2) -> void:
	if busy:
		return
	if panel != "":
		_press_panel(p)
		return
	if game_over:
		if cont_rect().has_point(p):
			_continue()
		elif restart_rect().has_point(p):
			new_game()
			_play("click")
		return
	for i in 5:
		if top_btn(i).has_point(p):
			_play("click")
			_top_action(i)
			return
	if p.distance_to(avatar_center()) < 50:
		panel = "profile"
		_play("click")
		return
	if shop_rect().has_point(p):
		panel = "shop"
		_play("click")
		return
	if records_rect().has_point(p):
		panel = "records"
		_play("click")
		_load_records()
		return
	if hint_rect().has_point(p):
		_use_hint()
		return
	if undo_rect().has_point(p):
		_undo()
		return
	if rotate_rect().has_point(p):
		rot_mode = not rot_mode
		msg = "کارتی را که می‌خواهی بچرخانی لمس کن (%d سکه)" % ROTATE_COST if rot_mode else ""
		_play("click")
		return
	if shuffle_rect().has_point(p):
		_shuffle()
		return
	if support_rect().has_point(p):
		_support()
		return
	if boom_rect().has_point(p):
		_explode()
		return
	msg = ""
	hint = {}
	for i in hand.size():
		if hand[i] != null and slot_rect(i).has_point(p):
			if rot_mode:
				rot_mode = false
				_rotate(i)
				return
			drag = i
			drag_pos = p
			_play("pick")
			return


func _release(p: Vector2) -> void:
	if drag < 0:
		return
	var i := drag
	drag = -1
	var piece: Dictionary = hand[i]
	var c := _target_cell(i, p)
	if _can_place(piece.cells, c):
		_place(i, c)


func _top_action(i: int) -> void:
	match i:
		0:
			_save_game()
			msg = "بازی ذخیره شد"
		1:
			if reset_armed > time:
				new_game()
				msg = "بازی تازه شروع شد"
				reset_armed = 0.0
			else:
				reset_armed = time + 3.0
				msg = "برای شروع از اول، دوباره «ریست» را لمس کن"
		2:
			panel = "skins"
		3:
			panel = "sound"
		4:
			_save_game()
			get_tree().quit()


func _press_panel(p: Vector2) -> void:
	_play("click")
	if panel == "login" and panel_rect().has_point(p) and not close_rect().has_point(p):
		_login_pad(p)
		if Rect2(Vector2(110, 500), Vector2(500, 64)).has_point(p):
			_login_step()
		return
	# لمس بیرون پنل یا غیر از دکمهٔ بستن، پنل را نمی‌بندد
	if close_rect().has_point(p):
		if panel in ["invite", "referral"]:
			panel = "profile"
			queue_redraw()
			return
		panel = ""
		_close_login_edit()
		Save.save()
		return
	if not panel_rect().has_point(p):
		return
	match panel:
		"skins":
			for t in 3:
				if Rect2(Vector2(70 + t * 195, 292), Vector2(190, 40)).has_point(p):
					store_tab = t
					return
			for i in 5:
				if skin_rect(i).has_point(p):
					_pick_item(store_tab, i)
		"sound":
			if Rect2(Vector2(100, 440), Vector2(520, 70)).has_point(p):
				Save.muted = not Save.muted
				_apply_audio()
			else:
				_slider(p)
		"shop":
			for i in PACKS.size():
				if pack_rect(i).has_point(p):
					_buy_pack(PACKS[i].id)
		"records":
			for i in mini(records.size(), 8):
				var cr := Rect2(Vector2(70, 380 + i * 92), Vector2(580, 80))
				var rt: Texture2D = rec_tex.get(str(records[i].get("photo", "")))
				if rt and (p - (cr.position + Vector2(44, 40))).length() < 34:
					zoom_tex = rt
					photo_zoom = true
					queue_redraw()
					return
		"invite":
			if INVITE_COPY.has_point(p):
				DisplayServer.clipboard_set(INVITE_LINK)
				invite_copied = true
				queue_redraw()
		"profile":
			if INVITE_BUTTON.has_point(p):
				invite_copied = false
				panel = "invite"
				queue_redraw()
				return
			if photo_tex and Api.token != "" and (p - Vector2(360, 440)).length() < 56:
				photo_zoom = true
				return
			for i in AVATARS.size():
				if Rect2(Vector2(70 + i * 95, 500), Vector2(80, 80)).has_point(p):
					Save.avatar = i
					if Api.token != "":
						Api.set_profile(i)
			if Api.token != "" and _profile_row(4).has_point(p):
				_pick_photo()
			if Api.token != "" and _profile_row(1).has_point(p):
				panel = "name"
				name_text = ""
				name_msg = ""
			if Api.token != "" and _profile_row(2).has_point(p):
				panel = "redeem"
				login_text = ""
				login_msg = ""
			if Api.token != "" and _profile_row(3).has_point(p):
				_open_referral()
			if Api.token != "" and is_admin and _profile_row(6).has_point(p):
				panel = "codes"
				_load_codes()
			if Api.token != "" and _profile_row(5).has_point(p):
				_open_chat()
			if _profile_row(0).has_point(p):
				if Api.token == "":
					_open_login()
				else:
					Api.logout()
					account_name = ""
					account_balance = -1
		"referral":
			if Rect2(68, 440, 584, 140).has_point(p):
				if ref_code == "":
					_open_referral()
				else:
					DisplayServer.clipboard_set(ref_code)
					ref_message = "کد کپی شد"
		"login":
			_login_pad(p)
			if Rect2(Vector2(110, 500), Vector2(500, 64)).has_point(p):
				_login_step()
		"name":
			_name_pad(p)
			if Rect2(Vector2(110, 910), Vector2(500, 56)).has_point(p):
				_name_save()
		"redeem":
			_login_pad(p)
			if Rect2(Vector2(110, 500), Vector2(500, 64)).has_point(p):
				_redeem()
		"codes":
			if Rect2(Vector2(110, 780), Vector2(500, 56)).has_point(p):
				_open_grant()
			elif Rect2(Vector2(110, 710), Vector2(500, 56)).has_point(p):
				_open_scores()
			elif Rect2(Vector2(110, 850), Vector2(500, 56)).has_point(p):
				panel = "newcode"
				name_text = ""
				name_msg = ""
		"newcode":
			_name_pad(p)
			if Rect2(Vector2(110, 910), Vector2(500, 56)).has_point(p):
				_create_code()


func _redeem() -> void:
	if login_busy or login_text.length() < 4:
		return
	login_busy = true
	login_msg = "در حال بررسی…"
	var r: Dictionary = await Api.redeem_code(login_text)
	if r.ok:
		account_balance = int(r.data.get("balance", account_balance))
		login_msg = "%d سکه گرفتی!" % int(r.data.get("added", 0))
		login_text = ""
		refresh_profile()
	else:
		login_msg = str(r.data.get("message", "ثبت نشد"))
	login_busy = false


func _open_grant() -> void:
	if get_node_or_null("GrantLayer") != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "GrantLayer"
	layer.layer = 60
	var bg := ColorRect.new()
	bg.color = Color("#140d2b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(60, 200)
	box.custom_minimum_size = Vector2(600, 0)
	box.add_theme_constant_override("separation", 18)
	layer.add_child(box)
	var t := Label.new()
	t.text = "اهدای سکه (ثبت روی سرور)"
	t.add_theme_font_size_override("font_size", 34)
	box.add_child(t)
	var f1 := LineEdit.new()
	f1.placeholder_text = "نام یا شناسه کاربر"
	var f2 := LineEdit.new()
	f2.placeholder_text = "مقدار سکه"
	var f3 := LineEdit.new()
	f3.placeholder_text = "توضیح (اختیاری)"
	for e in [f1, f2, f3]:
		e.custom_minimum_size = Vector2(600, 80)
		e.add_theme_font_size_override("font_size", 30)
		box.add_child(e)
	var msg := Label.new()
	msg.add_theme_font_size_override("font_size", 26)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(msg)
	var ok := Button.new()
	ok.text = "ثبت و اهدا"
	ok.custom_minimum_size = Vector2(600, 80)
	ok.pressed.connect(func():
		ok.disabled = true
		msg.text = "..."
		var r: Dictionary = await Api.admin_grant(f1.text.strip_edges(), int(f2.text), f3.text)
		ok.disabled = false
		if r.ok:
			msg.text = "انجام شد: %s  %d سکه  (موجودی: %d)" % [str(r.data.get("user", "")), int(r.data.get("amount", 0)), int(r.data.get("balance", 0))]
		else:
			msg.text = str(r.data.get("message", "انجام نشد"))
	)
	box.add_child(ok)
	var cl := Button.new()
	cl.text = "بستن"
	cl.custom_minimum_size = Vector2(600, 80)
	cl.pressed.connect(func(): layer.queue_free())
	box.add_child(cl)
	add_child(layer)


func _open_scores() -> void:
	if get_node_or_null("ScoresLayer") != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "ScoresLayer"
	layer.layer = 60
	var bg := ColorRect.new()
	bg.color = Color("#140d2b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var root := VBoxContainer.new()
	root.position = Vector2(30, 60)
	root.custom_minimum_size = Vector2(660, 0)
	root.add_theme_constant_override("separation", 12)
	layer.add_child(root)
	var t := Label.new()
	t.text = "مدیریت رکوردها"
	t.add_theme_font_size_override("font_size", 38)
	root.add_child(t)
	var msg := Label.new()
	msg.add_theme_font_size_override("font_size", 24)
	root.add_child(msg)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(660, 900)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(sc)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(640, 0)
	list.add_theme_constant_override("separation", 10)
	sc.add_child(list)
	var cl := Button.new()
	cl.text = "بستن"
	cl.custom_minimum_size = Vector2(660, 80)
	cl.add_theme_font_size_override("font_size", 30)
	cl.pressed.connect(func(): layer.queue_free())
	root.add_child(cl)
	add_child(layer)
	msg.text = "..."
	var r: Dictionary = await Api.admin_scores()
	if not r.ok:
		msg.text = str(r.data.get("message", "خطا"))
		return
	msg.text = "نام، رکورد و دکمه‌ی ذخیره (۰ = حذف رکورد)"
	var n := 0
	for it in r.data.get("items", []):
		n += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var nl := Label.new()
		nl.text = "%d. %s" % [n, str(it.get("name", ""))]
		nl.custom_minimum_size = Vector2(300, 0)
		nl.clip_text = true
		nl.add_theme_font_size_override("font_size", 26)
		row.add_child(nl)
		var le := LineEdit.new()
		le.text = str(int(it.get("score", 0)))
		le.custom_minimum_size = Vector2(170, 64)
		le.add_theme_font_size_override("font_size", 26)
		row.add_child(le)
		var sv := Button.new()
		sv.text = "ذخیره"
		sv.custom_minimum_size = Vector2(120, 64)
		var uid := int(it.get("id", 0))
		sv.pressed.connect(func():
			sv.disabled = true
			var rr: Dictionary = await Api.admin_set_score(uid, maxi(0, int(le.text)))
			sv.disabled = false
			msg.text = "ذخیره شد ✓" if rr.ok else str(rr.data.get("message", "انجام نشد"))
		)
		row.add_child(sv)
		var dl := Button.new()
		dl.text = "حذف"
		dl.custom_minimum_size = Vector2(90, 64)
		dl.pressed.connect(func():
			var rr: Dictionary = await Api.admin_set_score(uid, 0)
			if rr.ok:
				row.queue_free()
				msg.text = "رکورد حذف شد"
		)
		row.add_child(dl)
		list.add_child(row)


func _load_codes() -> void:
	var r: Dictionary = await Api.codes_list()
	if r.ok:
		codes_list = r.data.get("codes", [])


func _create_code() -> void:
	if name_busy:
		return
	var txt := name_text.strip_edges()
	if txt.length() < 2:
		name_msg = "نام مستعار حداقل ۲ حرف"
		return
	name_busy = true
	var r: Dictionary = await Api.codes_create(txt)
	if r.ok:
		name_msg = "کد ساخته شد: " + str(r.data.get("code", ""))
		name_text = ""
		_load_codes()
	else:
		name_msg = str(r.data.get("message", "ساخته نشد"))
	name_busy = false


var login_sent := false
var login_msg := ""
var login_busy := false
var login_text := ""
var login_phone := ""


func _open_login() -> void:
	panel = "login"
	login_sent = false
	login_msg = ""
	login_text = ""


func _close_login_edit() -> void:
	pass


func _login_pad(p: Vector2) -> void:
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "حذف", "0", "پاک"]
	for i in keys.size():
		if _pad_rect(i).has_point(p):
			var k: String = keys[i]
			if k == "حذف":
				login_text = login_text.substr(0, login_text.length() - 1)
			elif k == "پاک":
				login_text = ""
			elif login_text.length() < 11:
				login_text += k


var is_admin := false
var codes_list: Array = []
var name_text := ""
var name_msg := ""
var name_busy := false
const NAME_KEYS := ["ا","ب","پ","ت","ث","ج","چ","ح","خ","د","ذ","ر","ز","ژ","س","ش","ص","ض","ط","ظ","ع","غ","ف","ق","ک","گ","ل","م","ن","و","ه","ی","0","1","2","3","4","5","6","7","8","9","_","فاصله","حذف"]


func _name_key_rect(i: int) -> Rect2:
	return Rect2(45 + (i % 6) * 106, 500 + (i / 6) * 50, 100, 44)


func _name_pad(p: Vector2) -> void:
	for i in NAME_KEYS.size():
		if _name_key_rect(i).has_point(p):
			var k: String = NAME_KEYS[i]
			if k == "حذف":
				name_text = name_text.substr(0, name_text.length() - 1)
			elif k == "فاصله":
				if name_text.length() < 12 and not name_text.ends_with(" ") and name_text != "":
					name_text += " "
			elif name_text.length() < 12:
				name_text += k
			return


func _name_save() -> void:
	if name_busy:
		return
	var txt := name_text.strip_edges()
	if txt.length() < 2:
		name_msg = "نام باید حداقل ۲ حرف باشد"
		return
	name_busy = true
	name_msg = "در حال ذخیره…"
	var r: Dictionary = await Api.set_profile(Save.avatar, txt)
	if r.ok:
		account_name = txt
		name_msg = ""
		panel = "profile"
	elif r.code == 409:
		name_msg = "این نام قبلاً گرفته شده، نام دیگری انتخاب کن"
	else:
		name_msg = str(r.data.get("message", "ذخیره نشد؛ دوباره تلاش کن"))
	name_busy = false


func _pad_rect(i: int) -> Rect2:
	return Rect2(110 + (i % 3) * 170, 630 + (i / 3) * 66, 160, 56)


func _login_step() -> void:
	if login_busy:
		return
	login_busy = true
	var txt := login_text.strip_edges()
	if not login_sent:
		login_msg = "در حال ارسال…"
		var r: Dictionary = await Api.otp_send(txt)
		if r.ok:
			login_sent = true
			login_phone = txt
			login_text = ""
			login_msg = "کد ارسال شد"
		else:
			login_msg = str(r.data.get("message", "خطا در ارسال؛ اینترنت یا شماره را بررسی کن"))
	else:
		login_msg = "در حال بررسی…"
		var r2: Dictionary = await Api.otp_verify(login_phone, txt)
		if r2.ok:
			_reset_guest_progress()
			await refresh_profile()
			Api.set_profile(Save.avatar)
			panel = "profile"
		else:
			login_msg = str(r2.data.get("message", "خطا؛ دوباره تلاش کن"))
	login_busy = false


func _pick_skin(i: int) -> void:
	if Save.owned.has(i):
		Save.skin = i
		Save.save()
		return
	var cost: int = SKINS[i].cost
	if await _pay(cost, "skin_%d" % i):
		Save.owned.append(i)
		Save.skin = i
		Save.save()
		msg = "پوسته خریداری شد"
	else:
		_need_coins(cost)


func _pick_item(tab: int, i: int) -> void:
	if tab == 0:
		_pick_skin(i)
		if Api.token != "" and Save.owned.has(i):
			Api.equip("skin", i)
		return
	var kind := "fx" if tab == 1 else "frame"
	var own: Array = Save.owned_fx if tab == 1 else Save.owned_frames
	var cost: int = (FX if tab == 1 else FRAMES)[i].cost
	if not own.has(i):
		if not await _pay(cost, "%s_%d" % [kind, i]):
			_need_coins(cost)
			return
		own.append(i)
		msg = "خریداری شد"
	if tab == 1:
		Save.fx = i
	else:
		Save.frame = i
	Save.save()
	if Api.token != "":
		Api.equip(kind, i)


# پرداخت: با حساب وارد‌شده از سرور، وگرنه از سکه‌ی محلی
func _pay(amount: int, reason: String) -> bool:
	if Api.token != "":
		busy = true
		var r: Dictionary = await Api.spend(amount, reason)
		busy = false
		if not r.ok:
			return false
		account_balance = int(r.data.get("balance", account_balance))
		_apply_free(r.data)
		return true
	return Save.spend_coins(amount)


func _need_coins(amount: int) -> void:
	msg = "سکه کافی نیست (%d سکه لازم است). می‌توانی سکه بخری." % amount
	panel = "shop"


func _undo() -> void:
	if game_over or history.is_empty():
		msg = "حرکتی برای برگشت نیست"
		return
	if not await _pay_or_free("undo", UNDO_COST, "undo"):
		_need_coins(UNDO_COST)
		return
	_restore(history.pop_back())
	msg = "یک حرکت برگشت"
	_save_game()


func _rotate(i: int) -> void:
	if game_over or hand[i] == null:
		return
	var old_cells: Array = hand[i].cells
	var my := 0
	for v in old_cells:
		my = maxi(my, v.y)
	var out := []
	for v in old_cells:
		out.append(Vector2i(my - v.y, v.x))
	# چرخش فوری؛ پرداخت در پس‌زمینه و در صورت رد شدن برگردانده می‌شود
	var piece = hand[i]
	piece.cells = out
	hint = {}
	_play("pick")
	var ok: bool = await _pay_or_free("rotate", ROTATE_COST, "rotate")
	if not ok:
		piece.cells = old_cells
		_need_coins(ROTATE_COST)
		return
	if not _any_move_left():
		game_over = true
	_save_game()


func _buy_pack(id: String) -> void:
	if Api.token == "":
		msg = "برای خرید اول ثبت‌نام/ورود کن (شماره موبایل)"
		panel = "login"
		return
	busy = true
	var r: Dictionary = await Api.create_order(id)
	busy = false
	if r.ok and str(r.data.get("payment_url", "")) != "":
		OS.shell_open(str(r.data.payment_url))
		msg = "بعد از پرداخت به بازی برگرد؛ سکه‌ها خودکار اضافه می‌شوند"
		panel = ""
	else:
		msg = str(r.data.get("message", "خطا در ساخت سفارش"))


func _load_records() -> void:
	records_state = "loading"
	var r: Dictionary = await Api.leaderboard()
	if r.ok and r.data.get("items") is Array:
		records = r.data.items
		records_state = "ok"
		for it in records:
			var u := str(it.get("photo", ""))
			if u != "":
				var t: Texture2D = await PhotoC.get_tex(self, u)
				if t:
					rec_tex[u] = t
					queue_redraw()
	else:
		records_state = "error"


func _coins() -> int:
	return Save.get_coins() if Api.token == "" else account_balance


# ---------- منطق ----------

func _place(i: int, c: Vector2i) -> void:
	hint = {}
	history.append(_snap())
	if history.size() > UNDO_MOVES:
		history.pop_front()
	var piece: Dictionary = hand[i]
	for v in piece.cells:
		board[(c.y + v.y) * n + (c.x + v.x)] = piece.color + 1
	hand[i] = null
	_play("place")
	_clear_lines()

	var want := clampi(MIN_N + score / SCORE_PER_GROW, MIN_N, MAX_N)
	if want > n:
		set_size(want)
		msg = "تخته بزرگ‌تر شد: %d×%d" % [n, n]
	if hand.all(func(x): return x == null):
		hand = _new_hand()
	if not _any_move_left():
		game_over = true
		Save.set_best(score)
		if Api.token != "":
			Api.submit_score(score)
		_play("over")
		Save.game = {}
		Save.save()
	else:
		_save_game()


func _continue() -> void:
	if history.is_empty():
		msg = "حرکتی برای برگشت نیست"
		return
	if not await _pay(CONTINUE_COST, "continue"):
		_need_coins(CONTINUE_COST)
		return
	_restore(history[0])
	history = []
	msg = "سه حرکت برگشتی؛ ادامه بده"
	_save_game()


func _shuffle() -> void:
	if game_over:
		return
	if not await _pay_or_free("shuffle", SHUFFLE_COST, "shuffle"):
		_need_coins(SHUFFLE_COST)
		return
	hand = _new_hand()
	hint = {}
	_play("pick")
	if not _any_move_left():
		game_over = true
	_save_game()


func _ghost_tl(i: int, p: Vector2) -> Vector2:
	var sz := _piece_size(hand[i].cells)
	return p - Vector2(sz) * cell * 0.5 - Vector2(0, 45 if wide else LIFT)


func _target_cell(i: int, p: Vector2) -> Vector2i:
	var local := (_ghost_tl(i, p) - board_origin) / cell
	return Vector2i(roundi(local.x), roundi(local.y))


func _piece_size(cells: Array) -> Vector2i:
	var mx := 0
	var my := 0
	for v in cells:
		mx = maxi(mx, v.x)
		my = maxi(my, v.y)
	return Vector2i(mx + 1, my + 1)


func _can_place(cells: Array, c: Vector2i) -> bool:
	for v in cells:
		var x: int = c.x + v.x
		var y: int = c.y + v.y
		if x < 0 or y < 0 or x >= n or y >= n:
			return false
		if board[y * n + x] != 0:
			return false
	return true


func _any_move_left() -> bool:
	for piece in hand:
		if piece == null:
			continue
		for r in n:
			for c in n:
				if _can_place(piece.cells, Vector2i(c, r)):
					return true
	return false


func _clear_lines() -> void:
	var clear := {}
	var lines := 0
	for r in n:
		if range(n).all(func(c): return board[r * n + c] != 0):
			lines += 1
			for c in n:
				clear[r * n + c] = true
	for c in n:
		if range(n).all(func(r): return board[r * n + c] != 0):
			lines += 1
			for r in n:
				clear[r * n + c] = true
	for idx in clear:
		flashes.append({
			"pos": cell_pos(idx % n, idx / n) + Vector2(cell / 2, cell / 2),
			"color": _col(board[idx] - 1),
			"fx": Save.fx,
			"t": 0.0,
		})
		board[idx] = 0
	if lines > 0:
		score += lines
		_play("clear")
		# سکه خیلی آهسته؛ فقط برای حساب محلی (حساب سرور فقط با خرید شارژ می‌شود)
		if Api.token != "":
			_send_lines(lines)
		Save.line_acc += lines
		while Save.line_acc >= LINES_PER_COIN:
			Save.line_acc -= LINES_PER_COIN
			if Api.token == "":
				Save.coins += 1
		Save.save()


func _send_lines(k: int) -> void:
	var r: Dictionary = await Api.submit_lines(k)
	if r.ok:
		account_balance = int(r.data.get("balance", account_balance))


func _find_hint() -> Dictionary:
	# راهنمای هوشمند: هر جایگذاری را شبیه‌سازی می‌کند؛ بیشترین ردیف/ستون پاک‌شده،
	# بعد کمترین حفره و بیشترین پر شدن ردیف‌ها را ترجیح می‌دهد.
	var best := {}
	var best_score := -1000000.0
	for i in hand.size():
		if hand[i] == null:
			continue
		for r in n:
			for c in n:
				if not _can_place(hand[i].cells, Vector2i(c, r)):
					continue
				var sim: Array = board.duplicate()
				for v in hand[i].cells:
					sim[(r + v.y) * n + c + v.x] = 1
				var rows_full: Array = []
				var cols_full: Array = []
				for k in n:
					var rf := true
					var cf := true
					for m in n:
						if sim[k * n + m] == 0:
							rf = false
						if sim[m * n + k] == 0:
							cf = false
					if rf:
						rows_full.append(k)
					if cf:
						cols_full.append(k)
				for k in rows_full:
					for m in n:
						sim[k * n + m] = 0
				for k in cols_full:
					for m in n:
						sim[m * n + k] = 0
				var holes := 0
				var fill := 0.0
				for y in n:
					for x in n:
						if sim[y * n + x] != 0:
							fill += 1
							continue
						var free_nb := 0
						for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
							var nx: int = x + d.x
							var ny: int = y + d.y
							if nx >= 0 and ny >= 0 and nx < n and ny < n and sim[ny * n + nx] == 0:
								free_nb += 1
						if free_nb == 0:
							holes += 1
				# بافت: تعداد مرز بین خانه‌ی پر و خالی (کمتر = تمیزتر)
				var edges := 0
				for y in n:
					for x in n:
						if x + 1 < n and (sim[y * n + x] != 0) != (sim[y * n + x + 1] != 0):
							edges += 1
						if y + 1 < n and (sim[y * n + x] != 0) != (sim[(y + 1) * n + x] != 0):
							edges += 1
				# قطعه‌های دیگر دست بعد از این حرکت هنوز جا دارند؟
				var fits := 0
				var saved_board: Array = board
				board = sim
				for j in hand.size():
					if j == i or hand[j] == null:
						continue
					var ok := false
					for yy in n:
						for xx in n:
							if not ok and _can_place(hand[j].cells, Vector2i(xx, yy)):
								ok = true
					if ok:
						fits += 1
				var rest: Array = []
				for j in hand.size():
					if j != i and hand[j] != null:
						rest.append(hand[j].cells)
				var can_finish := _can_finish(rest, 0)
				board = saved_board
				var others := 0
				for j in hand.size():
					if j != i and hand[j] != null:
						others += 1
				var sc: float = (rows_full.size() + cols_full.size()) * 100.0 - holes * 30.0 + hand[i].cells.size() * 0.5
				sc -= edges * 1.5
				if not can_finish:
					sc -= 5000.0
				sc -= (others - fits) * 80.0
				sc += (rows_full.size() + cols_full.size() - 1) * 40.0 if rows_full.size() + cols_full.size() > 1 else 0.0
				if sc > best_score:
					best_score = sc
					best = {"slot": i, "cell": Vector2i(c, r)}
	if best.is_empty() or best_score < -2500.0:
		return {"fail": true}
	return best


func _clear_full(b: Array) -> Array:
	var out: Array = b.duplicate()
	for k in n:
		var rf := true
		var cf := true
		for q in n:
			if b[k * n + q] == 0:
				rf = false
			if b[q * n + k] == 0:
				cf = false
		if rf:
			for q in n:
				out[k * n + q] = 0
		if cf:
			for q in n:
				out[q * n + k] = 0
	return out


# آیا می‌شود همه‌ی قطعه‌های باقی‌مانده را (به هر ترتیب) روی تخته‌ی فعلی گذاشت؟
func _can_finish(rest: Array, depth: int) -> bool:
	if rest.is_empty():
		return true
	if depth > 3:
		return true
	var base: Array = board
	for k in rest.size():
		var cells: Array = rest[k]
		var others: Array = rest.duplicate()
		others.remove_at(k)
		for y in n:
			for x in n:
				if not _can_place(cells, Vector2i(x, y)):
					continue
				var nb: Array = base.duplicate()
				for v in cells:
					nb[(y + v.y) * n + x + v.x] = 1
				board = _clear_full(nb)
				var ok := _can_finish(others, depth + 1)
				board = base
				if ok:
					return true
	return false


func _use_hint() -> void:
	if game_over or not hint.is_empty():
		return
	var found := _find_hint()
	if found.has("fail"):
		hint_fails += 1
		if hint_fails <= 2:
			msg = "جایی برای همه‌ی کارت‌ها نیست؛ «تعویض کارت‌ها» را بزن"
		elif hint_fails <= 3:
			msg = "با تعویض هم جا نشد؛ «برگشت حرکت» را بزن"
		else:
			msg = "راه دیگری نیست؛ «انفجار» را بزن"
		return
	hint_fails = 0
	if not await _pay_or_free("hint", HINT_COST, "hint"):
		_need_coins(HINT_COST)
		return
	hint = found
	msg = "قطعه‌ی روشن‌شده را روی خانه‌ی روشن بگذار"


func refresh_profile() -> void:
	var r: Dictionary = await Api.balance()
	if r.ok:
		account_balance = int(r.data.get("balance", 0))
		account_name = str(r.data.get("name", ""))
		is_admin = bool(r.data.get("is_admin", false))
		account_best = int(r.data.get("best", 0))
		for s in r.data.get("skins", []):
			if not Save.owned.has(int(s)):
				Save.owned.append(int(s))
		for s in r.data.get("fx", []):
			if not Save.owned_fx.has(int(s)):
				Save.owned_fx.append(int(s))
		for s in r.data.get("frames", []):
			if not Save.owned_frames.has(int(s)):
				Save.owned_frames.append(int(s))
		Save.skin = int(r.data.get("sel_skin", Save.skin))
		Save.fx = int(r.data.get("sel_fx", Save.fx))
		Save.frame = int(r.data.get("sel_frame", Save.frame))
		Save.save()
	elif r.code == 403:
		Api.logout()
		account_balance = -1
		is_admin = false
		msg = "حساب شما مسدود شده است"


# با ورود، پیشرفت مهمان پاک می‌شود و حساب از صفر شروع می‌کند
func _reset_guest_progress() -> void:
	Save.coins = 0
	Save.best_score = 0
	Save.line_acc = 0
	Save.owned = [0]
	Save.skin = 0
	Save.fx = 0
	Save.frame = 0
	Save.owned_fx = [0]
	Save.owned_frames = [0]
	Save.free = {"hint": 0, "shuffle": 0, "undo": 0, "rotate": 0}
	Save.save()


func _handle_launch_uri() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("cheeno://auth"):
			var code := arg.get_slice("code=", 1).get_slice("&", 0).uri_decode()
			var r: Dictionary = await Api.login(code)
			if r.ok:
				_reset_guest_progress()
				await refresh_profile()
			return
		if arg.begins_with("cheeno://paid"):
			await refresh_profile()
			return


# ---------- صدا (ساخته‌شده با کد) ----------

func _wave(notes: Array, dur: float, vol: float, sweep := 0.0) -> AudioStreamWAV:
	var rate := 22050
	var per := int(rate * dur)
	var bytes := PackedByteArray()
	bytes.resize(per * notes.size() * 2)
	var k := 0
	for f in notes:
		var ph := 0.0
		for i in per:
			var t := float(i) / per
			ph += TAU * (f * (1.0 + sweep * t)) / rate
			var env := pow(1.0 - t, 1.6) * minf(1.0, t * 40.0)
			var v := (sin(ph) * 0.8 + sin(ph * 2.0) * 0.2) * env * vol
			bytes.encode_s16(k * 2, int(clampf(v, -1.0, 1.0) * 32000))
			k += 1
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = bytes
	return w


func _make_sounds() -> void:
	var defs := {
		"place": _wave([330.0], 0.12, 0.7, -0.4),
		"pick": _wave([660.0], 0.05, 0.4),
		"click": _wave([880.0], 0.04, 0.35),
		"clear": _wave([523.0, 659.0, 784.0, 1047.0], 0.09, 0.6),
		"over": _wave([392.0, 330.0, 262.0], 0.22, 0.6),
		"msg_in": _wave([784.0, 1175.0], 0.1, 0.6),
		"msg_out": _wave([1047.0], 0.07, 0.4, 0.3),
		"ring": _wave([880.0, 660.0, 880.0, 660.0], 0.16, 0.7),
		"back": _wave([425.0], 0.9, 0.45),
	}
	for k in defs:
		var p := AudioStreamPlayer.new()
		p.stream = defs[k]
		add_child(p)
		snd[k] = p


var unread_count := 0
var unread_last := -1
var unread_busy := false
var ring_seen := -1
var ring_kind := ""


func ring_start(kind: String) -> void:
	if ring_kind == kind:
		return
	ring_kind = kind
	while ring_kind == kind and is_inside_tree():
		_play(kind)
		await get_tree().create_timer(2.0 if kind == "ring" else 3.5).timeout


func ring_stop() -> void:
	ring_kind = ""



func _poll_unread() -> void:
	if Api.token == "" or unread_busy:
		return
	unread_busy = true
	var poll_token := Api.token
	var poll_balance := account_balance
	var r: Dictionary = await Api.chat_unread()
	if r.ok and Api.token == poll_token and account_balance == poll_balance and not busy and r.data.has("balance"):
		account_balance = int(r.data.balance)
		queue_redraw()
	unread_busy = false
	if get_node_or_null("ChatLayer") == null:
		var ic: Dictionary = await Api.soc_call("incoming")
		var cl = ic.data.get("call", null) if ic.ok else null
		if cl is Dictionary and int(cl.get("id", 0)) != ring_seen:
			ring_seen = int(cl.get("id", 0))
			_play("ring")
			_open_chat()
	if not r.ok:
		return
	var c := int(r.data.get("count", 0))
	var l := int(r.data.get("last_id", 0))
	var bn = r.data.get("by_name", {})
	Api.unread_by_name = bn if bn is Dictionary else {}
	if unread_last >= 0 and l > unread_last:
		_play("msg_in")
	unread_last = l
	if c != unread_count:
		unread_count = c
		queue_redraw()


func _play(name: String) -> void:
	if snd.has(name) and not Save.muted:
		snd[name].play()


func _apply_audio() -> void:
	AudioServer.set_bus_mute(0, Save.muted)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Save.volume, 0.0001)))


# ---------- نقاشی ----------

func _with_alpha(col: Color, a: float) -> Color:
	var c := col
	c.a *= a
	return c


func _draw_block(pos: Vector2, size: float, col: Color, alpha := 1.0) -> void:
	var s := size * 0.9
	var p := pos + Vector2((size - s) / 2, (size - s) / 2)
	draw_rect(Rect2(p + Vector2(0, 4), Vector2(s, s)), _with_alpha(Color.BLACK, 0.35 * alpha))
	draw_rect(Rect2(p, Vector2(s, s)), _with_alpha(col, alpha))
	draw_rect(Rect2(p, Vector2(s, s * 0.2)), _with_alpha(Color.WHITE, 0.28 * alpha))
	draw_rect(Rect2(p + Vector2(0, s * 0.8), Vector2(s, s * 0.2)), _with_alpha(Color.BLACK, 0.2 * alpha))


func _draw_background(vp: Vector2) -> void:
	var top := Color("#1b0f3a")
	var bot := Color("#070311")
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(vp.x, 0), vp, Vector2(0, vp.y)]),
		PackedColorArray([top, top, bot, bot]))
	draw_circle(Vector2(vp.x * 0.2, 180), 220, Color(1, 0.42, 0.84, 0.08))
	draw_circle(Vector2(vp.x * 0.85, 1000), 260, Color(0.42, 0.36, 1, 0.08))


func _badge(r: Rect2, key: String) -> void:
	var f := ThemeDB.fallback_font
	var c := Vector2(r.position.x + 6, r.position.y + 6)
	var n: int = int(Save.free.get(key, 0))
	if n <= 0:
		return
	draw_circle(c, 20, Color("#ffd166"))
	draw_arc(c, 20, 0, TAU, 32, Color.WHITE, 2.0)
	draw_string(f, Vector2(c.x - 20, c.y + 9), str(n), HORIZONTAL_ALIGNMENT_CENTER, 40, 26,
		Color("#140d2b") if n > 0 else Color.WHITE)


# با حساب وارد‌شده سرور سهمیهٔ رایگان را حساب می‌کند؛ وگرنه محلی
func _pay_or_free(key: String, amount: int, reason: String) -> bool:
	if Api.token != "":
		return await _pay(amount, reason)
	if int(Save.free.get(key, 0)) > 0:
		Save.free[key] = int(Save.free[key]) - 1
		Save.save()
		return true
	return await _pay(amount, reason)


func _apply_free(d: Dictionary) -> void:
	var f = d.get("free", null)
	if f is Dictionary:
		for k in ["hint", "shuffle", "undo", "rotate"]:
			Save.free[k] = int(f.get(k, 0))
		Save.save()


func _daily_check() -> void:
	if Api.token != "":
		var r: Dictionary = await Api.daily()
		if r.ok:
			_apply_free(r.data)
			account_balance = int(r.data.get("balance", account_balance))
			if r.data.get("claimed", false):
				panel = "daily"
		return
	var today := Time.get_date_string_from_system()
	if Save.daily_day == today:
		return
	Save.daily_day = today
	Save.free = {"hint": 3, "shuffle": 3, "undo": 3, "rotate": 3}
	Save.coins += 20
	Save.save()
	panel = "daily"


func _btn(r: Rect2, text: String, fill := Color("#140d2b"), fs := 24, tc := Color.WHITE) -> void:
	var f := ThemeDB.fallback_font
	var sb := StyleBoxFlat.new()
	var down: bool = pressed_pos.x >= 0 and r.has_point(pressed_pos)
	sb.bg_color = fill.lightened(0.35) if down else fill
	sb.set_corner_radius_all(int(minf(r.size.y * 0.3, 22.0)))
	sb.border_color = Color("#ffd166") if down else Color("#7b5cff")
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	draw_style_box(sb, r)
	draw_string(f, Vector2(r.position.x, r.position.y + r.size.y / 2 + fs * 0.35), text,
		HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, tc)


# آواتار: سر انسان با پوست، مو و چهره؛ ۶ مدل مو/شکل متفاوت
func _ellipse(c: Vector2, rx: float, ry: float, n := 40) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts

func _draw_avatar(c: Vector2, r: float, idx := -1) -> void:
	if idx < 0:
		idx = Save.avatar
	if photo_tex and idx == Save.avatar:
		draw_circle(c + Vector2(0, 3), r + 6, Color(0, 0, 0, 0.3))
		draw_circle(c, r + 5, Color("#ffd166"))
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		for k in 48:
			var a := TAU * k / 48.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
			uvs.append(Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5))
		draw_colored_polygon(pts, Color.WHITE, uvs, photo_tex)
		return
	var bg := Color(AVATARS[idx])
	var skin := Color("#f1c49a") if idx % 2 == 0 else Color("#c68a5c")
	var hair: Color = [Color("#3b2416"), Color("#ff4fa3"), Color("#2b2b3a"), Color("#8a4b1f"), Color("#1f1f1f"), Color("#5b3a8f")][idx]
	var dark := Color("#2a1a12")
	# پس‌زمینه دایره‌ای با حاشیه طلایی
	draw_circle(c + Vector2(0, 3), r + 6, Color(0, 0, 0, 0.3))
	draw_circle(c, r + 6, Color("#b8860b"))
	draw_circle(c, r + 3.5, Color("#ffd166"))
	draw_circle(c, r, bg.darkened(0.12))
	draw_circle(c + Vector2(0, -r * 0.2), r * 0.8, bg.lightened(0.08))
	# بدن (شانه‌ها)
	draw_colored_polygon(_ellipse(c + Vector2(0, r * 0.95), r * 0.62, r * 0.42), bg.darkened(0.2))
	# مو پشت سر (برای مدل‌های بلند)
	if idx == 1 or idx == 5:
		draw_colored_polygon(_ellipse(c + Vector2(0, -r * 0.05), r * 0.5, r * 0.62), hair)
	# گردن
	draw_rect(Rect2(c + Vector2(-r * 0.16, r * 0.25), Vector2(r * 0.32, r * 0.35)), skin.darkened(0.08))
	# سر
	draw_colored_polygon(_ellipse(c + Vector2(0, -r * 0.1), r * 0.42, r * 0.5), skin)
	# گوش‌ها
	draw_circle(c + Vector2(-r * 0.41, -r * 0.05), r * 0.09, skin.darkened(0.05))
	draw_circle(c + Vector2(r * 0.41, -r * 0.05), r * 0.09, skin.darkened(0.05))
	# مو جلو سر بر اساس مدل
	match idx:
		0: # کوتاه
			draw_colored_polygon(_ellipse(c + Vector2(0, -r * 0.3), r * 0.44, r * 0.25), hair)
		1: # بلند با پونی
			draw_colored_polygon(_ellipse(c + Vector2(0, -r * 0.32), r * 0.46, r * 0.26), hair)
			draw_circle(c + Vector2(r * 0.42, -r * 0.2), r * 0.13, hair)
		2: # کلاه
			draw_colored_polygon(_ellipse(c + Vector2(0, -r * 0.36), r * 0.44, r * 0.2), Color("#ffd166"))
			draw_rect(Rect2(c + Vector2(-r * 0.46, -r * 0.4), Vector2(r * 0.92, r * 0.08)), Color("#e0a800"))
		3: # فر
			for k in 7:
				var a := PI + PI * k / 6.0
				draw_circle(c + Vector2(cos(a) * r * 0.36, -r * 0.3 + sin(a) * r * 0.22), r * 0.14, hair)
			draw_circle(c + Vector2(0, -r * 0.45), r * 0.18, hair)
		4: # سیخی
			for k in 5:
				var x := -r * 0.3 + k * r * 0.15
				draw_colored_polygon(PackedVector2Array([c + Vector2(x - r * 0.1, -r * 0.3), c + Vector2(x + r * 0.05, -r * 0.62), c + Vector2(x + r * 0.1, -r * 0.3)]), hair)
		_: # موی کناری بلند
			draw_colored_polygon(_ellipse(c + Vector2(-r * 0.12, -r * 0.34), r * 0.4, r * 0.24), hair)
	# چشم‌های طبیعی: سفیدی، عنبیه، مردمک و برق
	var iris: Color = [Color("#4a2e1a"), Color("#2e7d5b"), Color("#3a5fa8"), Color("#6b4a2a"), Color("#222222"), Color("#7a3fa8")][idx]
	for sx in [-1.0, 1.0]:
		var ec: Vector2 = c + Vector2(sx * r * 0.17, -r * 0.1)
		draw_colored_polygon(_ellipse(ec, r * 0.09, r * 0.06), Color.WHITE)
		draw_circle(ec + Vector2(0, r * 0.004), r * 0.05, iris)
		draw_circle(ec + Vector2(0, r * 0.004), r * 0.026, dark)
		draw_circle(ec + Vector2(-r * 0.02, -r * 0.02), r * 0.014, Color.WHITE)
		draw_arc(ec, r * 0.09, deg_to_rad(200), deg_to_rad(340), 8, dark, maxf(1.2, r * 0.025))
	# ابروها با حالت متفاوت برای هر آواتار
	var tilt: float = [0.0, -0.03, 0.04, -0.02, 0.05, 0.0][idx]
	var bw := maxf(1.5, r * 0.035)
	draw_line(c + Vector2(-r * 0.27, -r * (0.22 - tilt)), c + Vector2(-r * 0.08, -r * (0.23 + tilt)), hair.darkened(0.2), bw)
	draw_line(c + Vector2(r * 0.08, -r * (0.23 + tilt)), c + Vector2(r * 0.27, -r * (0.22 - tilt)), hair.darkened(0.2), bw)
	# بینی
	draw_arc(c + Vector2(0, r * 0.0), r * 0.05, deg_to_rad(20), deg_to_rad(160), 6, skin.darkened(0.25), maxf(1.2, r * 0.02))
	# دهان: حالت‌های مختلف
	var mc := c + Vector2(0, r * 0.1)
	var lipc := Color("#b5483f")
	match idx % 3:
		0: # لبخند ملایم
			draw_arc(mc + Vector2(0, -r * 0.08), r * 0.15, deg_to_rad(25), deg_to_rad(155), 14, lipc, maxf(2.0, r * 0.04))
		1: # لبخند باز با دندان
			draw_colored_polygon(_ellipse(mc + Vector2(0, r * 0.02), r * 0.13, r * 0.07), Color("#7a1f2b"))
			draw_rect(Rect2(mc + Vector2(-r * 0.1, -r * 0.03), Vector2(r * 0.2, r * 0.035)), Color.WHITE)
		_: # لبخند کج شیطون
			draw_arc(mc + Vector2(r * 0.02, -r * 0.07), r * 0.14, deg_to_rad(15), deg_to_rad(140), 14, lipc, maxf(2.0, r * 0.04))
	# گونه
	draw_circle(c + Vector2(-r * 0.27, r * 0.08), r * 0.07, Color(1, 0.4, 0.5, 0.3))
	draw_circle(c + Vector2(r * 0.27, r * 0.08), r * 0.07, Color(1, 0.4, 0.5, 0.3))


func _draw_fx(kind: int, pos: Vector2, k: float, col: Color) -> void:
	var a := 1.0 - k
	match kind:
		1: # جرقه
			for i in 8:
				var d := Vector2.from_angle(i * TAU / 8.0)
				draw_line(pos + d * (10 + k * 60), pos + d * (22 + k * 80), _with_alpha(col, a), 3.0)
		2: # ستاره
			for i in 5:
				var d := Vector2.from_angle(i * TAU / 5.0 + k * 3.0) * (8 + k * 50)
				draw_circle(pos + d, 7.0 * a + 1.0, _with_alpha(Color("#ffe98a"), a))
		3: # انفجار
			draw_circle(pos, 10 + k * 70, _with_alpha(Color("#ff7b00"), a * 0.6))
			draw_circle(pos, 6 + k * 35, _with_alpha(Color("#ffd000"), a))
		4: # آتش‌بازی
			for i in 12:
				var d := Vector2.from_angle(i * TAU / 12.0)
				var c2 := Color.from_hsv(float(i) / 12.0, 0.8, 1.0, a)
				draw_circle(pos + d * (k * 80) + Vector2(0, k * k * 30), 4.0, c2)
		_:
			draw_arc(pos, 20.0 + k * 90.0, 0, TAU, 32, _with_alpha(col, a), 4.0)


func _draw_frame(kind: int, r: Rect2, t: float) -> void:
	match kind:
		1:
			draw_rect(r, Color("#ffd166"), false, 3.0)
			draw_rect(r.grow(-6), Color("#ffd166"), false, 2.0)
		2:
			var g := 0.5 + 0.5 * sin(t * 4.0)
			for i in 4:
				draw_rect(r.grow(i * 3), Color(0.2, 1, 0.9, (0.5 - i * 0.1) * (0.5 + g)), false, 3.0)
			draw_rect(r, Color("#7dfcf0"), false, 2.0)
		3:
			draw_rect(r, Color.from_hsv(fposmod(t * 0.3, 1.0), 0.8, 1.0), false, 5.0)
			draw_rect(r.grow(-7), Color.from_hsv(fposmod(t * 0.3 + 0.5, 1.0), 0.8, 1.0), false, 2.0)
		4:
			draw_rect(r.grow(4), Color("#c9962b"), false, 6.0)
			draw_rect(r.grow(-3), Color("#fff2a8"), false, 2.0)
			for cp in [r.position, r.position + Vector2(r.size.x, 0), r.position + Vector2(0, r.size.y), r.end]:
				draw_circle(cp, 8.0, Color("#e0245e"))
				draw_circle(cp, 3.0, Color.WHITE)
		_:
			draw_rect(r, Color("#4b3a8a"), false, 2.0)


func _draw() -> void:
	var vp := get_viewport_rect().size
	var f := ThemeDB.fallback_font
	if time < 1.5:
		draw_rect(Rect2(Vector2.ZERO, vp), Color.BLACK)
		draw_string(f, Vector2(0, 600), "Cheeno", HORIZONTAL_ALIGNMENT_CENTER, 720, 72, Color.WHITE)
		draw_string(f, Vector2(0, 680), "در حال بارگذاری...", HORIZONTAL_ALIGNMENT_CENTER, 720, 28, Color("#d9d0ff"))
		draw_rect(Rect2(Vector2(160, 720), Vector2(400, 10)), Color("#2a1f4f"))
		draw_rect(Rect2(Vector2(160, 720), Vector2(400 * clampf(time / 1.5, 0, 1), 10)), Color("#ff6ad5"))
		return
	_draw_background(vp)
	if wide:
		draw_set_transform(wide_offset, 0, Vector2.ONE * wide_scale)
		for r in [Rect2(25, 105, 440, 675), Rect2(1207, 97, 430, 683)]:
			draw_rect(r, Color("#201630"))
			draw_rect(r, Color("#493758"), false, 2)
		draw_string(f, Vector2(45,159), "ابزارهای بازی", HORIZONTAL_ALIGNMENT_CENTER, 400, 30)
		draw_string(f, Vector2(1230,311), "قطعه‌های شما", HORIZONTAL_ALIGNMENT_CENTER, 385, 28)
		draw_string(f, Vector2(1230,65), "چینو", HORIZONTAL_ALIGNMENT_CENTER, 385, 44, Color("#ffda8a"))
	else:
		draw_set_transform(Vector2(0, top_off))

	var labels := ["ذخیره", "ریست", "پوسته", "صدا", "خروج"]
	for i in 5:
		var lb: String = labels[i]
		if i == 3 and Save.muted:
			lb = "بی‌صدا"
		_btn(top_btn(i), lb, Color("#140d2b"), 22)

	_draw_avatar(avatar_center(), 38)
	if unread_count > 0:
		var bc := avatar_center() + Vector2(34, -34)
		draw_circle(bc, 17, Color("#e53935"))
		draw_string(f, bc + Vector2(-17, 8), str(mini(unread_count, 99)), HORIZONTAL_ALIGNMENT_CENTER, 34, 22, Color.WHITE)
	var nm := "مهمان (لمس کن)" if Api.token == "" else account_name
	draw_string(f, Vector2(1222, 211) if wide else Vector2(0, 195), nm, HORIZONTAL_ALIGNMENT_CENTER, 400 if wide else 720, 24, Color("#ffd166"))
	var col := Color("#d9d0ff")
	if wide:
		draw_string(f, Vector2(1215,259), "امتیاز: %d   سکه: %d   رکورد: %d" % [score, _coins(), maxi(Save.best_score, account_best)], HORIZONTAL_ALIGNMENT_CENTER, 415, 23, col)
	else:
		draw_string(f, Vector2(140, 232), "رکورد: %d" % maxi(Save.best_score, account_best), HORIZONTAL_ALIGNMENT_LEFT, 240, 26, col)
		draw_string(f, Vector2(0, 232), "سکه: %d" % _coins(), HORIZONTAL_ALIGNMENT_CENTER, 720, 26, col)
		draw_string(f, Vector2(420, 232), "امتیاز: %d" % score, HORIZONTAL_ALIGNMENT_RIGHT, 240, 26, col)

	var side := n * cell
	var frame := Rect2(board_origin - Vector2(14, 14), Vector2(side + 28, side + 28))
	draw_rect(Rect2(frame.position + Vector2(0, 10), frame.size), Color(0, 0, 0, 0.45))
	draw_rect(frame, Color("#1a1036"))
	_draw_frame(Save.frame, frame, time)
	for r in n:
		for c in n:
			var v: int = board[r * n + c]
			_draw_block(cell_pos(c, r), cell, Color("#2a1f4f") if v == 0 else _col(v - 1))

	for i in hand.size():
		var rect := slot_rect(i)
		draw_rect(Rect2(rect.position + Vector2(0, 6), rect.size), Color(0, 0, 0, 0.3))
		draw_rect(rect, Color("#140d2b"))
		draw_rect(rect, Color("#3c2a6e"), false, 2.0)
		var piece = hand[i]
		if piece == null or i == drag:
			continue
		var sz := _piece_size(piece.cells)
		var hc := minf(40.0, 160.0 / maxi(sz.x, sz.y))
		if wide: hc = minf(hc, 112.0 / sz.y)
		var origin := rect.position + (rect.size - Vector2(sz) * hc) / 2
		for v in piece.cells:
			_draw_block(origin + Vector2(v) * hc, hc, _col(piece.color))

	if drag >= 0:
		var piece: Dictionary = hand[drag]
		var dcol := _col(piece.color)
		var target := _target_cell(drag, drag_pos)
		if _can_place(piece.cells, target):
			for v in piece.cells:
				_draw_block(cell_pos(target.x + v.x, target.y + v.y), cell, dcol, 0.35)
		var tl := _ghost_tl(drag, drag_pos)
		for v in piece.cells:
			_draw_block(tl + Vector2(v) * cell, cell, col)

	for fl in flashes:
		_draw_fx(int(fl.get("fx", 0)), fl["pos"], fl["t"] / 0.5, fl["color"])

	if not hint.is_empty():
		var pulse := 0.5 + 0.5 * sin(time * 6.0)
		var hc2 := Color(1, 0.84, 0.4, pulse)
		draw_rect(slot_rect(hint.slot), hc2, false, 4.0)
		for v in hand[hint.slot].cells:
			var cp: Vector2i = hint.cell + v
			draw_rect(Rect2(cell_pos(cp.x, cp.y), Vector2(cell, cell)), hc2, false, 4.0)


	_btn(hint_rect(), "راهنما: %d سکه" % HINT_COST, Color("#140d2b"), 26)
	_btn(shuffle_rect(), "تعویض کارت‌ها: %d سکه" % SHUFFLE_COST, Color("#140d2b"), 24)
	_btn(undo_rect(), "برگشت حرکت: %d سکه" % UNDO_COST, Color("#140d2b"), 24)
	_btn(rotate_rect(), "چرخش کارت: %d سکه" % ROTATE_COST, Color("#3a2a7a") if rot_mode else Color("#140d2b"), 24)
	_badge(hint_rect(), "hint")
	_badge(shuffle_rect(), "shuffle")
	_badge(undo_rect(), "undo")
	_badge(rotate_rect(), "rotate")
	_btn(support_rect(), "پشتیبانی", Color("#215960"), 22)
	_btn(boom_rect(), "انفجار: %d سکه" % BOOM_COST, Color("#7a2a3a") if boom_mode else Color("#140d2b"), 22)
	_btn(shop_rect(), "خرید سکه", Color("#3a2a7a"), 22)
	_btn(records_rect(), "رکوردها", Color("#140d2b"), 22)

	if msg != "":
		draw_string(f, Vector2(470, 806) if wide else Vector2(0, 1296), msg, HORIZONTAL_ALIGNMENT_CENTER, 740 if wide else 720, 22, Color("#d9d0ff"))

	if game_over:
		draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.75))
		draw_string(f, Vector2(0, 540), "بازی تمام شد", HORIZONTAL_ALIGNMENT_CENTER, 720, 52, Color.WHITE)
		draw_string(f, Vector2(0, 590), "امتیاز: %d" % score, HORIZONTAL_ALIGNMENT_CENTER, 720, 30, Color("#d9d0ff"))
		_btn(cont_rect(), "ادامه (۳ حرکت برگرد): %d سکه" % CONTINUE_COST, Color("#3a2a7a"), 26)
		_btn(restart_rect(), "شروع از اول", Color("#140d2b"), 26)

	if panel != "":
		_draw_panel(vp, f)

	if photo_zoom and (zoom_tex or photo_tex):
		var vz := get_viewport_rect().size
		draw_rect(Rect2(Vector2.ZERO, vz), Color(0, 0, 0, 0.85), true)
		var zr := minf(vz.x * 0.42, 300.0)
		var zc := vz / 2.0
		var zp := PackedVector2Array()
		var zu := PackedVector2Array()
		for k in 64:
			var a := TAU * k / 64.0
			zp.append(zc + Vector2(cos(a), sin(a)) * zr)
			zu.append(Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5))
		draw_colored_polygon(zp, Color.WHITE, zu, zoom_tex if zoom_tex else photo_tex)


func _draw_panel(vp: Vector2, f: Font) -> void:
	draw_rect(Rect2(Vector2.ZERO, vp), Color(0, 0, 0, 0.75))
	var pr := panel_rect()
	if panel in ["profile", "referral"]:
		var card := StyleBoxFlat.new()
		card.bg_color = Color("#20133d")
		card.border_color = Color("#9577d6")
		card.set_border_width_all(2)
		card.set_corner_radius_all(34)
		draw_style_box(card, pr)
		draw_line(Vector2(305, pr.position.y + 18), Vector2(415, pr.position.y + 18), Color("#ffce73"), 4)
	else:
		draw_rect(pr, Color("#1a1036"))
		draw_rect(pr, Color("#4b3a8a"), false, 3.0)
	var title: String = {"skins": "پوسته‌ها", "sound": "صدا", "invite": "معرفی به دوستان", "referral": "کد شما", "profile": "پروفایل", "login": "ورود", "shop": "خرید سکه", "records": "رکوردها", "name": "تغییر نام", "redeem": "کد هدیه", "codes": "کدهای هدیه", "newcode": "کد جدید", "daily": "هدیهٔ امروز"}.get(panel, "")
	draw_string(f, Vector2(0, 235 if panel == "profile" else (371 if panel == "referral" else 330)), title, HORIZONTAL_ALIGNMENT_CENTER, 720, 40, Color.WHITE)
	draw_string(f, Vector2(0, 384 if panel == "profile" else (370 if panel != "skins" else 1000)), "سکه: %d" % _coins() if not panel in ["referral", "invite", "login", "name", "redeem", "newcode"] else "",
		HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color("#ffd166"))
	match panel:
		"daily":
			draw_string(f, Vector2(60, 470), "۲۰ سکه هدیه گرفتی!", HORIZONTAL_ALIGNMENT_CENTER, 600, 32, Color("#ffd166"))
			draw_string(f, Vector2(60, 560), "امروز از هرکدام ۳ بار رایگان داری:", HORIZONTAL_ALIGNMENT_CENTER, 600, 26, Color.WHITE)
			draw_string(f, Vector2(60, 620), "راهنما، تعویض کارت‌ها، چرخش کارت، برگشت حرکت", HORIZONTAL_ALIGNMENT_CENTER, 600, 24, Color.WHITE)
			draw_string(f, Vector2(60, 700), "هر روز ساعت ۰۰:۰۰ دوباره پر می‌شود.", HORIZONTAL_ALIGNMENT_CENTER, 600, 22, Color("#b9a8ff"))
		"skins":
			for t in 3:
				var tr := Rect2(Vector2(70 + t * 195, 292), Vector2(190, 40))
				draw_rect(tr, Color("#3a2a7a") if store_tab == t else Color("#140d2b"))
				draw_rect(tr, Color("#ffd166") if store_tab == t else Color("#3c2a6e"), false, 2.0)
				draw_string(f, Vector2(tr.position.x, tr.position.y + 28), ["پوسته", "افکت", "قاب"][t], HORIZONTAL_ALIGNMENT_CENTER, 190, 22, Color.WHITE)
			for i in 5:
				var r := skin_rect(i)
				var items: Array = [SKINS, FX, FRAMES][store_tab]
				var own: Array = [Save.owned, Save.owned_fx, Save.owned_frames][store_tab]
				var cur: int = [Save.skin, Save.fx, Save.frame][store_tab]
				var sel: bool = cur == i
				draw_rect(r, Color("#3a2a7a") if sel else Color("#140d2b"))
				draw_rect(r, Color("#ffd166") if sel else Color("#3c2a6e"), false, 2.0)
				if store_tab == 0:
					for j in 5:
						draw_rect(Rect2(r.position + Vector2(16 + j * 36, 24), Vector2(30, 48)), Color(SKINS[i].colors[j]))
				elif store_tab == 1:
					_draw_fx(i, r.position + Vector2(90, 48), 0.6, Color("#ffd166"))
				else:
					_draw_frame(i, Rect2(r.position + Vector2(30, 18), Vector2(120, 60)), 0.0)
				var st: String = "انتخاب‌شده" if sel else ("مال شماست" if own.has(i) else "%d سکه" % items[i].cost)
				draw_string(f, Vector2(r.position.x + 210, r.position.y + 58), "%s  -  %s" % [items[i].name, st],
					HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
		"shop":
			for i in PACKS.size():
				var r := pack_rect(i)
				draw_rect(r, Color("#140d2b"))
				draw_rect(r, Color("#3c2a6e"), false, 2.0)
				draw_string(f, Vector2(r.position.x + 20, r.position.y + 38), "%s" % PACKS[i].name, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
				draw_string(f, Vector2(r.position.x + 20, r.position.y + 72), "%d سکه  -  %d تومان" % [PACKS[i].coins, PACKS[i].price], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#ffd166"))
		"records":
			if records_state != "ok":
				draw_string(f, Vector2(0, 560), "در حال بارگذاری..." if records_state == "loading" else "دریافت رکوردها ممکن نشد", HORIZONTAL_ALIGNMENT_CENTER, 720, 26, Color("#d9d0ff"))
			else:
				for i in mini(records.size(), 8):
					var it: Dictionary = records[i]
					var cr := Rect2(Vector2(70, 380 + i * 92), Vector2(580, 80))
					var rk := int(it.get("rank", i + 1))
					var bc: Color = [Color("#ffd166"), Color("#c0c7d6"), Color("#cd7f32")][rk - 1] if rk >= 1 and rk <= 3 else Color("#7b5cff")
					draw_rect(cr, Color("#2a1f55"))
					draw_rect(cr, bc, false, 3.0)
					draw_rect(Rect2(cr.position + Vector2(6, 6), cr.size - Vector2(12, 12)), Color("#3c2a6e"), false, 1.0)
					draw_circle(cr.position + Vector2(44, 40), 28, bc)
					var rt: Texture2D = rec_tex.get(str(it.get("photo", "")))
					if rt:
						var rc := cr.position + Vector2(44, 40)
						var pts := PackedVector2Array()
						var uvs := PackedVector2Array()
						for k in 40:
							var a := TAU * k / 40.0
							pts.append(rc + Vector2(cos(a), sin(a)) * 26)
							uvs.append(Vector2(0.5 + cos(a) * 0.5, 0.5 + sin(a) * 0.5))
						draw_colored_polygon(pts, Color.WHITE, uvs, rt)
					draw_string(f, cr.position + Vector2(16, 51), "%d" % rk, HORIZONTAL_ALIGNMENT_CENTER, 56, 30, Color("#140d2b"))
					draw_string(f, cr.position + Vector2(90, 52), str(it.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 320, 28, Color.WHITE)
					draw_string(f, cr.position + Vector2(380, 52), "%d" % int(it.get("score", 0)), HORIZONTAL_ALIGNMENT_RIGHT, 180, 30, Color("#ffd166"))
		"sound":
			_btn(Rect2(Vector2(100, 440), Vector2(520, 70)), "صدا: خاموش (لمس کن)" if Save.muted else "صدا: روشن (لمس کن)", Color("#140d2b"), 26)
			var s := _slider_rect()
			draw_string(f, Vector2(0, 545), "میزان صدا", HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color("#d9d0ff"))
			draw_rect(s, Color("#2a1f4f"))
			draw_rect(Rect2(s.position, Vector2(s.size.x * Save.volume, s.size.y)), Color("#ff6ad5"))
			draw_circle(Vector2(s.position.x + s.size.x * Save.volume, s.position.y + 20), 24, Color.WHITE)
		"invite":
			var sz := INVITE_IMAGE.get_size() * (466.0 / INVITE_IMAGE.get_height())
			draw_texture_rect(INVITE_IMAGE, Rect2(Vector2((720.0 - sz.x) / 2, 352), sz), false)
			_btn(INVITE_COPY, "لینک کپی شد" if invite_copied else "کپی لینک دانلود", Color("#246851"), 28)
		"referral":
			_btn(Rect2(68, 440, 584, 140), ref_code if ref_code != "" else "…", Color("#513477"), 58, Color("#ffdb89"))
			draw_string(f, Vector2(0, 628), ref_message, HORIZONTAL_ALIGNMENT_CENTER, 720, 25, Color("#decaff"))
			draw_string(f, Vector2(0, 710), "دوستت کد تو را در «کد هدیه» وارد کند؛", HORIZONTAL_ALIGNMENT_CENTER, 720, 27, Color.WHITE)
			draw_string(f, Vector2(0, 762), "هر دو ۲۰۰ سکه می‌گیرید!", HORIZONTAL_ALIGNMENT_CENTER, 720, 32, Color("#ffdc91"))
			draw_string(f, Vector2(0, 832), "هر بازیکن فقط یک بار می‌تواند کد دعوت بزند.", HORIZONTAL_ALIGNMENT_CENTER, 720, 23, Color("#decaff"))
			draw_string(f, Vector2(0, 865), "با هر ۱٬۰۰۰ بازیکن متفاوت که کدت را ثبت کنند،", HORIZONTAL_ALIGNMENT_CENTER, 720, 23, Color.WHITE)
			draw_string(f, Vector2(0, 899), "علاوه بر سکه‌ها، ۱۰۰٬۰۰۰ امتیاز به رکوردت اضافه می‌شود.", HORIZONTAL_ALIGNMENT_CENTER, 720, 22, Color("#ffdc91"))
		"profile":
			_btn(INVITE_BUTTON, "معرفی به دوستان", Color("#7046aa"), 30)
			_draw_avatar(Vector2(360, 440), 50)
			if Api.token != "":
				_btn(_profile_row(4), "عکس پروفایل (۵۰۰ سکه)", Color("#246851"), 27)
			draw_string(f, Vector2(0, 540 - 70), "", HORIZONTAL_ALIGNMENT_CENTER, 720, 10)
			for i in AVATARS.size():
				var c := Vector2(110 + i * 95, 540)
				_draw_avatar(c, 34, i)
				if Save.avatar == i:
					draw_arc(c, 42, 0, TAU, 32, Color.WHITE, 4.0)
			var nm := "مهمان" if Api.token == "" else account_name
			draw_string(f, Vector2(0, 610), nm, HORIZONTAL_ALIGNMENT_CENTER, 720, 28, Color.WHITE)
			_btn(_profile_row(0), "ورود / ثبت‌نام" if Api.token == "" else "خروج از حساب", Color("#3a2a7a"), 26)
			if Api.token != "":
				_btn(_profile_row(1), "تغییر نام", Color("#39305a"), 27)
				_btn(_profile_row(2), "کد هدیه", Color("#5c3267"), 28)
				_btn(_profile_row(3), "کد شما", Color("#634329"), 30, Color("#ffdc91"))
				if is_admin:
					_btn(_profile_row(6), "مدیریت کدها", Color("#50324e"), 25)
				_btn(_profile_row(5), "چت خصوصی", Color("#235958"), 27)
		"redeem":
			draw_string(f, Vector2(0, 372), "کد هدیه را وارد کن", HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color("#d9d0ff"))
			var rr := Rect2(110, 404, 500, 72)
			draw_rect(rr, Color("#f4f0ff"))
			draw_rect(rr, Color("#ff6ad5"), false, 3.0)
			draw_string(f, Vector2(rr.position.x, rr.position.y + 48), login_text if login_text != "" else "--------", HORIZONTAL_ALIGNMENT_CENTER, rr.size.x, 36, Color("#140d2b"))
			_btn(Rect2(Vector2(110, 500), Vector2(500, 64)), "ثبت کد", Color("#3a2a7a"), 26)
			draw_string(f, Vector2(0, 596), login_msg, HORIZONTAL_ALIGNMENT_CENTER, 720, 22, Color("#ffd166"))
			var rpad := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "حذف", "0", "پاک"]
			for i in rpad.size():
				_btn(_pad_rect(i), rpad[i], Color("#2a1f55"), 30)
		"codes":
			for i in mini(codes_list.size(), 5):
				var c: Dictionary = codes_list[i]
				var y := 410.0 + i * 54
				draw_string(f, Vector2(70, y), "%s  %s" % [str(c.get("alias", "")), str(c.get("code", ""))], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
				draw_string(f, Vector2(70, y + 26), "%d نفر  |  خرید کل: %d سکه" % [int(c.get("count", 0)), int(c.get("total", 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#d9d0ff"))
			_btn(Rect2(Vector2(110, 710), Vector2(500, 56)), "مدیریت رکوردها", Color("#b8741a"), 26)
			_btn(Rect2(Vector2(110, 780), Vector2(500, 56)), "اهدای سکه به کاربر", Color("#1f8a55"), 26)
			_btn(Rect2(Vector2(110, 850), Vector2(500, 56)), "ساخت کد جدید", Color("#3a2a7a"), 26)
		"newcode":
			draw_string(f, Vector2(0, 318), "نام مستعار کد را بنویس", HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color("#d9d0ff"))
			var cr := Rect2(110, 330, 500, 56)
			draw_rect(cr, Color("#f4f0ff"))
			draw_rect(cr, Color("#ff6ad5"), false, 3.0)
			draw_string(f, Vector2(cr.position.x, cr.position.y + 38), name_text if name_text != "" else "نام مستعار", HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 30, Color("#140d2b") if name_text != "" else Color("#8a80b8"))
			draw_string(f, Vector2(0, 408), name_msg, HORIZONTAL_ALIGNMENT_CENTER, 720, 22, Color("#ffd166"))
			for i in NAME_KEYS.size():
				_btn(_name_key_rect(i), NAME_KEYS[i], Color("#2a1f55"), 22)
			_btn(Rect2(Vector2(110, 836), Vector2(500, 56)), "ساخت کد", Color("#3a2a7a"), 26)
		"name":
			draw_string(f, Vector2(0, 372), "اسم خودت را بنویس (۲ تا ۱۲ حرف)", HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color("#d9d0ff"))
			var nr := Rect2(110, 396, 500, 56)
			draw_rect(nr, Color("#f4f0ff"))
			draw_rect(nr, Color("#ff6ad5"), false, 3.0)
			draw_string(f, Vector2(nr.position.x, nr.position.y + 38), name_text if name_text != "" else "نام", HORIZONTAL_ALIGNMENT_CENTER, nr.size.x, 30, Color("#140d2b") if name_text != "" else Color("#8a80b8"))
			draw_string(f, Vector2(0, 476), name_msg, HORIZONTAL_ALIGNMENT_CENTER, 720, 20, Color("#ffd166"))
			for i in NAME_KEYS.size():
				_btn(_name_key_rect(i), NAME_KEYS[i], Color("#2a1f55"), 22)
			_btn(Rect2(Vector2(110, 910), Vector2(500, 56)), "ذخیرهٔ نام", Color("#3a2a7a"), 26)
		"login":
			draw_string(f, Vector2(0, 372), "شمارهٔ موبایل (مثل 09123456789)" if not login_sent else "کد پیامک‌شده را وارد کن", HORIZONTAL_ALIGNMENT_CENTER, 720, 24, Color("#d9d0ff"))
			var fr := Rect2(110, 404, 500, 72)
			draw_rect(fr, Color("#f4f0ff"))
			draw_rect(fr, Color("#ff6ad5"), false, 3.0)
			var shown := login_text if login_text != "" else ("09xxxxxxxxx" if not login_sent else "------")
			draw_string(f, Vector2(fr.position.x, fr.position.y + 48), shown, HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, 36, Color("#140d2b") if login_text != "" else Color("#8a80b8"))
			_btn(Rect2(Vector2(110, 500), Vector2(500, 64)), "ارسال کد" if not login_sent else "تأیید و ورود", Color("#3a2a7a"), 26)
			draw_string(f, Vector2(0, 596), login_msg, HORIZONTAL_ALIGNMENT_CENTER, 720, 22, Color("#ffd166"))
			var pad := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "حذف", "0", "پاک"]
			for i in pad.size():
				_btn(_pad_rect(i), pad[i], Color("#2a1f55"), 30)
	_btn(close_rect(), "بستن", Color("#140d2b"), 26)


func _open_chat() -> void:
	if get_node_or_null("ChatLayer") != null:
		return
	var layer := CanvasLayer.new()
	layer.name = "ChatLayer"
	layer.layer = 50
	var bg := ColorRect.new()
	bg.color = Color("#140d2b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)
	var scr: Control = load("res://scripts/chat_screen.gd").new()
	layer.add_child(scr)
	scr.tree_exited.connect(func(): layer.queue_free())
	add_child(layer)


func _pick_photo() -> void:
	if OS.get_name() == "Android" and Engine.has_singleton("CheenoPicker"):
		var pk = Engine.get_singleton("CheenoPicker")
		if not pk.is_connected("photo_picked", _on_native_photo):
			pk.connect("photo_picked", _on_native_photo)
			pk.connect("photo_failed", _on_native_fail)
		pk.pick()
		return
	var fd := FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.filters = PackedStringArray(["*.jpg,*.jpeg,*.png ; Images"])
	fd.use_native_dialog = false
	fd.current_dir = "/storage/emulated/0/DCIM/Camera" if OS.get_name() == "Android" else OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	fd.size = Vector2i(680, 900)
	fd.file_selected.connect(_photo_chosen)
	fd.canceled.connect(fd.queue_free)
	add_child(fd)
	fd.popup_centered()


func _on_native_fail(reason: String) -> void:
	if reason != "cancel":
		print("photo pick failed: ", reason)


func _on_native_photo(b64: String) -> void:
	var raw := Marshalls.base64_to_raw(b64)
	var img := Image.new()
	var err := img.load_jpg_from_buffer(raw)
	if err != OK:
		err = img.load_png_from_buffer(raw)
	if err != OK:
		err = img.load_webp_from_buffer(raw)
	if err != OK:
		return
	await _photo_from_image(img)


func _photo_chosen(path: String) -> void:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return
	await _photo_from_image(img)


func _photo_from_image(img: Image) -> void:
	if img == null or img.is_empty():
		return
	var m := maxi(img.get_width(), img.get_height())
	if m > 512:
		var k := 512.0 / m
		img.resize(int(img.get_width() * k), int(img.get_height() * k))
	var jpg := img.save_jpg_to_buffer(0.85)
	var r: Dictionary = await Api.upload_photo(jpg)
	if r.ok:
		account_balance = int(r.data.get("balance", account_balance))
		var f := FileAccess.open("user://photo.jpg", FileAccess.WRITE)
		if f:
			f.store_buffer(jpg)
			f.close()
		photo_tex = ImageTexture.create_from_image(img)
		queue_redraw()
	elif r.code == 402:
		_need_coins(500)
