extends Button
var partner: String
var notify: Callable
var pick_button := Button.new()
var draft := PackedByteArray()
var ticket := ""
var native: Object

func _ready() -> void:
	text = "فعال‌سازی عکس · ۵۰۰ سکه"
	disabled = true
	pick_button.text = "عکس"
	pick_button.hide()
	pick_button.pressed.connect(_pick)
	pressed.connect(_ask_unlock)
	var r: Dictionary = await Api._request("photo-chat/state",HTTPClient.METHOD_GET)
	if r.ok: _active(r.data.get("active",false))

func _active(on: bool) -> void:
	disabled = on
	pick_button.visible = on
	if on: text = "عکس فعال است"

func _dialog(title_text: String) -> ConfirmationDialog:
	var d := ConfirmationDialog.new()
	d.title = title_text
	add_child(d)
	d.visibility_changed.connect(func():
		if not d.visible: d.queue_free())
	return d

func _ask_unlock() -> void:
	var d := _dialog("فعال‌سازی عکس با ۵۰۰ سکه؟")
	d.confirmed.connect(func():
		disabled = true
		var r: Dictionary = await Api._request("photo-chat/unlock",HTTPClient.METHOD_POST)
		_active(r.ok)
		if not r.ok: notify.call(r.data.get("message","خرید انجام نشد.")))
	d.popup_centered()

func _pick() -> void:
	if not draft.is_empty():
		_preview()
		return
	if Engine.has_singleton("CheenoPicker"):
		native = Engine.get_singleton("CheenoPicker")
		# Profile selection reconnects its handlers on every explicit profile pick.
		for sig_name in ["photo_picked","photo_failed"]:
			for entry in native.get_signal_connection_list(sig_name):
				var cb: Callable = entry.callable
				if cb.get_method() in [&"_on_native_photo",&"_on_native_fail"]: native.disconnect(sig_name,cb)
		pick_button.disabled = true
		native.connect("photo_picked",_picked)
		native.connect("photo_failed",_failed)
		native.call("pick")
	else:
		var f := FileDialog.new()
		add_child(f)
		f.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		f.access = FileDialog.ACCESS_FILESYSTEM
		f.filters = PackedStringArray(["*.jpg,*.jpeg,*.png,*.webp ; Images"])
		f.file_selected.connect(func(path): _decode(FileAccess.get_file_as_bytes(path)); f.queue_free())
		f.canceled.connect(f.queue_free)
		f.popup_centered_ratio(0.8)

func _disconnect_picker() -> void:
	if native:
		if native.is_connected("photo_picked",_picked): native.disconnect("photo_picked",_picked)
		if native.is_connected("photo_failed",_failed): native.disconnect("photo_failed",_failed)

func _exit_tree() -> void:
	_disconnect_picker()

func _failed(_why: String) -> void:
	_disconnect_picker()
	pick_button.disabled = false

func _picked(b64: String) -> void:
	_failed("")
	_decode(Marshalls.base64_to_raw(b64))

func _decode(raw: PackedByteArray) -> void:
	var img := Image.new()
	if raw.size()>10000000 or (img.load_jpg_from_buffer(raw)!=OK and img.load_png_from_buffer(raw)!=OK and img.load_webp_from_buffer(raw)!=OK):
		notify.call("تصویر قابل استفاده نیست.")
		return
	var scale_factor := minf(1.0,960.0/maxi(img.get_width(),img.get_height()))
	if scale_factor < 1: img.resize(maxi(1,roundi(img.get_width()*scale_factor)),maxi(1,roundi(img.get_height()*scale_factor)))
	draft = img.save_jpg_to_buffer(0.78)
	ticket = Crypto.new().generate_random_bytes(16).hex_encode()
	_preview()

func _texture(d: Window, img: Image) -> void:
	var t := TextureRect.new()
	t.texture = ImageTexture.create_from_image(img)
	t.custom_minimum_size = Vector2(270,250)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d.add_child(t)

func _preview() -> void:
	var img := Image.new()
	if img.load_jpg_from_buffer(draft)!=OK: return
	var d := _dialog("ارسال عکس · ۲۰ سکه")
	_texture(d,img)
	d.canceled.connect(func(): draft.clear())
	d.confirmed.connect(_send)
	d.popup_centered()

func _send() -> void:
	pick_button.disabled = true
	var r: Dictionary = await Api._request("photo-chat/send",HTTPClient.METHOD_POST,{"ticket":ticket,"jpg":Marshalls.raw_to_base64(draft),"to":partner})
	pick_button.disabled = false
	if r.ok: draft.clear()
	notify.call("عکس ارسال شد." if r.ok else r.data.get("message","ارسال تأیید نشد."))

func view(mid: int) -> void:
	var r: Dictionary = await Api._request("photo-chat/view&id=%d"%mid,HTTPClient.METHOD_GET)
	var img := Image.new()
	if not r.ok or img.load_jpg_from_buffer(Marshalls.base64_to_raw(str(r.data.get("jpg",""))))!=OK:
		notify.call("عکس در دسترس نیست.")
		return
	var d := AcceptDialog.new()
	d.title = "عکس خصوصی"
	add_child(d)
	_texture(d,img)
	d.visibility_changed.connect(func():
		if not d.visible: d.queue_free())
	d.popup_centered()
