extends Control
## Dialog_Box.qml: the line being said, "speaker: message", which fades out after a while.

var _back: Panel
var _text: Label
var _fadeout: Timer
var _last := ""

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_back = VinceUI.rect(Color(0.1, 0.1, 0.1, 0.8), 8)
	_back.clip_contents = true
	_back.modulate.a = 0.0
	add_child(_back)
	_text = VinceUI.label("", Color.WHITE, 14, true)
	_back.add_child(_text)
	_fadeout = Timer.new()
	_fadeout.one_shot = true
	_fadeout.timeout.connect(func(): VinceUI.animate(_back, "modulate:a", 0.0))
	add_child(_fadeout)
	resized.connect(_layout)
	Vince.changed.connect(func(prop, _v):
		if prop in [&"currentmessage", &"speaker"]:
			_refresh())
	_layout()

func _layout() -> void:
	VinceUI.place(_back, Vector2.ZERO, size)
	var m = size.y * 0.01
	VinceUI.place(_text, Vector2(m, m), size * 0.98)
	VinceUI.font_size(_text, size.y * 0.2)

func _refresh() -> void:
	var msg = Vince.currentmessage
	var t = Vince.speaker + ": " + VinceDB.unescape(msg) if msg.length() > 1 else ""
	if t == _last:
		return
	_last = t
	_text.text = t
	VinceUI.animate(_back, "modulate:a", 1.0)
	if _fadeout.is_stopped():  # QML's "running = true" doesn't restart a running timer
		var ms = 400 * msg.length()
		_fadeout.start((ms if ms > 1500 else ms + 1000) / 1000.0)
