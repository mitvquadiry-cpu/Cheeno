extends Button
const Paint := preload("res://scripts/chat_skin.gd")
var partner: String
var notify: Callable
var pick_button := Button.new()
var draft := PackedByteArray()
var ticket := ""
var native: Object
var active_timers := {}
const Compose := preload("res://scripts/photo_compose.gd")

func _ready() -> void:
	text = "عکس · ۵۰۰ سکه"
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
	if on: text = "عکس فعال"

func _dialog(title_text: String) -> ConfirmationDialog:
	var d := ConfirmationDialog.new()
	d.title = "عکس خصوصی"
	d.dialog_text = title_text
	d.get_label().horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.get_label().add_theme_font_size_override("font_size",22)
	d.min_size = Vector2i(360,180)
	d.ok_button_text = "تأیید"
	d.cancel_button_text = "لغو"
	Paint.skin(d.get_ok_button(),Color("176f7c"),98,52)
	Paint.skin(d.get_cancel_button(),Color("594478"),98,52)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("2b2147")
	panel.set_corner_radius_all(18)
	panel.set_content_margin_all(16)
	d.add_theme_stylebox_override("panel",panel)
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
	if _why=="too large": notify.call("حجم عکس بیشتر از ۲۵ مگابایت است؛ نسخهٔ کوچک‌تر را انتخاب کن.")
	elif _why not in ["cancel",""]: notify.call("فایل باز نشد؛ یک عکس ذخیره‌شده روی گوشی انتخاب کن.")
	_disconnect_picker()
	pick_button.disabled = false

func _picked(b64: String) -> void:
	_failed("")
	_decode(Marshalls.base64_to_raw(b64))

func _load_camera_jpeg(img: Image, raw: PackedByteArray) -> Error:
	var err := img.load_jpg_from_buffer(raw)
	if err == OK or raw.size() < 6 or raw[0] != 255 or raw[1] != 216: return err
	# Some camera encoders end the last MCU interval with RSTn immediately
	# before EOI, then append vendor metadata. Retry a copy without that RST.
	for i in range(raw.size()-2, maxi(2,raw.size()-65536), -1):
		if raw[i] == 255 and raw[i+1] == 217 and raw[i-2] == 255 and raw[i-1] >= 208 and raw[i-1] <= 215:
			var copy := raw.slice(0,i)
			copy[i-1] = 217
			return img.load_jpg_from_buffer(copy)
	return err

func _decode(raw: PackedByteArray) -> void:
	var img := Image.new()
	if raw.size()>25*1024*1024:
		notify.call("حجم عکس بیشتر از ۲۵ مگابایت است؛ نسخهٔ کوچک‌تر را انتخاب کن.")
		return
	if raw.is_empty():
		notify.call("فایل خالی است یا از گالری خوانده نشد.")
		return
	if _load_camera_jpeg(img,raw)!=OK and img.load_png_from_buffer(raw)!=OK and img.load_webp_from_buffer(raw)!=OK and img.load_bmp_from_buffer(raw)!=OK:
		if raw.size() >= 3 and raw[0] == 255 and raw[1] == 216 and raw[2] == 255:
			notify.call("فایل نشانۀ JPEG دارد، اما بازی نتوانست آن را باز کند. در گالری یک کپی تازه ذخیره کن.")
		else:
			notify.call("تصویر دریافتی قابل خواندن نیست (کد %s)." % raw.slice(0,mini(12,raw.size())).hex_encode())
		return
	var scale_factor := minf(1.0,960.0/maxi(img.get_width(),img.get_height()))
	if scale_factor < 1: img.resize(maxi(1,roundi(img.get_width()*scale_factor)),maxi(1,roundi(img.get_height()*scale_factor)))
	draft = img.save_jpg_to_buffer(0.78)
	while draft.size()>786432:
		img.resize(maxi(1,img.get_width()*3/4),maxi(1,img.get_height()*3/4))
		draft = img.save_jpg_to_buffer(0.74)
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
	var d := Compose.new()
	add_child(d)
	d.canceled.connect(func(): draft.clear())
	d.submit.connect(_send)
	d.compose(img)

