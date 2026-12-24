extends Control
## Background.qml: the room's background picture, cropped to fill the window.

func _ready() -> void:
	Vince.changed.connect(_on_vince_changed)
	_refresh()

func _on_vince_changed(prop:StringName, _value) -> void:
	if prop in [&"background", &"themename"]:
		_refresh()

func _refresh() -> void:
	if Vince.themename == "none":
		%Picture.texture = VinceUI.tex("res://graphics/" + Vince.background)
	else:
		%Picture.texture = VinceUI.tex("res://themes/backgrounds/%s/%s" % [Vince.themename, Vince.background])
