extends Node
## Temporary sprite baker (removed after the pass).
## Draws the new character frames at 96x112 with feet at y=110 and overwrites the
## existing sprite PNGs, so SpriteFrames/offsets/animation names stay untouched.

## NOTE: character art now comes from the supplied sheets:
##   Myu        -> assets/reference/myu_sheet.webp     via scripts/dev/sheet_extract.gd
##   Family     -> assets/reference/family_sheet.webp  via scripts/dev/family_sheet_extract.gd
## Every job below would overwrite those with the older procedural art, so only run this
## baker when you deliberately want that.
const MYU_DIR := "res://assets/art/characters/myu/"
const FAM_DIR := "res://assets/art/characters/family/"

var _vp: SubViewport
var _painter: Painter


class Painter extends Node2D:
	var look: Dictionary = {}
	var pose: Dictionary = {}

	func set_frame(new_look: Dictionary, new_pose: Dictionary) -> void:
		look = new_look
		pose = new_pose
		queue_redraw()

	func _ellipse(c: Vector2, rx: float, ry: float, n := 28) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(n):
			var a := TAU * float(i) / float(n)
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		return pts

	func _fill(pts: PackedVector2Array, col: Color, outline: Color, w := 1.7) -> void:
		if pts.size() < 3:
			return
		draw_colored_polygon(pts, col)
		if w > 0.0:
			var closed := PackedVector2Array(pts)
			closed.append(pts[0])
			draw_polyline(closed, outline, w, true)

	func _ellipse_fill(c: Vector2, rx: float, ry: float, col: Color, outline: Color, w := 1.7) -> void:
		_fill(_ellipse(c, rx, ry), col, outline, w)

	func _leaf(base: Vector2, tip: Vector2, half_w: float, n := 10) -> PackedVector2Array:
		var d := tip - base
		if d.length() < 0.5:
			return PackedVector2Array()
		var dir := d.normalized()
		var perp := Vector2(-dir.y, dir.x)
		var seg := d.length()
		var pts := PackedVector2Array()
		for i in range(n + 1):
			var t := float(i) / float(n)
			pts.append(base + dir * (seg * t) + perp * (half_w * sin(PI * t)))
		for i in range(n, -1, -1):
			var t := float(i) / float(n)
			pts.append(base + dir * (seg * t) - perp * (half_w * sin(PI * t)))
		return pts

	func _draw() -> void:
		var h: float = look.get("height", 103.0)
		var hood: Color = look.get("hood", Color(0.38, 0.24, 0.28))
		var hood_dark: Color = look.get("hood_dark", Color(0.18, 0.1, 0.13))
		var skin: Color = look.get("skin", Color(0.95, 0.91, 0.82))
		var cloak: Color = look.get("cloak", Color(0.88, 0.62, 0.28))
		var cloak_dark: Color = look.get("cloak_dark", Color(0.66, 0.42, 0.2))
		var cloak_light: Color = look.get("cloak_light", Color(0.97, 0.78, 0.42))
		var accent: Color = look.get("accent", Color(0.3, 0.62, 0.55))
		var feet_col: Color = look.get("feet", Color(0.3, 0.19, 0.19))
		var inner_ear: Color = look.get("inner_ear", Color(0.85, 0.66, 0.58))
		var eye_col: Color = look.get("eye", Color(0.13, 0.1, 0.13))
		var extra: String = look.get("extra", "none")

		var head_r := h * 0.19
		var body_w := h * 0.40
		var body_h := h * 0.44
		var ear_len := h * 0.285
		var ear_w := h * 0.068
		var foot_rx := h * 0.058
		var foot_ry := h * 0.044

		var foot_y := 110.0
		var hem_y := 107.0
		var shoulder_y := hem_y - body_h
		var bob: float = pose.get("bob", 0.0)
		var lean: float = pose.get("lean", 0.0)
		var stride: float = pose.get("stride", 0.0)
		var lift_l: float = pose.get("lift_l", 0.0)
		var lift_r: float = pose.get("lift_r", 0.0)
		var ear_tilt: float = pose.get("ear_tilt", 0.0)
		var arm_l: Vector2 = pose.get("arm_l", Vector2.ZERO)
		var arm_r: Vector2 = pose.get("arm_r", Vector2.ZERO)

		var cx := 48.0 + lean
		var head_cy := shoulder_y - head_r * 0.72 + bob
		var shoulder := shoulder_y + bob
		var hem := hem_y + bob
		var ear_base_y := head_cy - head_r * 0.75

		# ── antlers (behind ears) ─────────────────────────────────────────────
		if extra == "antlers":
			var bark := Color(0.44, 0.3, 0.22)
			for side in [-1.0, 1.0]:
				var b := Vector2(cx + side * head_r * 0.55, ear_base_y - 2.0)
				var mid := b + Vector2(side * 5.0, -11.0)
				var tip := mid + Vector2(side * 4.0, -12.0)
				draw_polyline(PackedVector2Array([b, mid]), bark, 3.2, true)
				draw_polyline(PackedVector2Array([mid, tip]), bark, 2.6, true)
				draw_polyline(PackedVector2Array([mid, mid + Vector2(side * 8.0, -4.0)]), bark, 2.2, true)

		# ── ears (behind the hood) ────────────────────────────────────────────
		for side in [-1.0, 1.0]:
			var angle: float = deg_to_rad(12.0 + ear_tilt) * side
			var base := Vector2(cx + side * head_r * 0.34, ear_base_y)
			var tip := base + Vector2(sin(angle) * ear_len, -cos(angle) * ear_len)
			var outline := hood_dark
			_fill(_leaf(base, tip, ear_w), hood, outline, 1.6)
			var dir := (tip - base).normalized()
			var inner_base := base + dir * (ear_len * 0.16)
			var inner_tip := tip - dir * (ear_len * 0.24)
			_fill(_leaf(inner_base, inner_tip, ear_w * 0.46), inner_ear, inner_ear, 0.0)

		# ── feet ──────────────────────────────────────────────────────────────
		_ellipse_fill(Vector2(cx - 5.0 - stride, foot_y - foot_ry - lift_l), foot_rx, foot_ry, feet_col, hood_dark, 1.5)
		_ellipse_fill(Vector2(cx + 5.0 + stride, foot_y - foot_ry - lift_r), foot_rx, foot_ry, feet_col, hood_dark, 1.5)

		# ── cloak ─────────────────────────────────────────────────────────────
		var left_s := cx - body_w * 0.34
		var right_s := cx + body_w * 0.34
		var left_h := cx - body_w * 0.5
		var right_h := cx + body_w * 0.5
		var hem_mid := hem - 3.0
		var cloak_pts := PackedVector2Array([
			Vector2(left_s, shoulder),
			Vector2(left_h, hem_mid),
			Vector2(cx - body_w * 0.34, hem_mid + 5.0),
			Vector2(cx - body_w * 0.22, hem_mid - 4.0),
			Vector2(cx - body_w * 0.10, hem_mid + 5.0),
			Vector2(cx, hem_mid - 4.0),
			Vector2(cx + body_w * 0.12, hem_mid + 5.0),
			Vector2(cx + body_w * 0.24, hem_mid - 4.0),
			Vector2(cx + body_w * 0.36, hem_mid + 5.0),
			Vector2(right_h, hem_mid),
			Vector2(right_s, shoulder)
		])
		_fill(cloak_pts, cloak, hood_dark, 1.9)

		# cloak shading
		_fill(PackedVector2Array([
			Vector2(left_s + 1.5, shoulder + 7.0),
			Vector2(left_h + 2.5, hem_mid - 4.0),
			Vector2(left_h + 7.5, hem_mid - 5.0),
			Vector2(cx - body_w * 0.30, shoulder + 11.0)
		]), cloak_light, cloak_light, 0.0)
		_fill(PackedVector2Array([
			Vector2(right_s - 1.5, shoulder + 8.0),
			Vector2(right_h - 2.5, hem_mid - 4.0),
			Vector2(right_h - 7.5, hem_mid - 5.0),
			Vector2(cx + body_w * 0.30, shoulder + 12.0)
		]), cloak_dark, cloak_dark, 0.0)

		# ── collar / scarf ────────────────────────────────────────────────────
		_ellipse_fill(Vector2(cx, shoulder + h * 0.055), body_w * 0.40, h * 0.05, accent, hood_dark, 1.6)
		_fill(_leaf(Vector2(cx - body_w * 0.24, shoulder + h * 0.05), Vector2(cx - body_w * 0.30, shoulder + h * 0.125), h * 0.024), accent, hood_dark, 1.3)

		# ── paws ──────────────────────────────────────────────────────────────
		var paw_l := Vector2(cx - body_w * 0.44, shoulder + body_h * 0.46) + arm_l
		var paw_r := Vector2(cx + body_w * 0.44, shoulder + body_h * 0.46) + arm_r
		_ellipse_fill(paw_l, h * 0.032, h * 0.042, cloak, hood_dark, 1.3)
		_ellipse_fill(paw_r, h * 0.032, h * 0.042, cloak, hood_dark, 1.3)
		draw_circle(paw_l + Vector2(0, h * 0.022), h * 0.019, skin)
		draw_circle(paw_r + Vector2(0, h * 0.022), h * 0.019, skin)

		# ── hood + face ───────────────────────────────────────────────────────
		_ellipse_fill(Vector2(cx, head_cy - 0.5), head_r + 3.4, head_r + 2.9, hood, hood_dark, 2.0)
		_ellipse_fill(Vector2(cx, head_cy + 2.5), head_r * 0.95, head_r * 0.93, skin, hood_dark, 1.1)
		# mouth
		var mouth_y := head_cy + head_r * 0.5
		draw_polyline(PackedVector2Array([
			Vector2(cx - head_r * 0.16, mouth_y),
			Vector2(cx, mouth_y + head_r * 0.1),
			Vector2(cx + head_r * 0.16, mouth_y)
		]), eye_col, 1.3, true)

		# ── eyes + cheeks ─────────────────────────────────────────────────────
		var eye_y := head_cy + head_r * 0.06
		for side in [-1.0, 1.0]:
			var eye := Vector2(cx + side * head_r * 0.34, eye_y)
			_ellipse_fill(eye, head_r * 0.19, head_r * 0.25, eye_col, eye_col, 0.0)
			draw_circle(eye + Vector2(-head_r * 0.02, -head_r * 0.08), head_r * 0.07, Color(1, 1, 1, 0.9))
			draw_circle(Vector2(cx + side * head_r * 0.66, head_cy + head_r * 0.44), head_r * 0.15, Color(0.92, 0.56, 0.55, 0.45))

		# ── extras ────────────────────────────────────────────────────────────
		if extra == "flower":
			var fc := Vector2(cx - body_w * 0.16, shoulder + body_h * 0.34)
			for i in range(5):
				var a := TAU * float(i) / 5.0
				draw_circle(fc + Vector2(cos(a), sin(a)) * (h * 0.028), h * 0.022, accent)
			draw_circle(fc, h * 0.016, Color(0.98, 0.9, 0.7))
		elif extra == "staff":
			var top := Vector2(cx + body_w * 0.44, head_cy - h * 0.04)
			var bottom := Vector2(cx + body_w * 0.5, 111.0)
			draw_line(top, bottom, Color(0.34, 0.24, 0.18), 3.2, true)
			draw_circle(top, h * 0.032, accent)
			draw_circle(top, h * 0.032, Color(0.34, 0.24, 0.18), false, 1.4)


