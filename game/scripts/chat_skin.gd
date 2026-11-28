extends RefCounted

const MIC := '<rect x="9" y="2" width="6" height="13" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v4m-4 0h8"/>'
const PHOTO := '<rect x="2" y="3" width="20" height="18" rx="4"/><circle cx="8" cy="9" r="1.5"/><path d="m3 18 5-5 4 3 4-6 6 7"/>'
const SEND := '<path d="m3 11 18-8-5 18-5-7-8-3Zm8 3 6-7"/>'
const STOP := '<rect x="5" y="5" width="14" height="14" rx="3"/>'
const CROSS := '<path d="m6 6 12 12M18 6 6 18"/>'
static var icons := {}
static func glyph(path: String) -> Texture2D:
	if not icons.has(path):
		var im := Image.new()
		im.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="26" height="26" viewBox="0 0 24 24"><g fill="none" stroke="white" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round">'+path+'</g></svg>')
		icons[path] = ImageTexture.create_from_image(im)
	return icons[path]

static func skin(b: Button, base: Color, w: float, h: float, path := "") -> void:
	for state in ["normal","hover","pressed","disabled","focus"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(20)
		s.set_border_width_all(1)
		s.set_content_margin_all(6)
		s.bg_color = base.lightened(0.09) if state=="hover" else (base.darkened(0.22) if state in ["pressed","disabled"] else base)
		s.border_color = base.lightened(0.32)
		if state=="focus":
			s.draw_center = false
			s.border_color = Color("e2d6ff")
			s.set_border_width_all(2)
		b.add_theme_stylebox_override(state,s)
	for c in ["font_color","font_disabled_color","icon_disabled_color"]: b.add_theme_color_override(c,Color.WHITE)
	b.add_theme_font_size_override("font_size",20)
	b.add_theme_constant_override("h_separation",8)
	b.custom_minimum_size = Vector2(w,h)
	if path!="": b.icon = glyph(path)
