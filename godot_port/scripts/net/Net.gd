extends Node
## Живой транспорт «Шарарама»: ServerAction + AWMP поверх WSS.
##
## Оригинал: AS2 `server.RTMPConnector extends NetConnection`, Ruffle
## заменяет RTMP на AWMP (`awmps://host:port/`, subprotocol `awmp.v1`).
##
## Последовательность:
##   1. POST /async/ServerAction с cookies -> user, servers, ticketId, hwId
##   2. WSS -> HELLO (null, UserId, ServerId, ticket, hwId)
##   3. сервер отвечает connect-результатом; его id становится первым id вызова
##   4. `$_`-вызовы: name="$", args=[method, "SRV", null, EcmaArray([]), uid]
##   5. события приходят тегом 0x62: поле 1 — имя, поле 2 — AMF0

signal login_state(text: String)
signal session_ready(user: Dictionary, servers: Array)
signal connect_result(code: String, info: Dictionary)
signal event_received(name: String, values: Array)
signal call_result(id: int, values: Array)
signal profile_ready(profile: Dictionary)
signal location_ready(attrs: Dictionary, xml: String)
signal closed(code: int, reason: String)
signal failed(text: String)

const Amf0 = preload("res://scripts/net/Amf0.gd")
const Awmp = preload("res://scripts/net/Awmp.gd")
const Location = preload("res://scripts/core/Location.gd")

const BASE := "https://www.shararam.ru"
const SERVER_ACTION := BASE + "/async/ServerAction"
const HASH := "DJK1YwC2HIURJqwm72Iby8NvfnANE0oV"
const ORIGIN := "https://www.shararam.ru"
const UA := "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36"
const LOG_PATH := "user://awmp_frames.jsonl"
const PING_INTERVAL := 25.0

var session: Dictionary = {}
var cookie_source := ""
var auto_start := true
var log_frames := true
var profile: Dictionary = {}
var profile_xml := ""
var location_xml := ""
var location_attrs: Dictionary = {}
var last_udf: Array = []

var _cookie := ""
var _http: HTTPRequest
var _ws: WebSocketPeer
var _state := "idle"
var _hello_sent := false
var _connected := false
var _next_id := 0
var _pending: Dictionary = {}
var _ping_accum := 0.0
var _want_location := false
var _i_id := -1
var _lg_id := -1
var _world_entered := false


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 40.0
	_http.request_completed.connect(_on_session_http)
	add_child(_http)


func _process(delta: float) -> void:
	if _ws == null:
		return
	_ws.poll()
	var st := _ws.get_ready_state()
	if st == WebSocketPeer.STATE_OPEN:
		if not _hello_sent:
			_send_hello()
		while _ws.get_available_packet_count() > 0:
			_handle_packet(_ws.get_packet())
		if _connected:
			_ping_accum += delta
			if _ping_accum >= PING_INTERVAL:
				_ping_accum = 0.0
				request_ping()
	elif st == WebSocketPeer.STATE_CLOSED:
		if _state != "closed" and _state != "idle":
			_state = "closed"
			var code := _ws.get_close_code()
			var reason := _ws.get_close_reason()
			_connected = false
			closed.emit(code, reason)
			login_state.emit("Соединение закрыто: %d %s" % [code, reason])


# --------------------------------------------------------------- вход
func has_cookie() -> bool:
	return _find_cookie() != ""


func login(cookie_override: String = "") -> void:
	if _state == "session" or _state == "connecting" or _state == "hello":
		return
	_cookie = cookie_override.strip_edges()
	cookie_source = "аргумент"
	if _cookie == "":
		var found := _find_cookie_with_source()
		_cookie = found[0]
		cookie_source = found[1]
	if _cookie == "":
		failed.emit("Не найден cookie (env SHARARAM_COOKIE, user://cookie.txt, res://data/cookie.txt)")
		return
	if _cookie.begins_with("Cookie:"):
		_cookie = _cookie.substr(7).strip_edges()
	_state = "session"
	login_state.emit("Запрашиваю сессию (%s)..." % cookie_source)
	_fetch_session()


