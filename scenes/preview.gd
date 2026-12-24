extends Control
## Preview.qml: an avatar theme's preview picture and details, while the pointer is over it in Avatar_Select. As in
## Preview.qml, the details (in the scene) are the default theme's for every theme.

@export var avatheme := "default":
	set(v):
		avatheme = v
		%ThemeName.text = avatheme
		%Picture.texture = VinceUI.avatar_tex(avatheme, "preview.png")

var _shown := false

func show_theme(theme_name:String) -> void:
	avatheme = theme_name
	_set_shown(true)

func hide_theme() -> void:
	_set_shown(false)

func _set_shown(show:bool) -> void:
	if show != _shown:
		_shown = show
		VinceUI.animate(self, "modulate:a", 1.0 if show else 0.0)

func _on_resized() -> void:
	%Details.add_theme_constant_override("separation", int(size.y * 0.01))
	VinceUI.font_size(%ThemeName, size.y * 0.08)
	for l in [%Artist, %Date, %OtherWorks, %Description]:
		VinceUI.font_size(l, size.y * 0.03)
	%Rule.custom_minimum_size = Vector2(size.x * 0.63, size.y * 0.01)
