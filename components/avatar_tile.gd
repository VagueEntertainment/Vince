extends Control
## An avatar theme in Avatars or the Shop.

signal chosen(theme_name:String)
signal pointed(theme_name:String)
signal left()

@export var avatheme := "":
	set(v):
		avatheme = v
		%Picture.texture = VinceUI.avatar_tex(avatheme, "chatbox.png")

func _on_tile_pressed() -> void:
	chosen.emit(avatheme)

func _on_tile_mouse_entered() -> void:
	pointed.emit(avatheme)

func _on_tile_mouse_exited() -> void:
	left.emit()
