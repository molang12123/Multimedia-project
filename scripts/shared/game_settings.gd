class_name GameSettings
extends RefCounted
## Player settings shared by B (note speed), C (pause / settings screens) and D (volumes).
## Stored in user://settings.cfg so they survive restarts. No autoload needed:
##   GameSettings.load_settings()      # once, before reading
##   GameSettings.music_volume = 0.5; GameSettings.save_settings()

const PATH := "user://settings.cfg"

static var music_volume: float = 0.8     ## 0.0 - 1.0
static var background_music_enabled := true
static var background_music_volume: float = 0.25
static var selected_background_music := "vaporware"
static var sfx_volume: float = 0.8       ## 0.0 - 1.0, hit feedback sound
static var music_enabled := true
static var judgement_sound_enabled := true
static var button_sound_enabled := true
static var button_sound_volume: float = 0.7
static var master_muted := false
static var voice_enabled := false
static var voice_volume: float = 0.8
static var animal_sounds_enabled := false
static var animal_sounds_volume: float = 0.35
static var results_sound_enabled := false
static var results_sound_volume: float = 0.5
static var note_speed: float = 1.0       ## multiplier on the difficulty's base speed
static var input_offset: float = 0.0     ## seconds, positive = player hits late

static var font_size_index := 1
static var color_theme := "standard"
static var animation_mode := "full"
static var selected_character := ""
static var guide_enabled := true
static var automatic_hints_enabled := true
static var replay_hint_enabled := true
static var important_hints_enabled := true
static var subtitles_enabled := true
static var haptics_enabled := false
static var haptics_strength := "medium"
static var senior_friendly_mode := false
static var large_touch_targets := false
static var touch_effects_enabled := true

static var _loaded := false

const SPEED_MIN := 0.5
const SPEED_MAX := 2.0
const FONT_SCALES := [0.9, 1.0, 1.15, 1.3]
const BACKGROUND_MUSIC_IDS: Array[String] = ["vaporware", "first_light", "forget_me_not"]


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		if FileAccess.file_exists(PATH):
			push_warning("Could not read settings file; using defaults.")
		return
	music_volume = clampf(float(cfg.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	background_music_enabled = bool(
		cfg.get_value("audio", "background_music_enabled", background_music_enabled)
	)
	background_music_volume = clampf(
		float(cfg.get_value("audio", "background_music_volume", background_music_volume)),
		0.0,
		1.0
	)
	selected_background_music = _validated_choice(
		str(cfg.get_value("audio", "selected_background_music", selected_background_music)),
		BACKGROUND_MUSIC_IDS,
		"vaporware"
	)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	music_enabled = bool(cfg.get_value("audio", "music_enabled", music_enabled))
	judgement_sound_enabled = bool(cfg.get_value("audio", "judgement_sound_enabled", judgement_sound_enabled))
	button_sound_enabled = bool(cfg.get_value("audio", "button_sound_enabled", button_sound_enabled))
	button_sound_volume = clampf(float(cfg.get_value("audio", "button_sound_volume", button_sound_volume)), 0.0, 1.0)
	master_muted = bool(cfg.get_value("audio", "master_muted", master_muted))
	voice_enabled = bool(cfg.get_value("audio", "voice_enabled", voice_enabled))
	voice_volume = clampf(float(cfg.get_value("audio", "voice_volume", voice_volume)), 0.0, 1.0)
	animal_sounds_enabled = bool(cfg.get_value("audio", "animal_sounds_enabled", animal_sounds_enabled))
	animal_sounds_volume = clampf(float(cfg.get_value("audio", "animal_sounds_volume", animal_sounds_volume)), 0.0, 1.0)
	results_sound_enabled = bool(cfg.get_value("audio", "results_sound_enabled", results_sound_enabled))
	results_sound_volume = clampf(float(cfg.get_value("audio", "results_sound_volume", results_sound_volume)), 0.0, 1.0)
	note_speed = clampf(float(cfg.get_value("gameplay", "note_speed", note_speed)), SPEED_MIN, SPEED_MAX)
	input_offset = clampf(float(cfg.get_value("gameplay", "input_offset", input_offset)), -0.3, 0.3)
	font_size_index = clampi(int(cfg.get_value("accessibility", "font_size_index", font_size_index)), 0, FONT_SCALES.size() - 1)
	color_theme = _validated_choice(
		str(cfg.get_value("accessibility", "color_theme", color_theme)),
		["standard", "high_contrast", "warm"],
		"standard"
	)
	animation_mode = _validated_choice(
		str(cfg.get_value("accessibility", "animation_mode", animation_mode)),
		["full", "reduced", "off"],
		"full"
	)
	senior_friendly_mode = bool(cfg.get_value("accessibility", "senior_friendly_mode", senior_friendly_mode))
	large_touch_targets = bool(cfg.get_value("accessibility", "large_touch_targets", large_touch_targets))
	touch_effects_enabled = bool(cfg.get_value("accessibility", "touch_effects_enabled", touch_effects_enabled))
	selected_character = str(cfg.get_value("guide", "selected_character", selected_character))
	guide_enabled = bool(cfg.get_value("guide", "guide_enabled", guide_enabled))
	automatic_hints_enabled = bool(cfg.get_value("guide", "automatic_hints_enabled", automatic_hints_enabled))
	replay_hint_enabled = bool(cfg.get_value("guide", "replay_hint_enabled", replay_hint_enabled))
	important_hints_enabled = bool(cfg.get_value("guide", "important_hints_enabled", important_hints_enabled))
	subtitles_enabled = bool(cfg.get_value("guide", "subtitles_enabled", subtitles_enabled))
	haptics_enabled = bool(cfg.get_value("haptics", "enabled", haptics_enabled))
	haptics_strength = _validated_choice(
		str(cfg.get_value("haptics", "strength", haptics_strength)),
		["low", "medium", "high"],
		"medium"
	)


static func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "background_music_enabled", background_music_enabled)
	cfg.set_value("audio", "background_music_volume", background_music_volume)
	cfg.set_value("audio", "selected_background_music", selected_background_music)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "music_enabled", music_enabled)
	cfg.set_value("audio", "judgement_sound_enabled", judgement_sound_enabled)
	cfg.set_value("audio", "button_sound_enabled", button_sound_enabled)
	cfg.set_value("audio", "button_sound_volume", button_sound_volume)
	cfg.set_value("audio", "master_muted", master_muted)
	cfg.set_value("audio", "voice_enabled", voice_enabled)
	cfg.set_value("audio", "voice_volume", voice_volume)
	cfg.set_value("audio", "animal_sounds_enabled", animal_sounds_enabled)
	cfg.set_value("audio", "animal_sounds_volume", animal_sounds_volume)
	cfg.set_value("audio", "results_sound_enabled", results_sound_enabled)
	cfg.set_value("audio", "results_sound_volume", results_sound_volume)
	cfg.set_value("gameplay", "note_speed", note_speed)
	cfg.set_value("gameplay", "input_offset", input_offset)
	cfg.set_value("accessibility", "font_size_index", font_size_index)
	cfg.set_value("accessibility", "color_theme", color_theme)
	cfg.set_value("accessibility", "animation_mode", animation_mode)
	cfg.set_value("accessibility", "senior_friendly_mode", senior_friendly_mode)
	cfg.set_value("accessibility", "large_touch_targets", large_touch_targets)
	cfg.set_value("accessibility", "touch_effects_enabled", touch_effects_enabled)
	cfg.set_value("guide", "selected_character", selected_character)
	cfg.set_value("guide", "guide_enabled", guide_enabled)
	cfg.set_value("guide", "automatic_hints_enabled", automatic_hints_enabled)
	cfg.set_value("guide", "replay_hint_enabled", replay_hint_enabled)
	cfg.set_value("guide", "important_hints_enabled", important_hints_enabled)
	cfg.set_value("guide", "subtitles_enabled", subtitles_enabled)
	cfg.set_value("haptics", "enabled", haptics_enabled)
	cfg.set_value("haptics", "strength", haptics_strength)
	var err := cfg.save(PATH)
	if err != OK:
		push_error("Could not save settings file: %s" % err)


