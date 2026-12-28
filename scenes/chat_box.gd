extends Control
## Chat_box.qml: the room's log, each line with its chatter's avatar on their side, and the room id in the corner.

var ChatRow = preload("res://components/chat_row.tscn")

## Set to 1 to empty the log, as Chat_box.qml's wipe property. See [method start_wipe].
var wipe := 0

func _ready() -> void:
	Vince.changed.connect(_on_vince_changed)
	Vince.model_changed.connect(_on_model_changed)
	Vince.chatlog_appended.connect(_add_row)
	Vince.ui_request.connect(_on_ui_request)
	_on_model_changed(&"chatlog")
	_on_vince_changed(&"roomid", Vince.roomid)

## Empties the log at the next tick: a replay is starting.
func start_wipe() -> void:
	wipe = 1

func scroll_to_end() -> void:
	await get_tree().process_frame
	%Scroll.scroll_vertical = int(%Scroll.get_v_scroll_bar().max_value)

func _on_vince_changed(prop:StringName, value) -> void:
	if prop == &"roomid":
		%Log.visible = Vince.roomid != " "
		%RoomId.text = str(value)
		VinceDB.load_chat(Vince.roomid)

func _on_model_changed(model:StringName) -> void:
	if model != &"chatlog":
		return
	for row in %Rows.get_children():
		%Rows.remove_child(row)
		row.queue_free()
	for item in Vince.chatlog:
		_add_row(item)

func _on_ui_request(what:StringName, _arg) -> void:
	if what == &"chat_end":
		scroll_to_end()

func _on_resized() -> void:
	for row in %Rows.get_children():
		row.height = _row_height()

## Chat_box.qml's two 10 ms timers, wipeit and checkfornew.
func _on_tick_timeout() -> void:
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

func _row_height() -> float:
	return size.y * 0.094

func _add_row(item:Dictionary) -> void:
	var row = ChatRow.instantiate()
	%Rows.add_child(row)
	row.height = _row_height()
	row.load_line(item)
