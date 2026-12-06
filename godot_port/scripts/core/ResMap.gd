extends Node
## Карта ресурсов и текстовая база Шарарама (из resmap 897j5lf4e0j.swf).
##
## mr[id] -> {TId, Url, V}   ресурс → путь внутри rfl/fs/
## tr[id] -> "русский текст"
## ro[id], pc[id]            параметры комнат/окон (строки-выражения)
##
## Таблицы лежат в res://data/*.json (см. parse_resmap.py).

const DATA_DIR := "res://data"
const TEX_ROOT := "res://assets/textures/rfl/fs/"
const ITEMS_PATH := "res://data/items_wiki.json"

var mr: Dictionary = {}
var tr: Dictionary = {}
var ro: Dictionary = {}
var pc: Dictionary = {}
var items: Array = []
var _tex_cache: Dictionary = {}

func _ready() -> void:
	load_all()

func load_all() -> void:
	mr = _load_dict("resmap_mr.json")
	tr = _load_dict("resmap_tr.json")
	ro = _load_dict("resmap_ro.json")
	pc = _load_dict("resmap_pc.json")
	items = _load_array(ITEMS_PATH)
	print("[ResMap] mr=%d tr=%d items=%d" % [mr.size(), tr.size(), items.size()])

func _load_dict(name: String) -> Dictionary:
	var path := DATA_DIR + "/" + name
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_DICTIONARY else {}

func _load_array(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return []
	var f := FileAccess.open(path, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	return d if typeof(d) == TYPE_ARRAY else []

## Путь ресурса (например "3h/abc.png") по числовому id.
func url(id: int) -> String:
	var key := str(id)
	if mr.has(key):
		return str(mr[key].get("Url", ""))
	return ""

## Полный res:// путь к текстуре ресурса.
## В resmap URL заканчивается на .swf; рядом лежит отрендеренный .png/.svg/.jpg.
func texture_path(id: int) -> String:
	var u := url(id)
	if u == "":
		return ""
	var stem := u.get_basename()
	for ext in [".svg", ".png", ".jpg", ".jpeg", ".webp"]:
		var p: String = TEX_ROOT + stem + String(ext)
		if ResourceLoader.exists(p) or FileAccess.file_exists(p):
			return p
	return ""

## Загрузить текстуру ресурса (или null). Кэширует результат.
## SVG растрируется через Image.load_svg_from_string, поэтому импорт
## редактора не требуется — ассеты подхватываются на лету.
func texture(id: int, svg_scale: float = 2.0) -> Texture2D:
	var key := "%d@%.2f" % [id, svg_scale]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var p := texture_path(id)
	var tex: Texture2D = null
	if p != "":
		if ResourceLoader.exists(p):
			tex = load(p) as Texture2D
		elif FileAccess.file_exists(p):
			var img := Image.new()
			var err := ERR_CANT_OPEN
			if p.get_extension().to_lower() == "svg":
				var svg := FileAccess.get_file_as_string(p)
				err = img.load_svg_from_string(svg, svg_scale)
			else:
				err = img.load(ProjectSettings.globalize_path(p))
			if err == OK:
				tex = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


## Пустая/белая картинка (невидимый хотспот). Аватары и объекты
## с прозрачным SVG сюда не попадают: у них есть alpha=0.
func is_blank(id: int) -> bool:
	var tex := texture(id)
	if tex == null:
		return true
	var img := tex.get_image()
	if img == null:
		return false
	var w := img.get_width()
	var h := img.get_height()
	if w == 0 or h == 0:
		return true
	var step := maxi(1, int(min(w, h) / 32))
	var opaque := 0
	var white := 0
	var total := 0
	for y in range(0, h, step):
		for x in range(0, w, step):
			total += 1
			var c := img.get_pixel(x, y)
			if c.a > 0.08:
				opaque += 1
				if c.r > 0.94 and c.g > 0.94 and c.b > 0.94:
					white += 1
	if total == 0:
		return true
	if opaque == 0:
		return true
	return white == total

## Русская строка по id (из таблицы tr).
func text(id: int, fallback: String = "") -> String:
	var key := str(id)
	if tr.has(key):
		return str(tr[key])
	return fallback

## Список предметов с вики: [{name, type, price, where, ...}]
func find_items(needle: String, limit: int = 200) -> Array:
	var q := needle.strip_edges().to_lower()
	var out: Array = []
	for it in items:
		var nm := str(it.get("name", ""))
		if q == "" or q in nm.to_lower():
			out.append(it)
			if out.size() >= limit:
				break
	return out
