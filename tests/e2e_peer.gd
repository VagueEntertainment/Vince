extends Node
## Two-player end-to-end test of Vince against a test server. Three processes share --dir:
##   setup: an owner account registers the app (lobbies need a registered app)
##   a (amy): makes her account, says a line alone, asks bob into her room, then chats live
##   b (bob): makes his account, takes amy's request from the Join dialog, then chats live
## Each runs with its own XDG_DATA_HOME:
##   godot --headless --path . res://tests/e2e_peer.tscn -- --role=a --dir=D --host=H --port=P --fp=FP --rdns=R
const PW = "e2e-password-123"
var args := {}
var fails := 0
var main: Control
var dir := ""
var tag := ""

func check(what:String, ok:bool, detail = "") -> bool:
	print("%s  [%s] %s  %s" % ["PASS" if ok else "FAIL", args.get("role", "?"), what, str(detail)])
	if !ok:
		fails += 1
	return ok

func until(cond:Callable, secs:float) -> bool:
	var end = Time.get_ticks_msec() + int(secs * 1000)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await get_tree().create_timer(0.1).timeout
	return false

func mark(name:String, text := "1") -> void:
	var f = FileAccess.open(dir.path_join(name), FileAccess.WRITE)
	f.store_string(text)
	f.close()

func marked(name:String) -> bool:
	return FileAccess.file_exists(dir.path_join(name))

func read_mark(name:String) -> String:
	return FileAccess.get_file_as_string(dir.path_join(name))

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var s = str(a).trim_prefix("--")
		var i = s.find("=")
		args[s if i < 0 else s.substr(0, i)] = "1" if i < 0 else s.substr(i + 1)
	dir = args.dir
	tag = dir.get_file().right(6).to_lower()
	match args.role:
		"setup": await _setup()
		"a": await _amy()
		"b": await _bob()
	print("SUMMARY e2e %s %s (%d failed)" % [args.role, "PASS" if fails == 0 else "FAIL", fails])
	mark("done_" + args.role, str(fails))
	get_tree().quit(1 if fails else 0)

func _event(type:String, secs := 30.0):
	var got = [null]
	var f = func(_i, t, d):
		if t == type and got[0] == null:
			got[0] = d if d != null else {}
	Service.from_peer.connect(f)
	await until(func(): return got[0] != null, secs)
	Service.from_peer.disconnect(f)
	return got[0]

func _auth(type:String, secs := 30.0):
	var got = [null]
	var f = func(t, d):
		if t == type and got[0] == null:
			got[0] = d if d != null else {}
		elif t == "auth_error":
			print("auth_error: ", d)
	Service.auth.connect(f)
	await until(func(): return got[0] != null, secs)
	Service.auth.disconnect(f)
	return got[0]

func _setup() -> void:
	check("connected", await until(func(): return Service.local_service, 30))
	check("search is offered", Service.can_search())
	var owner = "owner" + tag
	Service.account_create(owner, PW)
	check("owner made", await _auth("created") != null)
	Service.account_login(owner, PW)
	check("owner logged in", await _auth("login") != null)
	Service.company_create("Vince Co " + tag, "")
	check("company made", await _event("company_created") != null)
	await get_tree().create_timer(2.5).timeout
	Service.request_companies()
	var cs = await _event("companies")
	var co = (cs if cs is Array else []).filter(func(c): return c.company_name == "Vince Co " + tag)
	if !check("company listed", !co.is_empty()):
		return
	await get_tree().create_timer(2.5).timeout
	Service.app_register("Vince", str(args.rdns), int(co[0].id), 1)
	check("app registered", await _event("app_registered") != null)
	mark("app_ready")

## A screen by its unique name, or a node in it.
func at(screen:String, node := "") -> Node:
	var s = main.get_node("%" + screen)
	return s.get_node("%" + node) if node != "" else s

