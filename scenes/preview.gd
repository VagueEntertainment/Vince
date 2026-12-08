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
	_title = VinceUI.label("", Color.WHITE, 14, true)
	_back.add_child(_title)
	for i in 4:
		var l = VinceUI.label("", Color.WHITE, 12, true)
		_back.add_child(l)
		_lines.append(l)
	_rule = VinceUI.rect(Color.WHITE, 0, Color.BLACK, 1)
	_back.add_child(_rule)
	get_parent().resized.connect(_layout)
	_layout()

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
	var gap = size.y * 0.01
	var y = 0.0
	VinceUI.font_size(_title, size.y * 0.08)
	VinceUI.place(_title, Vector2(x, y), Vector2(cw, size.y * 0.10))
	y += size.y * 0.10 + gap
	for i in 3:
		VinceUI.font_size(_lines[i], size.y * 0.03)
		VinceUI.place(_lines[i], Vector2(x, y), Vector2(cw, size.y * 0.05))
		y += size.y * 0.05 + gap
	VinceUI.place(_rule, Vector2(x + cw * 0.05, y), Vector2(cw * 0.90, size.y * 0.01))
	y += size.y * 0.01 + gap
	VinceUI.font_size(_lines[3], size.y * 0.03)
	VinceUI.place(_lines[3], Vector2(x, y), Vector2(cw, size.y - y))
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
