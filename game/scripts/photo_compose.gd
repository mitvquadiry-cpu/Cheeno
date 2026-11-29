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
	var toggle := CheckButton.new()
	box.add_child(toggle)
	toggle.text = "تایمر نمایش عکس   ·   ۳۰ سکه اضافه"
	toggle.layout_direction = Control.LAYOUT_DIRECTION_RTL
	toggle.add_theme_font_size_override("font_size",24)
	toggle.custom_minimum_size.y = 62
	var note := caption(box,"",22,"#dfd2ef")
	var slide := HSlider.new()
	box.add_child(slide)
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
