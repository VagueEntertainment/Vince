extends Control
## Someone in the Address Book or Find People, with a button at the end: remove or add.

signal chosen(person:Dictionary)
signal end_pressed(person:Dictionary)

## A twentieth of the panel's height.
@export var height := 0.0:
	set(h):
		height = h
		custom_minimum_size.y = h
		%Face.offset_right = h * 0.98
		%Cells.offset_left = h * 0.98
		%Cells.offset_right = h * 0.04
		%End.offset_left = %End.offset_right - h * 0.94

var _person := {}

## Shows an addressbook or findpeeps row: {theid, name, avatar, lastseen}. icon is the end button's.
func load_person(p:Dictionary, icon:Texture2D) -> void:
	_person = p
	%Face.texture = VinceUI.avatar_tex(str(p.avatar), "chatbox.png")
	%PersonName.text = str(p.name)
	%LastSeen.text = str(p.lastseen)
	%Icon.texture = icon
	%Back.theme_type_variation = &"RowEven" if get_index() % 2 == 0 else &"RowOdd"

func _on_back_pressed() -> void:
	chosen.emit(_person)

func _on_end_pressed() -> void:
	end_pressed.emit(_person)
