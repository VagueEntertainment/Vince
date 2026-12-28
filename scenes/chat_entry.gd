extends Control
## Chat_entry.qml: the line being typed, the send button, and the replay controls (back, play/pause, forward; back and
## forward do nothing, as in the original).

## A replay began: the log empties.
signal replay_started()

const PLAY = preload("res://graphics/media-playback-start.svg")
const PAUSE = preload("res://graphics/media-playback-pause.svg")

func _ready() -> void:
	Vince.changed.connect(_on_vince_changed)
	_on_vince_changed(&"roomid", Vince.roomid)
	_on_vince_changed(&"playing", Vince.playing)

func _on_vince_changed(prop:StringName, _value) -> void:
	match str(prop):
		"roomid": visible = Vince.roomid != " "
		"playing": %Play.texture_normal = PLAY if Vince.playing == 0 else PAUSE

func _on_line_text_submitted(_text:String) -> void:
	submit()

## Says the typed line: stores it in the room's log and sends it.
func submit() -> void:
	var text = %Line.text
	if text.strip_edges() == "":  # fix: Enter on an empty field stored an empty line
		return
	Vince.remote = 0
	Vince.currentmessage = text
	%Line.text = ""
	Vince.currentid = Vince.id
	Vince.speaker = Vince.username
	VinceDB.save_chat()
	VinceNet.send_chat(Vince.roomid, Vince.currentmessage)

func _on_play_pressed() -> void:
	if Vince.playing == 0:
		Vince.playing = 1
		if Vince.currentframe == 1:  # from the start: everyone back where a room opens, whatever the chat did since
			for i in 4:
				Vince.set_ava(i, "locale", 2 if i % 2 == 1 else 1)
				Vince.set_ava(i, "emotion", "blank")
		_restart_playback()
		replay_started.emit()
	else:
		Vince.playing = 0
		%Playback.stop()

## The playback timer's interval follows the line on screen, as Chat_entry.qml's binding did.
func _restart_playback() -> void:
	var ms = 400 * Vince.currentmessage.length()
	%Playback.start((ms if ms > 1800 else ms + 1300) / 1000.0)

func _on_playback_timeout() -> void:
	if Vince.currentframe < Vince.frames:
		VinceDB.play_log(Vince.roomid)
		_restart_playback()
	else:
		Vince.currentframe = 1
		%Playback.stop()
		Vince.playing = 0
