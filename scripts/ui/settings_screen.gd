
extends UIPort

const CATEGORY_DATA := [
	{"id": "display", "label": "畫面", "title": "畫面設定", "description": "調整文字大小、配色與非必要動畫。"},
	{"id": "guide", "label": "角色引導", "title": "角色與引導", "description": "依分類瀏覽 30 種角色；支援的叫聲可在選取時預覽。"},
	{"id": "audio", "label": "聲音", "title": "聲音設定", "description": "音量變更立即生效並保存；總靜音不會清除原本音量。"},
	{"id": "haptics", "label": "震動", "title": "手機震動", "description": "震動預設關閉，僅在支援的 Android 裝置上測試。"},
	{"id": "accessibility", "label": "輔助", "title": "輔助功能", "description": "長者友善模式會暫時套用易讀設定，關閉後恢復您的自訂選擇。"}
]

@onready var category_row: VBoxContainer = $Background/CenterContainer/Panel/Content/Workspace/CategoryPanel/CategoryRow
@onready var page_title: Label = $Background/CenterContainer/Panel/Content/Workspace/RightContent/PageTitle
@onready var page_description: Label = $Background/CenterContainer/Panel/Content/Workspace/RightContent/PageDescription
@onready var page_scroll: ScrollContainer = $Background/CenterContainer/Panel/Content/Workspace/RightContent/PageScroll
@onready var page_content: VBoxContainer = $Background/CenterContainer/Panel/Content/Workspace/RightContent/PageScroll/PageContent
@onready var senior_mode_toggle: CheckButton = $Background/CenterContainer/Panel/Content/QuickAccess/SeniorModeToggle
@onready var back_button: Button = $Background/CenterContainer/Panel/Content/BackButton
@onready var legacy_music_slider: HSlider = $Background/CenterContainer/Panel/Content/MusicContainer/MusicSlider
@onready var legacy_music_value: Label = $Background/CenterContainer/Panel/Content/MusicValue
@onready var legacy_sfx_slider: HSlider = $Background/CenterContainer/Panel/Content/SFXContainer/SFXSlider
@onready var legacy_sfx_value: Label = $Background/CenterContainer/Panel/Content/SFXValue

var music_volume: float = 0.8
var sfx_volume: float = 0.8
var _category_buttons: Dictionary = {}
var _toggle_buttons: Dictionary = {}
var _font_buttons: Array[Button] = []
var _theme_buttons: Array[Button] = []
var _animation_buttons: Array[Button] = []
var _haptics_buttons: Array[Button] = []
var _background_music_buttons: Array[Button] = []
var _background_music_track_ids: Array[String] = []
var _background_music_labels: Array[String] = []
var _current_category := "display"
var _confirmation_dialog: ConfirmationDialog


func _ready() -> void:
	GameSettings.load_settings()
	legacy_music_slider.set_value_no_signal(GameSettings.music_volume * 100.0)
	legacy_sfx_slider.set_value_no_signal(GameSettings.sfx_volume * 100.0)
	legacy_music_value.text = "%d%%" % roundi(GameSettings.music_volume * 100.0)
	legacy_sfx_value.text = "%d%%" % roundi(GameSettings.sfx_volume * 100.0)
	_build_category_buttons()
	_build_confirmation_dialog()
	senior_mode_toggle.set_pressed_no_signal(GameSettings.senior_friendly_mode)
	senior_mode_toggle.text = "模式：開啟" if GameSettings.senior_friendly_mode else "模式：關閉"
	senior_mode_toggle.toggled.connect(_on_senior_mode_toggled)
	back_button.text = "返回主選單"
	back_button.pressed.connect(_on_back_pressed)
	_apply_audio_settings()
	_apply_ui_preferences()
	_show_category(_current_category)


func _build_category_buttons() -> void:
	var group := ButtonGroup.new()
	for data in CATEGORY_DATA:
		var button := Button.new()
		button.name = "Category%s" % str(data.id).capitalize()
		button.custom_minimum_size = Vector2(0, 72)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", 28)
		button.pressed.connect(_on_category_pressed.bind(str(data.id)))
		category_row.add_child(button)
		_category_buttons[str(data.id)] = button
	_update_category_button_labels()


