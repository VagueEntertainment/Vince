extends Node
## The [code]Vince[/code] autoload: every global property of the QML app's main.qml window. Setting one emits
## [signal changed], so views follow them as QML bindings did.

## A property was set to a new value.
signal changed(prop:StringName, value)

#### OpenSeed globals (now Thicket)
## The user's id: the Thicket account's uuid (OpenSeed's numeric id before).
var id: String = "":
	set(v):
		if v == id:
			return
		id = v
		changed.emit(&"id", v)
## Display name. username1 follows it, as in main.qml.
var username: String = "":
	set(v):
		if v == username:
			return
		username = v
		username1 = v
		changed.emit(&"username", v)
var useremail: String = "":
	set(v):
		if v == useremail:
			return
		useremail = v
		changed.emit(&"useremail", v)
## "Online" or "Offline": the bottom-left status text (heartbeat.php's answer before).
var heart: String = "":
	set(v):
		if v == heart:
			return
		heart = v
		changed.emit(&"heart", v)
#### Visual stuff
var background: String = "default_BG.png":
	set(v):
		if v == background:
			return
		background = v
		changed.emit(&"background", v)
var themename: String = "none":
	set(v):
		if v == themename:
			return
		themename = v
		changed.emit(&"themename", v)
## Each chatter's avatar theme. " " means nobody, as in main.qml.
var avatar1: String = "default":
	set(v):
		if v == avatar1:
			return
		avatar1 = v
		changed.emit(&"avatar1", v)
var avatar2: String = " ":
	set(v):
		if v == avatar2:
			return
		avatar2 = v
		changed.emit(&"avatar2", v)
var avatar3: String = " ":
	set(v):
		if v == avatar3:
			return
		avatar3 = v
		changed.emit(&"avatar3", v)
var avatar4: String = " ":
	set(v):
		if v == avatar4:
			return
		avatar4 = v
		changed.emit(&"avatar4", v)
## The other chatters' ids. A value shorter than 2 characters means the seat is free.
var id2: String = "2":
	set(v):
		if v == id2:
			return
		id2 = v
		changed.emit(&"id2", v)
var id3: String = "3":
	set(v):
		if v == id3:
			return
		id3 = v
		changed.emit(&"id3", v)
var id4: String = "4":
	set(v):
		if v == id4:
			return
		id4 = v
		changed.emit(&"id4", v)
var username1: String = "":
	set(v):
		if v == username1:
			return
		username1 = v
		changed.emit(&"username1", v)
var username2: String = "":
	set(v):
		if v == username2:
			return
		username2 = v
		changed.emit(&"username2", v)
var username3: String = "":
	set(v):
		if v == username3:
			return
		username3 = v
		changed.emit(&"username3", v)
var username4: String = "":
	set(v):
		if v == username4:
			return
		username4 = v
		changed.emit(&"username4", v)
var speaker: String = "":
	set(v):
		if v == speaker:
			return
		speaker = v
		changed.emit(&"speaker", v)
#### Chat stuff
## The open room. " " means none, as in main.qml.
var roomid: String = " ":
	set(v):
		if v == roomid:
			return
		roomid = v
		changed.emit(&"roomid", v)
var currentmessage: String = " ":
	set(v):
		if v == currentmessage:
			return
		currentmessage = v
		changed.emit(&"currentmessage", v)
var currentid: String = " ":
	set(v):
		if v == currentid:
			return
		currentid = v
		changed.emit(&"currentid", v)
var previousmessage: String = " ":
	set(v):
		if v == previousmessage:
			return
		previousmessage = v
		changed.emit(&"previousmessage", v)
var playing: int = 0:
	set(v):
		if v == playing:
			return
		playing = v
		changed.emit(&"playing", v)

## Up to four people per chat area.
var avatar1_position: int = 1
var avatar2_position: int = 2
var avatar3_position: int = 1
var avatar4_position: int = 2

var part_id: String = ""
var part_avatar: String = ""
var part_names: String = ""
var mesgdate: String = ""
## 0 while this user is typing a line, 1 while lines come from the network (openseed.js retrieve_chat).
var remote: int = 1
var frames: int = 2
var currentframe: int = 1

## The four seats' ids, in seat order (ava1 is this user).
func seat_ids() -> Array:
	return [id, id2, id3, id4]

## part_id, part_names and part_avatar from the seats, as main.js builds them.
func refresh_parts() -> void:
	part_id = id + ";" + id2 + ";" + id3 + ";" + id4
	part_names = username1 + ";" + username2 + ";" + username3 + ";" + username4
	part_avatar = avatar1 + ";" + avatar2 + ";" + avatar3 + ";" + avatar4

## Empties the other three seats, before a room's log fills them again.
func clear_seats() -> void:
	id2 = "2"
	id3 = "3"
	id4 = "4"
	avatar2 = " "
	avatar3 = " "
	avatar4 = " "
	username2 = ""
	username3 = ""
	username4 = ""
	for i in range(1, 4):
		set_ava(i, "state", "")

#### What main.js set on the QML items directly (ava1-ava4, the list models, panel states)

## Avatar_Area ava<i+1> changed: its locale, emotion or state.
signal avatar_changed(i:int)
## A list model changed: &"chatlog", &"roomlist", &"addressbook" or &"findpeeps".
signal model_changed(model:StringName)
## A line was appended to chatlog (the views add one row instead of rebuilding).
signal chatlog_appended(item:Dictionary)
## main.js or openseed.js asked a view to do something: what it did to a QML item by id. See [method ui].
signal ui_request(what:StringName, arg)

## Avatar_Area state for each seat: locale (1 left, 2 right, 3 centre), emotion, and state "Show"/"Hide"
## ("" until something sets it: then the seat's avatar decides, as main.qml's binding did).
var ava: Array = [
	{"locale": 1, "emotion": "blank", "state": ""},
	{"locale": 2, "emotion": "blank", "state": ""},
	{"locale": 1, "emotion": "blank", "state": ""},
	{"locale": 2, "emotion": "blank", "state": ""},
]

## ListModels: chatlog {name, ava, message, LoR}, roomlist {partynum, lastmessage, lastdate, room, party_names},
## addressbook and findpeeps {theid, name, avatar, lastseen}.
var chatlog: Array = []
var roomlist: Array = []
var addressbook: Array = []
var findpeeps: Array = []

## Sets key of seat i's Avatar_Area (0 is ava1).
func set_ava(i:int, key:String, value) -> void:
	if i < 0 or i > 3 or ava[i].get(key) == value:
		return
	ava[i][key] = value
	avatar_changed.emit(i)

## The seat index of chatter theid, or -1.
func seat_of(theid:String) -> int:
	return seat_ids().find(theid)

func chatlog_clear() -> void:
	chatlog.clear()
	model_changed.emit(&"chatlog")

func chatlog_append(item:Dictionary) -> void:
	chatlog.append(item)
	chatlog_appended.emit(item)

## Replaces a whole model and tells the views.
func set_model(model:StringName, rows:Array) -> void:
	set(model, rows)
	model_changed.emit(model)

## Asks the views for what main.js did to a QML item: &"auth" (os_connect.state = arg), &"rooms"
## (chat_controls.state), &"themes" (theme_controls.state), &"request" (arg: {state, type?, theroom?, invitename?,
## inviteid?}), &"rooms_tab" (arg "rooms", "address" or "find"), &"chat_end" (chat.positionViewAtEnd()).
func ui(what:StringName, arg = null) -> void:
	ui_request.emit(what, arg)
