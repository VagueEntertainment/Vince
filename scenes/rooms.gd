extends VinceSidePanel
## Rooms.qml: the chat_controls panel. Areas (the rooms), Address Book and Find People, and a search field.

const AREAS = 0
const ADDRESS = 1
const FIND = 2
const PLACEHOLDERS = ["Search for Room based on users", "Search addressbook for users", "Search for Users"]

var lists: Array = []   # ScrollContainer per tab
var add_room: Panel

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	handle_offset = 1.02
	build(["Areas", "Address Book", "Find People"], "res://graphics/home.png", Color.BLACK, PLACEHOLDERS[0])
	for i in 3:
		var s = ScrollContainer.new()
		s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var v = VBoxContainer.new()
		v.size_flags_horizontal = SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		s.add_child(v)
		set_view(i, s)
		lists.append(s)
	add_room = VinceUI.rect(Color.LIGHT_GRAY)
	add_room.add_child(VinceUI.image(VinceUI.tex("res://graphics/add.svg")))
	frame.add_child(add_room)
	VinceUI.mouse_area(add_room, func():
		VinceDB.create_area("local")
		VinceDB.list_areas("roomlist"))
	search.text_changed.connect(_on_search)
	state_changed.connect(func(s):
		if s == "Show":
			VinceDB.list_areas("roomlist"))
	Vince.model_changed.connect(_on_model)
	Vince.ui_request.connect(func(what, arg):
		if what == &"rooms_tab":
			show_tab({"rooms": AREAS, "address": ADDRESS, "find": FIND}.get(arg, AREAS)))
	layout()
	show_tab(AREAS)

func _on_model(m:StringName) -> void:
	match str(m):
		"roomlist": _fill_rooms()
		"addressbook": _fill_people(ADDRESS, Vince.addressbook)
		"findpeeps": _fill_people(FIND, Vince.findpeeps)

func tab_shown(i:int) -> void:
	search.placeholder_text = PLACEHOLDERS[i]
	search.text = ""
	if add_room:
		add_room.visible = i == AREAS
	if i == ADDRESS:
		VinceDB.address_book()

func _on_search(text:String) -> void:
	match tab:
		AREAS: print("Searching rooms")  # does nothing more, as in the original
		ADDRESS: print("Searching addressbook")
		FIND:
			print("Searching for Users")
			VinceNet.retrieve_users(text)  # fix: the original passed no search text

func layout() -> void:
	super()
	if add_room:
		var h = search.size.y * 0.98
		VinceUI.place(add_room, Vector2(search.position.x + search.size.x, search.position.y), Vector2(h, h))
		VinceUI.place(add_room.get_child(0), Vector2(h * 0.05, h * 0.05), Vector2(h * 0.9, h * 0.9))
	_fill_rooms()
	_fill_people(ADDRESS, Vince.addressbook)
	_fill_people(FIND, Vince.findpeeps)

func _row_base(list:int, i:int, h:float) -> Array:
	var v: VBoxContainer = lists[list].get_child(0)
	var w = lists[list].size.x * 0.98
	var row = Control.new()
	row.custom_minimum_size = Vector2(lists[list].size.x, h)
	var back = VinceUI.rect(Color.LIGHT_GRAY if i % 2 == 0 else Color.DARK_GRAY, 0, VinceUI.GRAY, 1)
	back.modulate.a = 0.7
	VinceUI.place(back, Vector2(lists[list].size.x * 0.02, 0), Vector2(w, h * 0.98))
	row.add_child(back)
	v.add_child(row)
	return [row, back, w]

func _clear(list:int) -> void:
	for c in lists[list].get_child(0).get_children():
		c.queue_free()

## A square button at the right end of a row.
func _end_button(row:Control, w:float, h:float, icon:String, color:Color, radius := 0) -> Panel:
	var s = h * 0.94
	var b = VinceUI.rect(color, radius)
	VinceUI.place(b, Vector2(lists[0].size.x * 0.02 + w - s - w * 0.005, (h - s) * 0.5), Vector2(s, s))
	var img = VinceUI.image(VinceUI.tex(icon))
	VinceUI.place(img, Vector2(s * 0.1, s * 0.1), Vector2(s * 0.8, s * 0.8))
	b.add_child(img)
	row.add_child(b)
	return b

