extends Control

const Room = preload("res://sources/Scripts/shop_room.gd")

var room: Room
var status: Label
var doll_audio: AudioStreamPlayer
var tone: AudioStreamWAV
var pressed_object := -1
var press_origin := Vector2.ZERO
var inspector: HBoxContainer
var inspection_buttons: Array[Button] = []

const OBJECT_NAMES := ["벽 스위치", "태엽 랜턴", "새 동상", "곰인형"]
const DRAG_THRESHOLD := 12.0


func _ready() -> void:
	room = Room.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(room)
	room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_make_inspector()

	status = Label.new()
	status.position = Vector2(44, 743)
	status.size = Vector2(1012, 34)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status.add_theme_font_size_override("font_size", 19)
	add_child(status)

	doll_audio = AudioStreamPlayer.new()
	add_child(doll_audio)
	tone = _make_tone()
	_reset()


func _input(event: InputEvent) -> void:
	if inspector.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_inspection()
			get_viewport().set_input_as_handled()
		return
	var pointer := get_local_mouse_position()
	if event is InputEventMouseMotion and pressed_object >= 0:
		if press_origin.distance_to(pointer) >= DRAG_THRESHOLD or room.dragged_object >= 0:
			room.dragged_object = pressed_object
			room.drag_position = pointer
			room.queue_redraw()
		return
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		if Room.CLOCK_BOUNDS.has_point(pointer):
			_reset()
			get_viewport().set_input_as_handled()
			return
		for index in Room.OBJECT_BOUNDS.size():
			if Room.OBJECT_BOUNDS[index].has_point(pointer):
				pressed_object = index
				press_origin = pointer
				get_viewport().set_input_as_handled()
				return
		if Room.DRAWER_BOUNDS.has_point(pointer):
			_check_drawer()
			get_viewport().set_input_as_handled()
		return
	if pressed_object < 0:
		return
	var index := pressed_object
	var dragged := room.dragged_object >= 0 or press_origin.distance_to(pointer) >= DRAG_THRESHOLD
	pressed_object = -1
	room.dragged_object = -1
	room.queue_redraw()
	if dragged:
		if Room.TABLE_BOUNDS.has_point(pointer):
			_inspect(index)
	elif Room.OBJECT_BOUNDS[index].has_point(pointer):
		match index:
			0: _toggle_lights()
			1: _toggle_lantern()
			2: _turn_bird()
			3: _play_doll()
	get_viewport().set_input_as_handled()


func _make_inspector() -> void:
	inspector = HBoxContainer.new()
	inspector.position = Vector2(44, 708)
	inspector.size = Vector2(1012, 30)
	inspector.alignment = BoxContainer.ALIGNMENT_CENTER
	inspector.add_theme_constant_override("separation", 8)
	add_child(inspector)
	inspector.hide()


func _inspect(index: int) -> void:
	room.inspected_object = index
	for child in inspector.get_children():
		inspector.remove_child(child)
		child.queue_free()
	var descriptions := [
		"접점 두 개가 천장등으로 이어진다.",
		"유리 안의 수정과 측면 손잡이가 톱니로 연결되어 있다.",
		"받침에 세 개의 홈이 있다. 한 번 누를 때마다 다음 홈에 걸린다.",
		"위·아래 단추는 눈에, 가운데 단추는 소리판에 연결된다."
	]
	if index == 3:
		for button_index in room.doll_buttons.size():
			var button := Button.new()
			button.flat = true
			button.toggle_mode = true
			button.button_pressed = room.doll_buttons[button_index]
			button.accessibility_name = ["위 단추", "가운데 단추", "아래 단추"][button_index]
			button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			button.size = Vector2(26, 26)
			button.position = Room.MAGNIFIED_CENTER + Room.doll_button_offset(button_index) * Room.MAGNIFICATION - button.size / 2.0
			button.toggled.connect(_set_doll_button.bind(button_index))
			add_child(button)
			inspection_buttons.append(button)
	var close := Button.new()
	close.text = "선반에 돌려놓기"
	close.pressed.connect(_close_inspection)
	inspector.add_child(close)
	inspector.show()
	_react(OBJECT_NAMES[index] + " · " + descriptions[index])


func _set_doll_button(enabled: bool, index: int) -> void:
	room.doll_buttons[index] = enabled
	room.doll_eyes = false
	room.queue_redraw()


func _close_inspection() -> void:
	if inspector.visible:
		status.text = OBJECT_NAMES[room.inspected_object] + "을(를) 선반에 돌려놓았다."
	inspector.hide()
	for button in inspection_buttons:
		remove_child(button)
		button.queue_free()
	inspection_buttons.clear()
	room.inspected_object = -1
	room.queue_redraw()


func _toggle_lights() -> void:
	room.lights_on = not room.lights_on
	_react("가게의 불이 켜졌다." if room.lights_on else "가게의 불이 꺼졌다.")


func _toggle_lantern() -> void:
	room.lantern_on = not room.lantern_on
	var message := "랜턴 안의 수정이 푸르게 빛난다." if room.lantern_on else "랜턴의 빛이 꺼졌다."
	if room.beam_visible():
		message += " 벽에 새의 그림자가 드리운다."
	_react(message)


func _turn_bird() -> void:
	room.bird_pose = (room.bird_pose + 1) % Room.BIRD_DIRECTIONS.size()
	_react("새 동상이 딸깍 소리를 내며 돌아갔다.")


func _play_doll() -> void:
	room.doll_eyes = room.doll_buttons[0] and not room.doll_buttons[1] and room.doll_buttons[2]
	if room.doll_eyes:
		_react("곰인형의 두 눈에서 빛이 났다.")
		return
	doll_audio.stream = tone
	doll_audio.play()
	if not room.drawer_open and room.beam_visible() and room.bird_pose == Room.MATCHING_POSE:
		room.drawer_open = true
		_react("곰인형의 음에 맞춰 서랍이 떨리더니 걸쇠가 풀렸다.")
	else:
		_react("곰인형에서 짧은 음이 두 번 울렸다.")


func _check_drawer() -> void:
	if room.drawer_open:
		_react("서랍 안에서 종이쪽지를 찾았다. ‘첫 번째 장치 작동 확인.’")
	else:
		_react("서랍에 새 문양이 새겨져 있다. 걸쇠 옆에는 작은 소리 구멍 두 개가 있다.")


func _reset() -> void:
	pressed_object = -1
	room.dragged_object = -1
	_close_inspection()
	doll_audio.stop()
	room.doll_buttons.assign([false, true, false])
	room.doll_eyes = false
	room.lights_on = true
	room.lantern_on = false
	room.bird_pose = 0
	room.drawer_open = false
	_react("선반 물건을 누르면 작동합니다. 중앙 받침으로 끌어오면 살펴볼 수 있습니다.")


func _react(message: String) -> void:
	status.text = message
	room.queue_redraw()


func _make_tone() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var samples := PackedByteArray()
	samples.resize(22050)
	for index in 11025:
		var time := float(index) / stream.mix_rate
		var note_time := fmod(time, 0.25)
		var frequency := 660.0 if time < 0.25 else 880.0
		var envelope := minf(note_time * 250.0, 1.0) * exp(-17.0 * note_time)
		samples.encode_s16(index * 2, int(sin(TAU * frequency * note_time) * envelope * 7200.0))
	stream.data = samples
	return stream
