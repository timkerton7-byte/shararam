extends RefCounted
## Кодек кадров AWMP (protobuf-подобный TLV + AMF0).
##
## Формат восстановлен из живых кадров Ruffle и WASM:
##   HELLO (клиент): 0x12 len 0x12 len AMF0(null, UserId, ServerId, ticket, hwId)
##   ВЫЗОВ (клиент): 0x0d u32le(id) 0x1a|0x22 len { 0x0a len name | 0x12 len AMF0(args) }
##   ОТВЕТ (сервер): tag len payload, payload = 0x0d u32le(id) + поля
##       поле 1 — имя, поле 2 — AMF0, поле 6 — AMF0 (connect-результат)
##
## tag — protobuf-ключ: field<<3 | wire_type.

const Amf0 = preload("res://scripts/net/Amf0.gd")


# --------------------------------------------------------------- varint
static func varint(n: int) -> PackedByteArray:
	var out := PackedByteArray()
	while true:
		var b := n & 0x7F
		n >>= 7
		if n != 0:
			out.append(b | 0x80)
		else:
			out.append(b)
			return out
	return out


## Возвращает [значение, новая_позиция].
static func read_varint(b: PackedByteArray, pos: int) -> Array:
	var result := 0
	var shift := 0
	while pos < b.size():
		var c := b[pos]
		pos += 1
		result |= (c & 0x7F) << shift
		shift += 7
		if (c & 0x80) == 0:
			return [result, pos]
	return [result, pos]


# --------------------------------------------------------------- protobuf
static func pb_bytes(field: int, data: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.append((field << 3) | 2)
	out.append_array(varint(data.size()))
	out.append_array(data)
	return out


static func pb_varint(field: int, n: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.append(field << 3)
	out.append_array(varint(n))
	return out


## Возвращает массив [field, wire_type, value].
static func pb_parse(b: PackedByteArray) -> Array:
	var out: Array = []
	var pos := 0
	while pos < b.size():
		var key_r := read_varint(b, pos)
		var key := int(key_r[0])
		pos = int(key_r[1])
		var field := key >> 3
		var wt := key & 7
		match wt:
			0:
				var v_r := read_varint(b, pos)
				out.append([field, wt, int(v_r[0])])
				pos = int(v_r[1])
			2:
				var n_r := read_varint(b, pos)
				var n := int(n_r[0])
				pos = int(n_r[1])
				out.append([field, wt, b.slice(pos, pos + n)])
				pos += n
			5:
				out.append([field, wt, b.slice(pos, pos + 4)])
				pos += 4
			1:
				out.append([field, wt, b.slice(pos, pos + 8)])
				pos += 8
			_:
				push_warning("AWMP: неизвестный wire type %d (field %d)" % [wt, field])
				return out
	return out


static func random_uid(n: int = 7) -> String:
	const ALPHABET := "abcdefghijklmnopqrstuvwxyz"
	var s := ""
	for i in n:
		s += ALPHABET[randi_range(0, ALPHABET.length() - 1)]
	return s


# --------------------------------------------------------------- кадры
static func hello_frame(user_id, server_id, ticket: String, hw_id: String) -> PackedByteArray:
	var amf := Amf0.encode_all([null, str(user_id), float(server_id), ticket, hw_id])
	var inner := pb_bytes(2, amf)
	return pb_bytes(2, inner)


static func call_frame(id: int, name: String, args: Array, expects_reply: bool = true) -> PackedByteArray:
	var body := pb_bytes(1, name.to_utf8_buffer())
	if args.size() > 0:
		body.append_array(pb_bytes(2, Amf0.encode_all(args)))
	var out := PackedByteArray()
	out.append(0x0D)
	out.append(id & 0xFF)
	out.append((id >> 8) & 0xFF)
	out.append((id >> 16) & 0xFF)
	out.append((id >> 24) & 0xFF)
	out.append_array(pb_bytes(3 if expects_reply else 4, body))
	return out


## Разбирает входящий кадр сервера.
## Возвращает {tag, field, id, name, values, amf, fields}.
static func parse_packet(data: PackedByteArray) -> Dictionary:
	var out := {
		"tag": -1, "field": -1, "id": 0, "name": "",
		"values": [] as Array, "amf": {}, "fields": [] as Array,
	}
	if data.size() < 2:
		return out
	var tag_r := read_varint(data, 0)
	var tag := int(tag_r[0])
	var pos := int(tag_r[1])
	var len_r := read_varint(data, pos)
	var ln := int(len_r[0])
	pos = int(len_r[1])
	if pos + ln > data.size():
		ln = data.size() - pos
	var payload := data.slice(pos, pos + ln)
	out["tag"] = tag
	out["field"] = tag >> 3

	var fields: Array
	if payload.size() >= 5 and payload[0] == 0x0D:
		out["id"] = _u32le(payload, 1)
		fields = pb_parse(payload.slice(5))
	else:
		fields = pb_parse(payload)
	out["fields"] = fields

	var amf: Dictionary = {}
	for f in fields:
		var no := int(f[0])
		var wt := int(f[1])
		if wt != 2:
			continue
		var val: PackedByteArray = f[2]
		if no == 1:
			out["name"] = val.get_string_from_utf8()
		elif no == 2 or no == 6:
			var vals := Amf0.decode_all(val)
			amf[no] = vals
			if no == 2:
				out["values"] = vals
			elif no == 6 and (out["values"] as Array).is_empty():
				out["values"] = vals
	out["amf"] = amf
	return out


static func _u32le(b: PackedByteArray, pos: int) -> int:
	return b[pos] | (b[pos + 1] << 8) | (b[pos + 2] << 16) | (b[pos + 3] << 24)
