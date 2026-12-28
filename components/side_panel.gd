class_name VinceSidePanel
extends Control
## What Rooms.qml and Avatar_Select.qml share: a panel 40% of the window wide that slides in from the right
## ("Show") or out ("Hide"), three tabs, a handle on its left edge, and a search field at the bottom. The scenes
## that inherit it put a view for each tab in Views, in the tabs' order.

signal state_changed(state:String)

var state := "Hide"
var tab := 0

var _tween: Tween

func _ready() -> void:
	show_tab(0)

func show_tab(i:int) -> void:
	tab = i
	var tabs = [%Tab1, %Tab2, %Tab3]
	for j in tabs.size():
		tabs[j].set_pressed_no_signal(j == i)
		%Views.get_child(j).visible = j == i
	tab_shown(i)

## Called when tab i is shown (QML's onVisibleChanged of each view).
func tab_shown(_i:int) -> void:
	pass

func set_state(s:String) -> void:
	if s == state:
		return
	state = s
	%Handle.text = "<<" if state == "Hide" else ">>"
	if _tween:
		_tween.kill()
	_tween = VinceUI.slide(self, "left", 0.6, 1.0) if state == "Show" else VinceUI.slide(self, "left", 1.0, 1.4)
	state_changed.emit(state)

func _on_handle_pressed() -> void:
	set_state("Hide" if state == "Show" else "Show")

func _on_resized() -> void:
	for t in [%Tab1, %Tab2, %Tab3]:
		VinceUI.font_size(t, (size.y * 0.05 - t.text.length()) * 0.50)
	VinceUI.font_size(%SearchLabel, size.x * 0.04)
	%End.custom_minimum_size.x = %SearchLabel.get_minimum_size().y
	%SearchLine.offset_top = -size.x * 0.02
	%SearchLine.offset_bottom = -size.x * 0.02
