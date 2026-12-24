extends Control
## Preview.qml: an avatar theme's preview picture and details, while the pointer is over it in Avatar_Select.

var avatheme := "default":
	set(v):
		avatheme = v
		_refresh()
## As in Preview.qml, the details are the default theme's for every theme.
var avathemeartist := "Benjamin Flanagin"
var avathemedate := "5-17-16"
var avathemeother := "www.example.com"
var avathemediscription := "default discription"

var _back: Panel
var _image: TextureRect
var _column: VBoxContainer
var _title: Label
var _lines: Array = []
var _rule: Panel
var _shown := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	_back = VinceUI.rect(Color(0.1, 0.1, 0.1, 0.7))
	add_child(_back)
	_image = VinceUI.image(null)
	_back.add_child(_image)
	_column = VBoxContainer.new()
	_column.mouse_filter = MOUSE_FILTER_IGNORE
	_back.add_child(_column)
	_title = _text()
	for i in 3:
		_lines.append(_text())
	_rule = VinceUI.rect(Color.WHITE, 0, Color.BLACK, 1)
	_rule.size_flags_horizontal = SIZE_SHRINK_CENTER
	_column.add_child(_rule)
	_lines.append(_text())
	get_parent().resized.connect(_layout)
	_layout()

func _text() -> Label:
	var l = VinceUI.label("", Color.WHITE, VinceUI.TEXT, true)
	l.clip_text = false
	_column.add_child(l)
	return l

func set_state(s:String) -> void:
	var show = s == "Show"
	if show != _shown:
		_shown = show
		VinceUI.animate(self, "modulate:a", 1.0 if show else 0.0)

func _layout() -> void:
	var p = get_parent().size
	VinceUI.place(self, Vector2(p.x * 0.01, p.y * 0.01), Vector2(p.x * 0.58, p.y * 0.98))
	VinceUI.place(_back, Vector2.ZERO, size)
	var iw = size.x * 0.30
	VinceUI.place(_image, Vector2(size.x * 0.01, 0), Vector2(iw, size.y))
	var x = size.x * 0.01 + iw
	var cw = size.x - iw
	_column.add_theme_constant_override("separation", int(size.y * 0.01))
	VinceUI.place(_column, Vector2(x, 0), Vector2(cw, 0))
	VinceUI.font_size(_title, size.y * 0.08)
	for l in _lines:
		VinceUI.font_size(l, size.y * 0.03)
	_rule.custom_minimum_size = Vector2(cw * 0.90, size.y * 0.01)
	_refresh()

func _refresh() -> void:
	if _title == null:
		return
	_image.texture = VinceUI.avatar_tex(avatheme, "preview.png")
	_title.text = avatheme
	_lines[0].text = "Artist: " + avathemeartist
	_lines[1].text = "Date: " + avathemedate
	_lines[2].text = "Other works: " + avathemeother
	_lines[3].text = "Discription:\n " + avathemediscription