func _build_confirmation_dialog() -> void:
	_confirmation_dialog = ConfirmationDialog.new()
	_confirmation_dialog.title = "恢復預設設定"
	_confirmation_dialog.dialog_text = "確定要恢復所有設定的預設值嗎？此操作會立即保存。"
	_confirmation_dialog.ok_button_text = "恢復預設"
	_confirmation_dialog.cancel_button_text = "取消"
	_confirmation_dialog.confirmed.connect(_reset_settings)
	add_child(_confirmation_dialog)


func _on_category_pressed(category: String) -> void:
	UIPreferences.play_button_sound()
	_show_category(category)


func _show_category(category: String) -> void:
	_current_category = category
	for child in page_content.get_children():
		page_content.remove_child(child)
		child.queue_free()
	_font_buttons.clear()
	_theme_buttons.clear()
	_animation_buttons.clear()
	_haptics_buttons.clear()
	_background_music_buttons.clear()
	_background_music_track_ids.clear()
	_background_music_labels.clear()
	_toggle_buttons.clear()

	var data: Dictionary = {}
	for item in CATEGORY_DATA:
		if item.id == category:
			data = item
			break
	page_title.text = str(data.get("title", "遊戲設定"))
	page_description.text = str(data.get("description", ""))
	match category:
		"display":
			_build_display_page()
		"guide":
			_build_guide_page()
		"audio":
			_build_audio_page()
		"haptics":
			_build_haptics_page()
		"accessibility":
			_build_accessibility_page()
	_update_category_button_labels()
	_apply_ui_preferences()


func _apply_ui_preferences() -> void:
	UIPreferences.apply_to_scene(self)
	var panel := $Background/CenterContainer/Panel as PanelContainer
	var current_style := panel.get_theme_stylebox("panel")
	if current_style is StyleBoxFlat:
		var compact_style := (current_style as StyleBoxFlat).duplicate() as StyleBoxFlat
		compact_style.content_margin_top = 8.0
		compact_style.content_margin_bottom = 8.0
		panel.add_theme_stylebox_override("panel", compact_style)
	_style_character_cards()


func _build_display_page() -> void:
	_add_section_title("字體大小")
	_font_buttons = _add_choice_row(
		["小 90%", "標準 100%", "大 115%", "特大 130%"],
		GameSettings.font_size_index,
		Callable(self, "_on_font_size_selected"),
		28
	)
	_add_section_title("配色主題")
	_theme_buttons = _add_choice_row(
		["標準主題", "高對比", "暖色主題"],
		_theme_index(GameSettings.color_theme),
		Callable(self, "_on_theme_selected"),
		30
	)
	_add_section_title("動畫效果")
	_animation_buttons = _add_choice_row(
		["完整動畫", "簡化動畫", "關閉非必要動畫"],
		_animation_index(GameSettings.animation_mode),
		Callable(self, "_on_animation_selected"),
		27
	)
	if GameSettings.senior_friendly_mode:
		_add_note("長者友善模式目前暫時套用大字、高對比與簡化動畫；上方選項會在關閉後恢復。")


