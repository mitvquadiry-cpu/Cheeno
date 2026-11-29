extends Window

func skin(fill: String, edge: String, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(fill)
	s.set_corner_radius_all(radius)
	s.set_border_width_all(2)
	s.border_color = Color(edge)
	return s

func caption(parent: Control, text: String, px: int, tint: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.text_direction = Control.TEXT_DIRECTION_RTL
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color(tint))
	parent.add_child(l)
	return l

func action(parent: Control, text: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 72 if primary else 58
	b.add_theme_font_size_override("font_size", 29 if primary else 23)
	for state in ["normal", "hover", "pressed"]:
		var fill := "#6942b5" if primary else "#28223c"
		if state == "pressed": fill = "#493971"
		if state == "hover": fill = "#7654b6" if primary else "#352d49"
		b.add_theme_stylebox_override(state, skin(fill, "#b79aee" if primary else "#584a70", 19))
	parent.add_child(b)
	return b

func present(code: int, url: String) -> void:
	hide()
	borderless = true
	transient = true
	exclusive = true
	content_scale_size = Vector2i(600, 500)
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var bg := Panel.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.add_theme_stylebox_override("panel", skin("#221a35", "#b79561", 22))
	var box := VBoxContainer.new()
	bg.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 32
	box.offset_right = -32
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	var number := ""
	for ch in str(code): number += "۰۱۲۳۴۵۶۷۸۹"[int(ch)]
	caption(box, "چینو   /   نسخهٔ " + number, 22, "#f5ce88")
	caption(box, "نسخهٔ جدید آماده‌ست!", 42, "#fff6e8")
	var msg := caption(box, "می‌خوای نسخهٔ جدید چینو رو از سایت بازی بگیری؟", 24, "#ded4f1")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var get_apk := action(box, "دانلود نسخهٔ جدید", true)
	var later := action(box, "فعلاً نه", false)
	get_apk.pressed.connect(func():
		if OS.shell_open(url) == OK: dismiss()
		else: msg.text = "مرورگر باز نشد. دوباره امتحان کن.")
	later.pressed.connect(dismiss)
	close_requested.connect(dismiss)
	go_back_requested.connect(dismiss)
	var area := get_parent().get_viewport_rect().size as Vector2
	var factor := minf(area.x * 0.92 / 600.0, area.y * 0.88 / 500.0)
	popup_centered(Vector2i(Vector2(600, 500) * factor))

func dismiss() -> void:
	hide()
	queue_free()
