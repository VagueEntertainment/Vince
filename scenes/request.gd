extends Control
## Request.qml: asks someone to join a room (type 0), or shows someone's request to join theirs (type 1).

var type := 0
var inviteid := " "
var invitename := " "
var theroom := " "
var state := "Hide"

var _tween: Tween

func _ready() -> void:
	Vince.changed.connect(_on_vince_changed)
	Vince.ui_request.connect(_on_ui_request)
	refresh()

func _on_vince_changed(prop:StringName, _value) -> void:
	if prop == &"roomid":
		refresh()

func _on_ui_request(what:StringName, arg) -> void:
	if what == &"request" and arg is Dictionary:
		for k in ["type", "inviteid", "invitename", "theroom"]:
			if arg.has(k):
				set(k, arg[k])
		set_state(str(arg.get("state", state)))

func set_state(s:String) -> void:
	state = s
	if s == "Hide":
		type = 0  # fix: after a Join, the next request from the address book was a Join too
	refresh()
	if _tween:
		_tween.kill()
	_tween = VinceUI.slide(self, "top", 0.3, 0.7) if state == "Show" else VinceUI.slide(self, "top", 1.0, 1.4)

func refresh() -> void:
	if type == 1:  # fix: an incoming request said "Asking <them> to join current room"
		%Question.text = "%s asks you\nto join their room" % invitename
	elif Vince.roomid == " ":
		%Question.text = "Create new room with\n" + invitename
	else:
		%Question.text = "Asking " + invitename + "\n To Join current room"
	%Okay.text = "Request" if type == 0 else "Join"

func _on_resized() -> void:
	VinceUI.font_size(%Question, size.x * 0.05)
	for b in [%Cancel, %Okay]:
		VinceUI.font_size(b, size.y * 0.098)

func _on_cancel_pressed() -> void:
	var was = type
	set_state("Hide")
	if was != 0:
		VinceNet.decline_request(theroom)

func _on_okay_pressed() -> void:
	if type == 0:
		if Vince.roomid == " ":
			VinceDB.create_area("local")
		VinceNet.send_request(Vince.roomid, inviteid, invitename)
	else:
		VinceDB.create_area(theroom)
		VinceNet.accept_request(theroom)
