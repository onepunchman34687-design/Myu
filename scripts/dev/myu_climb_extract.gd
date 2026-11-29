extends Node
## Slices Myu's ladder-climb poses out of the supplied climb sheet.
##
## The pixel scale is derived from the standing sheet (myu_sheet.webp) with exactly the same
## math as sheet_extract.gd, so the climb frames match the rest of the sprite set one-to-one.
## Each pose is anchored by the *legs* horizontally (the body stays on the ladder centreline
## while the raised arm swings) and by the lowest ink vertically (feet at y=110).

const BASE_SHEET := "res://assets/reference/myu_sheet.webp"
const CLIMB_SHEET := "res://assets/reference/myu_climb_sheet.webp"
const OUT := "res://assets/art/characters/myu/"
const MONTAGE_PATH := "res://qa/_myu_climb_frames.png"
const CANVAS_W := 96
const CANVAS_H := 112
const FEET_Y := 110.0
const TARGET_H := 103.0
const CLIMB_ROW := 1  # 0 = top row (hanging), 1 = bottom row (reaching / stepping)
const LEGS_FROM := 0.58

var _img: Image
var _has_alpha: bool = false


func _ready() -> void:
	if not _load_sheet(BASE_SHEET):
		get_tree().quit(1)
		return
	var base_bands := _split_bands(_row_bands())
	if base_bands.is_empty():
		print("FAIL no bands in base sheet")
		get_tree().quit(1)
		return
	var idle := _column_clusters(base_bands[0])
	if idle.is_empty():
		print("FAIL no idle frames")
		get_tree().quit(1)
		return
	var heights: Array[float] = []
	for c in idle:
		heights.append(float((c as Rect2i).size.y))
	var median_h := _median(heights)
	var base_scale := TARGET_H / median_h
	print("BASE median_idle_h=%.1f scale=%.4f" % [median_h, base_scale])

	if not _load_sheet(CLIMB_SHEET):
		get_tree().quit(1)
		return
	var bands := _row_bands()
	print("CLIMB_BANDS %d" % bands.size())
	if bands.size() < 2:
		for i in range(bands.size()):
			print("BAND_ONLY %d %s" % [i, str(bands[i])])
		get_tree().quit(1)
		return
	var rows: Array[Array] = []
	for b in bands:
		var clusters := _column_clusters(b)
		rows.append(clusters)
		print("BAND y=%d..%d frames=%d" % [b.x, b.y, clusters.size()])
		for c in clusters:
			print("   %s" % str(c))
	if rows.size() < 2 or rows[0].size() != 4 or rows[CLIMB_ROW].size() != 4:
		print("FAIL expected 4 + 4 poses, got %d / %d" % [rows[0].size(), rows[CLIMB_ROW].size()])
		get_tree().quit(1)
		return

	# The climb sheet is drawn larger than the standing one, so normalise by silhouette
	# height: the pose then occupies the same 103 px on screen as the standing frames.
	var hs: Array[float] = []
	for r in rows:
		for c in r:
			hs.append(float((c as Rect2i).size.y))
	var pose_h := _median(hs)
	var scale := base_scale * median_h / pose_h
	print("SCALE median_pose_h=%.1f -> %.4f (pose %.0f px tall)" % [pose_h, scale, pose_h * scale])

	var every: Array[Image] = []
	for r in rows:
		for c in r:
			var rect: Rect2i = c
			every.append(_compose(rect, scale, _legs_center_x(rect)))
	_montage(every, MONTAGE_PATH)

	for i in range(4):
		var rect: Rect2i = rows[CLIMB_ROW][i]
		var canvas := _compose(rect, scale, _legs_center_x(rect))
		var path := "%smyu_climb_%d.png" % [OUT, i + 1]
		canvas.save_png(path)
		print("WROTE %s from %s" % [path, str(rect)])
	print("EXTRACT_DONE")
	get_tree().quit(0)


func _load_sheet(path: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() == 0:
		print("LOAD_FAIL empty ", path)
		return false
	_img = Image.new()
	if _img.load_webp_from_buffer(bytes) != OK:
		print("LOAD_FAIL ", path)
		return false
	_img.convert(Image.FORMAT_RGBA8)
	_has_alpha = _detect_alpha()
	print("SHEET %s size=%s has_alpha=%s" % [path, str(_img.get_size()), str(_has_alpha)])
	return true


func _detect_alpha() -> bool:
	var transparent := 0
	var total := _img.get_width() * _img.get_height()
	for y in range(0, _img.get_height(), 3):
		for x in range(0, _img.get_width(), 3):
			if _img.get_pixel(x, y).a < 0.5:
				transparent += 1
	var sampled := int(ceil(total / 9.0))
	return float(transparent) / float(maxi(sampled, 1)) > 0.02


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


func _median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	values.sort()
	return values[values.size() / 2]


func _legs_center_x(rect: Rect2i) -> float:
	var y0 := rect.position.y + int(rect.size.y * LEGS_FROM)
	var y1 := rect.position.y + rect.size.y - 1
	var mn := 1 << 30
	var mx := -1
	for y in range(y0, y1 + 1):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			if _ink_strong(_img.get_pixel(x, y)):
				mn = mini(mn, x)
				mx = maxi(mx, x)
	if mx < 0:
		return float(rect.position.x) + float(rect.size.x) * 0.5
	return (float(mn) + float(mx)) * 0.5


func _compose(rect: Rect2i, scale: float, anchor_sx: float) -> Image:
	var region := _img.get_region(rect)
	region.convert(Image.FORMAT_RGBA8)
	if not _has_alpha:
		_key_white(region)
	var w := maxi(1, int(round(rect.size.x * scale)))
	var h := maxi(1, int(round(rect.size.y * scale)))
	region.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var ax := (anchor_sx - float(rect.position.x)) * scale
	var px := int(round(float(CANVAS_W) * 0.5 - ax))
	var py := int(round(FEET_Y - float(h)))
	if px < 0 or py < 0 or px + w > CANVAS_W or py + h > CANVAS_H:
		print("   CLIP rect=%s canvas=(%d,%d) %dx%d" % [str(rect), px, py, w, h])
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
				region.set_pixel(x, y, Color(c2.r, c2.g, c2.b, clampf((0.94 - mn2) / 0.12, 0.0, 1.0)))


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
