extends Node
## Temporary QA driver: screenshots the bridge area, both NPC conversations, and dialogue panel placement.

var _main: Node


func _ready() -> void:
	_main = get_parent()
	await _run()
	get_tree().quit(0)


func _run() -> void:
	await _frames(20)
	_main.load_area("res://scenes/world/heartwood/HeartwoodBridge.tscn", "from_outside")
	await _frames(30)
	var myu: Node2D = _main.myu
	print("QA_SPAWN ", myu.global_position, " floor=", myu.is_on_floor(), " area=", _main.area_label.text)
	await _shot("qa/10_bridge.png")

	await _walk(700.0)
	_talk("NPCs/Aki")
	await _shot("qa/11_aki_line1.png")
	print("QA_AKI speaker=", _main.dialogue_box.speaker_label.text, " text=", _main.dialogue_box.text_label.text)
	_advance()
	await _shot("qa/12_aki_line2.png")
	print("QA_AKI2 text=", _main.dialogue_box.text_label.text)
	_advance()

	await _walk(1120.0)
	_talk("NPCs/Mira")
	await _shot("qa/13_mira_line1.png")
	print("QA_MIRA1 speaker=", _main.dialogue_box.speaker_label.text, " text=", _main.dialogue_box.text_label.text)
	_advance()
	await _shot("qa/14_mira_myu.png")
	print("QA_MIRA2 speaker=", _main.dialogue_box.speaker_label.text, " text=", _main.dialogue_box.text_label.text)
	_advance()
	await _shot("qa/15_mira_line3.png")
	print("QA_MIRA3 speaker=", _main.dialogue_box.speaker_label.text, " text=", _main.dialogue_box.text_label.text)

	await _walk(1544.0)
	await _frames(10)
	_main.current_area.get_node("DoorToOutside").interact(myu)
	await _frames(70)
	print("QA_EXIT ", _main.area_label.text)
	print("QA_DONE")


func _walk(x: float) -> void:
	var myu: Node2D = _main.myu
	myu.global_position = Vector2(x, myu.global_position.y)
	await _frames(18)


func _talk(path: String) -> void:
	var npc: Area2D = _main.current_area.get_node_or_null(path)
	if npc == null:
		print("QA_TALK missing ", path)
		return
	print("QA_TALK prompt=", npc.prompt_text)
	npc.interact(_main.myu)


func _advance() -> void:
	var box: DialogueBox = _main.dialogue_box
	if box.visible:
		box._advance()


func _shot(out_path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_path)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame
