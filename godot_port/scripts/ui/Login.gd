extends Control
## Экран входа: читает cookie, поднимает живое соединение и показывает лог.

var _status: Label
var _cookie_info: Label
var _log: RichTextLabel
var _headless := false
var _t_start := 0
var _finished := false
var _quit_at := 0
var _got_dui := false
var _got_udf := false
var _hold := false


func _ready() -> void:
	_headless = DisplayServer.get_name() == "headless"
	_hold = OS.get_environment("SHARARAM_HOLD") == "1"
	_t_start = Time.get_ticks_msec()
	_build_ui()

	Net.login_state.connect(_on_state)
	Net.failed.connect(_on_failed)
	Net.connect_result.connect(_on_connect)
	Net.event_received.connect(_on_event)
	Net.closed.connect(_on_closed)
	Net.session_ready.connect(_on_session)

	var cookie_text := "cookie: есть" if Net.has_cookie() else "cookie: НЕ НАЙДЕН"
	_cookie_info.text = cookie_text
	_log_line("[shararam] %s, headless=%s" % [cookie_text, str(_headless)])

	if _headless or OS.get_environment("SHARARAM_AUTOLOGIN") == "1":
		call_deferred("_auto_login")


func _auto_login() -> void:
	_log_line("Автовход...")
	Net.login()


func _switch_to_world() -> void:
	await get_tree().create_timer(0.8).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/World.tscn")


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.10, 0.14)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	var title := Label.new()
	title.text = "Шарарам — живой вход"
	title.add_theme_font_size_override("font_size", 24)
	root.add_child(title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	root.add_child(row)

	var btn := Button.new()
	btn.text = "Войти"
	btn.custom_minimum_size = Vector2(140, 36)
	btn.pressed.connect(_on_login_pressed)
	row.add_child(btn)

	_cookie_info = Label.new()
	row.add_child(_cookie_info)

	_status = Label.new()
	_status.text = "Ожидание"
	_status.add_theme_font_size_override("font_size", 16)
	root.add_child(_status)

	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	_log.selection_enabled = true
	root.add_child(_log)


func _on_login_pressed() -> void:
	Net.login()


func _log_line(text: String) -> void:
	print(text)
	if _log != null:
		_log.append_text(text + "\n")


func _on_state(text: String) -> void:
	_status.text = text
	_log_line("  " + text)


func _on_failed(text: String) -> void:
	_status.text = "Ошибка: " + text
	_log_line("!! " + text)
	_finish(false, 1200)


func _on_session(user: Dictionary, servers: Array) -> void:
	_log_line("  user=%s, серверов=%d" % [str(user.get("UserId", "?")), servers.size()])


func _on_connect(code: String, _info: Dictionary) -> void:
	_status.text = "Connect: " + code
	if not code.contains("Success"):
		_finish(false, 1200)


func _on_event(name: String, values: Array) -> void:
	match name:
		"_DUI":
			_got_dui = true
			var dui = values[0] if values.size() > 0 else null
			if dui is Dictionary:
				_log_line("  _DUI: ключей %d, WeekId=%s, Score=%s" % [
					dui.size(), str(dui.get("WeekId", "")), str(dui.get("Score", ""))])
			_status.text = "Данные пользователя получены"
		"_UDF":
			_got_udf = true
			var loc = _first_location(values)
			if not loc.is_empty():
				_log_line("  _UDF: LocationId=%s X=%s Y=%s" % [
					str(loc.get("LocationId", "")), str(loc.get("X", "")),
					str(loc.get("Y", ""))])
			_status.text = "Локация получена — вход выполнен"
			if _headless:
				_finish(true, 1500)
			else:
				_switch_to_world()
		_:
			if values.size() > 0:
				_log_line("  %s: %s" % [name, _short(values[0])])


func _first_location(values: Array) -> Dictionary:
	if values.is_empty():
		return {}
	var first = values[0]
	if first is Array and first.size() > 0 and first[0] is Dictionary:
		return first[0]
	if first is Dictionary:
		return first
	return {}


func _short(v) -> String:
	var s := JSON.stringify(v) if (v is Dictionary or v is Array) else str(v)
	return s.substr(0, 220)


func _on_closed(code: int, reason: String) -> void:
	_log_line("  закрыто: %d %s" % [code, reason])
	if code == 4000:
		_log_line("  -> 4000: неверный id кадра (нужен id из connect-результата)")
	elif code == 4002:
		_log_line("  -> 4002: сервер не получил HELLO")
	_finish(false, 1000)


func _finish(ok: bool, delay_ms: int) -> void:
	if _finished:
		return
	if ok and _hold:
		_log_line("HOLD: соединение остаётся открытым (SHARARAM_HOLD=1)")
		return
	_finished = true
	_quit_at = Time.get_ticks_msec() + delay_ms
	if ok:
		_status.text = "УСПЕХ: вход в живой Шарарам выполнен"
		_log_line("=== УСПЕХ: connect + _DUI + _UDF ===")
	else:
		_log_line("=== НЕУДАЧА ===")


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _finished and _quit_at > 0 and now >= _quit_at:
		_quit_at = 0
		if _headless:
			print("[shararam] result: dui=%s udf=%s" % [str(_got_dui), str(_got_udf)])
			get_tree().quit(0 if (_got_dui and _got_udf) else 1)
	if _headless and not _finished and now - _t_start > 90000:
		_log_line("Таймаут 90 с")
		_finish(false, 500)
