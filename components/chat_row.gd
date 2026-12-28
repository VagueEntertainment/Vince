extends Control
## One line of the chat log: the chatter's face, and what they said, on their side.

## A tenth of the log's height.
@export var height := 0.0:
	set(h):
		height = h
		custom_minimum_size.y = h
		%Face.custom_minimum_size.x = h * 0.9
		VinceUI.font_size(%Message, floorf(h * 0.27))

## Shows a chatlog row: {name, ava, message, LoR}. LoR 1 is the right side.
func load_line(item:Dictionary) -> void:
	%Picture.texture = VinceUI.avatar_tex(str(item.get("ava", "")), "chatbox.png")
	%Message.text = "%s: %s" % [item.get("name", ""), item.get("message", "")]
	if int(item.get("LoR", 0)) == 1:
		%Line.move_child(%Face, -1)
		%Message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
