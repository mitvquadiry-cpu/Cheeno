extends Window

var history := TextEdit.new()
var draft := LineEdit.new()
var send := Button.new()
var status := Label.new()
var reading := false
var sending := false
var last_id := -1
var account := ""

func _ready() -> void:
	title = "گفت‌وگو با پشتیبانی چینو"
	transient = true
	exclusive = true
	account = Api.token
	close_requested.connect(queue_free)
	var box := VBoxContainer.new()
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.add_theme_constant_override("separation",10)
	box.layout_direction = Control.LAYOUT_DIRECTION_RTL
	history.editable = false
	history.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history.add_theme_font_size_override("font_size",24)
	box.add_child(history)
	box.add_child(status)
	draft.placeholder_text = "پیام خود را بنویس…"
	draft.max_length = 1000
	draft.custom_minimum_size.y = 60
	box.add_child(draft)
	var row := HBoxContainer.new()
	box.add_child(row)
	send.text = "ارسال پیام"
	row.add_child(send)
	var back := Button.new()
	back.text = "بازگشت به بازی"
	row.add_child(back)
	for b in [back,send]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 62
	back.pressed.connect(queue_free)
	send.pressed.connect(_send)
	draft.text_submitted.connect(func(_s): _send())
	var timer := Timer.new()
	add_child(timer)
	timer.timeout.connect(_refresh)
	timer.start(6)
	_refresh()

func _refresh() -> void:
	if account != Api.token:
		queue_free()
		return
	if reading: return
	reading = true
	var r: Dictionary = await Api._request("support/messages",HTTPClient.METHOD_GET)
	reading = false
	if account != Api.token: queue_free(); return
	if not r.ok:
		status.text = "گفت‌وگو دریافت نشد؛ اتصال و ورود به حساب را بررسی کن."
		return
	var lines := PackedStringArray()
	var newest := 0
	for item in r.data.get("messages",[]):
		newest = int(item.id)
		lines.append(("پشتیبانی" if int(item.staff) == 1 else "شما") + ": " + str(item.body))
	if newest != last_id:
		last_id = newest
		history.text = "هنوز پیامی نداری؛ اولین پیام را بنویس." if lines.is_empty() else "\n\n".join(lines)
		history.set_caret_line(history.get_line_count()-1)

func _send() -> void:
	var s := draft.text.strip_edges()
	if sending or s.is_empty() or account != Api.token: return
	sending = true
	send.disabled = true
	draft.editable = false
	var r: Dictionary = await Api._request("support/messages",HTTPClient.METHOD_POST,{"body":s})
	sending = false
	send.disabled = false
	draft.editable = true
	if r.ok:
		draft.clear()
		status.text = "ارسال شد."
		_refresh()
	else:
		status.text = str(r.data.get("message","ارسال تأیید نشد؛ متن پیام حفظ شد."))
