extends Control
## A picture in Backgrounds.

signal chosen(theme_name:String, file:String)

var _theme_name := ""
var _file := ""

func load_background(theme_name:String, file:String) -> void:
	_theme_name = theme_name
	_file = file
	%Picture.texture = VinceUI.tex("res://themes/backgrounds/%s/%s" % [theme_name, file])

func _on_tile_pressed() -> void:
	chosen.emit(_theme_name, _file)
