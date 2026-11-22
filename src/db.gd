extends Node
## The [code]VinceDB[/code] autoload: main.js's storage functions, and openseed.js's save_chat and createdb.
##
## The QML app kept these tables in Qt's LocalStorage (SQLite). Godot has no SQLite, so the same tables are
## arrays of rows in [constant DB_FILE], saved after each change:[br]
## - USER (id, name, avatar_packs, theme_packs)[br]
## - CHATS (id, name, avatar, part_id, part_names, part_avatar, roomid, date, message, speaker), plus unix
##   (milliseconds), for history sync[br]
## - AREAS (id, roomid, party, lastdate, lastmessage), plus group_uuid, the Thicket group of a shared room[br]
## - ADDRESSES (id, name, avatar, lastseen)[br]
## Rows keep their insertion order, which the readers rely on as the QML app did.

const DB_FILE = "user://vince_userinfo.json"
const TABLES = ["USER", "CHATS", "AREAS", "ADDRESSES"]
const DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

## Emoticons and the emotion each gives, in main.js's order: a later match wins.
const EMOTIONS = [
	[":)", "happy"], [":(", "frown"], [":/", "smirk1"], [":\\", "smirk2"], [";)", "wink"], [":P", "tounge"],
	[":O", "shock"], [":_(", "cry"], ["T-T", "smirk2"], ["0-0", "blank"], [";*", "flirt"], [":*", "kiss"],
	[":D", "largesmile"], ["|‑O", "bored"], ["\\o/", "cheer"], ["<3", "love"], [":|", "blank"],
]

var data := {}

func _ready() -> void:
	_load()

#### Storage

func _load() -> void:
	data = {}
	if FileAccess.file_exists(DB_FILE):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(DB_FILE))
		if parsed is Dictionary:
			data = parsed
	for t in TABLES:
		if !(data.get(t) is Array):
			data[t] = []

func _save() -> void:
	var f = FileAccess.open(DB_FILE, FileAccess.WRITE)
	if f == null:
		push_error("VINCE: cannot write %s (%s)" % [DB_FILE, error_string(FileAccess.get_open_error())])
		return
	f.store_string(JSON.stringify(data))

## Rows of table for which where(row) holds, in order.
func select(table:String, where:Callable = Callable()) -> Array:
	return data[table] if !where.is_valid() else data[table].filter(where)

func insert(table:String, row:Dictionary) -> void:
	data[table].append(row)
	_save()

## Calls change(row) on every row of table where where(row) holds.
func update(table:String, where:Callable, change:Callable) -> void:
	for r in data[table]:
		if where.call(r):
			change.call(r)
	_save()

func delete(table:String, where:Callable) -> void:
	data[table] = data[table].filter(func(r): return !where.call(r))
	_save()

#### Helpers

## The time as JavaScript's Date() prints it, which the QML app stored: "Sun Nov 22 2026 14:03:11 GMT-0600".
static func js_date(unix:float = -1.0) -> String:
	var tz = Time.get_time_zone_from_system()
	var bias = int(tz.get("bias", 0))
	if unix < 0:
		unix = Time.get_unix_time_from_system()
	var d = Time.get_datetime_dict_from_unix_time(int(unix) + bias * 60)
	var sign = "+" if bias >= 0 else "-"
	return "%s %s %02d %d %02d:%02d:%02d GMT%s%02d%02d" % [DAYS[d.weekday], MONTHS[d.month - 1], d.day, d.year,
		d.hour, d.minute, d.second, sign, absi(bias) / 60, absi(bias) % 60]

static func now_ms() -> float:
	return floor(Time.get_unix_time_from_system() * 1000.0)

## A message as stored: ' escaped as &#x27;, as the QML app did for its SQL.
static func escape(message:String) -> String:
	return message.replace("'", "&#x27;")

static func unescape(message:String) -> String:
	return message.replace("&#x27;", "'")

static func chat_row(theid:String, name:String, avatar:String, part_id:String, part_names:String, part_avatar:String,
		roomid:String, date:String, message:String, speaker:String, unix:float = -1.0) -> Dictionary:
	return {"id": theid, "name": name, "avatar": avatar, "part_id": part_id, "part_names": part_names,
		"part_avatar": part_avatar, "roomid": roomid, "date": date, "message": message, "speaker": speaker,
		"unix": unix if unix >= 0 else now_ms()}

