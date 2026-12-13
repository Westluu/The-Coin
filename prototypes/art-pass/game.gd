extends Control
## Keeps the pixels square at any window size. The world is always drawn
## with whole-number pixel sizes: as big as fits a 360-pixel-tall view in the
## window. The interface on top is scaled by the same amount, so its pixels
## match the world's.

## The view is at least this many art pixels tall and wide, when the window allows.
const VIEW_HEIGHT := 360
const MIN_VIEW_WIDTH := 520
## A whole-number pixel size may show up to this much more than VIEW_HEIGHT
## (1.25 = 25% more) ...
const MAX_EXTRA := 1.25
## ... or crop up to this much (1.1 = a tenth less). If neither fits, the
## pixel size goes fractional.
const MAX_CROP := 1.1


func _ready() -> void:
	# Opens maximised, unless ART_SIZE=1280x720 (or any size) asks for a
	# window of a set size, which the scripted screenshot runs do.
	var asked := OS.get_environment("ART_SIZE").split("x")
	if asked.size() == 2:
		get_window().size = Vector2i(int(asked[0]), int(asked[1]))
	else:
		get_window().mode = Window.MODE_MAXIMIZED
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var window := Vector2(get_window().size)
	# Screen pixels per art pixel that would show exactly VIEW_HEIGHT art pixels.
	var fit := window.y / VIEW_HEIGHT
	if window.x / fit < MIN_VIEW_WIDTH:
		fit = window.x / MIN_VIEW_WIDTH
	# A whole number keeps every pixel the same size. Round down (see a bit
	# more) or up (see a bit less), whichever stays close to the planned view.
	# A window just under 720 tall (the editor's Game panel, say) used to round
	# down to 1, which showed twice the yard with everything a speck. When no
	# whole number is close, the size is fractional: a few pixels come out a
	# little wider than others.
	var pixel := floorf(fit)
	if pixel < 1.0 or fit / pixel > MAX_EXTRA:
		pixel = ceilf(fit)
		if pixel / fit > MAX_CROP:
			pixel = fit
	# The world view is shrunk by 2 (see View in main.tscn), so the whole
	# window's content is scaled by half the pixel size.
	get_window().content_scale_factor = pixel / 2.0
