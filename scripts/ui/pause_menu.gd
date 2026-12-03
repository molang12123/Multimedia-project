extends UIPort
## Functional pause overlay (1280x720 landscape). Written by B so pausing works end to end;
## C owns scenes/ui and can restyle or replace it - keep the UIPort calls/signals.
##
## Must run while the tree is paused (Process Mode = Always).
## Buttons: resume / restart / back to menu (signals handled by A's GameManager).
## Sliders: music volume, hit sound volume, note speed -> GameSettings (user://settings.cfg).
## Volumes apply immediately through AudioManager; note speed applies on resume.

const W := 1280.0
const H := 720.0
const SETTINGS_SCENE := preload("res://scenes/ui/settings_screen.tscn")

var _music_slider: HSlider
var _sfx_slider: HSlider
var _speed_slider: HSlider
var _music_value: Label
var _sfx_value: Label
var _speed_value: Label
var _resume_button: Button
var _settings_screen: UIPort
var _confirmation_layer: Control
var _confirmation_title: Label
var _confirmation_message: Label
var _confirmation_confirm_button: Button
var _confirmation_cancel_button: Button
var _pending_confirmation := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameSettings.load_settings()

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)                    # also blocks taps from reaching the game

	var title := Label.new()
	title.text = "暫停"
	title.position = Vector2(0, 48)
	title.size = Vector2(W, 88)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	add_child(title)

	# left column: actions
	var actions := VBoxContainer.new()
	actions.position = Vector2(112, 164)
	actions.size = Vector2(420, 464)
	actions.add_theme_constant_override("separation", 12)
	add_child(actions)
	_resume_button = _add_button(actions, "繼續", 88)
	_resume_button.name = "ResumeButton"
	_resume_button.pressed.connect(_request_resume)
	var resume_style := StyleBoxFlat.new()
	resume_style.bg_color = Color(0.22, 0.49, 0.77, 1)
	resume_style.corner_radius_top_left = 12
	resume_style.corner_radius_top_right = 12
	resume_style.corner_radius_bottom_left = 12
	resume_style.corner_radius_bottom_right = 12
	_resume_button.add_theme_stylebox_override("normal", resume_style)
	var resume_hover_style := StyleBoxFlat.new()
	resume_hover_style.bg_color = Color(0.30, 0.59, 0.88, 1)
	resume_hover_style.corner_radius_top_left = 12
	resume_hover_style.corner_radius_top_right = 12
	resume_hover_style.corner_radius_bottom_left = 12
	resume_hover_style.corner_radius_bottom_right = 12
	_resume_button.add_theme_stylebox_override("hover", resume_hover_style)
	var settings_button := _add_button(actions, "遊戲設定")
	settings_button.name = "SettingsButton"
	settings_button.pressed.connect(_open_settings_screen)
	var restart_button := _add_button(actions, "重新開始")
	restart_button.name = "RestartButton"
	restart_button.pressed.connect(_show_confirmation.bind("restart"))
	var song_select_button := _add_button(actions, "返回選歌")
	song_select_button.name = "SongSelectButton"
	song_select_button.pressed.connect(_show_confirmation.bind("song_select"))
	var menu_button := _add_button(actions, "返回主選單")
	menu_button.name = "MenuButton"
	menu_button.pressed.connect(_show_confirmation.bind("menu"))

	# right column: settings
	var settings := VBoxContainer.new()
	settings.position = Vector2(620, 188)
	settings.size = Vector2(520, 440)
	settings.add_theme_constant_override("separation", 16)
	add_child(settings)
	var row := _add_slider(settings, "音樂音量", 0.0, 1.0, 0.05)
	_music_slider = row[0]
	_music_value = row[1]
	row = _add_slider(settings, "打擊音效音量", 0.0, 1.0, 0.05)
	_sfx_slider = row[0]
	_sfx_value = row[1]
	row = _add_slider(settings, "音符速度", GameSettings.SPEED_MIN, GameSettings.SPEED_MAX, 0.1)
	_speed_slider = row[0]
	_speed_value = row[1]
	_refresh()
	_music_slider.value_changed.connect(_on_music)
	_sfx_slider.value_changed.connect(_on_sfx)
	_speed_slider.value_changed.connect(_on_speed)
	visible = false
	_build_confirmation_overlay()
	UIPreferences.add_companion_button(
		self,
		Rect2(1160, 420, 104, 140),
		"休息一下也沒關係。",
		Rect2(900, 640, 320, 72),
		Callable(self, "_on_companion_hint_requested")
	)
	UIPreferences.apply_to_scene(self)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if _confirmation_layer.visible:
			_cancel_confirmation()
			return
		if is_instance_valid(_settings_screen):
			_close_settings_screen()
			return
		_request_resume()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:   # Android back button
		if _confirmation_layer.visible:
			_cancel_confirmation()
			return
		if is_instance_valid(_settings_screen):
			_close_settings_screen()
			return
		_request_resume()


