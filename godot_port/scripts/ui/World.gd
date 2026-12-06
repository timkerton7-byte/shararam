extends Control
## Мир: локация из ответа `_LG`, объекты по координатам, аватар и HUD.

const Location = preload("res://scripts/core/Location.gd")
const WORLD_SIZE := Vector2(800, 480)
const HUD_H := 92.0

var _world: Control
var _bg: Sprite2D
var _markers: Node2D
var _hud: Label
var _sub: Label
var _log: RichTextLabel
var _status: Label
var _tooltip: Label
var _hints: Array = []
var _layout_scale := 1.0


func _ready() -> void:
	_build_ui()
	var offline := OS.get_environment("SHARARAM_LOCATION_FILE")
	if offline != "" and FileAccess.file_exists(offline):
		Net.location_xml = FileAccess.get_file_as_string(offline)
		Net.location_attrs = Location.parse(Net.location_xml).attrs
		_status.text = "Офлайн-локация: " + str(Net.location_attrs.get("Name", offline))
	var prof := OS.get_environment("SHARARAM_PROFILE_FILE")
	if prof != "" and FileAccess.file_exists(prof):
		Net.profile_xml = FileAccess.get_file_as_string(prof)
		Net.profile = _first_element_attrs(Net.profile_xml, "user")
	Net.location_ready.connect(_on_location)
	Net.profile_ready.connect(_on_profile)
	Net.event_received.connect(_on_event)
	Net.closed.connect(_on_closed)
	Net.login_state.connect(_on_state)

	if Net.location_xml != "":
		_render()
	else:
		_status.text = "Ожидание локации..."
		Net.request_location()

	if OS.get_environment("SHARARAM_RENDER_ASSETS") != "":
		call_deferred("_render_assets")

	if OS.get_environment("SHARARAM_SCREENSHOT") != "":
		_take_screenshot()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.09)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Control с clip_contents — чтобы спрайты объектов не вылезали в HUD.
	_world = Control.new()
	_world.size = WORLD_SIZE
	_world.clip_contents = true
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_world)

	_bg = Sprite2D.new()
	_bg.centered = false
	_world.add_child(_bg)

	_markers = Node2D.new()
	_world.add_child(_markers)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)

	_hud = Label.new()
	_hud.add_theme_font_size_override("font_size", 18)
	v.add_child(_hud)

	_sub = Label.new()
	_sub.add_theme_font_size_override("font_size", 13)
	v.add_child(_sub)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)

	var refresh := Button.new()
	refresh.text = "Обновить локацию"
	refresh.pressed.connect(func(): Net.request_location())
	row.add_child(refresh)

	var render_btn := Button.new()
	render_btn.text = "Отрендерить ассеты"
	render_btn.pressed.connect(_render_assets)
	row.add_child(render_btn)

	var assets := Button.new()
	assets.text = "Ассеты"
	assets.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/Main.tscn"))
	row.add_child(assets)

	_status = Label.new()
	row.add_child(_status)

	_tooltip = Label.new()
	_tooltip.visible = false
	_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip.add_theme_font_size_override("font_size", 12)
	_tooltip.add_theme_color_override("font_color", Color(1, 1, 1))
	_tooltip.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_tooltip.add_theme_constant_override("shadow_offset_x", 1)
	_tooltip.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_tooltip)

	_log = RichTextLabel.new()
	_log.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_log.offset_top = -118
	_log.offset_left = 8
	_log.offset_right = -8
	_log.offset_bottom = -6
	_log.scroll_following = true
	_log.add_theme_font_size_override("font_size", 12)
	add_child(_log)

	resized.connect(_apply_layout)
	_apply_layout()


func _apply_layout() -> void:
	var avail := size.y - HUD_H - 128
	_layout_scale = minf(size.x / WORLD_SIZE.x, avail / WORLD_SIZE.y)
	_layout_scale = maxf(_layout_scale, 0.2)
	_world.scale = Vector2(_layout_scale, _layout_scale)
	_world.position = Vector2(
		(size.x - WORLD_SIZE.x * _layout_scale) * 0.5,
		HUD_H + maxf(0.0, (avail - WORLD_SIZE.y * _layout_scale) * 0.5))


func _process(_delta: float) -> void:
	if _tooltip == null or _hints.is_empty():
		if _tooltip != null:
			_tooltip.visible = false
		return
	var mp := _world.get_local_mouse_position()
	var best: Dictionary = {}
	var best_d := 46.0
	for h in _hints:
		var d: float = mp.distance_to(h.pos)
		if d < best_d:
			best_d = d
			best = h
	if best.is_empty():
		_tooltip.visible = false
		return
	_tooltip.text = str(best.text)
	_tooltip.position = _world.position + best.pos * _layout_scale + Vector2(12, -8)
	_tooltip.visible = true


