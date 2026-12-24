extends Node
## Offline smoke test of the port: no network. Run headless with its own user:// folder:
##   XDG_DATA_HOME=$(mktemp -d) godot --headless --path . res://tests/smoke_test.tscn
## Prints PASS/FAIL lines and exits non-zero if any check fails.

var fails := 0
var main: Control

func check(what:String, ok:bool, detail = "") -> void:
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", what, str(detail)])
	if !ok:
		fails += 1

func wait(secs:float) -> void:
	await get_tree().create_timer(secs).timeout

func _ready() -> void:
	get_window().size = Vector2i(1280, 720)  # headless starts at 64x64, where nothing fits
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await wait(0.3)
	check("first run with no user shows Auth", main.os_connect.visible)
	check("the full-window layers fill the window", main.size.x > 0 and main.bg.size == main.size and main.chatbox.size == main.size \
		and main.ava.all(func(a): return a.size == main.size), [main.size, main.bg.size, main.ava[0].size])
	check("heart is empty until the first heartbeat, as before", Vince.heart == "", Vince.heart)

	# What a login leaves behind (VinceDB.createdb), then main.js firstload.
	Vince.id = "11111111-1111-1111-1111-111111111111"
	Vince.username = "amy"
	VinceDB.createdb()
	main.os_connect.set_state("Hide")
	VinceDB.firstload()
	await wait(0.4)
	check("firstload makes the first room", VinceDB.select("AREAS").size() == 1, VinceDB.select("AREAS"))
	check("firstload opens the room list", main.chat_controls.state == "Show")
	check("the new room is open", Vince.roomid.begins_with(Vince.id), Vince.roomid)
	VinceDB.list_areas("roomlist")
	check("roomlist has the room", Vince.roomlist.size() == 1 and Vince.roomlist[0].room == Vince.roomid, Vince.roomlist)

	var entry = main.chat_entry
	check("chat entry shows in a room", entry.visible)
	var say = func(text):
		entry._field.text = text
		entry.submit()
		await wait(0.1)
	await say.call("hello there :)")
	check("a line is stored", VinceDB.room_chats(Vince.roomid).back().message == "hello there :)")
	check("the line is in the chat log", Vince.chatlog.size() == 1 and Vince.chatlog[0].message == "hello there :)", Vince.chatlog)
	check(":) makes ava1 happy", Vince.ava[0].emotion == "happy", Vince.ava[0])
	check("the dialog box says it", main.dialog._text.text == "amy: hello there :)", main.dialog._text.text)
	await say.call("it's sad :(")
	check("quotes are stored escaped, shown plain", VinceDB.room_chats(Vince.roomid).back().message == "it&#x27;s sad :(" \
		and Vince.chatlog.back().message == "it's sad :(")
	check(":( frowns", Vince.ava[0].emotion == "frown")
	await say.call("center stage !!")
	check("!! moves to the centre", Vince.ava[0].locale == 3)
	await say.call("over here >>")
	check(">> moves this user right", Vince.ava[0].locale == 2)
	await say.call("   ")
	check("an empty line isn't stored", Vince.chatlog.size() == 4, Vince.chatlog.size())
	entry._field.edit()
	entry._field.text = " "
	entry._field.text_submitted.emit(" ")
	check("Enter leaves the line being typed, for the next one", entry._field.keep_editing_on_text_submit)
	check("the room id shows in the corner", main.chatbox._room.size.x > 50, main.chatbox._room.size)

	# The look of the original
	check("unselected tabs are QML's gray, under the page", main.chat_controls.tabs[1].button.get_theme_stylebox("panel").bg_color.is_equal_approx(Color("808080")) \
		and main.chat_controls.page.get_index() > main.chat_controls.tabs[1].button.get_index())
	check("text fields are white", entry._field.get_theme_stylebox("normal").bg_color == Color.WHITE)
	main.avatar_preview.avatheme = "venessa"
	await wait(0.1)
	check("the preview names its theme", main.avatar_preview._title.text == "venessa" \
		and main.avatar_preview._title.size.y >= main.avatar_preview._title.get_line_height())
	main.os_connect.set_state("Show")
	for m in ["login", "create"]:
		main.os_connect.set_mode(m)
		await wait(0.1)
		var box = main.os_connect.get_global_rect()
		check("the %s fields fit, clear of the buttons" % m, box.encloses(main.os_connect._title.get_global_rect()) \
			and !main.os_connect._password.get_global_rect().intersects(main.os_connect._cancel.get_global_rect()),
			[box, main.os_connect._title.get_global_rect(), main.os_connect._password.get_global_rect(), main.os_connect._cancel.get_global_rect()])
	main.os_connect.set_state("Hide")

	# Background (Avatar_Select's Backgrounds tile)
	Vince.themename = "default"
	Vince.background = "forest.jpg"
	VinceDB.background_control()
	check("background_control stores a background line", VinceDB.room_chats(Vince.roomid).back().message == "<background;;default;;forest.jpg>")
	check("the background texture loads", main.bg._image.texture != null)

	# Another chatter's line from the network, as VinceNet stores it
	VinceNet._take_rows([{"id": "22222222-2222-2222-2222-222222222222", "name": "bob", "avatar": "venessa", "part_id": "", "part_names": "",
		"part_avatar": "", "roomid": Vince.roomid, "date": VinceDB.js_date(), "message": "hi amy <3", "speaker": "bob", "unix": VinceDB.now_ms()}], true)
	await wait(0.1)
	check("a chatter from the network takes seat 2", Vince.id2.begins_with("2222") and Vince.avatar2 == "venessa" and Vince.username2 == "bob")
	check("their avatar shows", main.ava[1].state() == "Show")
	check("<3 makes them love", Vince.ava[1].emotion == "love", Vince.ava[1])
	check("their line is on the right", Vince.chatlog.back().LoR == 1 and Vince.chatlog.back().name == "bob")
	var n = VinceDB.room_chats(Vince.roomid).size()
	VinceNet._take_rows([VinceNet._wire(VinceDB.room_chats(Vince.roomid).back())], true)
	check("the same line twice is stored once", VinceDB.room_chats(Vince.roomid).size() == n)

	# Reload: load_chat rebuilds the log and the seats from storage
	var room = Vince.roomid
	VinceDB.load_chat(room)
	check("load_chat rebuilds the log", Vince.chatlog.size() == 5, Vince.chatlog.map(func(c): return c.message))
	check("load_chat applies the background", Vince.themename == "default" and Vince.background == "forest.jpg")

	# Address book
	VinceDB.add_address_book("33333333-3333-3333-3333-333333333333", "carol", "default", "yesterday")
	VinceDB.add_address_book("33333333-3333-3333-3333-333333333333", "carol", "default", "yesterday")
	check("add_address_book adds once and shows the address book", Vince.addressbook.size() == 1 and main.chat_controls.tab == 1)
	VinceDB.remove_address_book("33333333-3333-3333-3333-333333333333")
	check("remove_address_book removes", Vince.addressbook.is_empty())

	# A second room, then back
	main.chat_controls.add_room.gui_input.emit(_click())
	await wait(0.1)
	check("the add button makes and opens a room", Vince.roomid != room and VinceDB.select("AREAS").size() == 2)
	check("a new room has no chatters but this user", Vince.id2 == "2" and main.ava[1].state() == "Hide")
	Vince.roomid = room
	await wait(0.1)
	check("opening a room again loads its log", Vince.chatlog.size() == 5)

	# Replay
	Vince.currentframe = 1
	entry._toggle_play()
	check("play starts playback", Vince.playing == 1)
	check("everyone is back in their opening place", Vince.ava[0].locale == 1 and Vince.ava[1].locale == 2 and Vince.ava[0].emotion == "blank")
	await wait(0.2)
	check("play wipes the log", Vince.chatlog.size() <= 1, Vince.chatlog.size())
	var end = Time.get_ticks_msec() + 40000
	while Vince.playing == 1 and Time.get_ticks_msec() < end:
		await wait(0.2)
	check("playback runs to the end and stops", Vince.playing == 0 and Vince.currentframe == 1)
	check("playback showed each line once", Vince.chatlog.map(func(c): return c.message) == ["hello there :)", "it's sad :(", "center stage !!", "over here >>", "hi amy <3"],
		Vince.chatlog.map(func(c): return c.message))
	check("Request text for a new room", _req_text(" ", 0, "carol") == "Create new room with\ncarol")
	print("SUMMARY smoke_test %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	get_tree().quit(1 if fails else 0)

func _req_text(room:String, type:int, name:String) -> String:
	var saved = Vince.roomid
	Vince.roomid = room
	main.requests.type = type
	main.requests.invitename = name
	main.requests._refresh()
	var t = main.requests._title.text
	Vince.roomid = saved
	return t

func _click() -> InputEventMouseButton:
	var e = InputEventMouseButton.new()
	e.pressed = true
	e.button_index = MOUSE_BUTTON_LEFT
	return e
