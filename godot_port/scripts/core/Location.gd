extends RefCounted
## Разбор XML локации, который сервер отдаёт в ответ на `_LG`.
##
## <location ID="19" MediaResourceID="3849" x="390.0" y="320.0" Name="...">
##   <options><default LocationMRId="4209" /></options>
##   <object ID="19003" MediaResourceID="7858" x="100.0" y="204.0" ...>
##     <options><hint Dx="10" Dy="20" TextId="7558" /><default MRId="1751" /></options>
##   </object>
## </location>

static func parse(xml: String) -> Dictionary:
	var out := {
		"attrs": {} as Dictionary,
		"objects": [] as Array,
		"default_mr": 0,
		"options": {} as Dictionary,
	}
	if xml.strip_edges() == "":
		return out
	var p := XMLParser.new()
	if p.open_buffer(xml.to_utf8_buffer()) != OK:
		return out
	var cur: Dictionary = {}
	var depth := 0
	var obj_depth := -1
	while p.read() == OK:
		match p.get_node_type():
			XMLParser.NODE_ELEMENT:
				if not p.is_empty():
					depth += 1
				var nm := p.get_node_name()
				var a := _attrs(p)
				if nm == "location":
					out["attrs"] = a
				elif nm == "object":
					cur = a
					cur["x"] = _num(a.get("x", "0"))
					cur["y"] = _num(a.get("y", "0"))
					cur["hint"] = {}
					cur["default_mr"] = 0
					obj_depth = depth
					if p.is_empty():
						(out["objects"] as Array).append(cur)
						cur = {}
						obj_depth = -1
				elif nm == "hint" and obj_depth > 0:
					cur["hint"] = a
				elif nm == "view" and obj_depth > 0:
					cur["view"] = a
				elif nm == "default":
					var mr := int(_num(a.get("MRId", a.get("LocationMRId", "0"))))
					if obj_depth > 0:
						cur["default_mr"] = mr
					else:
						out["default_mr"] = mr
				elif nm == "options" and obj_depth < 0:
					out["options"] = a
			XMLParser.NODE_ELEMENT_END:
				if p.get_node_name() == "object" and obj_depth == depth:
					(out["objects"] as Array).append(cur)
					cur = {}
					obj_depth = -1
				depth -= 1
	# стабильный порядок отрисовки: дальние (меньший y) раньше
	var objs: Array = out["objects"]
	objs.sort_custom(func(a, b): return float(a.get("y", 0)) < float(b.get("y", 0)))
	return out


## <user_avatar><item LayerID="20" MediaResourceID="56" Color="16431467" .../>
static func parse_avatar(xml: String) -> Array:
	var out: Array = []
	if xml.strip_edges() == "":
		return out
	var p := XMLParser.new()
	if p.open_buffer(xml.to_utf8_buffer()) != OK:
		return out
	var in_avatar := false
	while p.read() == OK:
		if p.get_node_type() == XMLParser.NODE_ELEMENT:
			var nm := p.get_node_name()
			if nm == "user_avatar":
				in_avatar = true
			elif nm == "item" and in_avatar:
				var a := _attrs(p)
				a["LayerID"] = int(_num(a.get("LayerID", "0")))
				a["MediaResourceID"] = int(_num(a.get("MediaResourceID", "0")))
				if a.has("Color"):
					a["ColorValue"] = int(_num(a["Color"]))
				out.append(a)
		elif p.get_node_type() == XMLParser.NODE_ELEMENT_END:
			if p.get_node_name() == "user_avatar":
				in_avatar = false
	out.sort_custom(func(a, b): return int(a["LayerID"]) < int(b["LayerID"]))
	return out


static func _attrs(p: XMLParser) -> Dictionary:
	var d := {}
	for i in p.get_attribute_count():
		d[p.get_attribute_name(i)] = p.get_attribute_value(i)
	return d


static func _num(v) -> float:
	return str(v).to_float()
