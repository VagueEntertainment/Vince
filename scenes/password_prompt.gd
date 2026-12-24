extends Panel
## Not in the QML app: Thicket asks for the password again before a signed change (making or inviting to a
## room's group) after a remembered login (auth "key_needed").

var _field: LineEdit

func _ready() -> void:
	add_theme_stylebox_override("panel", VinceUI.box(Color.WHITE, 8, VinceUI.GRAY, 6))
	var v = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	add_child(v)
	var l = VinceUI.label("Enter your password to continue", Color.BLACK, 16, true)
	l.clip_text = false
	v.add_child(l)
	_field = VinceUI.field("password")
	_field.secret = true
	_field.text_submitted.connect(func(_t): _ok())
	v.add_child(_field)
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var cancel = Button.new()
	cancel.text = "Cancel"
	cancel.pressed.connect(hide)
	var ok = Button.new()
	ok.text = "Okay"
	ok.pressed.connect(_ok)
	row.add_child(cancel)
	row.add_child(ok)
	v.add_child(row)
	VinceNet.key_needed.connect(func():
		show()
		_field.grab_focus())
	get_parent().resized.connect(_layout)
	hide()
	_layout()

func _ok() -> void:
	VinceNet.unlock(_field.text)
	_field.text = ""
	hide()

func _layout() -> void:
	var p = get_parent().size
	size = Vector2(maxf(320, p.x * 0.3), 150)
	position = (p - size) * 0.5
