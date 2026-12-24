class_name VinceUI
## Helpers the views share: QML's Rectangle, Text and Image as Godot controls, theme textures, and the 200 ms
## InOutQuad transitions every QML state change used.

const TRANSITION = 0.2
## QML's "gray". Godot's Color.GRAY is X11's, which is much lighter.
const GRAY = Color.WEB_GRAY
## The size of QML text that set none.
const TEXT = 13

static var _textures := {}

## A texture under res://, or null if there's none (QML showed nothing for a missing image).
static func tex(path:String) -> Texture2D:
	if _textures.has(path):
		return _textures[path]
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_textures[path] = t
	return t

static func avatar_tex(theme:String, file:String) -> Texture2D:
	return tex("res://themes/avatars/%s/%s" % [theme, file])

## QML's Rectangle: a Panel with a flat box. radius and border in pixels.
static func rect(color:Color, radius := 0, border_color := Color(0, 0, 0, 0), border := 0) -> Panel:
	var p = Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", box(color, radius, border_color, border))
	return p

static func box(color:Color, radius := 0, border_color := Color(0, 0, 0, 0), border := 0) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.border_color = border_color
	s.set_border_width_all(border)
	s.anti_aliasing = true
	return s

## Changes a rect's colors; null leaves one as it is.
static func recolor(p:Panel, color = null, border_color = null) -> void:
	var s: StyleBoxFlat = p.get_theme_stylebox("panel").duplicate()
	if color != null:
		s.bg_color = color
	if border_color != null:
		s.border_color = border_color
	p.add_theme_stylebox_override("panel", s)

## QML's Text.
static func label(text := "", color := Color.BLACK, size := TEXT, wrap := false) -> Label:
	var l = Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", maxi(1, size))
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	return l

static func font_size(c:Control, size:float) -> void:
	c.add_theme_font_size_override("font_size", maxi(1, roundi(size)))

## QML's Image. fit: Image.PreserveAspectFit; else PreserveAspectCrop.
static func image(t:Texture2D, fit := true) -> TextureRect:
	var r = TextureRect.new()
	r.texture = t
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if fit else TextureRect.STRETCH_KEEP_ASPECT_COVERED
	r.clip_contents = !fit
	return r

## QML's TextField.
static func field(placeholder := "") -> LineEdit:
	var e = LineEdit.new()
	e.placeholder_text = placeholder
	return e

## A clickable area over a control, as QML's MouseArea: calls clicked, entered and exited.
static func mouse_area(on:Control, clicked:Callable, entered := Callable(), exited := Callable()) -> void:
	on.mouse_filter = Control.MOUSE_FILTER_STOP
	on.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and clicked.is_valid():
			clicked.call())
	if entered.is_valid():
		on.mouse_entered.connect(entered)
	if exited.is_valid():
		on.mouse_exited.connect(exited)

static func place(c:Control, pos:Vector2, size:Vector2) -> void:
	c.position = pos
	c.size = size

## Tweens property of node to value over the QML transition.
static func animate(node:Node, property:String, value) -> Tween:
	var t = node.create_tween()
	t.tween_property(node, property, value, TRANSITION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	return t
