extends HBoxContainer

const Paint := preload("res://scripts/chat_skin.gd")
const RATE := 8000
const LIMIT := 480000
var partner: String
var notify: Callable
var header := Button.new()
var action := Button.new()
var discard := Button.new()
var mode := "load"
var mic: AudioStreamPlayer
var speaker := AudioStreamPlayer.new()
var capture: AudioEffectCapture
var pcm := PackedByteArray()
var ticket := ""
var phase := 0
var total := 0.0
var count := 0
var hz := 44100
var started := 0
var serial := 0
var bus_name: StringName

func _ready() -> void:
	bus_name = StringName("VoiceNote%d" % get_instance_id())
	add_child(header)
	header.pressed.connect(_pressed)
	add_child(action)
	add_child(discard)
	add_child(speaker)
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b in [action, discard]:
		b.add_theme_font_size_override("font_size", 22)
	discard.text = "لغو"
	discard.hide()
	discard.pressed.connect(cancel)
	action.pressed.connect(_pressed)
	_state("load", "پیام صوتی…")
	var r: Dictionary = await Api._request("voice/state", HTTPClient.METHOD_GET)
	if not r.ok:
		_state("load", "پیام صوتی در دسترس نیست")
	elif r.data.get("active", false):
		_idle()
	else:
		_state("unlock", "فعال‌سازی وویس · ۵۰۰ سکه")

func _state(m: String, title: String) -> void:
	mode = m
	header.text = ("صدا · ۵۰۰ سکه" if m=="unlock" else ("خرید · ۵۰۰ سکه؟" if m=="confirm" else title)) if m in ["load","unlock","confirm"] else "وویس فعال"
	header.tooltip_text = title
	header.disabled = not m in ["unlock","confirm"]
	action.visible = m in ["idle","draft","record"]
	action.tooltip_text = "ضبط وویس · ارسال ۱۰ سکه" if m=="idle" else title
	action.text = "۱۰ سکه" if m=="draft" else ""
	action.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER if m=="idle" else HORIZONTAL_ALIGNMENT_LEFT
	action.icon = Paint.glyph(Paint.SEND if m=="draft" else (Paint.STOP if m=="record" else Paint.MIC))
	action.disabled = mode == "load"
	discard.visible = mode in ["confirm", "record", "draft"]

func _idle() -> void:
	_state("idle", "ضبط")

func cancel() -> void:
	if mode == "confirm":
		_state("unlock", "فعال‌سازی وویس · ۵۰۰ سکه")
	elif mode in ["record", "draft"]:
		_cleanup()
		pcm.clear()
		_idle()

func _pressed() -> void:
	match mode:
		"unlock": _state("confirm", "تأیید خرید یک‌باره · ۵۰۰ سکه")
		"confirm":
			_state("load", "در حال فعال‌سازی…")
			var r: Dictionary = await Api._request("voice/unlock", HTTPClient.METHOD_POST)
			if r.ok: _idle()
			else:
				_state("unlock", "فعال‌سازی وویس · ۵۰۰ سکه")
				notify.call(r.data.get("message", "فعال‌سازی انجام نشد."))
		"idle": _start()
		"record": _finish()
		"draft":
			_state("load", "در حال ارسال…")
			var r: Dictionary = await Api._request("voice/send", HTTPClient.METHOD_POST, {"to":partner,"pcm":Marshalls.raw_to_base64(pcm),"ticket":ticket})
			if r.ok:
				pcm.clear()
				_idle()
				notify.call("وویس ارسال شد · موجودی: %d سکه" % int(r.data.get("balance",0)))
			else:
				_state("draft", "تلاش دوباره برای ارسال · ۱۰ سکه")
				notify.call(r.data.get("message", "ارسال تأیید نشد."))

func _start() -> void:
	if OS.get_name() == "Android" and not "android.permission.RECORD_AUDIO" in OS.get_granted_permissions():
		OS.request_permission("RECORD_AUDIO")
		notify.call("بعد از اجازهٔ میکروفون، دوباره ضبط را بزن.")
		return
	serial += 1
	speaker.stop()
	hz = int(AudioServer.get_mix_rate())
	phase = 0
	total = 0.0
	count = 0
	pcm.clear()
	ticket = Crypto.new().generate_random_bytes(16).hex_encode()
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	capture = AudioEffectCapture.new()
	capture.buffer_length = 0.5
	AudioServer.add_bus_effect(idx, capture)
	AudioServer.set_bus_mute(idx, true)
	mic = AudioStreamPlayer.new()
	mic.stream = AudioStreamMicrophone.new()
	mic.bus = bus_name
	add_child(mic)
	mic.play()
	started = Time.get_ticks_msec()
	_state("record", "توقف ضبط · ۰:۰۰")

func _process(_dt: float) -> void:
	if mode != "record": return
	var n := capture.get_frames_available()
	if n > 0:
		for f in capture.get_buffer(n):
			total += (f.x + f.y) * 0.5
			count += 1
			phase += RATE
			if phase >= hz:
				phase -= hz
				pcm.append(clampi(roundi(total / count * 127), -128, 127) & 255)
				total = 0.0
				count = 0
				if pcm.size() >= LIMIT: break
	var elapsed := Time.get_ticks_msec() - started
	action.text = "%02d:%02d" % [int(elapsed/60000),int(elapsed/1000)%60]
	if elapsed >= 60000 or pcm.size() >= LIMIT: _finish()

func _finish() -> void:
	_cleanup()
	if pcm.size() < 800 or pcm.count(0) == pcm.size():
		pcm.clear()
		_idle()
		notify.call("صدایی ضبط نشد؛ سکه‌ای کم نشد.")
	else: _state("draft", "ارسال · ۱۰ سکه")

func listen(mid: int) -> void:
	if mode == "record": return
	serial += 1
	var s := serial
	speaker.stop()
	var r: Dictionary = await Api._request("voice/listen&id=%d" % mid, HTTPClient.METHOD_GET)
	if s != serial: return
	if not r.ok:
		notify.call("پخش وویس ممکن نشد.")
		return
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_8_BITS
	w.mix_rate = RATE
	w.data = Marshalls.base64_to_raw(str(r.data.get("pcm", "")))
	speaker.stream = w
	speaker.play()

func interrupt() -> void:
	serial += 1
	speaker.stop()
	if mode == "record": cancel()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready(): interrupt()

func _cleanup() -> void:
	if is_instance_valid(mic):
		mic.stop()
		mic.queue_free()
		mic = null
	var idx := AudioServer.get_bus_index(bus_name)
	if idx > 0: AudioServer.remove_bus(idx)
	capture = null

func _exit_tree() -> void:
	_cleanup()