func _build_guide_page() -> void:
	_add_section_title("選擇角色")
	_refresh_character_grid()
	_add_note("點選角色卡片即可選擇並試聽；也可使用卡片上的試聽按鈕。")
	var stop_animal_button := Button.new()
	stop_animal_button.name = "StopAnimalPreviewButton"
	stop_animal_button.text = "停止叫聲"
	stop_animal_button.custom_minimum_size = Vector2(280, 64)
	stop_animal_button.pressed.connect(_on_stop_animal_preview_pressed)
	stop_animal_button.pressed.connect(UIPreferences.play_button_sound)
	page_content.add_child(stop_animal_button)
	_add_toggle("角色文字引導", GameSettings.guide_enabled, "guide_enabled")
	_add_toggle("自動顯示提示", GameSettings.automatic_hints_enabled, "automatic_hints_enabled")
	_add_toggle("重要操作時顯示提示", GameSettings.important_hints_enabled, "important_hints_enabled")
	_add_toggle("顯示文字提示", GameSettings.subtitles_enabled, "subtitles_enabled")
	_add_toggle("點擊角色重播提示", GameSettings.replay_hint_enabled, "replay_hint_enabled")
	var replay_button := Button.new()
	replay_button.name = "ReplayHintButton"
	replay_button.text = "重播上次提示"
	replay_button.custom_minimum_size = Vector2(360, 72)
	replay_button.disabled = (
		not GameSettings.effective_guide_enabled()
		or not GameSettings.replay_hint_enabled
		or not GameSettings.subtitles_enabled
	)
	replay_button.pressed.connect(_on_replay_hint_pressed)
	replay_button.pressed.connect(UIPreferences.play_button_sound)
	page_content.add_child(replay_button)
	var voice_toggle := _add_toggle("角色語音引導", GameSettings.voice_enabled, "voice_enabled")
	voice_toggle.disabled = true
	_add_note("目前沒有角色語音素材；語音引導暫停提供，文字提示仍可使用。")
	_add_note("主選單、選歌、遊戲開始、暫停及結算提示不會阻擋操作，並會避免重複顯示。")


func _refresh_character_grid() -> void:
	var grid := page_content.get_node_or_null("CharacterSelectionGrid") as GridContainer
	if grid == null:
		grid = GridContainer.new()
		grid.name = "CharacterSelectionGrid"
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		page_content.add_child(grid)
	grid.columns = 4
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()

	for character in UIPreferences.CHARACTER_CATALOG:
		var character_path := str(character.path)
		if not ResourceLoader.exists(character_path):
			push_error("Character image not found: " + character_path)
			continue
		var character_texture := load(character_path) as Texture2D
		if character_texture == null:
			push_error("Could not load character image: " + character_path)
			continue
		var character_id := str(character.id)
		var selected := UIPreferences.selected_character_id() == character_id
		var card := Button.new()
		card.name = "CharacterCard_%s" % character_id
		card.custom_minimum_size = Vector2(0, 164)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.tooltip_text = "選擇%s，或按卡片內的按鈕試聽叫聲" % str(character.label)
		card.pressed.connect(_on_character_selected.bind(character_id))
		card.pressed.connect(UIPreferences.play_button_sound)
		grid.add_child(card)
		var card_content := VBoxContainer.new()
		card_content.name = "CardContent"
		card_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_content.add_theme_constant_override("separation", 2)
		card.add_child(card_content)
		var image := TextureRect.new()
		image.name = "CharacterImage"
		image.custom_minimum_size = Vector2(0, 62)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.texture = character_texture
		card_content.add_child(image)

		var name_row := HBoxContainer.new()
		name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_row.custom_minimum_size = Vector2(0, 30)
		name_row.add_theme_constant_override("separation", 4)
		card_content.add_child(name_row)
		var name_label := Label.new()
		name_label.name = "CharacterName"
		name_label.text = str(character.label)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.add_theme_font_size_override("font_size", 23)
		name_row.add_child(name_label)
		var selected_label := Label.new()
		selected_label.name = "SelectedIndicator"
		selected_label.text = "✓ 已選" if selected else ""
		selected_label.custom_minimum_size = Vector2(48, 0)
		selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		selected_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		selected_label.add_theme_font_size_override("font_size", 17)
		name_row.add_child(selected_label)
		var preview_button := Button.new()
		preview_button.name = "PreviewSoundButton"
		preview_button.text = "試聽叫聲"
		preview_button.custom_minimum_size = Vector2(0, 44)
		preview_button.add_theme_font_size_override("font_size", 20)
		preview_button.pressed.connect(_on_character_preview_pressed.bind(character_id))
		preview_button.pressed.connect(UIPreferences.play_button_sound)
		card_content.add_child(preview_button)


