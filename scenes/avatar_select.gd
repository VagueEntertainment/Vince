extends VinceSidePanel
## Avatar_Select.qml: the theme_controls panel. Avatars, Backgrounds and Shop, and a search field that does nothing.

const AVATARS = ["default", "venessa"]
const BACKGROUNDS = ["default,forest.jpg", "default,smalllake.jpg", "default,muddywater.jpg", "default,ruins.jpg"]

## The Preview pane the avatar tiles show on hover.
var preview: Node
var grids: Array = []

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	build(["Avatars", "Backgrounds", "Shop"], "res://graphics/avatar.png", Color.WHITE, "Search for Artist or theme")
	for i in 3:
		var s = ScrollContainer.new()
		s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var g = GridContainer.new()
		g.add_theme_constant_override("h_separation", 0)
		g.add_theme_constant_override("v_separation", 0)
		s.add_child(g)
		set_view(i, s)
		grids.append(g)
	layout()
	show_tab(0)

func tab_shown(i:int) -> void:
	watermark.texture = VinceUI.tex("res://graphics/bag.png" if i == 2 else "res://graphics/gears.png")

func view_layout(view:Control, at:Vector2, view_size:Vector2) -> void:
	var i = tabs.map(func(t): return t.view).find(view)
	var w = size.x * (0.98 if i == 1 else 0.95)
	VinceUI.place(view, Vector2((size.x - w) * 0.5, at.y), Vector2(w, view_size.y))

func layout() -> void:
	super()
	if grids.is_empty():
		return
	var cell = size.x * 0.20
	_fill(0, AVATARS, Vector2(cell, cell), true)
	_fill(1, BACKGROUNDS, Vector2(size.x, size.x * 0.40), false)
	_fill(2, AVATARS, Vector2(cell, cell), false)

func _fill(i:int, model:Array, cell:Vector2, pick:bool) -> void:
	var g: GridContainer = grids[i]
	for c in g.get_children():
		c.queue_free()
	g.columns = maxi(1, int(tabs[i].view.size.x / cell.x)) if i != 1 else 1
	for m in model:
		var holder = Control.new()
		holder.custom_minimum_size = cell
		var tile = VinceUI.rect(Color.DARK_GRAY, 0, Color(0.1, 0.1, 0.1, 0.5), 1)
		var ts = Vector2(cell.x * (0.95 if i == 1 else 0.9), cell.y * 0.9)
		VinceUI.place(tile, Vector2.ZERO, ts)
		holder.add_child(tile)
		var img: TextureRect
		if i == 1:
			var parts = str(m).split(",")
			img = VinceUI.image(VinceUI.tex("res://themes/backgrounds/%s/%s" % [parts[0], parts[1]]), false)
		else:
			img = VinceUI.image(VinceUI.avatar_tex(str(m), "chatbox.png"))
		VinceUI.place(img, ts * 0.01, ts * 0.98)
		tile.add_child(img)
		g.add_child(holder)
		var theme = str(m)
		if i == 1:
			VinceUI.mouse_area(tile, func():
				var parts = theme.split(",")
				Vince.themename = parts[0]
				Vince.background = parts[1]
				VinceDB.background_control()
				VinceNet.send_chat(Vince.roomid, "<background;;%s;;%s>" % [Vince.themename, Vince.background]))
		else:
			var on_click = Callable()
			if pick:  # the Shop's tiles only preview
				on_click = func():
					Vince.avatar1 = theme
					if preview:
						preview.set_state("Hide")
			VinceUI.mouse_area(tile, on_click, func():
				if preview:
					preview.avatheme = theme
					preview.set_state("Show"), func():
				if preview:
					preview.set_state("Hide"))
