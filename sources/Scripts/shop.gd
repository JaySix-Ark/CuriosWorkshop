extends Control

const Room = preload("res://sources/Scripts/shop_room.gd")
const LETTER := "떠나기 전에 은열쇠를 맡겼습니다. 빗금이 세 개 새겨진 작은 열쇠입니다. 주인장은 그것을 장부 속에 넣고 종이띠로 봉한 뒤 돌려주겠다고 했습니다."
const NOTE := "황동함의 나방은 드러난 종이 가운데 자기에게 가장 가까운 것을 한 번 갉고 돌아갑니다. 유리 덮개를 닫은 물건에는 닿지 않습니다."

var room: Room
var overlay: Control
var panel: PanelContainer
var details: VBoxContainer
var last_hotspot: Button
var shelf_buttons: Array[Button] = []
var action_button: Button
var key_button: Button
var submit_button: Button
var flight: Tween
var transfer: Tween
var intro := true
var comment: Label
var magnifier_button: Button
var zoom_controls: Control
var latch_sound: AudioStreamPlayer


func _ready() -> void:
	room = Room.new()
	room.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_hotspot("의뢰 편지", Rect2(20, 602, 140, 121), _read_letter)
	_hotspot("취급 메모", Rect2(940, 602, 140, 121), _read_note)
	for index in Room.ITEM_POSITIONS.size():
		var base: Vector2 = Room.ITEM_POSITIONS[index]
		var bounds := Rect2(base - Vector2(50, 91), Vector2(100, 91))
		shelf_buttons.append(_hotspot(Room.ITEM_NAMES[index], bounds, _select_item.bind(index), false))

	_hotspot("벽시계로 처음부터 돌아가기", Room.RESET_BOUNDS, _reset, false)

	action_button = _hotspot("", Rect2(365, 579, 180, 61), _operate, false)
	_add_action_caption(action_button)
	key_button = _hotspot("은열쇠 집기", Rect2(555, 579, 180, 61), _take_key, false)
	_add_action_caption(key_button)
	submit_button = _hotspot("열쇠 제출", Rect2(168, 621, 104, 90), _submit, false)
	_add_action_caption(submit_button)
	latch_sound = AudioStreamPlayer.new()
	latch_sound.stream = _make_latch_sound()
	add_child(latch_sound)

	comment = Label.new()
	comment.position = Vector2(280, 674)
	comment.size = Vector2(640, 54)
	comment.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	comment.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	comment.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	comment.add_theme_font_size_override("font_size", 18)
	comment.add_theme_color_override("font_color", Color("#f1d7b0"))
	comment.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(comment)

	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel = PanelContainer.new()
	panel.size = Vector2(390, 475)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _style(Color("#30251f"), Color("#a48256"), 18))
	overlay.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(354, 439)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	details = VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 14)
	scroll.add_child(details)
	magnifier_button = _hotspot("돋보기로 확대", Rect2(468, 425, 160, 72), _open_magnifier, false)

	zoom_controls = Control.new()
	add_child(zoom_controls)
	zoom_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var back := Button.new()
	back.text = "가게로 돌아가기"
	back.position = Vector2(918, 48)
	back.size = Vector2(162, 38)
	zoom_controls.add_child(back)
	back.pressed.connect(_close_magnifier)
	action_button.reparent(zoom_controls, false)
	key_button.reparent(zoom_controls, false)
	zoom_controls.hide()
	_begin()


func _unhandled_key_input(event: InputEvent) -> void:
	if room.magnified and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_BACKSPACE:
		_close_magnifier()
		get_viewport().set_input_as_handled()
		return
	if overlay.visible and not intro and event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()


func _hotspot(caption: String, bounds: Rect2, action: Callable, show_caption := true) -> Button:
	var button := Button.new()
	button.position = bounds.position
	button.size = bounds.size
	button.accessibility_name = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(button)
	if show_caption:
		var label := Label.new()
		label.text = caption
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color("#f1d7b0"))
		button.add_child(label)
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		label.offset_top = -24
	button.pressed.connect(func() -> void:
		if intro or room.magnified != (button.get_parent() == zoom_controls):
			return
		last_hotspot = button
		action.call()
	)
	return button


func _add_action_caption(button: Button) -> void:
	var caption := Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 16)
	caption.add_theme_color_override("font_color", Color("#f1d7b0"))
	button.add_child(caption)
	caption.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caption.offset_top = -23
	caption.text = button.accessibility_name


