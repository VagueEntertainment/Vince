extends Panel
## Not in the QML app: Thicket asks for the password again before a signed change (making or inviting to a
## room's group) after a remembered login (auth "key_needed").

func _ready() -> void:
	VinceNet.key_needed.connect(_on_key_needed)

func _on_key_needed() -> void:
	show()
	%Password.grab_focus()

func _on_password_text_submitted(_text:String) -> void:
	_on_okay_pressed()

func _on_okay_pressed() -> void:
	VinceNet.unlock(%Password.text)
	%Password.text = ""
	hide()