func _build_audio_page() -> void:
	_add_toggle("總音量靜音", GameSettings.master_muted, "master_muted")
	_add_section_title("選單背景音樂")
	_add_toggle("背景音樂", GameSettings.background_music_enabled, "background_music_enabled")
	var music_catalog := AudioManager.get_background_music_catalog()
	for track in music_catalog:
		_background_music_labels.append(str(track.label))
		_background_music_track_ids.append(str(track.id))
	if not _background_music_labels.is_empty():
		var selected_track := _background_music_track_ids.find(GameSettings.selected_background_music)
		if selected_track < 0:
			selected_track = 0
		_background_music_buttons = _add_choice_row(
			_background_music_labels,
			selected_track,
			Callable(self, "_on_background_music_selected"),
			24
		)
		_add_volume_slider(
			"背景音樂音量",
			GameSettings.background_music_volume,
			Callable(self, "_on_background_music_volume_changed")
		)
		var stop_preview_button := Button.new()
		stop_preview_button.text = "停止試聽"
		stop_preview_button.custom_minimum_size = Vector2(280, 72)
		stop_preview_button.add_theme_font_size_override("font_size", 26)
		stop_preview_button.pressed.connect(_on_stop_background_music_pressed)
		stop_preview_button.pressed.connect(UIPreferences.play_button_sound)
		page_content.add_child(stop_preview_button)
	else:
		_add_note("目前沒有可載入的背景音樂檔案。")
	_add_section_title("動物叫聲")
	_add_toggle("動物叫聲", GameSettings.animal_sounds_enabled, "animal_sounds_enabled")
	_add_volume_slider(
		"動物叫聲音量",
		GameSettings.animal_sounds_volume,
		Callable(self, "_on_animal_sounds_volume_changed")
	)
	_add_note("小狗、牛、山羊、馬、貓頭鷹、豬、猴子及雞有各自的叫聲；其他角色不會播放替代音效。")
	_add_section_title("遊戲歌曲")
	_add_toggle("遊戲音樂", GameSettings.music_enabled, "music_enabled")
	_add_volume_slider("遊戲音樂音量", GameSettings.music_volume, Callable(self, "_on_music_volume_changed"))
	_add_note("選單背景音樂會在節奏遊戲或自由演奏期間停止，避免干擾遊戲音訊。")
	_add_section_title("按鍵音效")
	_add_toggle("按鍵音效", GameSettings.button_sound_enabled, "button_sound_enabled")
	_add_volume_slider("按鍵音效音量", GameSettings.button_sound_volume, Callable(self, "_on_button_volume_changed"))
	_add_section_title("遊戲判定音效")
	_add_toggle("判定音效", GameSettings.judgement_sound_enabled, "judgement_sound_enabled")
	_add_volume_slider("判定音效音量", GameSettings.sfx_volume, Callable(self, "_on_sfx_volume_changed"))
	_add_section_title("結算提示音")
	var results_sound_toggle := _add_toggle(
		"結算提示音",
		GameSettings.results_sound_enabled,
		"results_sound_enabled"
	)
	results_sound_toggle.disabled = true
	var results_sound_slider := _add_volume_slider(
		"結算提示音音量",
		GameSettings.results_sound_volume,
		Callable(self, "_on_results_sound_volume_changed")
	)
	results_sound_slider.editable = false
	_add_note("目前沒有授權可確認的結算音效素材；此功能暫停提供，不會播放佔位音效。")
	_add_section_title("角色語音")
	var voice_notice := _add_note("目前沒有角色語音素材；語音設定先保留，文字提示仍可使用。")
	var voice_slider := _add_volume_slider("角色語音音量", GameSettings.voice_volume, Callable(self, "_on_voice_volume_changed"))
	voice_slider.editable = false
	voice_notice.add_theme_color_override("font_color", Color(0.75, 0.81, 0.88, 1))


func _build_haptics_page() -> void:
	_add_toggle("開啟手機震動回饋", GameSettings.haptics_enabled, "haptics_enabled")
	_add_section_title("震動強度")
	_haptics_buttons = _add_choice_row(
		["低", "中", "高"],
		_haptics_index(GameSettings.haptics_strength),
		Callable(self, "_on_haptics_strength_selected"),
		32
	)
	_add_note("Perfect 會輕微震動，Miss 會短促震動；Great 不震動。桌面版自動略過。")
	_add_note("Godot Android 匯出需啟用 VIBRATE 權限；目前專案沒有 Android 匯出預設，尚待實機驗證。")
	var test_button := Button.new()
	test_button.text = "測試震動"
	test_button.custom_minimum_size = Vector2(320, 76)
	test_button.pressed.connect(_on_test_haptics_pressed)
	page_content.add_child(test_button)


