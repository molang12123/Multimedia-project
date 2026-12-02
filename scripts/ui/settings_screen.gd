
extends UIPort

@onready var music_slider: HSlider = $Background/CenterContainer/Panel/Content/MusicContainer/MusicSlider
@onready var music_value: Label = $Background/CenterContainer/Panel/Content/MusicValue

@onready var sfx_slider: HSlider = $Background/CenterContainer/Panel/Content/SFXContainer/SFXSlider
@onready var sfx_value: Label = $Background/CenterContainer/Panel/Content/SFXValue

@onready var back_button: Button = $Background/CenterContainer/Panel/Content/BackButton


var music_volume: float = 1.0
var sfx_volume: float = 1.0


func _ready() -> void:
	GameSettings.load_settings()
	music_slider.set_value_no_signal(GameSettings.music_volume * 100.0)
	sfx_slider.set_value_no_signal(GameSettings.sfx_volume * 100.0)
	music_slider.value_changed.connect(_on_music_volume_changed)
	sfx_slider.value_changed.connect(_on_sfx_volume_changed)

	back_button.pressed.connect(_on_back_pressed)

	_update_volume_labels()


func _on_music_volume_changed(value: float) -> void:
	music_volume = value / 100.0
	music_value.text = "%d%%" % int(value)

	GameSettings.music_volume = music_volume
	AudioManager.set_music_volume(music_volume)
	GameSettings.save_settings()


func _on_sfx_volume_changed(value: float) -> void:
	sfx_volume = value / 100.0
	sfx_value.text = "%d%%" % int(value)

	GameSettings.sfx_volume = sfx_volume
	AudioManager.set_sfx_volume(sfx_volume)
	GameSettings.save_settings()


func _update_volume_labels() -> void:
	music_value.text = "%d%%" % int(music_slider.value)
	sfx_value.text = "%d%%" % int(sfx_slider.value)


func _on_back_pressed() -> void:
	menu_requested.emit()