static func is_background(message:String) -> bool:
	return message.find("<background;;") != -1

## [themename, background] of a "<background;;theme;;file>" line.
static func background_of(message:String) -> Array:
	var parts = message.split(";;")
	return [parts[1] if parts.size() > 1 else "none", parts[2].split(">")[0] if parts.size() > 2 else "default_BG.png"]

func room_chats(room:String) -> Array:
	return select("CHATS", func(r): return r.roomid == room)

func _has_chat(theid:String, date:String, message:String) -> bool:
	return data.CHATS.any(func(r): return r.id == theid and r.date == date and r.message == message)

## Stores a row unless one with its id, date and message is there already (both save_chat functions check that).
## Returns true if it was new.
func insert_chat(row:Dictionary) -> bool:
	if _has_chat(row.id, row.date, row.message):
		return false
	insert("CHATS", row)
	return true

func _touch_area(room:String) -> void:
	update("AREAS", func(a): return a.roomid == room, func(a):
		a.lastdate = js_date()
		a.party = Vince.part_id.split(";").size()
		a.lastmessage = escape(Vince.currentmessage))

#### main.js

## Puts chatter row r in a seat, as load_chat and last_update do: this user's seat, or the first free one.
func _seat(r:Dictionary) -> void:
	if Vince.id != r.id:
		if Vince.id2.length() < 2:
			Vince.avatar2 = r.avatar
			Vince.username2 = r.name
			Vince.id2 = r.id
			Vince.set_ava(1, "state", "Show")
			Vince.set_ava(1, "locale", 2)
		elif Vince.id2 != r.id:
			if Vince.id3.length() < 2:
				Vince.avatar3 = r.avatar
				Vince.username3 = r.name
				Vince.id3 = r.id
				Vince.set_ava(2, "state", "Show")
				Vince.set_ava(2, "locale", 1)
			elif Vince.id3 != r.id:
				Vince.avatar4 = r.avatar
				Vince.username4 = r.name
				Vince.id4 = r.id
				Vince.set_ava(3, "state", "Show")
				Vince.set_ava(3, "locale", 2)
	else:
		Vince.avatar1 = r.avatar
		Vince.username1 = r.name
		Vince.username = r.name
		Vince.id = r.id
		Vince.set_ava(0, "locale", 1)
	Vince.refresh_parts()
	Vince.speaker = r.speaker
	Vince.mesgdate = r.date
	Vince.currentid = r.id

func _apply_background(message:String) -> void:
	var b = background_of(message)
	Vince.themename = b[0]
	Vince.background = b[1]

## Fills chatlog with room's log and its chatters' seats. The first row (the room's "<start>") is skipped, as before.
func load_chat(room:String) -> void:
	Vince.clear_seats()  # fix: seats from the last room no longer stay filled
	Vince.chatlog_clear()
	var pull = room_chats(room)
	var num = 1
	while pull.size() > num:
		var r = pull[num]
		_seat(r)
		var lr = 0 if Vince.currentid == Vince.id else 1
		if !is_background(r.message):
			Vince.previousmessage = r.message
			Vince.currentmessage = r.message
			Vince.chatlog_append({"name": r.speaker, "ava": r.avatar, "message": unescape(r.message), "LoR": lr})
		else:
			_apply_background(r.message)
		num += 1
	Vince.ui(&"chat_end")

## Stores the line this user just typed (Vince.currentmessage) in the open room.
func save_chat() -> void:
	Vince.refresh_parts()
	Vince.mesgdate = js_date()
	insert_chat(chat_row(Vince.id, Vince.username, Vince.avatar1, Vince.part_id, Vince.part_names, Vince.part_avatar,
		Vince.roomid, Vince.mesgdate, escape(Vince.currentmessage), Vince.username))
	_touch_area(Vince.roomid)

