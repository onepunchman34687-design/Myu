extends SceneTree
## One-off: paints the family chamber's two doorways into the room backdrop, using the
## doorway already painted in outside_world.webp so the openings share the same brushwork.

const ROOM := "res://assets/art/environment/backdrops/family_livingroom.webp"
const ARCH := "res://assets/art/environment/backdrops/outside_world.webp"
const OUT := "res://qa/family_livingroom_doors.png"

const ARCH_RECT := Rect2i(152, 330, 184, 172)
const DOOR_SIZE := Vector2i(140, 172)
const FLOOR_Y := 668
const LEFT_X := 120
const RIGHT_X := 1512


func _initialize() -> void:
	var room := Image.load_from_file(ProjectSettings.globalize_path(ROOM))
	var arch_src := Image.load_from_file(ProjectSettings.globalize_path(ARCH))
	if room == null or arch_src == null:
		print("DOOR_PAINT_FAILED missing image")
		quit(1)
		return
	room.convert(Image.FORMAT_RGBA8)
	arch_src.convert(Image.FORMAT_RGBA8)

	var door := arch_src.get_region(ARCH_RECT)
	# The room backdrop is stretched wider than tall on screen; squeeze the door by the
	# same ratio so it stands upright once the backdrop scales it.
	door.resize(DOOR_SIZE.x, DOOR_SIZE.y, Image.INTERPOLATE_LANCZOS)
	_soften_edges(door)

	var mirrored := door.duplicate()
	mirrored.flip_x()
	_blend(room, door, LEFT_X)
	_blend(room, mirrored, RIGHT_X)

	var path := ProjectSettings.globalize_path(OUT)
	room.save_png(path)
	print("DOORS_PAINTED ", path, " ", room.get_size())
	quit(0)


func _blend(room: Image, door: Image, centre_x: int) -> void:
	var origin := Vector2i(centre_x - door.get_width() / 2, FLOOR_Y - door.get_height())
	room.blend_rect(door, Rect2i(Vector2i.ZERO, door.get_size()), origin)


func _soften_edges(door: Image) -> void:
	var w := door.get_width()
	var h := door.get_height()
	for y in h:
		for x in w:
			var edge := minf(minf(float(x), float(w - 1 - x)), minf(float(y), float(h - 1 - y)))
			var alpha := smoothstep(0.0, 1.0, clampf(edge / 16.0, 0.0, 1.0))
			var bottom := float(h - 1 - y)
			alpha *= smoothstep(0.0, 1.0, clampf(bottom / 8.0, 0.0, 1.0))
			var colour := door.get_pixel(x, y)
			colour.a *= alpha
			door.set_pixel(x, y, colour)
