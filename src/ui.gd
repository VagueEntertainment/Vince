class_name VinceUI
## Helpers the views share: theme textures, text sized by the window, and the 200 ms InOutQuad transitions every QML
## state change used. The looks themselves are in themes/vince.tres.

const TRANSITION = 0.2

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

## Text whose size follows the window, as the QML's did: a scene can't hold that.
static func font_size(c:Control, size:float) -> void:
	c.add_theme_font_size_override("font_size", maxi(1, roundi(size)))

## Tweens property of node to value over the QML transition.
static func animate(node:Node, property:String, value) -> Tween:
	var t = node.create_tween()
	t.tween_property(node, property, value, TRANSITION).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	return t

## Slides node until its near anchor ("left" or "top") is at near and the opposite one at far.
static func slide(node:Control, side:String, near:float, far:float) -> Tween:
	var t = animate(node, "anchor_" + side, near)
	t.parallel().tween_property(node, "anchor_" + {"left": "right", "top": "bottom"}[side], far, TRANSITION) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	return t