## The last row saved by save_chat or background_control: what VinceNet sends.
func last_row(room:String) -> Dictionary:
	var pull = room_chats(room)
	return pull.back() if !pull.is_empty() else {}

## On start: the auth screen with no user yet, else the room list and the heartbeat.
func firstload() -> void:
	var pull = select("USER")
	if pull.is_empty():
		Vince.ui(&"auth", "Show")
	else:
		Vince.id = pull[0].id
		Vince.username = pull[0].name
		list_areas()
		Vince.ui(&"rooms", "Show")
		VinceNet.start_heartbeat()

## Makes the first room if there is none, and with where "roomlist" fills roomlist.
func list_areas(where:String = "") -> void:
	var pull = select("AREAS")
	if pull.is_empty():
		print("No Areas found. Creating new")
		create_area("local")
	elif where == "roomlist":
		var rows = []
		for a in pull:
			var pull2 = room_chats(a.roomid)
			rows.append({"partynum": int(a.party), "lastmessage": unescape(str(a.lastmessage)), "lastdate": a.lastdate,
				"room": a.roomid, "party_names": pull2.back().part_names if !pull2.is_empty() else ""})  # fix: a room with no rows
		Vince.set_model(&"roomlist", rows)

## Makes a room: a new local one ("local"), or the shared room remote. Opens it. group_uuid is its Thicket group.
func create_area(remote = "local", group_uuid:String = "") -> void:
	if remote == null or str(remote) == "" or str(remote) == "local":  # fix: Request.qml called create_area() bare
		Vince.roomid = Vince.id + str(int(now_ms()))
	else:
		Vince.roomid = str(remote)
	Vince.refresh_parts()
	insert("CHATS", chat_row(Vince.id, Vince.username, Vince.avatar1, Vince.part_id, Vince.part_names, Vince.part_avatar,
		Vince.roomid, js_date(), "<start>", "none"))
	var room = Vince.roomid
	if select("AREAS", func(a): return a.roomid == room).is_empty():
		insert("AREAS", {"id": Vince.id, "roomid": room, "party": Vince.part_id.split(";").size(), "lastdate": js_date(),
			"lastmessage": "<start>", "group_uuid": group_uuid})
	elif group_uuid != "":
		set_group(room, group_uuid)

## The Thicket group of room, "" for a local one.
func group_of(room:String) -> String:
	var a = select("AREAS", func(x): return x.roomid == room)
	return str(a[0].get("group_uuid", "")) if !a.is_empty() else ""

func set_group(room:String, group_uuid:String) -> void:
	update("AREAS", func(a): return a.roomid == room, func(a): a.group_uuid = group_uuid)

## Sets the emotion of chatter theid's avatar from the emoticons in message.
func change_Emotion(message:String, theid:String) -> void:
	var i = Vince.seat_of(theid)
	if i < 0:  # fix: main.js threw on an unknown chatter
		return
	for e in EMOTIONS:
		if message.split(e[0]).size() > 1:
			Vince.set_ava(i, "emotion", e[1])

## Moves chatter theid's avatar: "!!" to the centre, "<<" and ">>" to a side.
func change_Position(message:String, theid:String) -> void:
	var i = Vince.seat_of(theid)
	if i < 0:
		return
	if message.split("!!").size() > 1:
		Vince.set_ava(i, "locale", 3)
	if message.split("<<").size() > 1:
		Vince.set_ava(i, "locale", 1 if Vince.currentid == Vince.id else 2)
	if message.split(">>").size() > 1:
		Vince.set_ava(i, "locale", 2 if Vince.currentid == Vince.id else 1)

## One frame of a room's replay: the line at Vince.currentframe, then the next frame.
func play_log(room:String) -> void:
	var pull = room_chats(room)
	Vince.frames = pull.size()
	if Vince.currentframe >= pull.size():
		return
	var r = pull[Vince.currentframe]
	if !is_background(r.message):
		Vince.currentmessage = r.message
		Vince.currentid = r.id
		match Vince.seat_of(r.id):
			0: Vince.avatar1 = r.avatar
			1: Vince.avatar2 = r.avatar
			2: Vince.avatar3 = r.avatar
			3: Vince.avatar4 = r.avatar
		change_Emotion(r.message, r.id)
		change_Position(r.message, r.id)
		Vince.speaker = r.speaker
	else:
		_apply_background(r.message)
	Vince.currentframe += 1
	print("running play back for room %s\n Which we are at %d/%d" % [room, Vince.currentframe, Vince.frames])