func _fill_rooms() -> void:
	if lists.is_empty():
		return
	_clear(AREAS)
	var h = size.y * 0.1
	for i in Vince.roomlist.size():
		var r = Vince.roomlist[i]
		var base = _row_base(AREAS, i, h)
		var row: Control = base[0]
		var back: Panel = base[1]
		var w: float = base[2] - h * 0.94
		var x = lists[AREAS].size.x * 0.02
		var party = VinceUI.label(str(int(r.partynum) - 1))
		party.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		party.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		VinceUI.place(party, Vector2(x, 0), Vector2(w * 0.05, h))
		var last = VinceUI.label(str(r.lastmessage), Color.BLACK, VinceUI.TEXT, true)
		VinceUI.place(last, Vector2(x + w * 0.05 + 3, 0), Vector2(w * 0.54, h * 0.6))
		var names = VinceUI.label(str(r.party_names), Color.BLACK, int((h * 0.98 - str(r.party_names).length()) * 0.2), true)
		VinceUI.place(names, Vector2(x + w * 0.05 + 3, h * 0.6), Vector2(w * 0.54, h * 0.4))
		var date = VinceUI.label(str(r.lastdate), Color.BLACK, VinceUI.TEXT, true)
		VinceUI.place(date, Vector2(x + w * 0.59 + 6, 0), Vector2(w * 0.40, h))
		for c in [party, last, names, date]:
			row.add_child(c)
		var room = str(r.room)
		VinceUI.mouse_area(row, func(): Vince.roomid = room,
			func(): VinceUI.recolor(back, null, Color.GOLD), func(): VinceUI.recolor(back, null, VinceUI.GRAY))
		var leave = _end_button(row, base[2], h, "res://graphics/edit-delete.svg", Color.LIGHT_GRAY, 5)
		# The leave button only changes color, as in the original.
		VinceUI.mouse_area(leave, Callable(), func(): VinceUI.recolor(leave, Color.RED), func(): VinceUI.recolor(leave, Color.DARK_GRAY))

func _fill_people(list:int, people:Array) -> void:
	if lists.is_empty():
		return
	_clear(list)
	var h = size.y * 0.05
	for i in people.size():
		var p = people[i]
		var base = _row_base(list, i, h)
		var row: Control = base[0]
		var back: Panel = base[1]
		var w: float = base[2] - h * 0.94
		var x = lists[list].size.x * 0.02
		var face = VinceUI.image(VinceUI.avatar_tex(str(p.avatar), "chatbox.png"))
		VinceUI.place(face, Vector2(x, 0), Vector2(h * 0.98, h * 0.98))
		var name = VinceUI.label(str(p.name))
		name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		VinceUI.place(name, Vector2(x + h * 0.98 + 3, 0), Vector2(w * 0.50, h))
		var seen = VinceUI.label(str(p.lastseen))
		seen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		VinceUI.place(seen, Vector2(x + h * 0.98 + w * 0.50 + 6, 0), Vector2(w * 0.20, h))
		for c in [face, name, seen]:
			row.add_child(c)
		var theid = str(p.theid)
		var pname = str(p.name)
		var hover_in = func(): VinceUI.recolor(back, null, Color.GOLD)
		var hover_out = func(): VinceUI.recolor(back, null, VinceUI.GRAY)
		if list == ADDRESS:
			VinceUI.mouse_area(row, func():
				Vince.ui(&"request", {"state": "Show", "inviteid": theid, "invitename": pname, "type": 0})
				set_state("Hide"), hover_in, hover_out)
			var trash = _end_button(row, base[2], h, "res://graphics/edit-delete.svg", Color.LIGHT_GRAY)
			VinceUI.mouse_area(trash, func(): VinceDB.remove_address_book(theid))
		else:
			VinceUI.mouse_area(row, Callable(), hover_in, hover_out)
			var add = _end_button(row, base[2], h, "res://graphics/add.svg", Color.LIGHT_GRAY)
			var avatar = str(p.avatar)
			var lastseen = str(p.lastseen)
			VinceUI.mouse_area(add, func(): VinceDB.add_address_book(theid, pname, avatar, lastseen))