func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(96, 112)
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_painter = Painter.new()
	_vp.add_child(_painter)

	var myu := {
		"height": 103.0,
		"hood": Color(0.38, 0.24, 0.28),
		"hood_dark": Color(0.17, 0.1, 0.13),
		"skin": Color(0.96, 0.92, 0.83),
		"cloak": Color(0.88, 0.62, 0.28),
		"cloak_dark": Color(0.66, 0.42, 0.2),
		"cloak_light": Color(0.98, 0.8, 0.44),
		"accent": Color(0.3, 0.62, 0.55),
		"feet": Color(0.3, 0.19, 0.19),
		"inner_ear": Color(0.86, 0.66, 0.58),
		"extra": "none"
	}
	var mother := {
		"height": 109.0,
		"hood": Color(0.42, 0.24, 0.34),
		"hood_dark": Color(0.2, 0.11, 0.16),
		"skin": Color(0.96, 0.92, 0.83),
		"cloak": Color(0.56, 0.31, 0.43),
		"cloak_dark": Color(0.4, 0.21, 0.31),
		"cloak_light": Color(0.7, 0.44, 0.55),
		"accent": Color(0.92, 0.6, 0.68),
		"feet": Color(0.32, 0.2, 0.22),
		"inner_ear": Color(0.86, 0.64, 0.62),
		"extra": "flower"
	}
	var father := {
		"height": 110.0,
		"hood": Color(0.3, 0.2, 0.26),
		"hood_dark": Color(0.16, 0.1, 0.13),
		"skin": Color(0.94, 0.9, 0.8),
		"cloak": Color(0.36, 0.23, 0.3),
		"cloak_dark": Color(0.24, 0.15, 0.21),
		"cloak_light": Color(0.5, 0.33, 0.4),
		"accent": Color(0.92, 0.64, 0.3),
		"feet": Color(0.28, 0.18, 0.2),
		"inner_ear": Color(0.8, 0.6, 0.55),
		"extra": "antlers"
	}
	var sibling := {
		"height": 82.0,
		"hood": Color(0.4, 0.25, 0.27),
		"hood_dark": Color(0.18, 0.11, 0.13),
		"skin": Color(0.97, 0.93, 0.85),
		"cloak": Color(0.93, 0.58, 0.3),
		"cloak_dark": Color(0.74, 0.4, 0.22),
		"cloak_light": Color(1, 0.76, 0.42),
		"accent": Color(0.45, 0.68, 0.4),
		"feet": Color(0.33, 0.2, 0.2),
		"inner_ear": Color(0.88, 0.68, 0.6),
		"extra": "none"
	}
	var grandparent := {
		"height": 103.0,
		"hood": Color(0.38, 0.34, 0.28),
		"hood_dark": Color(0.19, 0.16, 0.13),
		"skin": Color(0.94, 0.9, 0.81),
		"cloak": Color(0.47, 0.42, 0.32),
		"cloak_dark": Color(0.33, 0.29, 0.22),
		"cloak_light": Color(0.62, 0.56, 0.42),
		"accent": Color(0.88, 0.84, 0.72),
		"feet": Color(0.3, 0.24, 0.2),
		"inner_ear": Color(0.82, 0.72, 0.62),
		"extra": "staff"
	}

	var poses := {
		"idle_a": {"bob": 0.0},
		"idle_b": {"bob": -1.2, "ear_tilt": -2.0},
		"idle_c": {"bob": -2.2, "ear_tilt": 2.0},
		"idle_d": {"bob": -0.8, "ear_tilt": 1.0},
		"walk_1": {"bob": -1.0, "stride": 4.0, "lift_l": 2.0, "arm_l": Vector2(2, -2), "arm_r": Vector2(-2, 0), "ear_tilt": 3.0},
		"walk_2": {"bob": 0.0, "stride": 2.0, "lift_r": 1.0, "ear_tilt": 1.0},
		"walk_3": {"bob": -1.0, "stride": -3.0, "lift_r": 2.0, "arm_l": Vector2(-2, 0), "arm_r": Vector2(2, -2), "ear_tilt": -2.0},
		"walk_4": {"bob": -1.0, "stride": -4.0, "lift_l": 1.0, "lift_r": 3.0, "arm_l": Vector2(-2, 0), "arm_r": Vector2(2, -2), "ear_tilt": -3.0},
		"walk_5": {"bob": 0.0, "stride": -2.0, "lift_l": 1.0, "ear_tilt": -1.0},
		"walk_6": {"bob": -1.0, "stride": 3.0, "lift_r": 1.0, "arm_l": Vector2(2, -2), "arm_r": Vector2(-2, 0), "ear_tilt": 2.0},
		"jump_1": {"bob": -3.0, "stride": -2.0, "lift_l": 3.0, "lift_r": 3.0, "ear_tilt": -8.0, "arm_l": Vector2(-3, -4), "arm_r": Vector2(3, -4)},
		"jump_2": {"bob": -4.0, "stride": -1.0, "lift_l": 4.0, "lift_r": 4.0, "ear_tilt": -11.0, "arm_l": Vector2(-4, -4), "arm_r": Vector2(4, -4)},
		"fall_1": {"bob": 0.0, "stride": 4.0, "ear_tilt": -12.0, "arm_l": Vector2(-4, -2), "arm_r": Vector2(4, -2)},
		"fall_2": {"bob": -1.0, "stride": 5.0, "ear_tilt": -14.0, "arm_l": Vector2(-5, -3), "arm_r": Vector2(5, -3)},
		"land_1": {"bob": 3.0, "stride": 6.0, "ear_tilt": 16.0, "arm_l": Vector2(-2, 3), "arm_r": Vector2(2, 3)},
		"land_2": {"bob": 1.5, "stride": 3.0, "ear_tilt": 10.0, "arm_l": Vector2(-1, 1), "arm_r": Vector2(1, 1)},
		"work_1": {"bob": -1.0, "lean": 1.5, "arm_l": Vector2(4, -7), "arm_r": Vector2(-3, -5), "ear_tilt": 2.0},
		"work_2": {"bob": 0.0, "arm_l": Vector2(2, -3), "arm_r": Vector2(0, -8), "ear_tilt": -1.0}
	}

	var jobs := [
		[myu, "idle_a", MYU_DIR + "myu_idle.png"],
		[myu, "idle_b", MYU_DIR + "myu_idle_2.png"],
		[myu, "idle_c", MYU_DIR + "myu_idle_3.png"],
		[myu, "idle_d", MYU_DIR + "myu_idle_4.png"],
		[myu, "walk_1", MYU_DIR + "myu_walk_1.png"],
		[myu, "walk_2", MYU_DIR + "myu_walk_2.png"],
		[myu, "walk_3", MYU_DIR + "myu_walk_3.png"],
		[myu, "walk_4", MYU_DIR + "myu_walk_4.png"],
		[myu, "walk_5", MYU_DIR + "myu_walk_5.png"],
		[myu, "walk_6", MYU_DIR + "myu_walk_6.png"],
		[myu, "jump_1", MYU_DIR + "myu_jump.png"],
		[myu, "jump_2", MYU_DIR + "myu_jump_2.png"],
		[myu, "fall_1", MYU_DIR + "myu_fall.png"],
		[myu, "fall_2", MYU_DIR + "myu_fall_2.png"],
		[myu, "land_1", MYU_DIR + "myu_land_1.png"],
		[myu, "land_2", MYU_DIR + "myu_land_2.png"],
		[mother, "idle_a", FAM_DIR + "mother_idle_1.png"],
		[mother, "idle_c", FAM_DIR + "mother_idle_2.png"],
		[mother, "work_1", FAM_DIR + "mother_work_1.png"],
		[mother, "work_2", FAM_DIR + "mother_work_2.png"],
		[father, "idle_a", FAM_DIR + "father_idle_1.png"],
		[father, "idle_c", FAM_DIR + "father_idle_2.png"],
		[father, "work_1", FAM_DIR + "father_work_1.png"],
		[father, "work_2", FAM_DIR + "father_work_2.png"],
		[sibling, "idle_a", FAM_DIR + "sibling_idle_1.png"],
		[sibling, "idle_c", FAM_DIR + "sibling_idle_2.png"],
		[sibling, "work_1", FAM_DIR + "sibling_work_1.png"],
		[sibling, "work_2", FAM_DIR + "sibling_work_2.png"],
		[grandparent, "idle_a", FAM_DIR + "grandparent_idle_1.png"],
		[grandparent, "idle_c", FAM_DIR + "grandparent_idle_2.png"],
		[grandparent, "work_1", FAM_DIR + "grandparent_work_1.png"],
		[grandparent, "work_2", FAM_DIR + "grandparent_work_2.png"]
	]

	for job in jobs:
		var look: Dictionary = job[0]
		var pose: Dictionary = poses[job[1]]
		_painter.set_frame(look, pose)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var image: Image = _vp.get_texture().get_image()
		image.save_png(job[2])
		print("BAKED ", job[2], " ", image.get_size())

	print("BAKE_DONE")
	get_tree().quit(0)