func _request_resume() -> void:
	if _confirmation_layer.visible or is_instance_valid(_settings_screen):
		return
	# deferred so the HUD, which sees the same ESC/back event, cannot re-pause at once
	UIPreferences.transition(self, func() -> void:
		resume_requested.emit.call_deferred()
	)


# ---- UIPort --------------------------------------------------------------------------

func set_paused(paused: bool) -> void:
	if paused:
		_refresh()
		UIPreferences.show_important_hint(
			self,
			"pause",
			"您可以休息一下，準備好再繼續。",
			Rect2(620, 140, 520, 48)
		)
	elif _confirmation_layer.visible:
		_cancel_confirmation()
	if not paused and is_instance_valid(_settings_screen):
		_close_settings_screen()
	if not paused and visible:
		GameSettings.save_settings()
	visible = paused
	if paused:
		UIAnimationManager.show_with_fade(self)


# ---- settings ------------------------------------------------------------------------

func _refresh() -> void:
	_music_slider.set_value_no_signal(GameSettings.music_volume)
	_sfx_slider.set_value_no_signal(GameSettings.sfx_volume)
	_speed_slider.set_value_no_signal(GameSettings.note_speed)
	_update_labels()


func _update_labels() -> void:
	_music_value.text = "%d%%" % roundi(GameSettings.music_volume * 100.0)
	_sfx_value.text = "%d%%" % roundi(GameSettings.sfx_volume * 100.0)
	_speed_value.text = "%.1fx" % GameSettings.note_speed


func _on_music(v: float) -> void:
	GameSettings.music_volume = v
	AudioManager.set_music_volume(v)
	GameSettings.save_settings()
	_update_labels()


func _on_sfx(v: float) -> void:
	GameSettings.sfx_volume = v
	AudioManager.set_sfx_volume(v)
	AudioManager.play_sfx("hit")      # preview the new volume
	GameSettings.save_settings()
	_update_labels()


func _on_speed(v: float) -> void:
	GameSettings.note_speed = v
	GameSettings.save_settings()
	_update_labels()


func _open_settings_screen() -> void:
	if is_instance_valid(_settings_screen) or _confirmation_layer.visible:
		return
	var screen := SETTINGS_SCENE.instantiate() as UIPort
	if screen == null:
		push_error("Could not instantiate Settings Screen")
		return
	_settings_screen = screen
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.z_index = 20
	add_child(screen)
	var back_button := screen.get_node("Background/CenterContainer/Panel/Content/BackButton") as Button
	back_button.text = "返回暫停選單"
	screen.menu_requested.connect(_close_settings_screen)


func _close_settings_screen() -> void:
	if not is_instance_valid(_settings_screen):
		return
	var screen := _settings_screen
	_settings_screen = null
	screen.visible = false
	screen.queue_free()
	_refresh()
	UIPreferences.apply_to_scene(self)


