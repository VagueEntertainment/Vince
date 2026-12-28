extends Control
## main.qml: the window. Background, the chat log, four avatars, the dialog box and entry, and the panels:
## Preview, Rooms (chat_controls), AvatarSelect (theme_controls), Request and Auth (os_connect).

func _ready() -> void:
	_size_window()
	Vince.changed.connect(_on_vince_changed)
	Vince.ui_request.connect(_on_ui_request)
	VinceNet.notice.connect(_show_notice)

func _size_window() -> void:
	if DisplayServer.get_name() == "headless" or "--keep-window" in OS.get_cmdline_user_args():
		return  # tests and recordings place the window with --resolution and --position, and pass -- --keep-window
	var screen = DisplayServer.window_get_current_screen()
	var s = Vector2(DisplayServer.screen_get_size(screen)) * 0.80
	var w = get_window()
	w.size = Vector2i(s)
	w.position = DisplayServer.screen_get_position(screen) + Vector2i((Vector2(DisplayServer.screen_get_size(screen)) - s) * 0.5)

## main.qml's firstrun timer (10 ms).
func _on_first_run_timeout() -> void:
	VinceDB.firstload()
	# Thicket: a user from an earlier run whose login can't resume (no stored session) logs in again.
	if !VinceDB.select("USER").is_empty() and Service.session_token == "" and !VinceNet.logged_in():
		%Auth.set_mode("login")
		%Auth.set_state("Show")

## main.qml's z: theme_controls is 0 while chat_controls shows, else 1.
func _on_rooms_state_changed(state:String) -> void:
	%AvatarSelect.z_index = 0 if state == "Show" else 1

func _on_vince_changed(prop:StringName, value) -> void:
	if prop == &"heart":
		%Heart.text = str(value)

func _on_ui_request(what:StringName, arg) -> void:
	match str(what):
		"rooms": %Rooms.set_state(str(arg))
		"themes": %AvatarSelect.set_state(str(arg))

func _show_notice(text:String) -> void:
	if text == "":
		return
	%Notice.text = "  %s  " % text
	%Notice.visible = true
	%Notice.modulate.a = 1.0
	var t = create_tween()
	t.tween_interval(4.0)
	t.tween_property(%Notice, "modulate:a", 0.0, 0.5)
	t.tween_callback(%Notice.hide)
