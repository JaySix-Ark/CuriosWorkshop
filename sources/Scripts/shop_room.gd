extends Control
const BACKGROUND = preload("res://sources/Assets/craft-shop/craftshop-background.png")
const MAGNIFIER = preload("res://sources/Assets/craft-shop/craftshop-magnifier.png")
enum { CASE, CRANE, LEDGER }

const ITEM_NAMES := ["황동 나방함", "유리 덮개 아래 종이학", "봉인 장부"]
const ITEM_POSITIONS := [Vector2(325, 348), Vector2(530, 348), Vector2(795, 445)]
const MAT_ORIGIN := Vector2(548, 557)
const RESET_BOUNDS := Rect2(818, 0, 266, 178)
const SUBMISSION_ORIGIN := Vector2(220, 660)

var magnified := false
var selected_item := -1
var returning_item := -1
var transfer_progress := 1.0
var cover_closed := false
var crane_eaten := false
var ledger_open := false
var seal_intact := true
var moth_used := false
var moth_visible := false
var moth_position := Vector2.ZERO
var has_key := false
var submitted := false


func reset_case() -> void:
	selected_item = -1
	returning_item = -1
	transfer_progress = 1.0
	cover_closed = false
	crane_eaten = false
	ledger_open = false
	seal_intact = true
	moth_used = false
	moth_visible = false
	moth_position = Vector2.ZERO
	has_key = false
	submitted = false


func item_origin(index: int) -> Vector2:
	return MAT_ORIGIN if selected_item == index else ITEM_POSITIONS[index]

func _draw() -> void:
	_block(0, 0, 1100, 740, "#211118")
	if magnified:
		draw_texture_rect(MAGNIFIER, Rect2(0, 38, 1100, 619), false)
		_draw_item(selected_item, Vector2(550, 480), 3.45)
		return

	draw_texture_rect(BACKGROUND, Rect2(0, 0, 1100, 704), false)
	for index in ITEM_POSITIONS.size():
		if index != selected_item and index != returning_item:
			_draw_item(index, ITEM_POSITIONS[index])

	if returning_item >= 0:
		var old_position: Vector2 = ITEM_POSITIONS[returning_item]
		_draw_item(returning_item, MAT_ORIGIN.lerp(old_position, transfer_progress),
			lerpf(0.72, 1.0, transfer_progress))
	if selected_item >= 0:
		var shelf_position: Vector2 = ITEM_POSITIONS[selected_item]
		_draw_item(selected_item, shelf_position.lerp(MAT_ORIGIN, transfer_progress),
			lerpf(1.0, 0.72, transfer_progress))

	_block(168, 627, 104, 75, "#382928")
	draw_rect(Rect2(173, 632, 94, 65), Color("#876248"), false, 2)
	if has_key or submitted:
		draw_set_transform(SUBMISSION_ORIGIN if submitted else Vector2(680, 608))
		_key()
		draw_set_transform(Vector2.ZERO)
	_block(42, 625, 97, 51, "#382b26")
	_block(45, 618, 93, 51, "#d6bd94")
	draw_polyline(PackedVector2Array([
		Vector2(45, 620), Vector2(92, 650), Vector2(138, 620)
	]), Color("#86604a"), 2, true)
	draw_circle(Vector2(92, 649), 8, Color("#914539"))

	_block(960, 620, 99, 66, "#3e2724")
	_block(964, 622, 92, 60, "#ba986d")
	_block(960, 613, 97, 60, "#62423a")
	_block(969, 613, 5, 60, "#a37950")
	draw_rect(Rect2(979, 622, 65, 41), Color("#be9366"), false, 2)


	if moth_visible:
		_draw_moth()


func _draw_item(index: int, origin: Vector2, factor := 1.0) -> void:
	draw_set_transform(origin, 0.0, Vector2.ONE * factor)
	match index:
		CASE:
			_block(-33, -40, 66, 39, "#583e2e")
			_block(-31, -37, 62, 31, "#94703d")
			_block(-34, -44, 68, 10, "#c39b59")
			draw_rect(Rect2(-24, -30, 48, 17), Color("#c8a56b"), false, 1)
			if not moth_visible:
				_block(-6, -37, 12, 15, "#d8b879")
				draw_circle(Vector2(0, -28), 2, Color("#443025"))
		CRANE:
			_block(-38, -8, 76, 8, "#967658")
			if crane_eaten:
				for x in [-21, -13, 3, 16]:
					_shape([Vector2(x, -10), Vector2(x + 8, -12), Vector2(x + 5, -17)], "#e4cd9e")
			else:
				_shape([Vector2(-30, -34), Vector2(-1, -25), Vector2(8, -38), Vector2(19, -27),
					Vector2(23, -48), Vector2(34, -45), Vector2(25, -40), Vector2(20, -14),
					Vector2(-1, -10)], "#ecd6ad")
				draw_line(Vector2(-1, -25), Vector2(6, -13), Color("#b89c77"), 2)
			var bottom := -8.0 if cover_closed else -36.0
			var glass := PackedVector2Array([Vector2(-35, bottom), Vector2(-35, bottom - 39),
				Vector2(-23, bottom - 54), Vector2(23, bottom - 54), Vector2(35, bottom - 39),
				Vector2(35, bottom), Vector2(-35, bottom)])
			draw_colored_polygon(glass.slice(0, 6), Color(0.58, 0.77, 0.76, 0.17))
			draw_polyline(glass, Color("#8eaaa3"), 2, true)
		LEDGER:
			if ledger_open:
				_block(-43, -38, 86, 38, "#51423b")
				_block(-40, -35, 79, 28, "#dcc198")
				_block(-1, -35, 2, 28, "#897251")
				if not has_key and not submitted:
					draw_set_transform(origin + Vector2(16, -21) * factor, 0.0, Vector2.ONE * factor * 0.76)
					_key()
					draw_set_transform(origin, 0.0, Vector2.ONE * factor)
				if seal_intact:
					_block(10, -34, 10, 28, "#b79563")
				else:
					_block(10, -34, 7, 5, "#b79563")
					_block(14, -11, 6, 4, "#b79563")
			else:
				_block(-31, -47, 62, 47, "#553734")
				_block(-30, -7, 61, 4, "#d4b98f")
				draw_rect(Rect2(-22, -39, 44, 26), Color("#b08a62"), false, 1)
	draw_set_transform(Vector2.ZERO)


func _key() -> void:
	var silver := Color("#dddcd0")
	draw_arc(Vector2(-12, 0), 6, 0.0, TAU, 16, silver, 2, true)
	draw_line(Vector2(-6, 0), Vector2(18, 0), silver, 4, true)
	draw_line(Vector2(17, 0), Vector2(17, 6), silver, 3, true)
	for x in [1, 5, 9]:
		draw_line(Vector2(x, 1), Vector2(x + 2, -1), Color("#625d52"), 1, true)


func _draw_moth() -> void:
	draw_set_transform(moth_position)
	_shape([Vector2(-13, -7), Vector2(-1, -2), Vector2(0, 5), Vector2(-10, 3)], "#dab57a")
	_shape([Vector2(13, -7), Vector2(1, -2), Vector2(0, 5), Vector2(10, 3)], "#dab57a")
	draw_line(Vector2(0, -4), Vector2(0, 6), Color("#684936"), 3, true)
	draw_set_transform(Vector2.ZERO)


func _shape(points: Array[Vector2], tint: String) -> void:
	draw_colored_polygon(PackedVector2Array(points), Color(tint))

func _block(x: float, y: float, width: float, height: float, color: String) -> void:
	draw_rect(Rect2(x, y, width, height), Color(color))


