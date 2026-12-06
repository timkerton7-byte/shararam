extends RefCounted
## AMF0: кодирование/декодирование значений для протокола AWMP.
##
## Повторяет набор типов, который использует Ruffle при работе
## с NetConnection: number/string/object/ecma-array/strict-array/date.

const UNDEFINED := "undefined"


## Массив с явной ECMA-разметкой (0x08). Ruffle так сериализует AS-массивы.
class EcmaArray:
	var items: Array = []

	func _init(values: Array = []) -> void:
		items = values


static func encode(value) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.big_endian = true
	_write(buf, value)
	return buf.data_array


static func encode_all(values: Array) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	buf.big_endian = true
	for v in values:
		_write(buf, v)
	return buf.data_array


static func decode_all(data: PackedByteArray) -> Array:
	var vals: Array = []
	var pos := 0
	while pos < data.size():
		var r := _read(data, pos)
		vals.append(r[0])
		pos = int(r[1])
	return vals


# --------------------------------------------------------------- запись
static func _write(buf: StreamPeerBuffer, v) -> void:
	if v is EcmaArray:
		buf.put_u8(0x08)
		buf.put_u32(v.items.size())
		for i in v.items.size():
			_write_key(buf, str(i))
			_write(buf, v.items[i])
		_end_marker(buf)
		return
	match typeof(v):
		TYPE_NIL:
			buf.put_u8(0x05)
		TYPE_BOOL:
			buf.put_u8(0x01)
			buf.put_u8(1 if v else 0)
		TYPE_INT, TYPE_FLOAT:
			buf.put_u8(0x00)
			buf.put_double(float(v))
		TYPE_STRING, TYPE_STRING_NAME:
			var b := String(v).to_utf8_buffer()
			if b.size() < 65536:
				buf.put_u8(0x02)
				buf.put_u16(b.size())
			else:
				buf.put_u8(0x0C)
				buf.put_u32(b.size())
			buf.put_data(b)
		TYPE_DICTIONARY:
			buf.put_u8(0x03)
			for k in v.keys():
				_write_key(buf, str(k))
				_write(buf, v[k])
			_end_marker(buf)
		TYPE_ARRAY:
			buf.put_u8(0x0A)
			buf.put_u32(v.size())
			for item in v:
				_write(buf, item)
		_:
			push_warning("AMF0: неподдерживаемый тип %d -> null" % typeof(v))
			buf.put_u8(0x05)


static func _write_key(buf: StreamPeerBuffer, key: String) -> void:
	var kb := key.to_utf8_buffer()
	buf.put_u16(kb.size())
	buf.put_data(kb)


static func _end_marker(buf: StreamPeerBuffer) -> void:
	buf.put_u8(0x00)
	buf.put_u8(0x00)
	buf.put_u8(0x09)


# --------------------------------------------------------------- чтение
static func _read(data: PackedByteArray, pos: int) -> Array:
	var t := data[pos]
	pos += 1
	match t:
		0x00:
			return [_double_be(data, pos), pos + 8]
		0x01:
			return [data[pos] != 0, pos + 1]
		0x02:
			var n := _u16(data, pos)
			pos += 2
			return [data.slice(pos, pos + n).get_string_from_utf8(), pos + n]
		0x03:
			return _read_props(data, pos)
		0x05:
			return [null, pos]
		0x06:
			return [UNDEFINED, pos]
		0x07:
			var ri := _u16(data, pos)
			return [{"ref": ri}, pos + 2]
		0x08:
			return _read_props(data, pos + 4)
		0x0A:
			var cnt := _u32(data, pos)
			pos += 4
			var arr: Array = []
			for i in cnt:
				var r := _read(data, pos)
				arr.append(r[0])
				pos = int(r[1])
			return [arr, pos]
		0x0B:
			var ms := _double_be(data, pos)
			var tz := _s16_be(data, pos + 8)
			return [{"date_ms": ms, "tz": tz}, pos + 10]
		0x0C:
			var ln := _u32(data, pos)
			pos += 4
			return [data.slice(pos, pos + ln).get_string_from_utf8(), pos + ln]
		0x0F:
			var xn := _u32(data, pos)
			pos += 4
			return [data.slice(pos, pos + xn).get_string_from_utf8(), pos + xn]
		0x10:
			var cn := _u16(data, pos)
			pos += 2 + cn
			return _read(data, pos)
		_:
			push_warning("AMF0: неизвестный тип 0x%02x" % t)
			return [null, data.size()]


static func _read_props(data: PackedByteArray, pos: int) -> Array:
	var obj := {}
	while pos + 2 < data.size():
		if data[pos] == 0x00 and data[pos + 1] == 0x00 and data[pos + 2] == 0x09:
			return [obj, pos + 3]
		var n := _u16(data, pos)
		pos += 2
		var key := data.slice(pos, pos + n).get_string_from_utf8()
		pos += n
		var r := _read(data, pos)
		obj[key] = r[0]
		pos = int(r[1])
	return [obj, pos]


static func _u16(data: PackedByteArray, pos: int) -> int:
	return (data[pos] << 8) | data[pos + 1]


static func _u32(data: PackedByteArray, pos: int) -> int:
	return (data[pos] << 24) | (data[pos + 1] << 16) | (data[pos + 2] << 8) | data[pos + 3]


## AMF0 хранит числа в big-endian, а PackedByteArray.decode_double — в little-endian.
static func _double_be(data: PackedByteArray, pos: int) -> float:
	var b := PackedByteArray()
	b.resize(8)
	for i in 8:
		b[i] = data[pos + 7 - i]
	return b.decode_double(0)


static func _s16_be(data: PackedByteArray, pos: int) -> int:
	var v := (data[pos] << 8) | data[pos + 1]
	return v - 65536 if v >= 32768 else v
