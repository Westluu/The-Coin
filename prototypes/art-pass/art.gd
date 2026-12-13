extends RefCounted
## The pixel art: loading it and drawing it.
##
## The world is drawn into a 640x360 view at 0.4 zoom, so one pixel of art
## (a texel) covers TEXEL world units. Every sprite is drawn at TEXEL scale,
## which lands it exactly on the pixel grid.

const TEXEL := 2.5
const OUTLINE := Color8(43, 24, 28)
const SHADOW := Color(0.17, 0.09, 0.11, 0.32)

static var _textures := {}
static var _font: Font
static var _shader: Shader


static func tex(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load("res://art/%s.png" % name)
	return _textures[name]


## A sprite at twice its size, for the interface: there one art pixel is 2
## units, so a doubled sprite's pixels match the world's.
static func tex_doubled(name: String) -> Texture2D:
	var key := name + "@2"
	if not _textures.has(key):
		var image := tex(name).get_image()
		image.resize(image.get_width() * 2, image.get_height() * 2, Image.INTERPOLATE_NEAREST)
		_textures[key] = ImageTexture.create_from_image(image)
	return _textures[key]


## A sprite's size in world units.
static func size(name: String) -> Vector2:
	return tex(name).get_size() * TEXEL


static func snap(point: Vector2) -> Vector2:
	return (point / TEXEL).round() * TEXEL


## Draws a sprite standing on `feet` (its bottom centre). `stretch` squashes
## it from the feet up. Faces right unless `flip`.
static func draw(item: CanvasItem, name: String, feet := Vector2.ZERO, flip := false, stretch := Vector2.ONE, tint := Color.WHITE) -> void:
	var t := tex(name)
	var s := t.get_size()
	item.draw_set_transform(snap(feet), 0.0, Vector2(TEXEL * stretch.x * (-1.0 if flip else 1.0), TEXEL * stretch.y))
	item.draw_texture(t, Vector2(-floorf(s.x * 0.5), -s.y), tint)
	item.draw_set_transform(Vector2.ZERO)


## Draws a sprite centred on a point, turned by `angle`.
static func draw_centered(item: CanvasItem, name: String, centre := Vector2.ZERO, angle := 0.0, tint := Color.WHITE, flip := false, zoom := 1.0) -> void:
	var t := tex(name)
	var s := t.get_size()
	item.draw_set_transform(snap(centre), angle, Vector2(TEXEL * zoom * (-1.0 if flip else 1.0), TEXEL * zoom))
	item.draw_texture(t, -(s * 0.5).floor(), tint)
	item.draw_set_transform(Vector2.ZERO)


## The oval shadow under something `width` world units wide.
static func shadow(item: CanvasItem, width: float, at := Vector2.ZERO, strength := 1.0) -> void:
	item.draw_set_transform(snap(at), 0.0, Vector2(1.0, 0.4))
	var c := SHADOW
	c.a *= strength
	item.draw_circle(Vector2.ZERO, width * 0.5, c)
	item.draw_set_transform(Vector2.ZERO)


static func font() -> Font:
	if _font == null:
		_font = load("res://fonts/Silkscreen-Regular.ttf")
	return _font


## Width of a line of text in world units.
static func text_width(text: String, texels := 8) -> float:
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, texels).x * TEXEL


## Pixel text centred on `at` (the middle of its baseline), with a dark
## outline. `texels` is the font size and should be 8 or 16: the font is
## drawn on an 8-pixel grid (capitals only, 5 pixels tall).
static func text(item: CanvasItem, at: Vector2, text: String, texels := 8, color := Color.WHITE, outlined := true) -> void:
	var f := font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, texels).x
	item.draw_set_transform(snap(at), 0.0, Vector2(TEXEL, TEXEL))
	var start := Vector2(-roundf(w * 0.5), 0)
	if outlined:
		var dark := OUTLINE
		dark.a = color.a
		for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			item.draw_string(f, start + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, texels, dark, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, 1.0)
	item.draw_string(f, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, texels, color, TextServer.JUSTIFICATION_NONE, TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, 1.0)
	item.draw_set_transform(Vector2.ZERO)


## A flat panel with a dark edge and a thick bottom lip, for the interface.
## Everything is in steps of 2 screen pixels, to match the art's pixel size.
static func plate(fill: Color, lip := 6, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = OUTLINE
	s.set_border_width_all(2)
	s.border_width_bottom = lip
	s.anti_aliasing = false
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = 6
	s.content_margin_bottom = 6 + lip - 2
	return s


## Makes a button look like a wooden plate that presses down.
static func style_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", plate(Color8(196, 104, 44)))
	b.add_theme_stylebox_override("hover", plate(Color8(226, 140, 66)))
	var down := plate(Color8(150, 78, 54), 2)
	down.content_margin_top = 10
	down.expand_margin_top = -4.0
	b.add_theme_stylebox_override("pressed", down)
	b.add_theme_stylebox_override("disabled", plate(Color8(92, 62, 62)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color8(252, 240, 214))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color8(252, 240, 214))
	b.add_theme_color_override("font_disabled_color", Color8(150, 120, 116))


## A material that can flash the node's sprites toward a colour. Set its
## "flash" parameter from 0 to 1.
static func flash_material(color := Color.WHITE) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://flash.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("flash_color", color)
	return m
