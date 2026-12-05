extends Control

const LANTERN_OFF = preload("res://sources/Assets/craft-shop/lantern-flat-off.png")
const LANTERN_RECT := Rect2(-20, -37, 45, 68)
const LANTERN_OFF_REGION := Rect2i(290, 25, 744, 1180)
const LANTERN_GRID := Vector2i(90, 136)
const CRYSTAL_OUTLINE := [
	Vector2(628, 720), Vector2(674, 766), Vector2(674, 886),
	Vector2(583, 886), Vector2(583, 766)
]
const BACKGROUND = preload("res://sources/Assets/craft-shop/craftshop-background.png")
const BIRD_DIRECTIONS := [Vector2(-43, -12), Vector2(0, -39), Vector2(43, -12)]
const MATCHING_POSE := 2
const OBJECT_CENTERS := [Vector2(251, 304), Vector2(326, 318), Vector2(551, 310), Vector2(801, 307)]
const OBJECT_BOUNDS := [
	Rect2(225, 269, 52, 70), Rect2(292, 270, 70, 81),
	Rect2(489, 263, 124, 87), Rect2(765, 277, 72, 73)
]
const TABLE_BOUNDS := Rect2(422, 493, 252, 105)
const DRAWER_BOUNDS := Rect2(370, 627, 357, 61)
const CLOCK_BOUNDS := Rect2(840, 4, 225, 181)
const MAGNIFIER = preload("res://sources/Assets/craft-shop/craftshop-magnifier.png")
const MAGNIFIED_CENTER := Vector2(550, 370)
const MAGNIFICATION := 4.0
const SHADOW := Vector2(797, 227)

var dragged_object := -1
var drag_position := Vector2.ZERO
var inspected_object := -1
var doll_buttons: Array[bool] = [false, true, false]
var doll_eyes := false
var lights_on := true
var lantern_on := false
var bird_pose := 0
var drawer_open := false
var lantern_body: ImageTexture
var lantern_emission: ImageTexture


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var body := LANTERN_OFF.get_image().get_region(LANTERN_OFF_REGION)
	body.resize(LANTERN_GRID.x, LANTERN_GRID.y, Image.INTERPOLATE_LANCZOS)
	lantern_body = ImageTexture.create_from_image(body)

	var emission := Image.create_empty(LANTERN_GRID.x, LANTERN_GRID.y, false, Image.FORMAT_RGBA8)
	var outline := PackedVector2Array(CRYSTAL_OUTLINE)
	for y in LANTERN_GRID.y:
		for x in LANTERN_GRID.x:
			var uv := (Vector2(x, y) + Vector2(0.5, 0.5)) / Vector2(LANTERN_GRID)
			var source := Vector2(LANTERN_OFF_REGION.position) + uv * Vector2(LANTERN_OFF_REGION.size)
			if Geometry2D.is_point_in_polygon(source, outline):
				var value := body.get_pixel(x, y).get_luminance()
				var color := Color("#39bada") if value < 0.15 else Color("#66dcf1")
				if value >= 0.34:
					color = Color("#d0f9fb")
				emission.set_pixel(x, y, color)
			else:
				var glow_offset := (source - Vector2(627, 825)) / Vector2(165, 172)
				var glow := maxf(0.0, 1.0 - glow_offset.length())
				if glow > 0.0:
					emission.set_pixel(x, y, Color(0.26, 0.74, 1.0, glow * 0.21))
	lantern_emission = ImageTexture.create_from_image(emission)


func beam_visible() -> bool:
	return not lights_on and lantern_on


func _draw() -> void:
	draw_rect(Rect2(0, 0, 1100, 780), Color("#211820"))
	if inspected_object >= 0:
		draw_texture_rect(MAGNIFIER, Rect2(0, 34, 1100, 619), false)
		draw_set_transform(MAGNIFIED_CENTER, 0.0, Vector2.ONE * MAGNIFICATION)
		_draw_object(inspected_object, Vector2.ZERO)
		_draw_object_light(inspected_object, Vector2.ZERO)
		draw_set_transform(Vector2.ZERO)
		return
	draw_texture_rect(BACKGROUND, Rect2(0, 0, 1100, 704), false)
	for index in OBJECT_CENTERS.size():
		if index != dragged_object and index != inspected_object:
			_draw_object(index, OBJECT_CENTERS[index])
	if drawer_open:
		_draw_drawer(Vector2(548, 650))
	if not lights_on:
		draw_rect(Rect2(0, 0, 1100, 740), Color(0.045, 0.035, 0.085, 0.67))
	if lantern_on and dragged_object != 1 and inspected_object != 1:
		_draw_object_light(1, OBJECT_CENTERS[1])
	if beam_visible() and dragged_object != 1 and inspected_object != 1 and dragged_object != 2 and inspected_object != 2:
		_draw_projection()
	if doll_eyes and dragged_object != 3 and inspected_object != 3:
		_draw_object_light(3, OBJECT_CENTERS[3])
	if dragged_object >= 0:
		var on_table := TABLE_BOUNDS.has_point(drag_position)
		draw_rect(TABLE_BOUNDS, Color("#f4d891") if on_table else Color("#9f805f"), false, 2.0)
		_draw_object(dragged_object, drag_position)
		_draw_object_light(dragged_object, drag_position)