func _build_confirmation_overlay() -> void:
	_confirmation_layer = Control.new()
	_confirmation_layer.name = "ConfirmationLayer"
	_confirmation_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirmation_layer.z_index = 100
	_confirmation_layer.visible = false
	add_child(_confirmation_layer)

	var backdrop := ColorRect.new()
	backdrop.name = "ModalBackdrop"
	backdrop.color = Color(0.0, 0.0, 0.0, 0.72)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirmation_layer.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirmation_layer.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "ConfirmationPanel"
	panel.custom_minimum_size = Vector2(920, 340)
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	_confirmation_title = Label.new()
	_confirmation_title.name = "ConfirmationTitle"
	_confirmation_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirmation_title.custom_minimum_size = Vector2(0, 56)
	_confirmation_title.add_theme_font_size_override("font_size", 36)
	content.add_child(_confirmation_title)

	_confirmation_message = Label.new()
	_confirmation_message.name = "ConfirmationMessage"
	_confirmation_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirmation_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirmation_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_confirmation_message.custom_minimum_size = Vector2(0, 104)
	_confirmation_message.add_theme_font_size_override("font_size", 30)
	content.add_child(_confirmation_message)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	content.add_child(buttons)
	_confirmation_cancel_button = _add_button(buttons, "取消", 76)
	_confirmation_cancel_button.name = "CancelButton"
	_confirmation_cancel_button.pressed.connect(_cancel_confirmation)
	_confirmation_confirm_button = _add_button(buttons, "", 76)
	_confirmation_confirm_button.name = "ConfirmButton"
	_confirmation_confirm_button.pressed.connect(_confirm_confirmation)


func _show_confirmation(action: String) -> void:
	if _confirmation_layer.visible or is_instance_valid(_settings_screen):
		return
	match action:
		"restart":
			_confirmation_title.text = "重新開始遊戲？"
			_confirmation_message.text = "目前遊戲進度將會重置，確定要重新開始嗎？"
			_confirmation_confirm_button.text = "確定重新開始"
		"song_select":
			_confirmation_title.text = "返回選歌畫面？"
			_confirmation_message.text = "返回選歌畫面後，目前的遊戲進度將會結束，確定要離開嗎？"
			_confirmation_confirm_button.text = "確定返回選歌"
		"menu":
			_confirmation_title.text = "返回主選單？"
			_confirmation_message.text = "目前遊戲進度將會結束，確定要返回主選單嗎？"
			_confirmation_confirm_button.text = "確定返回主選單"
		_:
			push_error("Unknown pause confirmation action: %s" % action)
			return
	_pending_confirmation = action
	_confirmation_layer.visible = true
	UIPreferences.apply_to_scene(self)
	_confirmation_cancel_button.grab_focus()


func _cancel_confirmation() -> void:
	if not _confirmation_layer.visible:
		return
	_pending_confirmation = ""
	_confirmation_layer.visible = false


func _confirm_confirmation() -> void:
	if _pending_confirmation.is_empty():
		return
	var action := _pending_confirmation
	_pending_confirmation = ""
	_confirmation_layer.visible = false
	UIPreferences.transition(self, func() -> void:
		match action:
			"restart":
				restart_requested.emit()
			"song_select":
				song_select_requested.emit()
			"menu":
				menu_requested.emit()
	)


func _on_companion_hint_requested() -> void:
	UIPreferences.show_hint(
		self,
		"休息一下也沒關係。",
		Rect2(900, 640, 320, 72)
	)


# ---- widgets -------------------------------------------------------------------------

func _add_button(parent: Control, text: String, min_height: float = 72.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380, min_height)
	b.add_theme_font_size_override("font_size", 32)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.23, 0.34, 1)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	b.add_theme_stylebox_override("normal", style)
	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.23, 0.33, 0.47, 1)
	hover_style.corner_radius_top_left = 12
	hover_style.corner_radius_top_right = 12
	hover_style.corner_radius_bottom_left = 12
	hover_style.corner_radius_bottom_right = 12
	b.add_theme_stylebox_override("hover", hover_style)
	parent.add_child(b)
	b.pressed.connect(UIPreferences.play_button_sound)
	return b


func _add_slider(parent: Control, text: String, lo: float, hi: float, step: float) -> Array:
	var head := HBoxContainer.new()
	parent.add_child(head)
	var name_label := Label.new()
	name_label.text = text
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 30)
	head.add_child(name_label)
	var value_label := Label.new()
	value_label.add_theme_font_size_override("font_size", 30)
	head.add_child(value_label)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(520, 64)   # large track for easier touch control
	parent.add_child(s)
	return [s, value_label]
