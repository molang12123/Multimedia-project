
extends UIPort

@onready var back_button: Button = $Background/Content/Header/BackButton
@onready var start_button: Button = $Background/Content/StartButton


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	start_button.pressed.connect(_on_start_pressed)


func _on_back_pressed() -> void:
	menu_requested.emit()


func _on_start_pressed() -> void:
	menu_requested.emit()
