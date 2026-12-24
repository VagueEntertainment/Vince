extends Control
## Dialog_Box.qml: the line being said, "speaker: message", which fades out after a while.

var _last := ""

func _ready() -> void:
	Vince.changed.connect(_on_vince_changed)

func _on_vince_changed(prop:StringName, _value) -> void:
	if prop in [&"currentmessage", &"speaker"]:
		_refresh()

func _on_resized() -> void:
	VinceUI.font_size(%Said, size.y * 0.2)

func _on_fadeout_timeout() -> void:
	VinceUI.animate(%Back, "modulate:a", 0.0)

func _refresh() -> void:
	var msg = Vince.currentmessage
	var t = Vince.speaker + ": " + VinceDB.unescape(msg) if msg.length() > 1 else ""
	if t == _last:
		return
	_last = t
	%Said.text = t
	VinceUI.animate(%Back, "modulate:a", 1.0)
	var ms = 400 * msg.length()  # starts over for each line: a QML timer does when its interval changes
	%Fadeout.start((ms if ms > 1500 else ms + 1000) / 1000.0)
