extends VinceSidePanel
## Avatar_Select.qml: the theme_controls panel. Avatars, Backgrounds and Shop, and a search field that does nothing.

## The pointer is over an avatar theme's tile, or left it: main shows the Preview.
signal theme_pointed(theme_name:String)
signal theme_left()

const AVATARS = ["default", "venessa"]
const BACKGROUNDS = ["default,forest.jpg", "default,smalllake.jpg", "default,muddywater.jpg", "default,ruins.jpg"]
const SHOP = 2
const GEARS = preload("res://graphics/gears.png")
const BAG = preload("res://graphics/bag.png")

var AvatarTile = preload("res://components/avatar_tile.tscn")
var BackgroundTile = preload("res://components/background_tile.tscn")

func _ready() -> void:
	for grid in [%AvatarsTiles, %ShopTiles]:
		for a in AVATARS:
			var tile = AvatarTile.instantiate()
			grid.add_child(tile)
			tile.avatheme = a
			tile.pointed.connect(theme_pointed.emit)
			tile.left.connect(theme_left.emit)
			if grid == %AvatarsTiles:  # the Shop's tiles only preview
				tile.chosen.connect(_on_avatar_chosen)
	for b in BACKGROUNDS:
		var tile = BackgroundTile.instantiate()
		%BackgroundTiles.add_child(tile)
		tile.load_background(b.get_slice(",", 0), b.get_slice(",", 1))
		tile.chosen.connect(_on_background_chosen)
	_on_resized()
	super()

func tab_shown(i:int) -> void:
	%Watermark.texture = BAG if i == SHOP else GEARS

func _on_resized() -> void:
	super()
	for tile in %AvatarsTiles.get_children() + %ShopTiles.get_children():
		tile.custom_minimum_size = Vector2(size.x, size.x) * 0.20
	for tile in %BackgroundTiles.get_children():
		tile.custom_minimum_size = Vector2(size.x, size.x * 0.40)

func _on_avatar_chosen(theme_name:String) -> void:
	Vince.avatar1 = theme_name
	theme_left.emit()

func _on_background_chosen(theme_name:String, file:String) -> void:
	Vince.themename = theme_name
	Vince.background = file
	VinceDB.background_control()
	VinceNet.send_chat(Vince.roomid, "<background;;%s;;%s>" % [Vince.themename, Vince.background])
