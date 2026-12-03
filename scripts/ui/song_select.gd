
extends UIPort

@onready var back_button: Button = $Background/Content/Header/BackButton
@onready var guide_label: Label = $Background/Content/GuideLabel

@onready var song_buttons: Array[Button] = [
	$Background/Content/SongList/SongButton1,
	$Background/Content/SongList/SongButton2,
	$Background/Content/SongList/SongButton3
]

@onready var easy_button: Button = $Background/Content/DifficultyContainer/EasyButton
@onready var normal_button: Button = $Background/Content/DifficultyContainer/NormalButton
@onready var challenge_button: Button = $Background/Content/DifficultyContainer/ChallengeButton
@onready var confirm_button: Button = $Background/Content/ConfirmButton

var selected_song_id: String = ""
var selected_difficulty: String = "normal"

var catalog: Array = []
var _initializing := true
var _difficulty_hint_shown := false

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	back_button.pressed.connect(UIPreferences.play_button_sound)

	catalog = AudioManager.get_song_catalog()
	for i in range(song_buttons.size()):
		song_buttons[i].visible = i < catalog.size()
		if i < catalog.size():
			song_buttons[i].text = str(catalog[i].get("title", ""))
			song_buttons[i].pressed.connect(_on_song_pressed.bind(i))
			song_buttons[i].pressed.connect(UIPreferences.play_button_sound)

	easy_button.pressed.connect(_on_difficulty_pressed.bind("easy"))
	normal_button.pressed.connect(_on_difficulty_pressed.bind("normal"))
	challenge_button.pressed.connect(_on_difficulty_pressed.bind("challenge"))
	easy_button.pressed.connect(UIPreferences.play_button_sound)
	normal_button.pressed.connect(UIPreferences.play_button_sound)
	challenge_button.pressed.connect(UIPreferences.play_button_sound)

	confirm_button.pressed.connect(_on_confirm_pressed)
	confirm_button.pressed.connect(UIPreferences.play_button_sound)

	confirm_button.disabled = catalog.is_empty()
	guide_label.visible = (
		GameSettings.effective_guide_enabled()
		and GameSettings.subtitles_enabled
		and GameSettings.effective_automatic_hints_enabled()
	)
	guide_label.text = "選擇一首您喜歡的歌曲吧！"
	if not catalog.is_empty():
		_on_song_pressed(0)
	_on_difficulty_pressed("normal")
	_initializing = false
	UIPreferences.apply_to_scene(self)
	UIPreferences.add_companion_button(
		self,
		Rect2(0, 304, 64, 96),
		"選一首您喜歡的歌曲吧！",
		Rect2(),
		Callable(self, "_on_companion_hint_requested")
	)


func _on_back_pressed() -> void:
	UIPreferences.transition(self, func() -> void:
		menu_requested.emit()
	)


func _on_song_pressed(index: int) -> void:
	selected_song_id = str(catalog[index].get("id", ""))

	for i in range(song_buttons.size()):
		song_buttons[i].button_pressed = (i == index)
	if not _initializing and not _difficulty_hint_shown:
		if GameSettings.effective_guide_enabled() and GameSettings.subtitles_enabled and GameSettings.effective_important_hints_enabled():
			guide_label.text = "第一次遊玩，可以先選擇簡單難度。"
			guide_label.visible = true
			_difficulty_hint_shown = true


func _on_difficulty_pressed(difficulty: String) -> void:
	selected_difficulty = difficulty

	easy_button.button_pressed = (difficulty == "easy")
	normal_button.button_pressed = (difficulty == "normal")
	challenge_button.button_pressed = (difficulty == "challenge")


func _on_confirm_pressed() -> void:
	if selected_song_id.is_empty():
		return

	UIPreferences.vibrate("select")
	var song_id := selected_song_id
	var difficulty := selected_difficulty
	UIPreferences.transition(self, func() -> void:
		song_selected.emit(song_id, difficulty)
	)


func _on_companion_hint_requested() -> void:
	if _difficulty_hint_shown:
		guide_label.text = "第一次遊玩，可以先選擇簡單難度。"
	else:
		guide_label.text = "選一首您喜歡的歌曲吧！"
	guide_label.visible = true
