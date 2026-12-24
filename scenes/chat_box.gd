extends Control
## Chat_box.qml: the room's log, each line with its chatter's avatar on their side, and the room id in the corner.

## Set to 1 to empty the log (Chat_entry's play button does), as Chat_box.qml's wipe property.
var wipe := 0

var _back: Panel
var _scroll: ScrollContainer
var _rows: VBoxContainer
var _room: Label

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_back = VinceUI.rect(Color(0.1, 0.1, 0.1, 0.5), 8)
	_back.clip_contents = true
	_back.modulate.a = 0.7
	add_child(_back)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_back.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 0)
	_scroll.add_child(_rows)
	_room = VinceUI.label("", Color.BLACK)
	_room.clip_text = false
	add_child(_room)
	# Chat_box.qml's two 10 ms timers, wipeit and checkfornew.
	var t = Timer.new()
	t.wait_time = 0.01
	t.timeout.connect(_tick)
	add_child(t)
	t.start()
	resized.connect(_layout)
	Vince.changed.connect(_on_changed)
	Vince.model_changed.connect(func(m):
		if m == &"chatlog":
			_rebuild())
	Vince.chatlog_appended.connect(_add_row)
	Vince.ui_request.connect(func(what, _arg):
		if what == &"chat_end":
			scroll_to_end())
	_layout()
	_on_changed(&"roomid", Vince.roomid)

func _on_changed(prop:StringName, value) -> void:
	if prop == &"roomid":
		_back.visible = Vince.roomid != " "
		_room.text = str(value)
		_place_room()
		VinceDB.load_chat(Vince.roomid)

func _tick() -> void:
	if wipe == 1:
		Vince.chatlog_clear()
		wipe = 0
	if Vince.currentmessage != Vince.previousmessage:
		print(Vince.currentmessage)
		if Vince.playing == 1:
			_show_frame()  # fix: last_update showed the room's newest line on every replayed frame
		else:
			VinceDB.last_update(Vince.roomid)
		Vince.previousmessage = Vince.currentmessage
		scroll_to_end()

## The replayed line, as a log row.
func _show_frame() -> void:
	var i = maxi(0, Vince.seat_of(Vince.currentid))
	var ava = [Vince.avatar1, Vince.avatar2, Vince.avatar3, Vince.avatar4][i]
	Vince.chatlog_append({"name": Vince.speaker, "ava": ava, "message": VinceDB.unescape(Vince.currentmessage),
		"LoR": 0 if Vince.currentid == Vince.id else 1})

func scroll_to_end() -> void:
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)

func _layout() -> void:
	var w = size.x * 0.99 * 0.96
	var h = size.y * 0.94
	VinceUI.place(_back, Vector2((size.x - w) * 0.5, 0), Vector2(w, h))
	VinceUI.place(_scroll, Vector2.ZERO, Vector2(w * 0.98, h * 0.98))
	_place_room()
	_rebuild()

func _place_room() -> void:
	_room.size = _room.get_minimum_size()
	_room.position = size - _room.size

func _rebuild() -> void:
	for c in _rows.get_children():
		c.queue_free()
	for item in Vince.chatlog:
		_add_row(item)

func _add_row(item:Dictionary) -> void:
	var w = _scroll.size.x
	var h = _back.size.y * 0.10
	var row = Control.new()
	row.custom_minimum_size = Vector2(w, h)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	var lor = int(item.get("LoR", 0))
	var a = h * 0.90
	var backing = VinceUI.rect(Color.BLACK, 0, VinceUI.GRAY, 1)
	VinceUI.place(backing, Vector2(0 if lor == 0 else w - a, 0), Vector2(a, a))
	backing.clip_contents = true
	var face = VinceUI.image(VinceUI.avatar_tex(str(item.get("ava", "")), "chatbox.png"), false)
	VinceUI.place(face, Vector2.ZERO, Vector2(a, a))
	backing.add_child(face)
	row.add_child(backing)
	var bubble = VinceUI.rect(Color(0.8, 0.8, 0.8, 0.9))
	VinceUI.place(bubble, Vector2(a if lor == 0 else 0, 0), Vector2(w - a, a))
	bubble.clip_contents = true
	var text = VinceUI.label("%s: %s" % [item.get("name", ""), item.get("message", "")], Color.WHITE, int(a * 0.3), true)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if lor == 1 else HORIZONTAL_ALIGNMENT_LEFT
	VinceUI.place(text, Vector2.ZERO, Vector2(w - a, a))
	bubble.add_child(text)
	row.add_child(bubble)
	_rows.add_child(row)
