extends Control
## Background.qml: the room's background picture, cropped to fill the window.

var _image: TextureRect

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.color = Color.DARK_GRAY
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	_image = VinceUI.image(null, false)
	_image.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_image)
	Vince.changed.connect(func(prop, _v):
		if prop in [&"background", &"themename"]:
			_refresh())
	_refresh()

func _refresh() -> void:
	if Vince.themename == "none":
		_image.texture = VinceUI.tex("res://graphics/" + Vince.background)
	else:
		_image.texture = VinceUI.tex("res://themes/backgrounds/%s/%s" % [Vince.themename, Vince.background])
