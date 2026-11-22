extends Control
## main.qml: the window. Background, the chat log, four avatars, the dialog box and entry, and the panels:
## Preview, Rooms (chat_controls), Avatar_Select (theme_controls), Request and Auth (os_connect).

const Background = preload("res://scenes/background.gd")
const ChatBox = preload("res://scenes/chat_box.gd")
const AvatarArea = preload("res://scenes/avatar_area.gd")
const DialogBox = preload("res://scenes/dialog_box.gd")
const ChatEntry = preload("res://scenes/chat_entry.gd")
const Preview = preload("res://scenes/preview.gd")
const Rooms = preload("res://scenes/rooms.gd")
const AvatarSelect = preload("res://scenes/avatar_select.gd")
const Request = preload("res://scenes/request.gd")
const Auth = preload("res://scenes/auth.gd")
const PasswordPrompt = preload("res://scenes/password_prompt.gd")

var bg: Control
var heart: Label
var window_container: Control
var chatbox: Control
var ava: Array = []
var dialog: Control
var chat_entry: Control
var avatar_preview: Control
var chat_controls: VinceSidePanel
var theme_controls: VinceSidePanel
var requests: Control
var os_connect: Control
var password_prompt: Control
var notice: Label

func _ready() -> void:
	_size_window()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg = _add(Background.new(), self)
	heart = VinceUI.label("", Color.BLACK, 14)
	heart.clip_text = false
	add_child(heart)
	window_container = Control.new()
	window_container.mouse_filter = MOUSE_FILTER_IGNORE
	window_container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(window_container)
	chatbox = _add(ChatBox.new(), window_container)
	for i in 4:
		var a = AvatarArea.new()
		a.seat = i
		ava.append(_add(a, window_container))
	dialog = _add(DialogBox.new(), window_container)
	chat_entry = ChatEntry.new()
	chat_entry.chatbox = chatbox
	_add(chat_entry, window_container)
	avatar_preview = _add(Preview.new(), window_container)
	chat_controls = _add(Rooms.new(), window_container)
	theme_controls = _add(AvatarSelect.new(), window_container)
	theme_controls.preview = avatar_preview
	requests = _add(Request.new(), window_container)
	os_connect = _add(Auth.new(), window_container)
	password_prompt = _add(PasswordPrompt.new(), window_container)
	notice = VinceUI.label("", Color.WHITE, 16)
	notice.clip_text = false
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_stylebox_override("normal", VinceUI.box(Color(0.1, 0.1, 0.1, 0.8), 8))
	notice.visible = false
	add_child(notice)
	# main.qml's z: chat_controls 1, theme_controls 0 while chat_controls shows, else 1
	chat_controls.z_index = 1
	chat_controls.state_changed.connect(func(_s): _stack())
	theme_controls.state_changed.connect(func(_s): _stack())
	_stack()
	Vince.changed.connect(func(prop, value):
		if prop == &"heart":
			heart.text = str(value))
	Vince.ui_request.connect(_on_ui)
	VinceNet.notice.connect(_show_notice)
	resized.connect(_layout)
	_layout()
	# main.qml's firstrun timer (10 ms)
	get_tree().create_timer(0.01).timeout.connect(_firstrun)

func _add(c:Control, to:Control) -> Control:
	to.add_child(c)
	return c

func _size_window() -> void:
	if DisplayServer.get_name() == "headless" or "--keep-window" in OS.get_cmdline_user_args():
		return  # tests and recordings place the window with --resolution and --position, and pass -- --keep-window
	var screen = DisplayServer.window_get_current_screen()
	var s = Vector2(DisplayServer.screen_get_size(screen)) * 0.80
	var w = get_window()
	w.size = Vector2i(s)
	w.position = DisplayServer.screen_get_position(screen) + Vector2i((Vector2(DisplayServer.screen_get_size(screen)) - s) * 0.5)

func _firstrun() -> void:
	VinceDB.firstload()
	# Thicket: a user from an earlier run whose login can't resume (no stored session) logs in again.
	if !VinceDB.select("USER").is_empty() and Service.session_token == "" and !VinceNet.logged_in():
		os_connect.set_mode("login")
		os_connect.set_state("Show")

func _stack() -> void:
	theme_controls.z_index = 0 if chat_controls.state == "Show" else 1

func _on_ui(what:StringName, arg) -> void:
	match str(what):
		"rooms": chat_controls.set_state(str(arg))
		"themes": theme_controls.set_state(str(arg))

func _show_notice(text:String) -> void:
	if text == "":
		return
	notice.text = "  %s  " % text
	notice.visible = true
	notice.size = notice.get_minimum_size()
	notice.position = Vector2((size.x - notice.size.x) * 0.5, size.y * 0.03)
	notice.modulate.a = 1.0
	var t = create_tween()
	t.tween_interval(4.0)
	t.tween_property(notice, "modulate:a", 0.0, 0.5)
	t.tween_callback(func(): notice.visible = false)

func _layout() -> void:
	heart.size = heart.get_minimum_size()
	heart.position = Vector2(0, size.y - heart.size.y)
	var ew = size.x * 0.98
	var eh = size.y * 0.05
	VinceUI.place(chat_entry, Vector2((size.x - ew) * 0.5, size.y - 10 - eh), Vector2(ew, eh))
	var dh = size.y * 0.2
	VinceUI.place(dialog, Vector2(chat_entry.position.x, chat_entry.position.y - 4 - dh), Vector2(ew, dh))