func _send(seconds: int) -> void:
	pick_button.disabled = true
	var path := "photo-chat/send-timed" if seconds > 0 else "photo-chat/send"
	var r: Dictionary = await Api._request(path,HTTPClient.METHOD_POST,{"ticket":ticket,"jpg":Marshalls.raw_to_base64(draft),"to":partner,"seconds":seconds})
	pick_button.disabled = false
	if r.ok: draft.clear()
	notify.call("عکس ارسال شد." if r.ok else r.data.get("message","ارسال تأیید نشد."))

func view_inline(mid: int, body: VBoxContainer, btn: Button) -> void:
	var shown := body.get_node_or_null("Picture")
	if shown:
		body.remove_child(shown)
		shown.queue_free()
		btn.text = "دیدن عکس"
		return
	btn.disabled = true
	btn.text = "در حال دریافت…"
	var start := Time.get_ticks_msec()
	var wall := Time.get_unix_time_from_system()
	var r: Dictionary = await Api._request("photo-chat/view3&id=%d"%mid,HTTPClient.METHOD_GET)
	if not is_instance_valid(btn) or not btn.is_inside_tree(): return
	btn.disabled = false
	var img := Image.new()
	if int(r.get("code",0)) in [410,403]:
		btn.text = "عکس منقضی شد" if int(r.code)==410 else "ویژهٔ گیرنده"
		btn.disabled = true
		return
	if not r.ok or img.load_jpg_from_buffer(Marshalls.base64_to_raw(str(r.data.get("jpg",""))))!=OK:
		btn.text = "دریافت نشد · تلاش دوباره"
		return
	var picture := TextureRect.new()
	picture.name = "Picture"
	var factor := minf(340.0/img.get_width(),400.0/img.get_height())
	picture.custom_minimum_size = Vector2(img.get_width(),img.get_height())*factor
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.texture = ImageTexture.create_from_image(img)
	body.add_child(picture)
	body.move_child(picture,0)
	var enlarge := Button.new()
	enlarge.flat = true
	enlarge.modulate.a = 0
	enlarge.tooltip_text = "نمایش تمام‌صفحه"
	picture.add_child(enlarge)
	enlarge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	enlarge.pressed.connect(func(): _fullscreen(picture.texture,mid))
	btn.text = "بستن عکس"
	var left := int(r.data.get("remaining",0))
	if left > 0:
		active_timers[mid] = {"btn":btn,"body":body,"until":start+left*1000,"wall":wall+left}
		_process(0)

func _process(_dt: float) -> void:
	for mid in active_timers.keys():
		var a: Dictionary = active_timers[mid]
		var left := ceili(minf((int(a.until)-Time.get_ticks_msec())/1000.0,float(a.wall)-Time.get_unix_time_from_system()))
		var full := get_node_or_null("PhotoFullscreen")
		if full and full.get_meta("mid")!=mid: full=null
		if left > 0:
			var count := Compose.digits(left) + " ثانیه"
			if is_instance_valid(a.btn): a.btn.text = ("بستن · " if a.body.has_node("Picture") else "دیدن · ") + count
			if full: full.get_node("Backdrop/Close").text = "بازگشت · " + count
			continue
		active_timers.erase(mid)
		if full: full.hide(); full.queue_free()
		if is_instance_valid(a.body):
			var pic = a.body.get_node_or_null("Picture")
			if pic: pic.hide(); pic.queue_free()
		if is_instance_valid(a.btn): a.btn.text = "عکس منقضی شد"; a.btn.disabled = true

func _fullscreen(tex: Texture2D, mid: int) -> void:
	if has_node("PhotoFullscreen"): return
	var layer_ui := CanvasLayer.new()
	layer_ui.set_meta("mid",mid)
	layer_ui.name = "PhotoFullscreen"
	layer_ui.layer = 110
	add_child(layer_ui)
	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.color = Color.BLACK
	layer_ui.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen := TextureRect.new()
	screen.texture = tex
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var close := Button.new()
	close.name = "Close"
	close.text = "بازگشت به چت"
	Paint.skin(close,Color("176f7c"),170,60)
	bg.add_child(close)
	close.position = Vector2(18,24)
	close.pressed.connect(layer_ui.queue_free)
	close.grab_focus()
