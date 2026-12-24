class_name VinceSidePanel
extends Control
## What Rooms.qml and Avatar_Select.qml share: a panel 40% of the window wide that slides in from the right
## ("Show") or out ("Hide"), three tabs, a handle on its left edge, and a search field at the bottom.

signal state_changed(state:String)

var state := "Hide"
var tab := 0
var tabs: Array = []        # [{button: Panel, label: Label, view: Control}]
var frame: Panel
var page: Panel
var watermark: TextureRect
var handle: Panel
var handle_text: Label
var handle_icon: TextureRect
var search_label: Label
var search: LineEdit
## How far the handle sits above the middle, in handle heights (Rooms' is 1.02, Avatar_Select's 0).
var handle_offset := 0.0
var _tween: Tween

func build(tab_names:Array, icon:String, search_color:Color, placeholder:String) -> void:
	frame = VinceUI.rect(VinceUI.GRAY, 0, Color(0.5, 0.5, 0.5, 0.6), 5)
	frame.mouse_filter = MOUSE_FILTER_STOP
	add_child(frame)
	page = VinceUI.rect(Color.LIGHT_GRAY)
	frame.add_child(page)
	watermark = VinceUI.image(VinceUI.tex("res://graphics/gears.png"))
	watermark.modulate.a = 0.4
	page.add_child(watermark)
	for i in tab_names.size():
		var b = VinceUI.rect(VinceUI.GRAY, 8)
		var l = VinceUI.label(tab_names[i])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(l)
		frame.add_child(b)
		VinceUI.mouse_area(b, show_tab.bind(i))
		tabs.append({"button": b, "label": l, "view": null})
	frame.move_child(page, -1)  # over the bottom of the tabs, as in the original
	handle = VinceUI.rect(VinceUI.GRAY, 8, Color(0.5, 0.5, 0.5, 0.6), 5)
	add_child(handle)
	handle_icon = VinceUI.image(VinceUI.tex(icon))
	handle.add_child(handle_icon)
	handle_text = VinceUI.label("<<", Color.WHITE)
	handle_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	handle_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	handle.add_child(handle_text)
	VinceUI.mouse_area(handle, func(): set_state("Hide" if state == "Show" else "Show"))
	search_label = VinceUI.label("Search:", search_color)
	search_label.clip_text = false
	frame.add_child(search_label)
	search = VinceUI.field(placeholder)
	frame.add_child(search)
	get_parent().resized.connect(layout)

## Adds the view of tab i (a list or grid), filling the page under the tabs.
func set_view(i:int, view:Control) -> void:
	tabs[i].view = view
	frame.add_child(view)
	frame.move_child(search_label, -1)
	frame.move_child(search, -1)
	view.visible = i == tab

func show_tab(i:int) -> void:
	tab = i
	for j in tabs.size():
		if tabs[j].view:
			tabs[j].view.visible = j == i
		VinceUI.recolor(tabs[j].button, Color.LIGHT_GRAY if j == i else VinceUI.GRAY)
	tab_shown(i)

## Called when tab i is shown (QML's onVisibleChanged of each view).
func tab_shown(_i:int) -> void:
	pass

func set_state(s:String) -> void:
	if s == state:
		return
	state = s
	handle_text.text = "<<" if state == "Hide" else ">>"
	if _tween:
		_tween.kill()
	_tween = VinceUI.animate(self, "position:x", _x())
	state_changed.emit(state)

func _x() -> float:
	var p = get_parent().size
	return p.x - size.x if state == "Show" else p.x

func layout() -> void:
	var p = get_parent().size
	size = Vector2(p.x * 0.40, p.y)
	position = Vector2(_x(), 0)
	VinceUI.place(frame, Vector2.ZERO, size)
	var tw = size.x * 0.98
	var th = size.y * 0.05
	var x = (size.x - tw) * 0.5
	for i in tabs.size():
		var w = tw * (0.33 if i == 1 else 0.335)
		VinceUI.place(tabs[i].button, Vector2(x, 0), Vector2(w, th))
		VinceUI.place(tabs[i].label, Vector2.ZERO, Vector2(w, th))
		VinceUI.font_size(tabs[i].label, (th - tabs[i].label.text.length()) * 0.50)
		x += w
	VinceUI.place(page, Vector2((size.x - tw) * 0.5, th - 10), Vector2(tw, size.y))
	VinceUI.place(watermark, Vector2.ZERO, Vector2(tw, size.y))
	var hw = size.x * 0.08
	var hh = size.y * 0.20
	VinceUI.place(handle, Vector2(-hw, (size.y - hh) * 0.5 - hh * handle_offset), Vector2(hw, hh))
	VinceUI.place(handle_icon, Vector2(hw * 0.15, hh * 0.01), Vector2(hw * 0.70, hw * 0.70))
	VinceUI.place(handle_text, Vector2.ZERO, Vector2(hw, hh))
	var fs = size.x * 0.04
	VinceUI.font_size(search_label, fs)
	var lw = search_label.get_minimum_size().x
	var m = size.x * 0.02
	var lh = search_label.get_minimum_size().y
	VinceUI.place(search_label, Vector2(m, size.y - m - lh), Vector2(lw, lh))
	VinceUI.place(search, Vector2(m + lw, size.y - m - lh), Vector2((size.x - lw) * 0.90, lh))
	for t in tabs:
		if t.view:
			view_layout(t.view, Vector2((size.x - tw) * 0.5, th + size.y * 0.01), Vector2(tw, size.y * 0.90))

## Places a tab's view in the page.
func view_layout(view:Control, at:Vector2, view_size:Vector2) -> void:
	VinceUI.place(view, at, view_size)
