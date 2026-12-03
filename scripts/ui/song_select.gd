
extends UIPort

@onready var back_button: Button = $Background/Content/Header/BackButton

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

func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)

	catalog = AudioManager.get_song_catalog()
	for i in range(song_buttons.size()):
		song_buttons[i].visible = i < catalog.size()
		if i < catalog.size():
			song_buttons[i].text = str(catalog[i].get("title", ""))
			song_buttons[i].pressed.connect(_on_song_pressed.bind(i))

	easy_button.pressed.connect(_on_difficulty_pressed.bind("easy"))
	normal_button.pressed.connect(_on_difficulty_pressed.bind("normal"))
	challenge_button.pressed.connect(_on_difficulty_pressed.bind("challenge"))

	confirm_button.pressed.connect(_on_confirm_pressed)

	confirm_button.disabled = catalog.is_empty()
	if not catalog.is_empty():
		_on_song_pressed(0)
	_on_difficulty_pressed("normal")


func _on_back_pressed() -> void:
	menu_requested.emit()


func _on_song_pressed(index: int) -> void:
	selected_song_id = str(catalog[index].get("id", ""))

	for i in range(song_buttons.size()):
		song_buttons[i].button_pressed = (i == index)


func _on_difficulty_pressed(difficulty: String) -> void:
	selected_difficulty = difficulty

	easy_button.button_pressed = (difficulty == "easy")
	normal_button.button_pressed = (difficulty == "normal")
	challenge_button.button_pressed = (difficulty == "challenge")


func _on_confirm_pressed() -> void:
	if selected_song_id.is_empty():
		return

	song_selected.emit(selected_song_id, selected_difficulty)