static func reset_settings() -> void:
	music_volume = 0.8
	background_music_enabled = true
	background_music_volume = 0.25
	selected_background_music = "vaporware"
	sfx_volume = 0.8
	music_enabled = true
	judgement_sound_enabled = true
	button_sound_enabled = true
	button_sound_volume = 0.7
	master_muted = false
	voice_enabled = false
	voice_volume = 0.8
	animal_sounds_enabled = false
	animal_sounds_volume = 0.35
	results_sound_enabled = false
	results_sound_volume = 0.5
	note_speed = 1.0
	input_offset = 0.0
	font_size_index = 1
	color_theme = "standard"
	animation_mode = "full"
	selected_character = ""
	guide_enabled = true
	automatic_hints_enabled = true
	replay_hint_enabled = true
	important_hints_enabled = true
	subtitles_enabled = true
	haptics_enabled = false
	haptics_strength = "medium"
	senior_friendly_mode = false
	large_touch_targets = false
	touch_effects_enabled = true
	save_settings()


static func effective_font_scale() -> float:
	return FONT_SCALES[3] if senior_friendly_mode else FONT_SCALES[font_size_index]


static func effective_color_theme() -> String:
	return "high_contrast" if senior_friendly_mode else color_theme


static func effective_animation_mode() -> String:
	return "reduced" if senior_friendly_mode else animation_mode


static func effective_guide_enabled() -> bool:
	return senior_friendly_mode or guide_enabled


static func effective_automatic_hints_enabled() -> bool:
	return senior_friendly_mode or automatic_hints_enabled


static func effective_important_hints_enabled() -> bool:
	return senior_friendly_mode or important_hints_enabled


static func effective_large_touch_targets() -> bool:
	return senior_friendly_mode or large_touch_targets


static func _validated_choice(value: String, choices: Array[String], fallback: String) -> String:
	return value if choices.has(value) else fallback
