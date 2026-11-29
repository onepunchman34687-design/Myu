extends Node
## Temporary extractor (removed after the pass): slices Myu's frames out of the supplied
## character sheet, removes the white paper, aligns feet to y=110 on a 96x112 canvas and
## writes a contact sheet for review.

const SHEET := "res://assets/reference/myu_sheet.webp"
const OUT := "res://assets/art/characters/myu/"
const CANVAS_W := 96
const CANVAS_H := 112
const FEET_Y := 110.0
const TARGET_H := 103.0

var _img: Image
var _has_alpha: bool = false


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var bytes := FileAccess.get_file_as_bytes(SHEET)
	print("SHEET_BYTES ", bytes.size())
	_img = Image.new()
	var err := _img.load_webp_from_buffer(bytes)
	if err != OK:
		print("LOAD_FAIL ", err)
		get_tree().quit(1)
		return
	_img.convert(Image.FORMAT_RGBA8)
	print("SHEET_SIZE ", _img.get_size())
	var transparent := 0
	var total := _img.get_width() * _img.get_height()
	for y in range(0, _img.get_height(), 3):
		for x in range(0, _img.get_width(), 3):
			if _img.get_pixel(x, y).a < 0.5:
				transparent += 1
	var sampled := int(ceil(total / 9.0))
	var frac := float(transparent) / float(maxi(sampled, 1))
	_has_alpha = frac > 0.02
	print("ALPHA fraction=%.3f has_alpha=%s" % [frac, str(_has_alpha)])

	var bands := _split_bands(_row_bands())
	print("BANDS ", bands.size())
	if bands.size() != 5:
		for i in range(bands.size()):
			print("BAND_ONLY %d %s" % [i, str(bands[i])])
		get_tree().quit(0)
		return

	var rows: Array[Array] = []
	for i in range(bands.size()):
		var clusters := _column_clusters(bands[i])
		rows.append(clusters)
		print("BAND %d y=%d..%d count=%d" % [i, bands[i].x, bands[i].y, clusters.size()])
		for c in clusters:
			print("   FRAME %s" % str(c))

	var counts := PackedInt32Array()
	for r in rows:
		counts.append(r.size())
	print("COUNTS ", counts)
	if counts != PackedInt32Array([4, 8, 6, 8, 6]):
		print("SEGMENTATION_MISMATCH")
		get_tree().quit(0)
		return

	# scale from the idle row (full standing height)
	var idle_h: Array[float] = []
	for c in rows[0]:
		idle_h.append(float((c as Rect2i).size.y))
	idle_h.sort()
	var median_h: float = idle_h[idle_h.size() / 2]
	var scale := TARGET_H / median_h
	print("SCALE %.4f median_idle_h=%.1f" % [scale, median_h])

	var jobs := [
		[rows[0][0], "myu_idle.png"],
		[rows[0][1], "myu_idle_2.png"],
		[rows[0][2], "myu_idle_3.png"],
		[rows[0][3], "myu_idle_4.png"],
		[rows[1][0], "myu_walk_1.png"],
		[rows[1][1], "myu_walk_2.png"],
		[rows[1][3], "myu_walk_3.png"],
		[rows[1][4], "myu_walk_4.png"],
		[rows[1][6], "myu_walk_5.png"],
		[rows[1][7], "myu_walk_6.png"],
		[rows[3][1], "myu_jump.png"],
		[rows[3][2], "myu_jump_2.png"],
		[rows[3][4], "myu_fall.png"],
		[rows[3][5], "myu_fall_2.png"],
		[rows[3][6], "myu_land_1.png"],
		[rows[3][7], "myu_land_2.png"]
		# climb frames come from their own sheet: scripts/dev/myu_climb_extract.gd
	]

	var canvases: Array[Image] = []
	for job in jobs:
		var rect: Rect2i = job[0]
		var canvas := _compose(rect, scale)
		canvas.save_png(OUT + str(job[1]))
		canvases.append(canvas)
		print("WROTE %s%s from %s" % [OUT, job[1], str(rect)])

	_montage(canvases, "res://qa/_myu_frames_contact.png")
	print("EXTRACT_DONE")
	get_tree().quit(0)


func _ink(p: Color) -> bool:
	if p.a < 0.4:
		return false
	var v := (p.r + p.g + p.b) / 3.0
	var mx := maxf(p.r, maxf(p.g, p.b))
	var mn := minf(p.r, minf(p.g, p.b))
	var sat := 0.0 if mx <= 0.001 else (mx - mn) / mx
	return v < 0.80 or sat > 0.14


func _ink_strong(p: Color) -> bool:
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
			if _ink_strong(_img.get_pixel(x, y)):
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
			if gap > 3:
				var band := Vector2i(start, y - gap)
				if band.y - band.x > 45:
					bands.append(band)
				start = -1
				gap = 0
	if start >= 0:
		var last := Vector2i(start, h - 1)
		if last.y - last.x > 45:
			bands.append(last)
	return bands


