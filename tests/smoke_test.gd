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

## A screen by its unique name, or a node in it.
func at(screen:String, node := "") -> Node:
	var s = main.get_node("%" + screen)
	return s.get_node("%" + node) if node != "" else s

func wait(secs:float) -> void:
	await get_tree().create_timer(secs).timeout

func _ready() -> void:
	get_window().size = Vector2i(1280, 720)  # headless starts at 64x64, where nothing fits
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await wait(0.3)
	check("first run with no user shows Auth", at("Auth").visible)
	check("the full-window layers fill the window", main.size.x > 0 and ["Background", "ChatBox", "Avatar1", "Avatar2", "Avatar3", "Avatar4"].all(func(n): return at(n).size == main.size), main.size)
	check("heart is empty until the first heartbeat, as before", Vince.heart == "", Vince.heart)

	# What a login leaves behind (VinceDB.createdb), then main.js firstload.
	Vince.id = "11111111-1111-1111-1111-111111111111"
	Vince.username = "amy"
	VinceDB.createdb()
	at("Auth").set_state("Hide")
	VinceDB.firstload()
	await wait(0.4)
	check("firstload makes the first room", VinceDB.select("AREAS").size() == 1, VinceDB.select("AREAS"))
	check("firstload opens the room list", at("Rooms").state == "Show")
	check("the new room is open", Vince.roomid.begins_with(Vince.id), Vince.roomid)
	VinceDB.list_areas("roomlist")
	check("roomlist has the room", Vince.roomlist.size() == 1 and Vince.roomlist[0].room == Vince.roomid, Vince.roomlist)

	var entry = at("ChatEntry")
	var line = at("ChatEntry", "Line")
	check("chat entry shows in a room", entry.visible)
	var say = func(text):
		line.text = text
		line.text_submitted.emit(text)
		await wait(0.1)
	await say.call("hello there :)")
	check("a line is stored", VinceDB.room_chats(Vince.roomid).back().message == "hello there :)")
	check("the line is in the chat log", Vince.chatlog.size() == 1 and Vince.chatlog[0].message == "hello there :)", Vince.chatlog)
	check(":) makes ava1 happy", Vince.ava[0].emotion == "happy", Vince.ava[0])
	check("the dialog box says it", at("DialogBox", "Said").text == "amy: hello there :)", at("DialogBox", "Said").text)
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
	line.edit()
	line.text = " "
	line.text_submitted.emit(" ")
	check("Enter leaves the line being typed, for the next one", line.keep_editing_on_text_submit)
	check("the room id shows in the corner", at("ChatBox", "RoomId").size.x > 50, at("ChatBox", "RoomId").size)

	# The look of the original
	check("unselected tabs are QML's gray, under the page", at("Rooms", "Tab2").get_theme_stylebox("normal").bg_color.is_equal_approx(Color("808080")) \
		and at("Rooms", "Page").get_index() > at("Rooms", "Tab2").get_index())
	check("text fields are white", line.get_theme_stylebox("normal").bg_color == Color.WHITE)
	at("AvatarSelect", "AvatarsTiles").get_child(1).pointed.emit("venessa")
	await wait(0.1)
	check("the preview names its theme", at("Preview", "ThemeName").text == "venessa" \
		and at("Preview", "ThemeName").size.y >= at("Preview", "ThemeName").get_line_height())
	at("Auth").set_state("Show")
	for m in ["login", "create"]:
		at("Auth").set_mode(m)
		await wait(0.1)
		var box = at("Auth").get_global_rect()
		check("the %s fields fit, clear of the buttons" % m, box.encloses(at("Auth", "Title").get_global_rect()) \
			and !at("Auth", "Password").get_global_rect().intersects(at("Auth", "Cancel").get_global_rect()),
			[box, at("Auth", "Title").get_global_rect(), at("Auth", "Password").get_global_rect(), at("Auth", "Cancel").get_global_rect()])
	at("Auth").set_state("Hide")

	# Background (Avatar_Select's Backgrounds tile)
	at("AvatarSelect", "BackgroundTiles").get_child(0).get_node("%Tile").pressed.emit()
	check("background_control stores a background line", VinceDB.room_chats(Vince.roomid).back().message == "<background;;default;;forest.jpg>")
	check("the background texture loads", at("Background", "Picture").texture != null)

	# Another chatter's line from the network, as VinceNet stores it
	VinceNet._take_rows([{"id": "22222222-2222-2222-2222-222222222222", "name": "bob", "avatar": "venessa", "part_id": "", "part_names": "",
		"part_avatar": "", "roomid": Vince.roomid, "date": VinceDB.js_date(), "message": "hi amy <3", "speaker": "bob", "unix": VinceDB.now_ms()}], true)
	await wait(0.1)
	check("a chatter from the network takes seat 2", Vince.id2.begins_with("2222") and Vince.avatar2 == "venessa" and Vince.username2 == "bob")
	check("their avatar shows", at("Avatar2").state() == "Show")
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
	check("add_address_book adds once and shows the address book", Vince.addressbook.size() == 1 and at("Rooms").tab == 1)
	var carol = at("Rooms", "AddressBookRows").get_child(0)
	carol.get_node("%Back").pressed.emit()
	check("choosing someone asks them", at("Request").state == "Show" and at("Request").invitename == "carol")
	at("Request", "Cancel").pressed.emit()
	carol.get_node("%End").pressed.emit()
	check("remove_address_book removes", Vince.addressbook.is_empty())

	# A second room, then back
	at("Rooms", "AddRoom").pressed.emit()
	await wait(0.1)
	check("the add button makes and opens a room", Vince.roomid != room and VinceDB.select("AREAS").size() == 2)
	check("a new room has no chatters but this user", Vince.id2 == "2" and at("Avatar2").state() == "Hide")
	at("Rooms", "AreasRows").get_children().filter(func(x): return x._room == room)[0].get_node("%Back").pressed.emit()
	await wait(0.1)
	check("opening a room again loads its log", Vince.chatlog.size() == 5)
	get_window().size = Vector2i(1000, 800)
	await wait(0.1)
	check("the log's lines follow the window", at("ChatBox", "Rows").get_children().all(func(x): return x.size.x <= at("ChatBox", "Scroll").size.x \
		and is_equal_approx(x.size.y, 800 * 0.094)), at("ChatBox", "Rows").get_child(0).size)
	get_window().size = Vector2i(1280, 720)
	await wait(0.1)

	# Replay
	Vince.currentframe = 1
	at("ChatEntry", "Play").pressed.emit()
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
	at("Request").type = type
	at("Request").invitename = name
	at("Request").refresh()
	var t = at("Request", "Question").text
	Vince.roomid = saved
	return t