func _build_accessibility_page() -> void:
	_add_note("長者友善模式會暫時套用特大字、高對比、簡化動畫、文字引導及較大操作區；不更改聲音或震動。")
	_add_toggle("較大的觸控操作區", GameSettings.large_touch_targets, "large_touch_targets")
	_add_toggle("觸控波紋效果", GameSettings.touch_effects_enabled, "touch_effects_enabled")
	var reset_button := Button.new()
	reset_button.text = "恢復預設設定"
	reset_button.custom_minimum_size = Vector2(360, 76)
	reset_button.pressed.connect(_on_reset_requested)
	page_content.add_child(reset_button)


func _add_section_title(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(0, 42)
	label.add_theme_font_size_override("font_size", 32)
	page_content.add_child(label)


func _add_note(text: String) -> Label:
	return _add_label_to(page_content, text, 28, false)


func _add_label_to(parent: Control, text: String, font_size: int, centered: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	if centered:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _add_choice_row(labels: Array[String], selected: int, callback: Callable, font_size: int) -> Array[Button]:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	page_content.add_child(row)
	var group := ButtonGroup.new()
	var buttons: Array[Button] = []
	for index in labels.size():
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 72)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.toggle_mode = true
		button.button_group = group
		button.add_theme_font_size_override("font_size", font_size)
		button.pressed.connect(_on_option_selected.bind(callback, index))
		row.add_child(button)
		buttons.append(button)
	_sync_choice_buttons(buttons, labels, selected)
	return buttons


func _add_toggle(text: String, value: bool, key: String) -> CheckButton:
	var toggle := CheckButton.new()
	toggle.text = "%s：%s" % [text, "開" if value else "關"]
	toggle.button_pressed = value
	toggle.custom_minimum_size = Vector2(360, 64)
	toggle.add_theme_font_size_override("font_size", 28)
	toggle.set_meta("setting_label", text)
	_toggle_buttons[key] = toggle
	toggle.toggled.connect(_on_toggle_changed.bind(key))
	page_content.add_child(toggle)
	return toggle


func _add_volume_slider(text: String, value: float, callback: Callable) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(240, 40)
	label.add_theme_font_size_override("font_size", 28)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = value * 100.0
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(400, 64)
	row.add_child(slider)
	var value_label := Label.new()
	value_label.text = "%d%%" % roundi(value * 100.0)
	value_label.custom_minimum_size = Vector2(84, 40)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 28)
	row.add_child(value_label)
	slider.value_changed.connect(_on_volume_slider_changed.bind(callback, value_label))
	page_content.add_child(row)
	return slider


func _on_option_selected(callback: Callable, index: int) -> void:
	UIPreferences.play_button_sound()
	callback.call(index)


func _sync_choice_buttons(buttons: Array[Button], labels: Array[String], selected: int) -> void:
	for index in buttons.size():
		buttons[index].button_pressed = index == selected
		buttons[index].text = ("✓ " if index == selected else "") + labels[index]


func _update_category_button_labels() -> void:
	for data in CATEGORY_DATA:
		var category := str(data.id)
		var button: Button = _category_buttons.get(category)
		if button == null:
			continue
		button.set_pressed_no_signal(category == _current_category)
		button.text = ("✓ " if category == _current_category else "") + str(data.label)


func _on_font_size_selected(index: int) -> void:
	GameSettings.font_size_index = clampi(index, 0, GameSettings.FONT_SCALES.size() - 1)
	GameSettings.save_settings()
	_sync_choice_buttons(_font_buttons, ["小 90%", "標準 100%", "大 115%", "特大 130%"], GameSettings.font_size_index)
	_apply_ui_preferences()


func _on_theme_selected(index: int) -> void:
	var choices := ["standard", "high_contrast", "warm"]
	GameSettings.color_theme = choices[clampi(index, 0, choices.size() - 1)]
	GameSettings.save_settings()
	_sync_choice_buttons(_theme_buttons, ["標準主題", "高對比", "暖色主題"], index)
	_apply_ui_preferences()


