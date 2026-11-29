extends Window

var card := PanelContainer.new()
var list := VBoxContainer.new()
var scroll := ScrollContainer.new()
var draft := LineEdit.new()
var send := Button.new()
var status: Label
var reading := false
var sending := false
var last_id := -1
var account := ""

func skin(color: String, radius: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(color)
	s.set_corner_radius_all(radius)
	for edge in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]: s.set_content_margin(edge,pad)
	return s

func caption(text: String, px: int, color: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color",Color(color))
	l.add_theme_font_size_override("font_size",px)
	return l

func button_style(b: Button, label: String, color: String) -> void:
	b.text = label
	b.custom_minimum_size.y = 64
	b.add_theme_font_size_override("font_size",22)
	for state in ["normal","hover","pressed","disabled"]:
		b.add_theme_stylebox_override(state,skin(color if state != "pressed" else "555085",18,12))

func _ready() -> void:
	borderless = true
	transient = true
	exclusive = true
	account = Api.token
	close_requested.connect(queue_free)
	var bg := ColorRect.new()
	bg.color = Color("161329")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_theme_stylebox_override("panel",skin("201c36",24,16))
	var box := VBoxContainer.new()
	card.add_child(box)
	box.layout_direction = Control.LAYOUT_DIRECTION_RTL
	box.add_theme_constant_override("separation",12)
	var head := HBoxContainer.new()
	box.add_child(head)
	var headings := VBoxContainer.new()
	headings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(headings)
	headings.add_child(caption("پشتیبانی چینو",32,"faf5ff"))
	headings.add_child(caption("گفت‌وگوی خصوصی با تیم بازی",20,"c3bade"))
	var back := Button.new()
	button_style(back,"بازگشت","403953")
	head.add_child(back)
	back.pressed.connect(queue_free)
	box.add_child(HSeparator.new())
	box.add_child(scroll)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",12)
	status = caption("در حال دریافت پیام‌ها…",19,"c8bfdb")
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(status)
	var row := HBoxContainer.new()
	box.add_child(row)
	row.layout_direction = Control.LAYOUT_DIRECTION_LTR
	draft.layout_direction = Control.LAYOUT_DIRECTION_LTR
	draft.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	draft.text_direction = Control.TEXT_DIRECTION_RTL
	draft.placeholder_text = "پیامت را بنویس…"
	draft.max_length = 1000
	draft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	draft.add_theme_stylebox_override("normal",skin("332c49",18,14))
	draft.add_theme_font_size_override("font_size",24)
	row.add_child(draft)
	button_style(send,"ارسال","6850b8")
	row.add_child(send)
	send.pressed.connect(_send)
	draft.text_submitted.connect(func(_s): _send())
	var timer := Timer.new()
	add_child(timer)
	timer.timeout.connect(_refresh)
	timer.start(6)
	_refresh()

func _process(_delta: float) -> void:
	if not OS.has_feature("android"): return
	var kb := DisplayServer.virtual_keyboard_get_height()
	var t := get_screen_transform()
	var keyboard_top := float(DisplayServer.screen_get_position().y + DisplayServer.screen_get_size().y - kb)
	var inset := 0.0
	if kb > 0 and t.y.y > 0.0:
		inset = clampf((t * Vector2(0,get_visible_rect().size.y)).y - keyboard_top,0,get_visible_rect().size.y * t.y.y) / t.y.y
	card.offset_bottom = -ceilf(inset)

func bubble(item: Dictionary) -> void:
	var mine := int(item.staff) == 0
	var row := HBoxContainer.new()
	list.add_child(row)
	row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	var gap := Control.new()
	gap.custom_minimum_size.x = 64
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not mine: row.add_child(gap)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",skin("463768" if mine else "24464b",18,12))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = 5
	row.add_child(panel)
	if mine: row.add_child(gap)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(caption("شما" if mine else "پشتیبانی چینو",18,"e1c8ff" if mine else "9de6d9"))
	var body := caption(str(item.body),23,"ffffff")
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(body)

func _refresh() -> void:
	if account != Api.token: queue_free(); return
	if reading: return
	reading = true
	var r: Dictionary = await Api._request("support/messages",HTTPClient.METHOD_GET)
	reading = false
	if account != Api.token: queue_free(); return
	if not r.ok:
		status.text = "پیام‌ها دریافت نشدند؛ دوباره تلاش می‌کنیم."
		return
	var rows: Array = r.data.get("messages",[])
	var newest := 0 if rows.is_empty() else int(rows.back().id)
	if newest != last_id:
		var bar := scroll.get_v_scroll_bar()
		var follow := last_id < 0 or bar.value >= bar.max_value - bar.page - 20
		last_id = newest
		for child in list.get_children(): list.remove_child(child); child.queue_free()
		for item in rows: bubble(item)
		if follow and not rows.is_empty(): scroll.ensure_control_visible.call_deferred(list.get_child(-1))
	if not sending and status.text != "ارسال تأیید نشد؛ دوباره تلاش کن.":
		status.text = "اولین پیامت را برای تیم چینو بنویس." if rows.is_empty() else "آخرین پیام‌های گفت‌وگو"

func _send() -> void:
	var s := draft.text.strip_edges()
	if sending or s.is_empty() or account != Api.token: return
	sending = true
	send.disabled = true
	draft.editable = false
	status.text = "در حال ارسال…"
	var r: Dictionary = await Api._request("support/messages",HTTPClient.METHOD_POST,{"body":s})
	sending = false
	send.disabled = false
	draft.editable = true
	if r.ok:
		draft.clear()
		status.text = "ارسال شد."
		_refresh()
	else:
		status.text = "ارسال تأیید نشد؛ دوباره تلاش کن."
