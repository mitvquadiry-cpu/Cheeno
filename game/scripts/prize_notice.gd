extends CanvasLayer

const STAMP := "user://prize_notice_date.txt"
const CONSOLE := preload("res://rewards/console.res")
const LAPTOP := preload("res://rewards/laptop.res")

func _ready() -> void:
	var today := Time.get_date_string_from_system()
	if FileAccess.file_exists(STAMP) and FileAccess.get_file_as_string(STAMP) == today:
		queue_free()
		return
	layer = 99
	var veil := ColorRect.new()
	veil.color = Color("#0a0c20dc")
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	veil.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = minf(920, get_viewport().get_visible_rect().size.x * 0.94)
	center.add_child(card)
	card.add_theme_stylebox_override("panel", _style("#242442", "#e5ba73", 26))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 24)
	card.add_child(stack)
	stack.add_child(_label("✦   جایزه‌های چینو   ✦", 54, "#ffe3a2"))
	stack.add_child(_label("امتیاز جمع کن و هدیه بگیر!", 36, "#faf5ff"))
	_prize(stack, CONSOLE, "۵۰۰٬۰۰۰ امتیاز", "یک دستگاه PS5", "#304668")
	_prize(stack, LAPTOP, "۱٬۰۰۰٬۰۰۰ امتیاز", "یک لپ‌تاپ گیمینگ", "#483761")
	var go := Button.new()
	go.text = "بزن بریم!"
	go.add_theme_font_size_override("font_size", 40)
	go.add_theme_stylebox_override("normal", _style("#206663", "#78decd", 12))
	stack.add_child(go)
	go.pressed.connect(queue_free)
	go.grab_focus()
	var f := FileAccess.open(STAMP, FileAccess.WRITE)
	if f: f.store_string(today)

func _style(bg: String, edge: String, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.border_color = Color(edge)
	s.set_border_width_all(1)
	s.set_corner_radius_all(18)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]: s.set_content_margin(side, pad)
	return s

func _label(txt: String, fs: int, color: String) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.modulate = Color(color)
	return l

func _prize(parent: VBoxContainer, image: Texture2D, score: String, prize: String, bg: String) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(bg, "#737697", 12))
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	var icon := TextureRect.new()
	icon.texture = image
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(140, 125)
	row.add_child(icon)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(_label(score, 40, "#ffdf9c"))
	text.add_child(_label(prize, 40, "#ffffff"))