func _on_animation_selected(index: int) -> void:
	var choices := ["full", "reduced", "off"]
	GameSettings.animation_mode = choices[clampi(index, 0, choices.size() - 1)]
	GameSettings.save_settings()
	_sync_choice_buttons(_animation_buttons, ["完整動畫", "簡化動畫", "關閉非必要動畫"], index)
	_apply_ui_preferences()


func _on_haptics_strength_selected(index: int) -> void:
	var choices := ["low", "medium", "high"]
	GameSettings.haptics_strength = choices[clampi(index, 0, choices.size() - 1)]
	GameSettings.save_settings()
	_sync_choice_buttons(_haptics_buttons, ["低", "中", "高"], index)


func _on_senior_mode_toggled(enabled: bool) -> void:
	UIPreferences.play_button_sound()
	GameSettings.senior_friendly_mode = enabled
	senior_mode_toggle.text = "模式：開啟" if enabled else "模式：關閉"
	GameSettings.save_settings()
	_apply_ui_preferences()
	if _current_category in ["display", "guide"]:
		_show_category(_current_category)


func _on_toggle_changed(enabled: bool, key: String) -> void:
	UIPreferences.play_button_sound()
	var toggle: CheckButton = _toggle_buttons.get(key)
	if toggle != null:
		toggle.text = "%s：%s" % [str(toggle.get_meta("setting_label")), "開" if enabled else "關"]
	match key:
		"guide_enabled":
			GameSettings.guide_enabled = enabled
		"animal_sounds_enabled":
			GameSettings.animal_sounds_enabled = enabled
		"results_sound_enabled":
			GameSettings.results_sound_enabled = enabled
		"automatic_hints_enabled":
			GameSettings.automatic_hints_enabled = enabled
		"important_hints_enabled":
			GameSettings.important_hints_enabled = enabled
		"subtitles_enabled":
			GameSettings.subtitles_enabled = enabled
		"replay_hint_enabled":
			GameSettings.replay_hint_enabled = enabled
		"music_enabled":
			GameSettings.music_enabled = enabled
		"background_music_enabled":
			GameSettings.background_music_enabled = enabled
		"button_sound_enabled":
			GameSettings.button_sound_enabled = enabled
		"judgement_sound_enabled":
			GameSettings.judgement_sound_enabled = enabled
		"master_muted":
			GameSettings.master_muted = enabled
		"haptics_enabled":
			GameSettings.haptics_enabled = enabled
		"large_touch_targets":
			GameSettings.large_touch_targets = enabled
		"touch_effects_enabled":
			GameSettings.touch_effects_enabled = enabled
		"voice_enabled":
			GameSettings.voice_enabled = enabled
	if key in ["animal_sounds_enabled", "master_muted"] and (
		GameSettings.master_muted or not GameSettings.animal_sounds_enabled
	):
		AudioManager.stop_animal_sound()
	_apply_audio_settings()
	if key == "background_music_enabled":
		AudioManager.sync_background_music()
	GameSettings.save_settings()
	_apply_ui_preferences()
	if _current_category in ["audio", "guide"]:
		_show_category(_current_category)


func _on_volume_slider_changed(value: float, callback: Callable, value_label: Label) -> void:
	value_label.text = "%d%%" % roundi(value)
	callback.call(value)


func _on_music_volume_changed(value: float) -> void:
	music_volume = value / 100.0
	legacy_music_slider.set_value_no_signal(value)
	legacy_music_value.text = "%d%%" % roundi(value)
	GameSettings.music_volume = music_volume
	AudioManager.set_music_volume(music_volume)
	GameSettings.save_settings()


func _on_background_music_selected(index: int) -> void:
	if index < 0 or index >= _background_music_track_ids.size():
		return
	GameSettings.selected_background_music = _background_music_track_ids[index]
	GameSettings.save_settings()
	_sync_choice_buttons(
		_background_music_buttons,
		_background_music_labels,
		index
	)
	AudioManager.play_background_music_preview(GameSettings.selected_background_music)