## Запускает render_live.py из корня проекта и перерисовывает мир.
func _render_assets() -> void:
	if Net.location_xml == "":
		_status.text = "Сначала получите локацию"
		return
	_status.text = "Рендерю ассеты (может занять минуту)..."
	# Godot читает stdout дочернего процесса в системной кодировке Windows.
	OS.set_environment("PYTHONIOENCODING", "cp1251")
	var script := ProjectSettings.globalize_path("res://").path_join("..").path_join("render_live.py")
	var out: Array = []
	var code := OS.execute("python", [script], out, true)
	var text := "" if out.is_empty() else str(out[0])
	_log_line("render_live.py: код %d" % code)
	if text != "":
		_log_line(text.substr(0, 400))
	_status.text = "Ассеты обновлены" if code == 0 else "Ошибка рендера, код %d" % code
	_render()


func _on_state(text: String) -> void:
	if _status != null:
		_status.text = text
	_log_line(text)


func _on_profile(p: Dictionary) -> void:
	_update_hud()
	# Профиль с аватаром может прийти после локации — перерисовываем мир.
	if Net.location_xml != "" and _markers.get_child_count() > 0:
		_render()


func _on_location(attrs: Dictionary, _xml: String) -> void:
	_render()


func _on_event(name: String, values: Array) -> void:
	var first = values[0] if values.size() > 0 else null
	_log_line("%s %s" % [name, _short(first)])
	if name == "_LS":
		_update_hud()


func _on_closed(code: int, reason: String) -> void:
	_status.text = "Соединение закрыто: %d %s" % [code, reason]


func _render() -> void:
	for c in _markers.get_children():
		c.queue_free()
	_hints.clear()
	var data := Location.parse(Net.location_xml)
	var attrs: Dictionary = data.attrs
	if attrs.is_empty():
		_status.text = "Локация не разобрана"
		return
	_draw_background(attrs, int(data.default_mr))

	var objs: Array = data.objects
	for o in objs:
		_draw_object(o)
	_draw_avatar()

	_update_hud()
	_status.text = "Объектов: %d" % objs.size()
	_log_line("Локация %s: %s, объектов %d" % [
		str(attrs.get("ID", "?")), str(attrs.get("Name", "?")), objs.size()])


func _draw_background(attrs: Dictionary, default_mr: int) -> void:
	var tex := ResMap.texture(int(str(attrs.get("MediaResourceID", "0"))))
	if tex == null:
		tex = ResMap.texture(default_mr)
	if tex != null:
		_bg.texture = tex
		var ts := tex.get_size()
		_bg.scale = Vector2(WORLD_SIZE.x / ts.x, WORLD_SIZE.y / ts.y)
	else:
		_bg.texture = _placeholder_texture()
		_bg.scale = Vector2.ONE


func _placeholder_texture() -> Texture2D:
	var img := Image.create(int(WORLD_SIZE.x), int(WORLD_SIZE.y), false, Image.FORMAT_RGB8)
	var top := Color(0.13, 0.20, 0.30)
	var bottom := Color(0.24, 0.34, 0.24)
	for y in int(WORLD_SIZE.y):
		var k := float(y) / WORLD_SIZE.y
		img.fill_rect(Rect2i(0, y, int(WORLD_SIZE.x), 1), top.lerp(bottom, k))
	for x in range(0, int(WORLD_SIZE.x), 40):
		img.fill_rect(Rect2i(x, 0, 1, int(WORLD_SIZE.y)), Color(1, 1, 1, 0.05))
	for y in range(0, int(WORLD_SIZE.y), 40):
		img.fill_rect(Rect2i(0, y, int(WORLD_SIZE.x), 1), Color(1, 1, 1, 0.05))
	return ImageTexture.create_from_image(img)


func _draw_object(o: Dictionary) -> void:
	var pos := Vector2(float(o.get("x", 0)), float(o.get("y", 0)))
	var mr := int(str(o.get("MediaResourceID", "0")))
	var hint: Dictionary = o.get("hint", {})
	var caption := ""
	var text_id := int(str(hint.get("TextId", "0")))
	if text_id > 0:
		caption = ResMap.text(text_id)
	if caption == "":
		text_id = int(str(o.get("TextResourceID", "0")))
		if text_id > 0:
			caption = ResMap.text(text_id)
	caption = caption.split("|")[0].strip_edges()

	# У объектов с состоянием по умолчанию рисуем default-ресурс,
	# иначе — основной. Невидимые хотспоты (белые прямоугольники) пропускаем.
	var draw_mr := mr
	var def_mr := int(str(o.get("default_mr", "0")))
	if def_mr > 0 and not ResMap.is_blank(def_mr):
		draw_mr = def_mr
	if not ResMap.is_blank(draw_mr):
		var tex := ResMap.texture(draw_mr)
		var s := Sprite2D.new()
		s.texture = tex
		s.position = pos
		# точка привязки объекта — его низ по центру
		s.offset = Vector2(0, -tex.get_height() / 2.0)
		var view: Dictionary = o.get("view", {})
		if not view.is_empty():
			var k := float(str(view.get("Scale", "100"))) / 100.0
			s.scale = Vector2(k, k)
			s.rotation = deg_to_rad(float(str(view.get("Rotation", "0"))))
		_markers.add_child(s)

	var type_id := int(str(o.get("AObjectTypeId", "0")))
	if caption != "":
		if type_id == 2:
			# двери/переходы подписываем всегда
			_add_label(caption.substr(0, 28), pos + Vector2(0, 10),
				Color(1, 1, 1, 0.95), 11)
		else:
			_hints.append({"pos": pos, "text": caption})
		return

	var color := Color(0.95, 0.75, 0.25, 0.9)
	match type_id:
		9:
			color = Color(0.45, 0.85, 1.0, 0.95)
		21:
			color = Color(1.0, 0.45, 0.75, 0.95)
	var dot := Polygon2D.new()
	dot.polygon = _circle_points(7.0, 10)
	dot.color = color
	dot.position = pos
	_markers.add_child(dot)
	_add_label("#%d" % mr, pos + Vector2(9, -9), Color(1, 1, 1, 0.75), 10)