## Stores the background this user picked as a line of the open room.
func background_control() -> void:
	insert("CHATS", chat_row(Vince.id, Vince.username, Vince.avatar1, Vince.part_id, Vince.part_names, Vince.part_avatar,
		Vince.roomid, js_date(), "<background;;%s;;%s>" % [Vince.themename, Vince.background], " "))
	_touch_area(Vince.roomid)

func add_address_book(userid:String, name:String, avatar:String, lastseen:String) -> void:
	if select("ADDRESSES", func(a): return a.id == userid).is_empty():  # fix: adding twice made two rows
		insert("ADDRESSES", {"id": userid, "name": name, "avatar": avatar, "lastseen": lastseen})
	address_book()
	Vince.ui(&"rooms_tab", "address")

func remove_address_book(userid:String) -> void:
	delete("ADDRESSES", func(a): return a.id == userid)
	address_book()

func address_book() -> void:
	Vince.set_model(&"addressbook", select("ADDRESSES").map(func(a):
		return {"theid": a.id, "name": a.name, "avatar": a.avatar, "lastseen": a.lastseen}))

## Shows the room's newest line: its chatter's seat, emotion and position, and a chatlog row.
func last_update(room:String) -> void:
	var pull = room_chats(room)
	if pull.is_empty():
		return
	var r = pull.back()
	_seat(r)
	var lr = 0 if Vince.currentid == Vince.id else 1
	if !is_background(r.message):
		change_Emotion(r.message, r.id)
		change_Position(r.message, r.id)
		Vince.currentmessage = r.message
		Vince.chatlog_append({"name": r.speaker, "ava": r.avatar, "message": unescape(r.message), "LoR": lr})
	else:
		_apply_background(r.message)
	Vince.ui(&"chat_end")

#### openseed.js

## Makes the USER row (openseed.js createdb), once the account exists, and joins the user to the open room.
func createdb() -> void:
	if select("USER", func(u): return u.id == Vince.id).is_empty() and Vince.id.length() > 4:
		insert("USER", {"id": Vince.id, "name": Vince.username, "avatar_packs": " ", "theme_packs": " "})
	save_chat_row(Vince.id, Vince.username, Vince.avatar1, Vince.part_id, Vince.part_names, Vince.part_avatar,
		Vince.roomid, js_date(), "<joined>", Vince.username)

## openseed.js save_chat: stores a line from the network (or "<joined>"). Like the original, AREAS takes
## Vince.currentmessage as the room's last message.
func save_chat_row(theid:String, name:String, avatar:String, part_id:String, part_names:String, part_avatar:String,
		roomid:String, mesgdate:String, themessage:String, thespeaker:String, unix:float = -1.0) -> bool:
	var fresh = insert_chat(chat_row(theid, name, avatar, part_id, part_names, part_avatar, roomid, mesgdate,
		escape(themessage), thespeaker, unix))
	_touch_area(roomid)
	return fresh

#### History sync (VinceNet)

## A row's identity, as both save_chat functions check it: id, date and the stored (escaped) message.
static func row_key(theid:String, date:String, stored_message:String) -> String:
	return ("%s|%s|%s" % [theid, date, stored_message]).md5_text()

## The keys of room's newest rows (at most limit), for history sync.
func row_keys(room:String, limit:int = 500) -> Array:
	var rows = room_chats(room)
	return rows.slice(maxi(0, rows.size() - limit)).map(func(r): return row_key(r.id, r.date, r.message))

## room's rows whose key isn't in keys, oldest first, at most limit.
func rows_missing(room:String, keys:Array, limit:int = 500) -> Array:
	var have = {}
	for k in keys:
		have[str(k)] = true
	var rows = room_chats(room).filter(func(r): return !have.has(row_key(r.id, r.date, r.message)))
	return rows.slice(maxi(0, rows.size() - limit))