func _read_letter() -> void:
	_open("의뢰 편지 · 봉인 장부 속 열쇠", 355 if intro else 20)
	_paragraph(LETTER)


func _read_note() -> void:
	_open("취급 메모", 690)
	_paragraph(NOTE)


func _select_item(index: int) -> void:
	if intro or room.magnified or flight != null or transfer != null or room.submitted:
		return
	var previous := room.selected_item
	room.returning_item = previous
	room.selected_item = -1 if previous == index else index
	comment.text = "선반으로 돌려놓는 중 · " + Room.ITEM_NAMES[index] if previous == index else "작업대로 옮기는 중 · " + Room.ITEM_NAMES[index]
	_set_transfer_progress(0.0)
	transfer = create_tween()
	transfer.tween_method(_set_transfer_progress, 0.0, 1.0, 0.48).set_trans(Tween.TRANS_SINE)
	transfer.tween_callback(_finish_transfer)
	_refresh()


func _open_magnifier() -> void:
	if not magnifier_button.visible or magnifier_button.disabled:
		return
	overlay.hide()
	room.magnified = true
	zoom_controls.show()
	zoom_controls.get_child(0).grab_focus()
	_refresh()


func _close_magnifier() -> void:
	room.magnified = false
	zoom_controls.hide()
	_refresh()
	magnifier_button.grab_focus()


func _set_transfer_progress(progress: float) -> void:
	room.transfer_progress = progress
	room.queue_redraw()


func _finish_transfer() -> void:
	transfer = null
	room.returning_item = -1
	match room.selected_item:
		Room.CASE:
			comment.text = "나방이 돌아온 뒤 걸쇠가 잠겼다." if room.moth_used else "황동함의 걸쇠가 닫혀 있다."
		Room.CRANE:
			if room.crane_eaten:
				comment.text = "종이학이 있던 받침에 종잇조각만 남았다."
			else:
				comment.text = "유리 덮개 안에 종이학이 있다." if room.cover_closed else "덮개가 들려 종이학이 드러나 있다."
		Room.LEDGER:
			if not room.ledger_open:
				comment.text = "장부의 표지가 닫혀 있다."
			elif room.seal_intact:
				comment.text = "종이띠 아래 은열쇠가 보인다."
			else:
				comment.text = "종이띠가 끊어져 있다."
		_:
			comment.text = "골동품을 선반의 원래 자리에 돌려놓았다."
	_refresh()
	if action_button.visible and not action_button.disabled:
		action_button.grab_focus()


func _operate() -> void:
	if not room.magnified or flight != null or transfer != null or room.submitted:
		return
	match room.selected_item:
		Room.CASE:
			if not room.moth_used:
				_release_moth()
		Room.CRANE:
			if not room.crane_eaten:
				room.cover_closed = not room.cover_closed
				comment.text = "유리 덮개가 받침에 맞물렸다." if room.cover_closed else "유리 덮개를 들어 올렸다."
		Room.LEDGER:
			room.ledger_open = not room.ledger_open
			comment.text = "장부의 표지를 열었다." if room.ledger_open else "장부의 표지를 닫았다."
	_refresh()


func _release_moth() -> void:
	# Sample the exposed paper once, before the inventory is locked for the flight.
	var target := -1
	if not room.cover_closed and not room.crane_eaten:
		target = Room.CRANE
	elif room.ledger_open and room.seal_intact:
		target = Room.LEDGER

	var origin := room.item_origin(Room.CASE) - Vector2(0, 35)
	var destination := room.item_origin(Room.LEDGER) - Vector2(0, 59)
	if target >= 0:
		destination = room.item_origin(target) - Vector2(0, 29)
	room.moth_used = true
	room.moth_position = origin
	room.moth_visible = true
	comment.text = "걸쇠가 풀리고 나방이 상자 밖으로 날아갔다."
	latch_sound.play()
	flight = create_tween()
	if target < 0:
		var cover := room.item_origin(Room.CRANE) - Vector2(0, 69)
		flight.tween_method(_set_moth_position, origin, cover, 0.43).set_trans(Tween.TRANS_SINE)
		flight.tween_method(_set_moth_position, cover, destination, 0.52).set_trans(Tween.TRANS_SINE)
	else:
		flight.tween_method(_set_moth_position, origin, destination, 0.85).set_trans(Tween.TRANS_SINE)
	flight.tween_callback(_bite.bind(target))
	flight.tween_interval(0.24)
	flight.tween_method(_set_moth_position, destination, origin, 0.72).set_trans(Tween.TRANS_SINE)
	flight.tween_callback(_finish_flight)