func _find_cookie() -> String:
	return _find_cookie_with_source()[0]


func _find_cookie_with_source() -> Array:
	var env := OS.get_environment("SHARARAM_COOKIE").strip_edges()
	if env != "":
		return [env, "env SHARARAM_COOKIE"]
	for path in ["user://cookie.txt", "res://data/cookie.txt"]:
		if FileAccess.file_exists(path):
			var text := FileAccess.get_file_as_string(path).strip_edges()
			if text != "":
				return [text, path]
	return ["", ""]


func _fetch_session() -> void:
	var body := '<flash user="" hwId="" hash="%s" platform="9" startAction=""/>' % HASH
	var headers := PackedStringArray([
		"User-Agent: " + UA,
		"Content-Type: text/xml",
		"Cookie: " + _cookie,
		"Origin: " + BASE,
		"Referer: " + BASE + "/game",
		"Accept: text/xml, application/xml, */*",
	])
	var err := _http.request(SERVER_ACTION, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		_state = "idle"
		failed.emit("HTTPRequest не стартовал: %d" % err)


func _on_session_http(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var dump := FileAccess.open("user://last_serveraction.xml", FileAccess.WRITE)
	if dump != null:
		dump.store_buffer(body)
		dump.close()
	if result != HTTPRequest.RESULT_SUCCESS:
		_state = "idle"
		failed.emit("ServerAction: сеть/таймаут (result=%d)" % result)
		return
	if response_code != 200:
		_state = "idle"
		failed.emit("ServerAction: HTTP %d (%.200s)" % [response_code, body.get_string_from_utf8()])
		return
	var parsed := _parse_session_xml(body)
	if parsed.is_empty():
		_state = "idle"
		failed.emit("ServerAction: не разобрал XML (%.200s)" % body.get_string_from_utf8())
		return
	var root: Dictionary = parsed.get("root", {})
	if str(root.get("NotAuthenticated", "")) == "true":
		_state = "idle"
		failed.emit("NotAuthenticated: cookies протухли, нужен свежий SessionId")
		return
	var user: Dictionary = parsed.get("user", {})
	var servers: Array = parsed.get("servers", [])
	if user.is_empty() or servers.is_empty():
		_state = "idle"
		failed.emit("ServerAction: пустой user/servers (root=%s user=%s servers=%d) (%.200s)" % [
			str(root), str(user), servers.size(), body.get_string_from_utf8()])
		return
	var best: Dictionary = servers[0]
	for s in servers:
		if _load_of(s) < _load_of(best):
			best = s
	session = {
		"user": user,
		"servers": servers,
		"system": parsed.get("system", {}),
		"UserId": str(user.get("UserId", "")),
		"ticketId": str(user.get("ticketId", "")),
		"hwId": str(user.get("hwId", "")),
		"ServerId": str(best.get("Id", "")),
		"fms_server": str(best.get("Url", "")),
		"rtmp_server": str(best.get("RTMPUrl", "")),
	}
	login_state.emit("Сессия: %s, сервер %s (%s)" % [
		session.UserId, session.ServerId, session.fms_server])
	session_ready.emit(user, servers)
	if session.fms_server == "":
		_state = "idle"
		failed.emit("В ответе нет Url сервера")
		return
	_connect_ws()


func _load_of(s: Dictionary) -> float:
	return float(str(s.get("Load", "0")).replace(",", "."))


func _parse_session_xml(body: PackedByteArray) -> Dictionary:
	var p := XMLParser.new()
	if p.open_buffer(body) != OK:
		return {}
	var data := {"root": {} as Dictionary, "user": {} as Dictionary,
		"servers": [] as Array, "system": {} as Dictionary}
	var in_servers := false
	while p.read() == OK:
		var t := p.get_node_type()
		if t == XMLParser.NODE_ELEMENT:
			var nm := p.get_node_name()
			if nm == "response":
				data["root"] = _attrs(p)
			elif nm == "user":
				data["user"] = _attrs(p)
			elif nm == "system":
				data["system"] = _attrs(p)
			elif nm == "servers":
				in_servers = true
			elif nm == "item" and in_servers:
				(data["servers"] as Array).append(_attrs(p))
		elif t == XMLParser.NODE_ELEMENT_END and p.get_node_name() == "servers":
			in_servers = false
	return data


func _attrs(p: XMLParser) -> Dictionary:
	var d := {}
	for i in p.get_attribute_count():
		d[p.get_attribute_name(i)] = p.get_attribute_value(i)
	return d


# --------------------------------------------------------------- WebSocket
func _connect_ws() -> void:
	_ws = WebSocketPeer.new()
	_ws.supported_protocols = PackedStringArray(["awmp.v1"])
	_ws.inbound_buffer_size = 16 * 1024 * 1024
	_ws.outbound_buffer_size = 16 * 1024 * 1024
	_ws.handshake_headers = PackedStringArray([
		"Origin: " + ORIGIN,
		"User-Agent: " + UA,
	])
	var url := _ws_url(session.fms_server)
	_state = "connecting"
	_hello_sent = false
	_connected = false
	_ping_accum = 0.0
	login_state.emit("Подключаюсь: %s" % url)
	var err := _ws.connect_to_url(url)
	if err != OK:
		_state = "idle"
		failed.emit("WSS: не удалось начать подключение (%d)" % err)


func _ws_url(raw: String) -> String:
	if raw.begins_with("awmps://"):
		return "wss://" + raw.substr(8)
	if raw.begins_with("awmp://"):
		return "ws://" + raw.substr(7)
	return raw


func _send_hello() -> void:
	_hello_sent = true
	_state = "hello"
	var frame := Awmp.hello_frame(session.UserId, session.ServerId,
		session.ticketId, session.hwId)
	_ws.send(frame)
	_log_frame("out", frame)
	login_state.emit("HELLO отправлен")


func is_open() -> bool:
	return _connected and _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN


# --------------------------------------------------------------- вызовы
func call_method(name: String, args: Array = [], expects_reply: bool = true) -> int:
	if _ws == null or _ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return -1
	var id := _next_id
	_next_id += 1
	if expects_reply:
		_pending[id] = name
	var frame := Awmp.call_frame(id, name, args, expects_reply)
	_ws.send(frame)
	_log_frame("out", frame)
	return id


## Аналог FMSApi.$_(methodName, calledUserId, calledRoomId, args, callback).
func fms(method: String, client_args: Array = [], called_user: String = "SRV",
		called_room = null, expects_reply: bool = true) -> int:
	var args := [method, called_user, called_room,
		Amf0.EcmaArray.new(client_args), Awmp.random_uid()]
	return call_method("$", args, expects_reply)


func request_init() -> int:
	login_state.emit("Запрашиваю данные пользователя (_I)...")
	_want_location = true
	_i_id = fms("_I")
	return _i_id


func request_location() -> int:
	var uid := str(session.get("UserId", ""))
	login_state.emit("Запрашиваю локацию (_LG)...")
	_lg_id = fms("_LG", [uid, 0.0, 0.0])
	return _lg_id


func request_ping() -> int:
	login_state.emit("Ping (_NSF)")
	return call_method("_NSF", [], false)


# --------------------------------------------------------------- приём
func _handle_packet(pkt: PackedByteArray) -> void:
	_log_frame("in", pkt)
	var fr := Awmp.parse_packet(pkt)
	match int(fr.field):
		8:
			var info: Dictionary = {}
			var values: Array = fr.values
			if values.size() > 0 and values[0] is Dictionary:
				info = values[0]
			var code := str(info.get("code", ""))
			_next_id = int(fr.id)
			login_state.emit("Connect: %s (id=0x%08x)" % [code, _next_id])
			connect_result.emit(code, info)
			if code.contains("Success"):
				_connected = true
				_state = "open"
				_ping_accum = 0.0
				if auto_start:
					request_init()
			else:
				_state = "closed"
				failed.emit("Сервер отклонил подключение: %s" % code)
		12:
			var ename := str(fr.name)
			login_state.emit("Событие %s" % ename)
			if ename == "_DUI" and auto_start and _want_location:
				_want_location = false
				request_location()
			if ename == "_UDF":
				last_udf = fr.values
			event_received.emit(ename, fr.values)
		10:
			var rid := int(fr.id)
			_pending.erase(rid)
			var xml := _extract_xml(fr.values)
			if xml != "" and rid == _i_id and xml.begins_with("<root"):
				profile_xml = xml
				_dump_user_file("profile.xml", xml)
				profile = _first_element_attrs(xml, "user")
				login_state.emit("Профиль: %s, уровень %s" % [
					str(profile.get("Name", "?")), str(profile.get("Level", "?"))])
				profile_ready.emit(profile)
			elif xml != "" and rid == _lg_id and xml.begins_with("<location"):
				location_xml = xml
				_dump_user_file("location.xml", xml)
				var parsed := Location.parse(xml)
				location_attrs = parsed.attrs
				login_state.emit("Локация: %s (ID %s), объектов %d" % [
					str(location_attrs.get("Name", "?")),
					str(location_attrs.get("ID", "?")),
					(parsed.objects as Array).size()])
				location_ready.emit(location_attrs, xml)
				_enter_world(location_attrs)
			call_result.emit(rid, fr.values)


## Сохраняет XML в user:// — чтобы потом отрендерить ассеты локации/аватара.
func _dump_user_file(name: String, text: String) -> void:
	var f := FileAccess.open("user://" + name, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()


## Достаёт XML-строку из вложенных AMF-значений ответа.
func _extract_xml(values) -> String:
	var found := _find_xml_string(values)
	return found


func _find_xml_string(v) -> String:
	if typeof(v) == TYPE_STRING:
		var s := str(v)
		return s if s.begins_with("<") else ""
	if v is Array:
		for x in v:
			var s := _find_xml_string(x)
			if s != "":
				return s
	return ""


func _first_element_attrs(xml: String, tag: String) -> Dictionary:
	var p := XMLParser.new()
	if p.open_buffer(xml.to_utf8_buffer()) != OK:
		return {}
	while p.read() == OK:
		if p.get_node_type() == XMLParser.NODE_ELEMENT and p.get_node_name() == tag:
			return _attrs(p)
	return {}


## Загрузка сцены, как это делает живой клиент после ответа `_LG`.
func _enter_world(attrs: Dictionary) -> void:
	if _world_entered:
		return
	_world_entered = true
	var lid := str(attrs.get("ID", "0"))
	var pos := {
		"x": float(str(attrs.get("x", "0"))),
		"y": float(str(attrs.get("y", "0"))),
	}
	var scene := "X$%s$%s$0" % [str(session.get("ServerId", "0")), lid]
	call_method("_LS", ["LOAD", {"x": 0.0, "y": 0.0}, -8.0], false)
	call_method("_LS", [scene, pos, -8.0], false)
	call_method("_P", [pos, null, false], false)
	login_state.emit("Сцена %s загружена (x=%s y=%s)" % [
		scene, str(pos.x), str(pos.y)])


func _log_frame(dir: String, data: PackedByteArray) -> void:
	if not log_frames:
		return
	var f := FileAccess.open(LOG_PATH, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line(JSON.stringify({"dir": dir, "hex": data.hex_encode()}))
	f.close()


func _exit_tree() -> void:
	if _ws != null:
		_ws.close()
