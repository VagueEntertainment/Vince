extends VinceSidePanel
## Rooms.qml: the chat_controls panel. Areas (the rooms), Address Book and Find People, and a search field.

const AREAS = 0
const ADDRESS = 1
const FIND = 2
const PLACEHOLDERS = ["Search for Room based on users", "Search addressbook for users", "Search for Users"]
const TRASH = preload("res://graphics/edit-delete.svg")
const ADD = preload("res://graphics/add.svg")

var RoomRow = preload("res://components/room_row.tscn")
var PersonRow = preload("res://components/person_row.tscn")

func _ready() -> void:
	Vince.model_changed.connect(_on_model_changed)
	Vince.ui_request.connect(_on_ui_request)
	for m in [&"roomlist", &"addressbook", &"findpeeps"]:
		_on_model_changed(m)
	super()

func tab_shown(i:int) -> void:
	%Search.placeholder_text = PLACEHOLDERS[i]
	%Search.text = ""
	%AddRoom.visible = i == AREAS
	if i == ADDRESS:
		VinceDB.address_book()

func _on_ui_request(what:StringName, arg) -> void:
	if what == &"rooms_tab":
		show_tab({"rooms": AREAS, "address": ADDRESS, "find": FIND}.get(arg, AREAS))

func _on_state_changed(s:String) -> void:
	if s == "Show":
		VinceDB.list_areas("roomlist")

func _on_add_room_pressed() -> void:
	VinceDB.create_area("local")
	VinceDB.list_areas("roomlist")

func _on_search_text_changed(text:String) -> void:
	match tab:
		AREAS: print("Searching rooms")  # does nothing more, as in the original
		ADDRESS: print("Searching addressbook")
		FIND:
			print("Searching for Users")
			VinceNet.retrieve_users(text)  # fix: the original passed no search text

func _on_model_changed(model:StringName) -> void:
	match str(model):
		"roomlist": _show_rooms()
		"addressbook": _show_people(%AddressBookRows, Vince.addressbook, TRASH)
		"findpeeps": _show_people(%FindPeopleRows, Vince.findpeeps, ADD)

func _on_resized() -> void:
	super()
	for row in %AreasRows.get_children():
		row.height = size.y * 0.1
	for row in %AddressBookRows.get_children() + %FindPeopleRows.get_children():
		row.height = size.y * 0.05

func _clear(rows:Container) -> void:
	for row in rows.get_children():
		rows.remove_child(row)
		row.queue_free()

func _show_rooms() -> void:
	_clear(%AreasRows)
	for r in Vince.roomlist:
		var row = RoomRow.instantiate()
		%AreasRows.add_child(row)
		row.load_room(r)
		row.height = size.y * 0.1
		row.chosen.connect(_on_room_chosen)

func _show_people(rows:Container, people:Array, icon:Texture2D) -> void:
	_clear(rows)
	for p in people:
		var row = PersonRow.instantiate()
		rows.add_child(row)
		row.load_person(p, icon)
		row.height = size.y * 0.05
		if rows == %AddressBookRows:
			row.chosen.connect(_on_person_chosen)
			row.end_pressed.connect(_on_person_removed)
		else:
			row.end_pressed.connect(_on_person_added)

func _on_room_chosen(room:String) -> void:
	Vince.roomid = room

func _on_person_chosen(p:Dictionary) -> void:
	Vince.ui(&"request", {"state": "Show", "inviteid": str(p.theid), "invitename": str(p.name), "type": 0})
	set_state("Hide")

func _on_person_removed(p:Dictionary) -> void:
	VinceDB.remove_address_book(str(p.theid))

func _on_person_added(p:Dictionary) -> void:
	VinceDB.add_address_book(str(p.theid), str(p.name), str(p.avatar), str(p.lastseen))
