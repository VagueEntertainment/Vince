extends Panel
## Auth.qml (os_connect): makes the user's account on the Thicket network, or logs in to it. Thicket needs a
## password, which OpenSeed didn't; a new account's recovery code is shown once.

var state := "Hide"
var mode := "create"   # or "login"

var _logo: TextureRect
var _column: VBoxContainer
var _title: Label
var _about: Label
var _username: LineEdit
var _email_label: Label
var _email: LineEdit
var _password: LineEdit
var _switch: Button
var _info: Label
var _okay: Panel
var _cancel: Panel
var _code_page: VBoxContainer
var _code: Label

const ABOUT = "VINCE uses the Thicket network for background services. Your password never leaves this device, and your email address is stored encrypted, so only you can read it. Everything else is done through your user ID."

func _ready() -> void:
	add_theme_stylebox_override("panel", VinceUI.box(Color.WHITE, 8, VinceUI.GRAY, 10))
	_logo = VinceUI.image(VinceUI.tex("res://addons/thicket_sdk/imgs/thicket.png"))
	_logo.modulate.a = 0.2
	add_child(_logo)
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 9)  # Auth.qml's 13, less for the password it didn't have
	add_child(_column)
	_title = _text("Thicket Connect")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_column.add_child(_rule())
	_about = _text(ABOUT, true)
	_column.add_child(_rule())
	_text("User Name").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_username = _field()
	_username.text_changed.connect(func(t): Vince.username = t)
	_email_label = _text("Email Address")
	_email_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_email = _field()
	_email.text_changed.connect(func(t): Vince.useremail = t)
	_text("Password").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_password = _field()
	_password.secret = true
	_password.placeholder_text = "at least 10 characters"
	_password.text_submitted.connect(func(_t): _on_okay())
	_switch = Button.new()
	for s in ["normal", "hover", "pressed"]:
		_switch.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_switch.add_theme_color_override("font_hover_color", Color.BLACK)
	_switch.add_theme_color_override("font_color", Color.DIM_GRAY)
	_switch.pressed.connect(func(): set_mode("login" if mode == "create" else "create"))
	_column.add_child(_switch)
	_info = _text("", true)
	_info.add_theme_color_override("font_color", Color.FIREBRICK)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_okay = _button("Okay", _on_okay)
	_cancel = _button("Cancel", func(): get_tree().quit())
	_build_code_page()
	VinceNet.auth_message.connect(_message)
	VinceNet.recovery_code.connect(_show_code)
	Vince.ui_request.connect(func(what, arg):
		if what == &"auth":
			if str(arg) == "Hide" and _code_page.visible:
				return  # the recovery code stays until the user says they've written it down
			if str(arg) == "Login":
				set_mode("login")
			set_state("Hide" if str(arg) == "Hide" else "Show"))
	get_parent().resized.connect(_layout)
	set_mode("create")
	set_state("Hide")
	_layout()

func _text(t:String, wrap := false) -> Label:
	var l = VinceUI.label(t, Color.BLACK, 14, wrap)
	l.clip_text = false
	_column.add_child(l)
	return l

func _rule() -> ColorRect:
	var r = ColorRect.new()
	r.color = Color.LIGHT_GRAY
	r.custom_minimum_size.y = 1
	return r

func _field() -> LineEdit:
	var e = VinceUI.field()
	e.size_flags_horizontal = SIZE_SHRINK_CENTER
	_column.add_child(e)
	return e

func _button(t:String, on_click:Callable) -> Panel:
	var b = VinceUI.rect(Color.WHITE, 8, Color.LIGHT_GRAY, 1)
	var l = VinceUI.label(t)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	add_child(b)
	VinceUI.mouse_area(b, on_click, func():
		VinceUI.recolor(b, VinceUI.GRAY)
		l.add_theme_color_override("font_color", Color.WHITE), func():
		VinceUI.recolor(b, Color.WHITE)
		l.add_theme_color_override("font_color", Color.BLACK))
	return b

func _build_code_page() -> void:
	_code_page = VBoxContainer.new()
	_code_page.add_theme_constant_override("separation", 16)
	_code_page.visible = false
	add_child(_code_page)
	var head = VinceUI.label("Your recovery code", Color.BLACK, 22)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_page.add_child(head)
	var why = VinceUI.label("Write it down and keep it safe. It's the only way back into your account if you forget your password, and it won't be shown again.", Color.BLACK, 14, true)
	why.clip_text = false
	_code_page.add_child(why)
	_code = VinceUI.label("", Color.BLACK, 20, true)
	_code.clip_text = false
	_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_page.add_child(_code)
	var go = Button.new()
	go.text = "I've written it down"
	go.size_flags_horizontal = SIZE_SHRINK_CENTER
	go.pressed.connect(func():
		_code_page.visible = false
		_column.visible = true
		_okay.visible = true
		_cancel.visible = true
		if VinceNet.logged_in():
			set_state("Hide"))
	_code_page.add_child(go)

func _show_code(code:String) -> void:
	set_state("Show")
	_code.text = code
	_column.visible = false
	_okay.visible = false
	_cancel.visible = false
	_code_page.visible = true

func set_mode(m:String) -> void:
	mode = m
	_email_label.visible = m == "create"
	_email.visible = m == "create"
	_switch.text = "I already have an account" if m == "create" else "Make a new account"
	if m == "login" and _username.text == "":
		_username.text = Vince.username
	_message("")
	_layout()

func _message(t:String) -> void:
	_info.text = t
	_info.visible = t != ""  # an empty line would push the fields under the buttons

func set_state(s:String) -> void:
	state = s
	visible = s == "Show"
	if visible:
		_username.grab_focus()

func _on_okay() -> void:
	_message("checking")
	VinceNet.oseed_auth(_username.text, _email.text, _password.text, mode)

func _layout() -> void:
	var p = get_parent().size
	size = Vector2(p.x * 0.60, p.y * 0.70)
	position = (p - size) * 0.5
	VinceUI.place(_logo, Vector2.ZERO, size)
	var w = size.x
	VinceUI.font_size(_title, w * 0.07)
	for l in _column.get_children():
		if l is Label and l != _title:
			VinceUI.font_size(l, VinceUI.TEXT if l in [_about, _info] else w * 0.03)
		elif l is LineEdit:
			l.custom_minimum_size.x = w * 0.80
		elif l is ColorRect:
			l.custom_minimum_size.y = 3
	_about.custom_minimum_size.x = w * 0.90
	_column.size = Vector2(w * 0.90, 0)
	_column.position = Vector2(w * 0.05, maxf(10, (size.y - _column.get_combined_minimum_size().y) * 0.5))
	var bw = w * 0.20
	var bh = size.y * 0.10
	VinceUI.place(_okay, Vector2(w - 20 - bw, size.y - 20 - bh), Vector2(bw, bh))
	VinceUI.place(_cancel, Vector2(20, size.y - 20 - bh), Vector2(bw, bh))
	for b in [_okay, _cancel]:
		VinceUI.place(b.get_child(0), Vector2.ZERO, Vector2(bw, bh))
		VinceUI.font_size(b.get_child(0), bh / 2)
	VinceUI.place(_code_page, Vector2(w * 0.1, size.y * 0.2), Vector2(w * 0.8, size.y * 0.6))
