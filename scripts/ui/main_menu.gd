
extends UIPort

@onready var start_button: Button = $Background/Content/StartButton
@onready var free_play_button: Button = $Background/Content/FreePlayButton
@onready var tutorial_button: Button = $Background/Content/TutorialButton
@onready var settings_button: Button = $Background/Content/SettingsButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	free_play_button.pressed.connect(_on_free_play_pressed)
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	settings_button.pressed.connect(_on_settings_pressed)


func _on_start_pressed() -> void:
	start_pressed.emit()


func _on_free_play_pressed() -> void:
	free_play_requested.emit()


func _on_tutorial_pressed() -> void:
	tutorial_requested.emit()


func _on_settings_pressed() -> void:
	settings_requested.emit()