func _add_label(text: String, pos: Vector2, color: Color, font_size: int) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	_markers.add_child(lbl)
	return lbl


const AVATAR_TARGET_H := 62.0

const Avatar = preload("res://scripts/core/Avatar.gd")


func _draw_avatar() -> void:
	var u := _udf_user()
	var pos: Vector2
	if u.is_empty():
		var attrs := Net.location_attrs
		pos = Vector2(float(str(attrs.get("x", "390"))), float(str(attrs.get("y", "320"))))
	else:
		pos = Vector2(float(u.get("X", 0)), float(u.get("Y", 0)))

	# тень под ногами
	var shadow := Polygon2D.new()
	shadow.polygon = _ellipse_points(18.0, 7.0, 20)
	shadow.color = Color(0, 0, 0, 0.18)
	shadow.position = pos
	_markers.add_child(shadow)

	var avatar := Avatar.compose(Net.profile_xml)
	if not avatar.is_empty():
		var tex: Texture2D = avatar.texture
		var size: Vector2 = avatar.size
		var k := AVATAR_TARGET_H / maxf(1.0, size.y)
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = pos - Vector2(size.x * k * 0.5, size.y * k)
		s.scale = Vector2(k, k)
		_markers.add_child(s)

	var name_text := str(Net.profile.get("Name", Net.session.get("UserId", "Я")))
	_add_label(name_text, pos - Vector2(18, AVATAR_TARGET_H + 12), Color(0.75, 1.0, 0.8), 11)


func _first_element_attrs(xml: String, tag: String) -> Dictionary:
	var p := XMLParser.new()
	if p.open_buffer(xml.to_utf8_buffer()) != OK:
		return {}
	while p.read() == OK:
		if p.get_node_type() == XMLParser.NODE_ELEMENT and p.get_node_name() == tag:
			var d := {}
			for i in p.get_attribute_count():
				d[p.get_attribute_name(i)] = p.get_attribute_value(i)
			return d
	return {}


func _udf_user() -> Dictionary:
	for v in Net.last_udf:
		var found := _find_user_dict(v)
		if not found.is_empty():
			return found
	return {}


func _find_user_dict(v) -> Dictionary:
	if v is Dictionary:
		if v.has("UserId") and v.has("X"):
			return v
		for k in v.keys():
			var found := _find_user_dict(v[k])
			if not found.is_empty():
				return found
	elif v is Array:
		for x in v:
			var found := _find_user_dict(x)
			if not found.is_empty():
				return found
	return {}


func _update_hud() -> void:
	var attrs := Net.location_attrs
	var p := Net.profile
	_hud.text = "%s  (ID %s)" % [
		str(attrs.get("Name", "Локация")), str(attrs.get("ID", "?"))]
	_sub.text = "Игрок: %s  ур.%s  билеты: %s   объектов: %d   x=%s y=%s" % [
		str(p.get("Name", Net.session.get("UserId", "?"))),
		str(p.get("Level", "?")),
		str(p.get("UsualTickets", "?")),
		(Location.parse(Net.location_xml).objects as Array).size(),
		str(attrs.get("x", "?")), str(attrs.get("y", "?"))]


func _circle_points(radius: float, segments: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


func _ellipse_points(rx: float, ry: float, segments: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segments:
		var a := TAU * float(i) / float(segments)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _short(v) -> String:
	if v is Dictionary or v is Array:
		return JSON.stringify(v).substr(0, 160)
	return str(v).substr(0, 160)


func _log_line(text: String) -> void:
	print("[world] " + text)
	if _log != null:
		_log.append_text(text + "\n")


func _take_screenshot() -> void:
	await get_tree().process_frame
	for i in 40:
		if Net.location_xml != "" and _markers.get_child_count() > 0:
			break
		await get_tree().create_timer(0.25).timeout
	await get_tree().create_timer(1.0).timeout
	var img := get_viewport().get_texture().get_image()
	var path := "user://world.png"
	var err := img.save_png(path)
	var abs := ProjectSettings.globalize_path(path)
	print("[world] screenshot %s err=%d" % [abs, err])
	if OS.get_environment("SHARARAM_SCREENSHOT_QUIT") == "1":
		get_tree().quit(0)