## Starts the real app and makes this player's account through the Auth screen.
func _start(name:String) -> bool:
	check("app registered by setup", await until(func(): return marked("app_ready"), 90))
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	check("connected", await until(func(): return Service.local_service, 30))
	check("Auth shows on first run", await until(func(): return at("Auth").visible, 5))
	at("Auth", "Username").text = name
	at("Auth", "Email").text = name + "@example.com"
	at("Auth", "Password").text = PW
	at("Auth", "Okay").pressed.emit()
	check("recovery code shown", await until(func(): return at("Auth", "CodePage").visible and at("Auth", "Code").text != "", 30))
	check("logged in", await until(func(): return VinceNet.logged_in() and Vince.id != "", 30), Vince.id)
	at("Auth", "CodeNoted").pressed.emit()
	check("Auth closes after the code is noted", await until(func(): return !at("Auth").visible, 5))
	check("a first room is open", await until(func(): return Vince.roomid != " ", 5), Vince.roomid)
	check("heart says Online", await until(func(): return Vince.heart == "Online", 5), Vince.heart)
	return fails == 0

func _say(text:String) -> void:
	at("ChatEntry", "Line").text = text
	at("ChatEntry", "Send").pressed.emit()

func _has_line(text:String) -> bool:
	return VinceDB.room_chats(Vince.roomid).any(func(r): return VinceDB.unescape(r.message) == text)

func _amy() -> void:
	if !await _start("amy" + tag):
		return
	_say("hello before bob :)")
	check("bob's account exists", await until(func(): return marked("bob_ready"), 120))
	# Find People, then the address book's request
	at("Rooms", "Tab3").pressed.emit()
	at("Rooms", "Search").text = "bob" + tag.left(3)
	at("Rooms", "Search").text_changed.emit(at("Rooms", "Search").text)
	check("Find People finds bob by part of his name", await until(func(): return Vince.findpeeps.any(func(p): return p.name == "bob" + tag), 15),
		Vince.findpeeps)
	var bob = Vince.findpeeps.filter(func(p): return p.name == "bob" + tag)
	if bob.is_empty():
		return
	VinceDB.add_address_book(bob[0].theid, bob[0].name, bob[0].avatar, bob[0].lastseen)
	check("bob is in the address book", Vince.addressbook.size() == 1)
	Vince.ui(&"request", {"state": "Show", "inviteid": bob[0].theid, "invitename": bob[0].name, "type": 0})
	at("Request", "Okay").pressed.emit()
	check("the room gets a group", await until(func(): return VinceDB.group_of(Vince.roomid) != "", 30))
	check("the request dialog closes once bob is invited", await until(func(): return at("Request").state == "Hide", 30))
	mark("invited", Vince.roomid)
	check("amy and bob meet in the room's match", await until(func(): return VinceNet._session.get("state") == "match" and VinceNet._roster.size() >= 2, 120),
		VinceNet._session)
	check("bob's live line arrives", await until(func(): return _has_line("hi amy <3"), 60))
	check("bob sits in seat 2", Vince.username2 == "bob" + tag, Vince.username2)
	check("<3 shows on bob's avatar", Vince.ava[1].emotion == "love", Vince.ava[1])
	_say("live line from amy :D")
	check("bob got everything", await until(func(): return marked("done_b"), 60))

func _bob() -> void:
	if !await _start("bob" + tag):
		return
	mark("bob_ready")
	check("amy invited bob", await until(func(): return marked("invited"), 180))
	var room = read_mark("invited")
	check("the Join dialog shows amy's request", await until(func(): return at("Request").state == "Show" and at("Request").type == 1, 30),
		at("Request", "Question").text)
	check("it names amy and her room", at("Request").invitename == "amy" + tag and at("Request").theroom == room, [at("Request").invitename, at("Request").theroom])
	at("Request", "Okay").pressed.emit()
	check("bob opens amy's room", Vince.roomid == room)
	check("bob and amy meet in the room's match", await until(func(): return VinceNet._session.get("state") == "match", 120), VinceNet._session)
	check("amy's line from before bob came arrives by history sync", await until(func(): return _has_line("hello before bob :)"), 60))
	_say("hi amy <3")
	check("amy's live line arrives", await until(func(): return _has_line("live line from amy :D"), 60))
	check("the dialog box shows it", await until(func(): return at("DialogBox", "Said").text.ends_with("live line from amy :D"), 5), at("DialogBox", "Said").text)
	check(":D makes amy's avatar smile", Vince.ava[Vince.seat_of(Vince.currentid)].emotion == "largesmile", Vince.ava)
