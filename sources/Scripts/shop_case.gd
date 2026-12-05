extends Resource

const AntiqueItem = preload("res://sources/Scripts/antique_item.gd")

@export var title: String
@export_multiline var letter: String
@export var candidates: Array[AntiqueItem] = []
@export var solution: AntiqueItem
@export_multiline var explanation: String