func _split_bands(bands: Array[Vector2i]) -> Array[Vector2i]:
	var heights: Array[float] = []
	for b in bands:
		heights.append(float(b.y - b.x))
	heights.sort()
	var median: float = heights[heights.size() / 2]
	var out: Array[Vector2i] = []
	for b in bands:
		var height := float(b.y - b.x)
		if height < median * 1.45:
			out.append(b)
			continue
		var lo := b.x + int(height * 0.30)
		var hi := b.x + int(height * 0.70)
		var best_y := lo
		var best_n := 1 << 30
		for y in range(lo, hi + 1):
			var n := 0
			for x in range(0, _img.get_width(), 2):
				if _ink_strong(_img.get_pixel(x, y)):
					n += 1
			if n < best_n:
				best_n = n
				best_y = y
		out.append(Vector2i(b.x, best_y - 1))
		out.append(Vector2i(best_y + 1, b.y))
		print("SPLIT band %s at y=%d (ink=%d)" % [str(b), best_y, best_n])
	return out


func _column_clusters(band: Vector2i) -> Array[Rect2i]:
	var w := _img.get_width()
	var clusters: Array[Rect2i] = []
	var start := -1
	var gap := 0
	for x in range(w):
		var n := 0
		for y in range(band.x, band.y + 1):
			if _ink_strong(_img.get_pixel(x, y)):
				n += 1
		if n > 0:
			if start < 0:
				start = x
			gap = 0
		elif start >= 0:
			gap += 1
			if gap > 5:
				_add_cluster(clusters, start, x - gap, band)
				start = -1
	if start >= 0:
		_add_cluster(clusters, start, w - 1, band)
	return clusters


func _add_cluster(list: Array[Rect2i], x0: int, x1: int, band: Vector2i) -> void:
	var min_x := x1
	var max_x := x0
	var min_y := band.y
	var max_y := band.x
	for y in range(band.x, band.y + 1):
		for x in range(x0, x1 + 1):
			if _ink_strong(_img.get_pixel(x, y)):
				min_x = mini(min_x, x)
				max_x = maxi(max_x, x)
				min_y = mini(min_y, y)
				max_y = maxi(max_y, y)
	var r := Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)
	if r.size.x >= 45 and r.size.y >= 60 and r.size.x < int(r.size.y * 1.6):
		list.append(r)


func _compose(rect: Rect2i, scale: float) -> Image:
	var region := _img.get_region(rect)
	region.convert(Image.FORMAT_RGBA8)
	if not _has_alpha:
		_key_white(region)
	var w := maxi(1, int(round(rect.size.x * scale)))
	var h := maxi(1, int(round(rect.size.y * scale)))
	region.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var px := int(round(CANVAS_W * 0.5 - w * 0.5))
	var py := int(round(FEET_Y - h))
	canvas.blit_rect(region, Rect2i(0, 0, w, h), Vector2i(px, py))
	return canvas


func _key_white(region: Image) -> void:
	var w := region.get_width()
	var h := region.get_height()
	var visited := PackedByteArray()
	visited.resize(w * h)
	var stack: Array[Vector2i] = []
	for x in range(w):
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, h - 1))
	for y in range(h):
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(w - 1, y))
	while not stack.is_empty():
		var p: Vector2i = stack.pop_back()
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var idx := p.y * w + p.x
		if visited[idx] == 1:
			continue
		visited[idx] = 1
		var c := region.get_pixel(p.x, p.y)
		var mn := minf(c.r, minf(c.g, c.b))
		if mn <= 0.90:
			continue
		region.set_pixel(p.x, p.y, Color(c.r, c.g, c.b, 0.0))
		stack.append(Vector2i(p.x + 1, p.y))
		stack.append(Vector2i(p.x - 1, p.y))
		stack.append(Vector2i(p.x, p.y + 1))
		stack.append(Vector2i(p.x, p.y - 1))
	# soften the paper edge so no hard white fringe survives downscaling
	for y in range(h):
		for x in range(w):
			var c2 := region.get_pixel(x, y)
			if c2.a <= 0.0:
				continue
			var touches := false
			var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
			for d in dirs:
				var q: Vector2i = Vector2i(x, y) + (d as Vector2i)
				if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
					if region.get_pixel(q.x, q.y).a <= 0.0:
						touches = true
						break
			if touches:
				var mn2 := minf(c2.r, minf(c2.g, c2.b))
				var a2 := clampf((0.94 - mn2) / 0.12, 0.0, 1.0)
				region.set_pixel(x, y, Color(c2.r, c2.g, c2.b, a2))


func _montage(frames: Array[Image], path: String) -> void:
	var cols := 4
	var s := 3
	var rows := int(ceil(float(frames.size()) / float(cols)))
	var sheet := Image.create_empty(CANVAS_W * s * cols, CANVAS_H * s * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.24, 0.21, 0.27, 1.0))
	for i in range(frames.size()):
		var copy := frames[i].duplicate()
		copy.resize(CANVAS_W * s, CANVAS_H * s, Image.INTERPOLATE_NEAREST)
		var cx := (i % cols) * CANVAS_W * s
		var cy := int(i / cols) * CANVAS_H * s
		sheet.blend_rect(copy, Rect2i(0, 0, copy.get_width(), copy.get_height()), Vector2i(cx, cy))
	sheet.save_png(path)
	print("MONTAGE ", path, " ", sheet.get_size())
