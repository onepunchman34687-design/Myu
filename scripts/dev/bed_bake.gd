extends Node
## Temporary baker: paints Myu's bed as a 2x sprite (185x100 world at 0.5 scale).

const OUT := "res://assets/art/environment/props/bed_nest.png"
const CW := 370
const CH := 200

var _vp: SubViewport


class Bed extends Node2D:
	func _ellipse(c: Vector2, rx: float, ry: float, n := 28) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(n):
			var a := TAU * float(i) / float(n)
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		return pts

	func _soft(c: Vector2, rx: float, ry: float, col: Color, layers := 3) -> void:
		for i in range(layers):
			var t := float(i) / float(maxi(layers - 1, 1))
			var shrink := 1.0 - t * 0.32
			draw_colored_polygon(_ellipse(c, rx * shrink, ry * shrink), Color(col.r, col.g, col.b, col.a * (1.0 - t * 0.6)))

	func _grad(points: PackedVector2Array, top: Color, bottom: Color) -> void:
		var lo := 1.0e9
		var hi := -1.0e9
		for p in points:
			lo = minf(lo, p.y)
			hi = maxf(hi, p.y)
		var cols := PackedColorArray()
		for p in points:
			var t := 0.0 if hi <= lo else (p.y - lo) / (hi - lo)
			cols.append(top.lerp(bottom, t))
		draw_polygon(points, cols)

	func _blade(base: Vector2, height: float, lean: float, col: Color) -> void:
		var tip := base + Vector2(lean, -height)
		var perp := Vector2(-(tip - base).normalized().y, (tip - base).normalized().x) * (height * 0.16)
		draw_polygon(PackedVector2Array([base - perp, tip, base + perp]), PackedColorArray([col, col.lightened(0.15), col]))

	func _draw() -> void:
		# contact
		_soft(Vector2(186, 189), 168, 13, Color(0.04, 0.03, 0.025, 0.6))
		_soft(Vector2(186, 186), 128, 9, Color(0.03, 0.025, 0.02, 0.45))

		# dark bark bowl
		var bowl := PackedVector2Array([
			Vector2(12, 186), Vector2(20, 142), Vector2(38, 106), Vector2(70, 80),
			Vector2(120, 62), Vector2(186, 56), Vector2(250, 60), Vector2(306, 78),
			Vector2(342, 112), Vector2(356, 150), Vector2(358, 186)
		])
		_grad(bowl, Color(0.3, 0.17, 0.12), Color(0.1, 0.055, 0.05))
		# warm lantern rim on the upper-left bark
		draw_polyline(PackedVector2Array([
			Vector2(20, 142), Vector2(38, 106), Vector2(70, 80), Vector2(120, 62), Vector2(168, 57)
		]), Color(0.8, 0.52, 0.3, 0.8), 8.0, true)
		draw_polyline(PackedVector2Array([
			Vector2(26, 148), Vector2(45, 112), Vector2(76, 88)
		]), Color(0.95, 0.72, 0.46, 0.5), 3.0, true)
		# base shade
		_grad(PackedVector2Array([
			Vector2(14, 186), Vector2(64, 170), Vector2(186, 164), Vector2(308, 170), Vector2(356, 186)
		]), Color(0.08, 0.045, 0.04, 0.0), Color(0.05, 0.03, 0.03, 0.8))

		# moss bed
		var moss := [
			[Vector2(46, 112), 30.0, 19.0],
			[Vector2(84, 92), 34.0, 21.0],
			[Vector2(126, 78), 36.0, 21.0],
			[Vector2(174, 72), 38.0, 21.0],
			[Vector2(224, 72), 38.0, 21.0],
			[Vector2(272, 80), 36.0, 20.0],
			[Vector2(312, 96), 28.0, 17.0],
			[Vector2(334, 116), 22.0, 14.0]
		]
		for m in moss:
			var c: Vector2 = m[0]
			var rx := float(m[1])
			var ry := float(m[2])
			_soft(c + Vector2(0, 7), rx, ry, Color(0.16, 0.16, 0.08, 0.9), 2)
			_soft(c, rx * 0.95, ry * 0.9, Color(0.36, 0.37, 0.18, 1.0), 2)
			_soft(c + Vector2(-3, -6), rx * 0.62, ry * 0.42, Color(0.56, 0.58, 0.28, 0.85), 2)
			_soft(c + Vector2(-6, -9), rx * 0.3, ry * 0.2, Color(0.72, 0.72, 0.4, 0.5), 2)

		# rust leaf blanket
		var blanket := PackedVector2Array([
			Vector2(146, 84), Vector2(196, 66), Vector2(252, 66), Vector2(304, 84),
			Vector2(338, 110), Vector2(330, 134), Vector2(280, 138), Vector2(224, 128),
			Vector2(176, 110), Vector2(150, 98)
		])
		_grad(blanket, Color(0.58, 0.26, 0.23), Color(0.32, 0.13, 0.12))
		draw_polyline(PackedVector2Array([Vector2(160, 88), Vector2(200, 74), Vector2(252, 72), Vector2(304, 88), Vector2(330, 108)]), Color(0.82, 0.48, 0.34, 0.55), 3.0, true)
		draw_polyline(PackedVector2Array([Vector2(196, 96), Vector2(214, 120), Vector2(244, 134)]), Color(0.72, 0.4, 0.3, 0.45), 2.5, true)
		draw_polyline(PackedVector2Array([Vector2(248, 84), Vector2(268, 108), Vector2(296, 130)]), Color(0.72, 0.4, 0.3, 0.45), 2.5, true)
		draw_polyline(PackedVector2Array([Vector2(176, 106), Vector2(230, 126), Vector2(286, 134), Vector2(324, 130)]), Color(0.22, 0.1, 0.09, 0.5), 3.0, true)

		# cream leaf pillow
		var pillow := PackedVector2Array([
			Vector2(38, 124), Vector2(50, 100), Vector2(74, 84), Vector2(104, 80),
			Vector2(126, 92), Vector2(132, 116), Vector2(116, 132), Vector2(84, 136), Vector2(54, 134)
		])
		_grad(pillow, Color(0.93, 0.88, 0.75), Color(0.62, 0.55, 0.43))
		_soft(Vector2(78, 96), 22, 10, Color(0.99, 0.96, 0.85, 0.7), 2)
		draw_polyline(PackedVector2Array([Vector2(58, 130), Vector2(82, 112), Vector2(112, 116)]), Color(0.45, 0.39, 0.3, 0.5), 2.5, true)
		_soft(Vector2(108, 96), 12, 7, Color(0.5, 0.56, 0.3, 0.55), 2)

		# grass and straw details
		for i in range(7):
			var bx := 46.0 + float(i) * 44.0
			_blade(Vector2(bx, 96.0 - sin(float(i) * 1.3) * 12.0), 20.0 + float(i % 3) * 7.0, sin(float(i) * 2.1) * 7.0, Color(0.38, 0.45, 0.22))
		for i in range(30):
			var fx := 26.0 + float(i) * 10.6
			var fy := 172.0 - sin(float(i) * 0.8) * 16.0
			var ang := -0.6 + sin(float(i) * 2.7) * 0.7
			var ln := 7.0 + absf(sin(float(i) * 1.9)) * 9.0
			var col := Color(0.52, 0.33, 0.18) if i % 3 != 0 else Color(0.4, 0.42, 0.24)
			draw_line(Vector2(fx, fy), Vector2(fx + cos(ang) * ln, fy + sin(ang) * ln), col, 2.2, true)

		draw_polyline(PackedVector2Array([Vector2(30, 190), Vector2(120, 186), Vector2(250, 186), Vector2(344, 190)]), Color(0.88, 0.6, 0.33, 0.28), 3.0, true)


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/art/environment/props"))
	_vp = SubViewport.new()
	_vp.size = Vector2i(CW, CH)
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_vp.add_child(Bed.new())
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.save_png(OUT)
	print("BED_BAKED ", OUT, " ", img.get_size())
	get_tree().quit(0)
