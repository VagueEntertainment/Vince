extends Control
## A room in the Areas list: how many are in it, its last line, who's there and when.

signal chosen(room:String)

## A tenth of the panel's height.
@export var height := 0.0:
	set(h):
		height = h
		custom_minimum_size.y = h
		%Cells.offset_right = -h * 0.94
		%Leave.offset_left = %Leave.offset_right - h * 0.94
		VinceUI.font_size(%Names, floorf((h * 0.98 - %Names.text.length()) * 0.2))

var _room := ""

## Shows a roomlist row: {partynum, lastmessage, lastdate, room, party_names}.
func load_room(r:Dictionary) -> void:
	_room = str(r.room)
	%Party.text = str(int(r.partynum) - 1)
	%LastMessage.text = str(r.lastmessage)
	%Names.text = str(r.party_names)
	%LastDate.text = str(r.lastdate)
	%Back.theme_type_variation = &"RowEven" if get_index() % 2 == 0 else &"RowOdd"

func _on_back_pressed() -> void:
	chosen.emit(_room)

## The leave button only changes color, as in the original.
func _on_leave_mouse_exited() -> void:
	%Leave.theme_type_variation = &"LeaveButtonLeft"
