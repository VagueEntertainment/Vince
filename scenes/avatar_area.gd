extends Control
## Avatar_Area.qml: one chatter's avatar standing at the left (locale 1), right (2) or centre (3), with a name tag.
## Seat 0 is ava1 (this user), 1-3 are ava2-ava4.

## Each locale's folder of pictures, and its left and right edge in the window.
const LOCALES = {1: ["l", 0.0, 0.4], 2: ["r", 0.6, 1.0], 3: ["c", 0.2, 0.8]}

@export var seat := 0

var _shown := false

func _ready() -> void:
	Vince.changed.connect(func(_prop, _value): _refresh())
	Vince.avatar_changed.connect(_on_avatar_changed)
	_refresh()

func avatheme() -> String:
	return [Vince.avatar1, Vince.avatar2, Vince.avatar3, Vince.avatar4][seat]

func chatter_name() -> String:
	return [Vince.username, Vince.username2, Vince.username3, Vince.username4][seat]

## "Show" or "Hide": what main.js set, else main.qml's binding (shown while the seat has an avatar).
func state() -> String:
	var s = str(Vince.ava[seat].state)
	return s if s != "" else ("Show" if avatheme() != " " else "Hide")

func _on_avatar_changed(i:int) -> void:
	if i == seat:
		_refresh()

func _refresh() -> void:
	var a = Vince.ava[seat]
	var at = LOCALES.get(int(a.locale), LOCALES[1])
	%Stand.anchor_left = at[1]
	%Stand.anchor_right = at[2]
	%Picture.texture = VinceUI.avatar_tex(avatheme(), "%s/%s.png" % [at[0], a.emotion])
	%ChatterName.text = chatter_name()
	var show = state() == "Show"
	if show != _shown:
		_shown = show
		VinceUI.animate(self, "modulate:a", 1.0 if show else 0.0)
