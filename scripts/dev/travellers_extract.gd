extends SceneTree
## Sprite pipeline for the two travellers: slices Aki (left) and Mira (right) out of
## assets/reference/travellers_sheet.webp onto the 96x112 NPC canvas (feet at y=110).

const SHEET := "res://assets/reference/travellers_sheet.webp"
const OUT := "res://assets/art/characters/travellers/"
const CANVAS := Vector2i(96, 112)
const FEET_Y := 110.0

const NAMES: Array[String] = ["aki", "mira"]
const HINTS: Array[Rect2i] = [Rect2i(320, 100, 460, 720), Rect2i(790, 100, 430, 720)]
const TARGET_H: Array[float] = [109.0, 110.0]


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var bytes := FileAccess.get_file_as_bytes(SHEET)
	var sheet := Image.new()
	if sheet.load_webp_from_buffer(bytes) != OK:
		print("TRAVELLER_FAIL load")
		quit(1)
		return
	sheet.convert(Image.FORMAT_RGBA8)

	for i in NAMES.size():
		var rect := _alpha_bounds(sheet, HINTS[i])
		if rect.size.x <= 0:
			print("TRAVELLER_FAIL bounds ", NAMES[i])
			quit(1)
			return
		var canvas := _compose(sheet, rect, TARGET_H[i])
		var path := "%s%s_idle.png" % [OUT, NAMES[i]]
		canvas.save_png(ProjectSettings.globalize_path(path))
		print("TRAVELLER ", NAMES[i], " ", rect, " -> ", path)
	quit(0)


func _solid(p: Color) -> bool:
	return p.a > 0.35


func _alpha_bounds(img: Image, hint: Rect2i) -> Rect2i:
	var min_x := hint.position.x + hint.size.x
	var max_x := hint.position.x
	var min_y := hint.position.y + hint.size.y
	var max_y := hint.position.y
	for y in range(hint.position.y, hint.position.y + hint.size.y):
		for x in range(hint.position.x, hint.position.x + hint.size.x):
			if _solid(img.get_pixel(x, y)):
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	if max_x < min_x:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _compose(sheet: Image, rect: Rect2i, target_h: float) -> Image:
	var region := sheet.get_region(rect)
	var scale := target_h / float(rect.size.y)
	var w := maxi(1, int(round(rect.size.x * scale)))
	var h := maxi(1, int(round(rect.size.y * scale)))
	region.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create_empty(CANVAS.x, CANVAS.y, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var px := int(round(CANVAS.x * 0.5 - w * 0.5))
	var py := int(round(FEET_Y - h))
	canvas.blit_rect(region, Rect2i(0, 0, w, h), Vector2i(px, py))
	return canvas
