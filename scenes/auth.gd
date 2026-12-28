extends Panel
## Auth.qml (os_connect): makes the user's account on the Thicket network, or logs in to it. Thicket needs a
## password, which OpenSeed didn't; a new account's recovery code is shown once.

var state := "Hide"
var mode := "create"   # or "login"

func _ready() -> void:
	VinceNet.auth_message.connect(_message)
	VinceNet.recovery_code.connect(_show_code)
	Vince.ui_request.connect(_on_ui_request)

func _on_ui_request(what:StringName, arg) -> void:
	if what != &"auth":
		return
	if str(arg) == "Hide" and %CodePage.visible:
		return  # the recovery code stays until the user says they've written it down
	if str(arg) == "Login":
		set_mode("login")
	set_state("Hide" if str(arg) == "Hide" else "Show")

func set_state(s:String) -> void:
	state = s
	visible = s == "Show"
	if visible:
		%Username.grab_focus()

func set_mode(m:String) -> void:
	mode = m
	%EmailLabel.visible = m == "create"
	%Email.visible = m == "create"
	%Switch.text = "I already have an account" if m == "create" else "Make a new account"
	if m == "login" and %Username.text == "":
		%Username.text = Vince.username
	_message("")

func _message(t:String) -> void:
	%Info.text = t
	%Info.visible = t != ""  # an empty line would push the fields under the buttons

func _show_code(code:String) -> void:
	set_state("Show")
	%Code.text = code
	_show_code_page(true)

func _show_code_page(show:bool) -> void:
	%CodePage.visible = show
	for c in [%Login, %Okay, %Cancel]:
		c.visible = !show

func _on_code_noted_pressed() -> void:
	_show_code_page(false)
	if VinceNet.logged_in():
		set_state("Hide")

func _on_username_text_changed(t:String) -> void:
	Vince.username = t

func _on_email_text_changed(t:String) -> void:
	Vince.useremail = t

func _on_password_text_submitted(_t:String) -> void:
	_on_okay_pressed()

func _on_switch_pressed() -> void:
	set_mode("login" if mode == "create" else "create")

func _on_okay_pressed() -> void:
	_message("checking")
	VinceNet.oseed_auth(%Username.text, %Email.text, %Password.text, mode)

func _on_cancel_pressed() -> void:
	get_tree().quit()

func _on_resized() -> void:
	VinceUI.font_size(%Title, size.x * 0.07)
	for l in [%UsernameLabel, %EmailLabel, %PasswordLabel]:
		VinceUI.font_size(l, size.x * 0.03)
	for e in [%Username, %Email, %Password]:
		e.custom_minimum_size.x = size.x * 0.80
	for b in [%Okay, %Cancel]:
		VinceUI.font_size(b, size.y * 0.05)