func _on_background_music_volume_changed(value: float) -> void:
	GameSettings.background_music_volume = value / 100.0
	AudioManager.set_background_music_volume(GameSettings.background_music_volume)
	GameSettings.save_settings()


func _on_stop_background_music_pressed() -> void:
	AudioManager.stop_background_music()


func _on_sfx_volume_changed(value: float) -> void:
	sfx_volume = value / 100.0
	legacy_sfx_slider.set_value_no_signal(value)
	legacy_sfx_value.text = "%d%%" % roundi(value)
	GameSettings.sfx_volume = sfx_volume
	AudioManager.set_sfx_volume(sfx_volume)
	GameSettings.save_settings()


func _on_animal_sounds_volume_changed(value: float) -> void:
	GameSettings.animal_sounds_volume = value / 100.0
	AudioManager.set_animal_sound_volume(GameSettings.animal_sounds_volume)
	GameSettings.save_settings()


func _on_button_volume_changed(value: float) -> void:
	GameSettings.button_sound_volume = value / 100.0
	AudioManager.set_ui_sfx_volume(GameSettings.button_sound_volume)
	GameSettings.save_settings()


func _on_voice_volume_changed(value: float) -> void:
	GameSettings.voice_volume = value / 100.0
	GameSettings.save_settings()


func _on_results_sound_volume_changed(value: float) -> void:
	GameSettings.results_sound_volume = value / 100.0
	GameSettings.save_settings()


func _apply_audio_settings() -> void:
	AudioManager.set_music_volume(GameSettings.music_volume)
	AudioManager.set_background_music_volume(GameSettings.background_music_volume)
	AudioManager.set_sfx_volume(GameSettings.sfx_volume)
	AudioManager.set_ui_sfx_volume(GameSettings.button_sound_volume)
	AudioManager.set_animal_sound_volume(GameSettings.animal_sounds_volume)


func _on_character_selected(character_id: String) -> void:
	GameSettings.selected_character = character_id
	GameSettings.save_settings()
	AudioManager.preview_animal_sound(character_id)
	_refresh_character_grid()
	page_scroll.scroll_vertical = 0
	_apply_ui_preferences()


func _on_character_preview_pressed(character_id: String) -> void:
	AudioManager.preview_animal_sound(character_id)


func _on_stop_animal_preview_pressed() -> void:
	AudioManager.stop_animal_sound()


func _style_character_cards() -> void:
	if _current_category != "guide":
		return
	for character in UIPreferences.CHARACTER_CATALOG:
		var card := page_content.get_node_or_null("CharacterSelectionGrid/CharacterCard_%s" % str(character.id)) as Button
		if card == null:
			continue
		var selected := UIPreferences.selected_character_id() == str(character.id)
		for state in ["normal", "hover", "pressed", "focus"]:
			var current_style := card.get_theme_stylebox(state)
			if not current_style is StyleBoxFlat:
				continue
			var selection_style := (current_style as StyleBoxFlat).duplicate() as StyleBoxFlat
			selection_style.set_border_width_all(5 if selected else 2)
			card.add_theme_stylebox_override(state, selection_style)


func _on_replay_hint_pressed() -> void:
	UIPreferences.play_button_sound()
	var message := UIPreferences.get_last_hint()
	page_description.text = message if not message.is_empty() else "目前沒有可重播的提示。"


func _on_test_haptics_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.vibrate("test")


func _on_reset_requested() -> void:
	UIPreferences.play_button_sound()
	_confirmation_dialog.popup_centered()


func _reset_settings() -> void:
	GameSettings.reset_settings()
	AudioManager.stop_animal_sound()
	_apply_audio_settings()
	AudioManager.sync_background_music()
	senior_mode_toggle.set_pressed_no_signal(GameSettings.senior_friendly_mode)
	senior_mode_toggle.text = "模式：關閉"
	_show_category(_current_category)


func _on_back_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		menu_requested.emit()
	)


func _theme_index(value: String) -> int:
	return ["standard", "high_contrast", "warm"].find(value)


func _animation_index(value: String) -> int:
	return ["full", "reduced", "off"].find(value)


func _haptics_index(value: String) -> int:
	return ["low", "medium", "high"].find(value)
