extends Control
## Avatar_Area.qml: one chatter's avatar standing at the left (locale 1), right (2) or centre (3), with a name tag.
## Seat 0 is ava1 (this user), 1-3 are ava2-ava4.

@export var seat := 0

var _pos: Control
var _image: TextureRect
var _tag: Panel
var _name: Label
var _shown := false

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	modulate.a = 0.0
	_pos = Control.new()
	_pos.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_pos)
	_image = VinceUI.image(null)
	_pos.add_child(_image)
	_tag = VinceUI.rect(Color(0.4, 0.4, 0.4, 0.8), 8)
	_pos.add_child(_tag)
	_name = VinceUI.label("", Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tag.add_child(_name)
	resized.connect(_refresh)
	Vince.changed.connect(func(_p, _v): _refresh())
	Vince.avatar_changed.connect(func(i):
		if i == seat:
			_refresh())
	_refresh()

func avatheme() -> String:
	return [Vince.avatar1, Vince.avatar2, Vince.avatar3, Vince.avatar4][seat]

func chatter_name() -> String:
	return [Vince.username, Vince.username2, Vince.username3, Vince.username4][seat]

## "Show" or "Hide": what main.js set, else main.qml's binding (shown while the seat has an avatar).
func state() -> String:
	var s = str(Vince.ava[seat].state)
	return s if s != "" else ("Show" if avatheme() != " " else "Hide")

func _refresh() -> void:
	var a = Vince.ava[seat]
	var locale = int(a.locale)
	var w = size.x * (0.40 if locale != 3 else 0.60)
	var h = size.y * 0.80
	var x = 0.0
	match locale:
		2: x = size.x - w
		3: x = (size.x - w) * 0.5
	VinceUI.place(_pos, Vector2(x, size.y - h), Vector2(w, h))
	VinceUI.place(_image, Vector2.ZERO, Vector2(w, h))
	var side = {1: "l", 2: "r", 3: "c"}.get(locale, "l")
	_image.texture = VinceUI.avatar_tex(avatheme(), "%s/%s.png" % [side, a.emotion])
	var tw = w * 0.45
	var th = h * 0.08
	VinceUI.place(_tag, Vector2((w - tw) * 0.5 - 10, h - h * 0.10 - th), Vector2(tw, th))
	VinceUI.place(_name, Vector2.ZERO, Vector2(tw, th))
	VinceUI.font_size(_name, th * 0.5)
	_name.text = chatter_name()
	var show = state() == "Show"
	if show != _shown:
		_shown = show
		VinceUI.animate(self, "modulate:a", 1.0 if show else 0.0)
