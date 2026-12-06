extends RefCounted
## Сборка аватара из частей `user_avatar`.
##
## Каждая часть — SWF 50x50, нарисованный в общей системе координат.
## Мы растеризуем SVG-кадры в 4x, красим части тела в цвет пользователя,
## складываем слоями по LayerID и обрезаем по содержимому.

const Location = preload("res://scripts/core/Location.gd")
const TEX_ROOT := "res://assets/textures/rfl/fs/"
## Кадр части — 50x50, но содержимое выходит за рамку.
## Расширяем viewBox, чтобы вернуть отрицательные координаты.
const PAD := 100.0
const FRAME := 50.0

static var _cache: Dictionary = {}


## Возвращает {texture, size, parts} или {} если собрать не удалось.
static func compose(profile_xml: String, raster_scale: float = 4.0) -> Dictionary:
	var key := _key(profile_xml, raster_scale)
	if _cache.has(key):
		return _cache[key]

	var parts := Location.parse_avatar(profile_xml)
	if parts.is_empty():
		_cache[key] = {}
		return {}

	var span := (PAD * 2.0 + FRAME) * raster_scale
	var canvas := Image.create(int(span), int(span), false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var origin := Vector2i(int(PAD * raster_scale), int(PAD * raster_scale))
	var drawn := 0

	for item in parts:
		var mr := int(item.get("MediaResourceID", 0))
		var path := _svg_path(mr)
		if path == "":
			continue
		var img := Image.new()
		var svg := _expand_svg(FileAccess.get_file_as_string(path))
		if img.load_svg_from_string(svg, raster_scale) != OK:
			continue
		if int(item.get("IsBodyPart", "0")) == 1 and item.has("ColorValue"):
			_tint(img, int(item["ColorValue"]))
		canvas.blend_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), origin)
		drawn += 1

	if drawn == 0:
		_cache[key] = {}
		return {}

	var used := canvas.get_used_rect()
	if used.size.x < 1 or used.size.y < 1:
		_cache[key] = {}
		return {}
	var cropped := canvas.get_region(used)
	var out := {
		"image": cropped,
		"texture": ImageTexture.create_from_image(cropped),
		"size": Vector2(cropped.get_width(), cropped.get_height()),
		"parts": drawn,
		"scale": raster_scale,
	}
	_cache[key] = out
	return out


static func _expand_svg(svg: String) -> String:
	var tag := svg.find("<svg")
	if tag < 0:
		return svg
	var end := svg.find(">", tag)
	if end < 0:
		return svg
	var head := svg.substr(0, end)
	head = head.replace('width="50.0px"', 'width="250.0px"')
	head = head.replace('height="50.0px"', 'height="250.0px"')
	head += ' viewBox="-100 -100 250 250"'
	return head + svg.substr(end)


static func _svg_path(mr: int) -> String:
	var res: Node = Engine.get_main_loop().root.get_node_or_null("ResMap")
	if res == null:
		return ""
	var p: String = res.texture_path(mr)
	if p == "" or p.get_extension().to_lower() != "svg":
		return ""
	return p


static func _tint(img: Image, rgb: int) -> void:
	var r := float((rgb >> 16) & 0xFF) / 255.0
	var g := float((rgb >> 8) & 0xFF) / 255.0
	var b := float(rgb & 0xFF) / 255.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a <= 0.0:
				continue
			c.r *= r
			c.g *= g
			c.b *= b
			img.set_pixel(x, y, c)


static func _key(xml: String, scale: float) -> String:
	return "%d@%.1f:%s" % [xml.length(), scale, xml.md5_text()]
