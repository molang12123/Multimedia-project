
extends UIPort
signal history_requested

@onready var start_button: Button = $Background/Content/StartButton
@onready var free_play_button: Button = $Background/Content/FreePlayButton
@onready var tutorial_button: Button = $Background/Content/TutorialButton
@onready var settings_button: Button = $Background/Content/SettingsButton


func _ready() -> void:
	$Background/Content/HistoryButton.pressed.connect(func() -> void: history_requested.emit())
	start_button.pressed.connect(_on_start_pressed)
	free_play_button.pressed.connect(_on_free_play_pressed)
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	UIPreferences.apply_to_scene(self)
	UIPreferences.show_auto_hint(
		self,
		"main_menu",
		"您好，歡迎來玩音樂遊戲！",
		Rect2(24, 620, 296, 76)
	)
	UIPreferences.add_companion_button(
		self,
		Rect2(32, 424, 112, 148),
		"您好，今天想玩哪首歌曲呢？",
		Rect2(24, 620, 296, 76),
		Callable(self, "_on_companion_hint_requested")
	)
	UIPreferences.play_first_animal_greeting()


func _on_start_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		start_pressed.emit()
	)


func _on_free_play_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		free_play_requested.emit()
	)


func _on_tutorial_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		tutorial_requested.emit()
	)


func _on_settings_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		settings_requested.emit()
	)


func _on_companion_hint_requested() -> void:
	UIPreferences.show_hint(
		self,
		"您好，今天想玩哪首歌曲呢？",
		Rect2(24, 620, 296, 76)
	)
