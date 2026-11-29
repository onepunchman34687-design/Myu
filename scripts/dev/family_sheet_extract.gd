extends Node
## Temporary extractor (kept as the family sprite pipeline): slices Mother, Father,
## Sibling and Grandparent frames from assets/reference/family_sheet.webp into the
## existing 96x112 slots (idle x2, work x2 per character).

const SHEET := "res://assets/reference/family_sheet.webp"
const OUT := "res://qa/_fam/"
const CANVAS_W := 96
const CANVAS_H := 112
const FEET_Y := 110.0

const NAMES := ["mother", "father", "sibling", "grandparent"]
const TARGET_H := [109.0, 110.0, 82.0, 103.0]
const PICKS := [0, 1, 2, 4]
const SUFFIX := ["idle_1", "idle_2", "work_1", "work_2"]

var _img: Image


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var bytes := FileAccess.get_file_as_bytes(SHEET)
	_img = Image.new()
	var err := _img.load_webp_from_buffer(bytes)
	if err != OK:
		print("LOAD_FAIL ", err)
		get_tree().quit(1)
		return
	_img.convert(Image.FORMAT_RGBA8)
	print("SHEET ", _img.get_size())

	var bands := _row_bands()
	print("BANDS ", bands.size())
	if bands.size() != 4:
		print("MISMATCH bands")
		get_tree().quit(0)
		return

	var montage: Array[Image] = []
	for row in range(bands.size()):
		var clusters := _column_clusters(bands[row])
		print("ROW %d frames=%d" % [row, clusters.size()])
		if clusters.size() < 5:
			print("MISMATCH columns row %d" % row)
			get_tree().quit(0)
			return
		var heights: Array[float] = []
		for c in clusters:
			heights.append(float((c as Rect2i).size.y))
		heights.sort()
		var median_h: float = heights[heights.size() / 2]
		var scale := float(TARGET_H[row]) / median_h
		for i in range(PICKS.size()):
			var rect: Rect2i = clusters[PICKS[i]]
			var canvas := _compose(rect, scale)
			var file := "%s%s_%s.png" % [OUT, NAMES[row], SUFFIX[i]]
			canvas.save_png(file)
			montage.append(canvas)
			print("WROTE %s from %s scale=%.3f" % [file, str(rect), scale])

	_montage(montage, OUT + "_contact.png")
	print("FAMILY_DONE")
	get_tree().quit(0)


func _ink(p: Color) -> bool:
	if p.a < 0.4:
		return false
	var v := (p.r + p.g + p.b) / 3.0
	var mx := maxf(p.r, maxf(p.g, p.b))
	var mn := minf(p.r, minf(p.g, p.b))
	var sat := 0.0 if mx <= 0.001 else (mx - mn) / mx
	return v < 0.62 or sat > 0.22


func _row_bands() -> Array[Vector2i]:
	var w := _img.get_width()
	var h := _img.get_height()
	var occupied := PackedByteArray()
	occupied.resize(h)
	for y in range(h):
		var n := 0
		for x in range(0, w, 2):
			if _ink(_img.get_pixel(x, y)):
				n += 1
		occupied[y] = 1 if n > 2 else 0
	var bands: Array[Vector2i] = []
	var start := -1
	var gap := 0
	for y in range(h):
		if occupied[y] == 1:
			if start < 0:
				start = y
			gap = 0
		elif start >= 0:
			gap += 1
			if gap > 4:
				var band := Vector2i(start, y - gap)
				if band.y - band.x > 60:
					bands.append(band)
				start = -1
				gap = 0
	if start >= 0:
		var last := Vector2i(start, h - 1)
		if last.y - last.x > 60:
			bands.append(last)
	return bands


func _column_clusters(band: Vector2i) -> Array[Rect2i]:
	var w := _img.get_width()
	var clusters: Array[Rect2i] = []
	var start := -1
	var gap := 0
	for x in range(w):
		var n := 0
		for y in range(band.x, band.y + 1):
			if _ink(_img.get_pixel(x, y)):
				n += 1
		if n > 0:
			if start < 0:
				start = x
			gap = 0
		elif start >= 0:
			gap += 1
			if gap > 6:
				_add(clusters, start, x - gap, band)
				start = -1
	if start >= 0:
		_add(clusters, start, w - 1, band)
	return clusters


func _add(list: Array[Rect2i], x0: int, x1: int, band: Vector2i) -> void:
	var min_x := x1
	var max_x := x0
	var min_y := band.y
	var max_y := band.x
	for y in range(band.x, band.y + 1):
		for x in range(x0, x1 + 1):
			if _ink(_img.get_pixel(x, y)):
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	var r := Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
	if r.size.x >= 50 and r.size.y >= 70 and r.size.x < int(r.size.y * 1.6):
		list.append(r)


func _compose(rect: Rect2i, scale: float) -> Image:
	var region := _img.get_region(rect)
	region.convert(Image.FORMAT_RGBA8)
	var w := maxi(1, int(round(rect.size.x * scale)))
	var h := maxi(1, int(round(rect.size.y * scale)))
	region.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var px := int(round(CANVAS_W * 0.5 - w * 0.5))
	var py := int(round(FEET_Y - h))
	canvas.blit_rect(region, Rect2i(0, 0, w, h), Vector2i(px, py))
	return canvas


func _montage(frames: Array[Image], path: String) -> void:
	var cols := 4
	var s := 3
	var rows := int(ceil(float(frames.size()) / float(cols)))
	var sheet := Image.create_empty(CANVAS_W * s * cols, CANVAS_H * s * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.24, 0.21, 0.27, 1.0))
	for i in range(frames.size()):
		var copy := frames[i].duplicate()
		copy.resize(CANVAS_W * s, CANVAS_H * s, Image.INTERPOLATE_NEAREST)
		sheet.blend_rect(copy, Rect2i(0, 0, copy.get_width(), copy.get_height()), Vector2i((i % cols) * CANVAS_W * s, int(i / cols) * CANVAS_H * s))
	sheet.save_png(path)
	print("MONTAGE ", path)
