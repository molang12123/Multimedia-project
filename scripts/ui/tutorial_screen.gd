
extends UIPort

@onready var back_button: Button = $Background/Content/Header/BackButton
@onready var start_button: Button = $Background/Content/StartButton
@onready var intro_label: Label = $Background/Content/IntroLabel


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	start_button.pressed.connect(_on_start_pressed)
	UIPreferences.apply_to_scene(self)
	UIPreferences.add_companion_button(
		self,
		Rect2(1216, 492, 64, 112),
		"跟著音樂節奏，輕輕點擊即可。",
		Rect2(),
		Callable(self, "_on_companion_hint_requested")
	)


func _on_back_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		menu_requested.emit()
	)


func _on_start_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		menu_requested.emit()
	)


func _on_companion_hint_requested() -> void:
	intro_label.text = "遊戲說明：跟著音樂節奏，輕輕點擊即可。"