func _set_moth_position(position: Vector2) -> void:
	room.moth_position = position
	room.queue_redraw()


func _bite(target: int) -> void:
	match target:
		Room.CRANE:
			room.crane_eaten = true
			comment.text = "나방이 종이학을 갉았다. 받침에 조각만 남았다."
		Room.LEDGER:
			room.seal_intact = false
			comment.text = "나방이 장부의 종이띠를 끊었다."
		_:
			comment.text = "나방은 아무것도 물지 못한 채 돌아간다."
	room.queue_redraw()


func _finish_flight() -> void:
	flight = null
	room.moth_visible = false
	latch_sound.play()
	_refresh()


func _take_key() -> void:
	if not _can_take_key():
		return
	room.has_key = true
	comment.text = "빗금 세 개가 새겨진 은열쇠를 집었다."
	_refresh()
	zoom_controls.get_child(0).grab_focus()


func _can_take_key() -> bool:
	return room.magnified and flight == null and room.selected_item == Room.LEDGER and room.ledger_open and not room.seal_intact and not room.has_key and not room.submitted


func _submit() -> void:
	if room.magnified or not room.has_key or flight != null or room.submitted:
		return
	room.has_key = false
	room.submitted = true
	comment.text = "의뢰 편지 옆 제출 칸에 은열쇠를 올렸다."
	_refresh()
	_open("의뢰인의 회신", 20)
	_paragraph("빗금 세 개가 맞습니다. 맡겨 둔 열쇠를 찾아 주셔서 감사합니다.")


func _reset() -> void:
	if intro:
		return
	if transfer != null:
		transfer.kill()
		transfer = null
	if flight != null:
		flight.kill()
		flight = null
	latch_sound.stop()
	room.reset_case()
	_begin()


func _begin() -> void:
	intro = true
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	comment.text = "의뢰 편지가 도착했다."
	_read_letter()
	_refresh()


func _refresh() -> void:
	for button in shelf_buttons:
		button.disabled = intro or room.magnified or flight != null or transfer != null or room.submitted
	magnifier_button.visible = not intro and not room.magnified and room.selected_item >= 0 and transfer == null
	magnifier_button.disabled = flight != null
	var action := ""
	var enabled := true
	match room.selected_item:
		Room.CASE:
			action = "걸쇠 풀기" if not room.moth_used else "잠긴 걸쇠"
			enabled = not room.moth_used
		Room.CRANE:
			action = "덮개 열기" if room.cover_closed else "덮개 닫기"
			enabled = not room.crane_eaten
		Room.LEDGER:
			action = "표지 닫기" if room.ledger_open else "표지 열기"
	action_button.visible = room.magnified and not action.is_empty() and enabled and not room.submitted
	action_button.disabled = flight != null
	action_button.accessibility_name = action
	action_button.get_child(0).text = action
	key_button.visible = _can_take_key()
	submit_button.visible = room.has_key and not room.submitted and not room.magnified
	submit_button.disabled = flight != null
	room.queue_redraw()


func _make_latch_sound() -> AudioStreamWAV:
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(1764)
	for index in 882:
		var time := float(index) / sound.mix_rate
		var tone := sin(TAU * 1180.0 * time) + 0.4 * sin(TAU * 1810.0 * time)
		samples.encode_s16(index * 2, int(5200.0 * tone * exp(-130.0 * time)))
	sound.data = samples
	return sound

func _open(title: String, panel_x: float) -> void:
	panel.position = Vector2(panel_x, 60)
	for child in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var header := HBoxContainer.new()
	details.add_child(header)
	var heading := Label.new()
	heading.text = title
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", Color("#ecc489"))
	header.add_child(heading)
	var close := Button.new()
	close.text = "조사 시작" if intro else "닫기"
	header.add_child(close)
	close.pressed.connect(_close)
	overlay.show()
	var scroll := details.get_parent() as ScrollContainer
	scroll.scroll_vertical = 0
	close.grab_focus()


func _close() -> void:
	if intro:
		intro = false
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		comment.text = "선반의 골동품을 눌러 작업대로 옮길 수 있다."
		_refresh()
	overlay.hide()
	if is_instance_valid(last_hotspot):
		last_hotspot.grab_focus()


func _paragraph(value: String, font_size := 20, color := Color("#f1e4cf")) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("line_spacing", 6)
	details.add_child(label)
	return label


func _style(fill: Color, edge: Color, padding := 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style



