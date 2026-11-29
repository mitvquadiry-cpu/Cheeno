extends "res://scripts/release_card.gd"
signal submit(seconds: int)
signal canceled

static func digits(n: int) -> String:
	var out := ""
	for ch in str(n): out += "۰۱۲۳۴۵۶۷۸۹"[int(ch)]
	return out

func digits_text(n: int) -> String:
	return digits(n)

func compose(img: Image) -> void:
	hide()
	borderless = true
	transient = true
	exclusive = true
	content_scale_size = Vector2i(600,820)
	content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var frame := PanelContainer.new()
	add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var border := skin("#251d38","#ba9b71",26)
	border.set_content_margin_all(22)
	frame.add_theme_stylebox_override("panel",border)
	var box := VBoxContainer.new()
	frame.add_child(box)
	box.add_theme_constant_override("separation",12)
	caption(box,"چینو   /   چت خصوصی",20,"#edcb93")
	caption(box,"ارسال عکس خصوصی",36,"#fff5e9")
	var mat := PanelContainer.new()
	mat.add_theme_stylebox_override("panel",skin("#171323","#514264",20))
	box.add_child(mat)
	mat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pic := TextureRect.new()
	mat.add_child(pic)
	pic.texture = ImageTexture.create_from_image(img)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var card := PanelContainer.new()
	box.add_child(card)
	var surface := skin("#302440", "#795d91", 24)
	surface.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", surface)
	var settings := VBoxContainer.new()
	card.add_child(settings)
	settings.add_theme_constant_override("separation", 8)
	var header := HBoxContainer.new()
	settings.add_child(header)
	header.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var title := caption(header,"تایمر نمایش عکس",26,"#fff1df")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var chip := PanelContainer.new()
	header.add_child(chip)
	var badge := skin("#42314a", "#81647b", 16)
	badge.set_content_margin_all(7)
	chip.add_theme_stylebox_override("panel", badge)
	caption(chip,"۳۰ سکه اضافه",18,"#ffdbab")
	var toggle := Button.new()
	settings.add_child(toggle)
	toggle.toggle_mode = true
	toggle.custom_minimum_size.y = 76
	toggle.add_theme_font_size_override("font_size",28)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var active: bool = state in ["pressed", "hover_pressed"]
		toggle.add_theme_stylebox_override(state, skin("#205952" if active else "#4f386d", "#70d5bc" if active else "#ba91e5", 19))
	var note := caption(settings,"",21,"#e6d9f3")
	var slide := HSlider.new()
	settings.add_child(slide)
	slide.layout_direction = Control.LAYOUT_DIRECTION_LTR
	slide.min_value = 3
	slide.max_value = 60
	slide.step = 1
	slide.value = 10
	slide.custom_minimum_size.y = 54
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	buttons.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var cancel := action(buttons,"لغو",false)
	cancel.custom_minimum_size.x = 125
	var send := action(buttons,"",true)
	send.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var format_seconds := Callable(self, "digits_text")
	var update := func():
		toggle.text = "تایمر روشن است  ·  خاموش کردن" if toggle.button_pressed else "فعال‌کردن تایمر"
		slide.visible = toggle.button_pressed
		note.text = (str(format_seconds.call(int(slide.value))) + " ثانیه از اولین باز کردن گیرنده") if toggle.button_pressed else "بدون تایمر  ·  تا ۲۴ ساعت در دسترس"
		send.text = "ارسال   ·   " + ("۵۰" if toggle.button_pressed else "۲۰") + " سکه"
	toggle.toggled.connect(func(_on): update.call())
	slide.value_changed.connect(func(_v): update.call())
	update.call()
	var abort := func(): canceled.emit(); dismiss()
	cancel.pressed.connect(abort)
	close_requested.connect(abort)
	go_back_requested.connect(abort)
	send.pressed.connect(func(): submit.emit(int(slide.value) if toggle.button_pressed else 0); dismiss())
	var area := get_parent().get_viewport().get_visible_rect().size as Vector2
	popup_centered(Vector2i(Vector2(600,820)*minf(area.x*0.94/600,area.y*0.9/820)))