func _draw_object(index: int, center: Vector2) -> void:
	match index:
		0:
			draw_rect(Rect2(center - Vector2(15, 26), Vector2(30, 52)), Color("#b59672"))
			draw_rect(Rect2(center + Vector2(-6, -17 if lights_on else 2), Vector2(12, 15)), Color("#483334"))
		1:
			_draw_lantern(center)
		2:
			_draw_bird(center, bird_pose, Color("#d6a65f"))
			draw_rect(Rect2(center + Vector2(-34, 33), Vector2(68, 7)), Color("#ad8455"))
		3:
			_draw_doll(center)


func _draw_object_light(index: int, center: Vector2) -> void:
	if index == 1 and lantern_on:
		_draw_lantern_light(center)
	elif index == 3 and doll_eyes:
		_draw_eye_light(center)


func _draw_lantern_light(center: Vector2) -> void:
	_draw_lantern(center)
	draw_texture_rect(lantern_emission, Rect2(center + LANTERN_RECT.position, LANTERN_RECT.size), false)


func _draw_lantern(center: Vector2) -> void:
	draw_texture_rect(lantern_body, Rect2(center + LANTERN_RECT.position, LANTERN_RECT.size), false)


func _draw_eye_light(center: Vector2) -> void:
	for x in [-6, 6]:
		var eye := center + Vector2(x, -3)
		draw_circle(eye, 12, Color(1.0, 0.76, 0.26, 0.3))
		draw_circle(eye, 3.2, Color("#fff3a4"))


func _draw_projection() -> void:
	draw_colored_polygon(PackedVector2Array([
		OBJECT_CENTERS[1], SHADOW + Vector2(-96, -65), SHADOW + Vector2(110, 53)
	]), Color(0.35, 0.78, 1.0, 0.16))
	draw_circle(SHADOW, 55, Color("#8ca797"))
	_draw_bird(SHADOW, MATCHING_POSE, Color("#d6ebc4"), 4.0)
	_draw_bird(SHADOW, bird_pose, Color("#252c37"))


func _draw_bird(center: Vector2, pose: int, tint: Color, outline := 0.0) -> void:
	var head: Vector2 = center + BIRD_DIRECTIONS[pose]
	draw_circle(center, 21.0 + outline, tint)
	draw_line(center, head,  tint, 15.0 + outline * 2.0, true)
	draw_circle(head, 11.0 + outline, tint)
	draw_line(center, center + Vector2(0, 34), tint, 7.0 + outline * 2.0, true)


static func doll_button_offset(index: int) -> Vector2:
	return Vector2(0, 19 + index * 8)


func _draw_doll(center: Vector2) -> void:
	draw_circle(center + Vector2(-15, -15), 8, Color("#9f6747"))
	draw_circle(center + Vector2(15, -15), 8, Color("#9f6747"))
	draw_circle(center + Vector2(0, 24), 19, Color("#a77450"))
	draw_circle(center, 19, Color("#bb875d"))
	draw_circle(center + Vector2(-6, -3), 2.5, Color("#3d2926"))
	draw_circle(center + Vector2(6, -3), 2.5, Color("#3d2926"))
	draw_circle(center + Vector2(0, 6), 4, Color("#684938"))
	for index in doll_buttons.size():
		draw_circle(center + doll_button_offset(index), 2.8,
			Color("#f2d399") if doll_buttons[index] else Color("#563b36"))

func _draw_drawer(center: Vector2) -> void:
	draw_rect(Rect2(center - Vector2(56, 18), Vector2(112, 64)), Color("#261b23"))
	if drawer_open:
		draw_rect(Rect2(center - Vector2(23, 7), Vector2(46, 28)), Color("#ead9a8"))
	var face_y := 26.0 if drawer_open else -12.0
	draw_rect(Rect2(center + Vector2(-52, face_y), Vector2(104, 40)), Color("#886345"))
	draw_line(center + Vector2(-10, face_y + 22), center + Vector2(10, face_y + 22), Color("#efc787"), 4.0)
