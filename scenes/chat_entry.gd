extends Control
## Chat_entry.qml: the line being typed, the send button, and the replay controls (back, play/pause, forward).

## Chat_box, for its wipe flag.
var chatbox: Node

var _box: Panel
var _field: LineEdit
var _send: Panel
var _controls: Panel
var _back: TextureRect
var _play: TextureRect
var _forward: TextureRect
var _playback: Timer

func _ready() -> void:
	_box = VinceUI.rect(Color(0.1, 0.1, 0.1, 0.8), 8)
	_box.mouse_filter = MOUSE_FILTER_PASS
	add_child(_box)
	_field = VinceUI.field("Enter Text here")
	_field.keep_editing_on_text_submit = true  # fix: after a line was sent, the next one couldn't be typed
	_field.text_submitted.connect(func(_t): submit())
	_box.add_child(_field)
	_send = VinceUI.rect(Color.BLACK)
	_box.add_child(_send)
	var enter = VinceUI.image(VinceUI.tex("res://graphics/keyboard-enter.svg"))
	_send.add_child(enter)
	VinceUI.mouse_area(_send, submit)
	_controls = VinceUI.rect(Color.LIGHT_GRAY, 8)
	add_child(_controls)
	_back = VinceUI.image(VinceUI.tex("res://graphics/media-skip-backward.svg"))  # does nothing, as in the original
	_play = VinceUI.image(null)
	_forward = VinceUI.image(VinceUI.tex("res://graphics/media-skip-forward.svg"))  # does nothing, as in the original
	for c in [_back, _play, _forward]:
		_controls.add_child(c)
	VinceUI.mouse_area(_play, _toggle_play)
	_playback = Timer.new()
	_playback.timeout.connect(_on_playback)
	add_child(_playback)
	resized.connect(_layout)
	Vince.changed.connect(_on_changed)
	visible = Vince.roomid != " "
	_play_icon()
	_layout()

func _on_changed(prop:StringName, _v) -> void:
	match str(prop):
		"roomid": visible = Vince.roomid != " "
		"playing": _play_icon()

func _layout() -> void:
	VinceUI.place(_box, Vector2.ZERO, size)
	VinceUI.place(_field, Vector2(size.x * 0.01, size.y * 0.01), Vector2(size.x * 0.95, size.y * 0.98))
	var s = size.y * 0.7
	VinceUI.place(_send, Vector2(size.x - s, (size.y - s) * 0.5), Vector2(s, s))
	_send.add_theme_stylebox_override("panel", VinceUI.box(Color.BLACK, int(s / 2)))
	VinceUI.place(_send.get_child(0), Vector2(s * 0.15, s * 0.15), Vector2(s * 0.7, s * 0.7))
	var ch = size.y * 0.80
	var cw = size.x * 0.08
	VinceUI.place(_controls, Vector2(size.x - cw, -ch), Vector2(cw, ch))
	var icon = ch * 0.80
	var x = (cw - icon * 3) * 0.5
	for c in [_back, _play, _forward]:
		VinceUI.place(c, Vector2(x, (ch - icon) * 0.5), Vector2(icon, icon))
		x += icon

func _play_icon() -> void:
	_play.texture = VinceUI.tex("res://graphics/media-playback-start.svg" if Vince.playing == 0 else "res://graphics/media-playback-pause.svg")

## Says the typed line: stores it in the room's log and sends it.
func submit() -> void:
	var text = _field.text
	if text.strip_edges() == "":  # fix: Enter on an empty field stored an empty line
		return
	Vince.remote = 0
	Vince.currentmessage = text
	_field.text = ""
	Vince.currentid = Vince.id
	Vince.speaker = Vince.username
	VinceDB.save_chat()
	VinceNet.send_chat(Vince.roomid, Vince.currentmessage)

func _toggle_play() -> void:
	if Vince.playing == 0:
		Vince.playing = 1
		if Vince.currentframe == 1:  # from the start: everyone back where a room opens, whatever the chat did since
			for i in 4:
				Vince.set_ava(i, "locale", 2 if i % 2 == 1 else 1)
				Vince.set_ava(i, "emotion", "blank")
		_restart_playback()
		if chatbox:
			chatbox.wipe = 1
	else:
		Vince.playing = 0
		_playback.stop()

## The playback timer's interval follows the line on screen, as Chat_entry.qml's binding did.
func _restart_playback() -> void:
	var ms = 400 * Vince.currentmessage.length()
	_playback.start((ms if ms > 1800 else ms + 1300) / 1000.0)

func _on_playback() -> void:
	if Vince.currentframe < Vince.frames:
		VinceDB.play_log(Vince.roomid)
		_restart_playback()
	else:
		Vince.currentframe = 1
		_playback.stop()
		Vince.playing = 0
