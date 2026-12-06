extends Control
## Простой просмотрщик извлечённых ассетов Шарарама.
## Читает res://assets/manifest.json (его генерирует swf2godot.py).

const MANIFEST_PATH := "res://assets/manifest.json"
const MAX_ITEMS := 600

var _items: Array = []
var _filtered: Array = []
var _grid: GridContainer
var _status: Label
var _search: LineEdit

func _ready() -> void:
	_build_ui()
	_load_manifest()
	_apply_filter("")

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.10, 0.12, 0.16)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	root.add_child(header)

	var title := Label.new()
	title.text = "Shararam — просмотр ассетов"
	title.add_theme_font_size_override("font_size", 22)
	header.add_child(title)

	_search = LineEdit.new()
	_search.placeholder_text = "Поиск по имени / SWF..."
	_search.custom_minimum_size = Vector2(320, 0)
	_search.text_changed.connect(_apply_filter)
	header.add_child(_search)

	_status = Label.new()
	header.add_child(_status)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = 8
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

func _load_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		_status.text = "Нет assets/manifest.json — запусти swf2godot.py"
		return
	var f := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	if data is Dictionary and data.has("items"):
		_items = data["items"]
	_status.text = "Всего: %d" % _items.size()

func _apply_filter(needle: String) -> void:
	if _grid == null:
		return
	for c in _grid.get_children():
		c.queue_free()
	_filtered.clear()
	var q := needle.strip_edges().to_lower()
	for it in _items:
		if q == "" or q in String(it.get("name", "")).to_lower() or q in String(it.get("source", "")).to_lower():
			_filtered.append(it)
			if _filtered.size() >= MAX_ITEMS:
				break
	for it in _filtered:
		_grid.add_child(_make_cell(it))
	_status.text = "Показано: %d / %d" % [_filtered.size(), _items.size()]

func _make_cell(it: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(120, 140)

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(112, 112)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var path := String(it.get("path", ""))
	if path != "" and ResourceLoader.exists(path):
		tr.texture = load(path)
	box.add_child(tr)

	var lbl := Label.new()
	lbl.text = String(it.get("name", "")).get_file()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.custom_minimum_size = Vector2(112, 0)
	box.add_child(lbl)
	return box
