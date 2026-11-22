extends Control
## Request.qml: asks someone to join a room (type 0), or shows someone's request to join theirs (type 1).

var type := 0
var inviteid := " "
var invitename := " "
var theroom := " "
var state := "Hide"

var _back: Panel
var _title: Label
var _cancel: Panel
var _ok: Panel
var _ok_label: Label
var _tween: Tween

func _ready() -> void:
	_back = VinceUI.rect(Color.DARK_GRAY, 0, Color(0.5, 0.5, 0.5, 0.6), 4)
	_back.mouse_filter = MOUSE_FILTER_STOP
	add_child(_back)
	_title = VinceUI.label("", Color.WHITE, 14, true)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.clip_text = false
	add_child(_title)
	_cancel = _button("Cancel", _on_cancel)
	_ok = _button("Request", _on_ok)
	_ok_label = _ok.get_child(0)
	get_parent().resized.connect(_layout)
	Vince.changed.connect(func(prop, _v):
		if prop == &"roomid":
			_refresh())
	Vince.ui_request.connect(func(what, arg):
		if what == &"request" and arg is Dictionary:
			for k in ["type", "inviteid", "invitename", "theroom"]:
				if arg.has(k):
					set(k, arg[k])
			set_state(str(arg.get("state", state))))
	_layout()

func _button(text:String, on_click:Callable) -> Panel:
	var b = VinceUI.rect(Color.LIGHT_GRAY, 8)
	var l = VinceUI.label(text, Color.WHITE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	add_child(b)
	VinceUI.mouse_area(b, on_click)
	return b

func set_state(s:String) -> void:
	state = s
	if s == "Hide":
		type = 0  # fix: after a Join, the next request from the address book was a Join too
	_refresh()
	if _tween:
		_tween.kill()
	_tween = VinceUI.animate(self, "position:y", _y())

func _y() -> float:
	var p = get_parent().size
	return (p.y - size.y) * 0.5 if state == "Show" else p.y

func _refresh() -> void:
	if type == 1:  # fix: an incoming request said "Asking <them> to join current room"
		_title.text = "%s asks you\nto join their room" % invitename
	elif Vince.roomid == " ":
		_title.text = "Create new room with\n" + invitename
	else:
		_title.text = "Asking " + invitename + "\n To Join current room"
	_ok_label.text = "Request" if type == 0 else "Join"

func _layout() -> void:
	var p = get_parent().size
	size = Vector2(p.x * 0.60, p.y * 0.40)
	position = Vector2((p.x - size.x) * 0.5, _y())
	VinceUI.place(_back, Vector2.ZERO, size)
	VinceUI.place(_title, Vector2(0, size.y * 0.01), Vector2(size.x, size.y * 0.7))
	VinceUI.font_size(_title, size.x * 0.05)
	var rw = size.x * 0.98
	var bw = rw * 0.45
	var bh = size.y * 0.2 * 0.98
	var gap = size.x * 0.09
	var x = (size.x - (bw * 2 + gap)) * 0.5
	var y = size.y - size.y * 0.01 - size.y * 0.2
	for b in [_cancel, _ok]:
		VinceUI.place(b, Vector2(x, y), Vector2(bw, bh))
		VinceUI.place(b.get_child(0), Vector2.ZERO, Vector2(bw, bh))
		VinceUI.font_size(b.get_child(0), bh * 0.5)
		x += bw + gap
	_refresh()

func _on_cancel() -> void:
	var was = type
	set_state("Hide")
	if was != 0:
		VinceNet.decline_request(theroom)

func _on_ok() -> void:
	if type == 0:
		if Vince.roomid == " ":
			VinceDB.create_area("local")
		VinceNet.send_request(Vince.roomid, inviteid, invitename)
	else:
		VinceDB.create_area(theroom)
		VinceNet.accept_request(theroom)
