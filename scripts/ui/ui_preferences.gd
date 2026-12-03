class_name UIPreferences
extends RefCounted

const UI_ANIMATION_MANAGER := preload("res://scripts/ui/ui_animation_manager.gd")
const FONT_SIZE_META := "ui_base_font_size"
const MIN_SIZE_META := "ui_base_minimum_size"
const PRESERVE_BUTTON_STYLE_META := "ui_preserve_button_style"

const DEFAULT_CHARACTER_ID := "dog"
const CHARACTER_CATALOG := [
	{"id": "dog", "label": "狗狗", "path": "res://assets/characters/dog.png"},
	{"id": "cow", "label": "牛", "path": "res://assets/characters/cow.png"},
	{"id": "goat", "label": "山羊", "path": "res://assets/characters/goat.png"},
	{"id": "horse", "label": "馬", "path": "res://assets/characters/horse.png"},
	{"id": "owl", "label": "貓頭鷹", "path": "res://assets/characters/owl.png"},
	{"id": "pig", "label": "豬", "path": "res://assets/characters/pig.png"},
	{"id": "monkey", "label": "猴子", "path": "res://assets/characters/monkey.png"},
]

static var _shown_hints: Dictionary = {}
static var _last_hint := ""
static var _active_hint: PanelContainer
static var _animal_greeting_played := false


static func apply_to_scene(root: Control) -> void:
	var colors := _palette(GameSettings.effective_color_theme())
	_apply_control(root, colors, GameSettings.effective_font_scale(), GameSettings.effective_large_touch_targets())
	UI_ANIMATION_MANAGER.apply_to_scene(root)


static func transition(root: Control, action: Callable) -> bool:
	return UI_ANIMATION_MANAGER.transition(root, action)


static func animate_result_sequence(root: Control, groups: Array) -> void:
	UI_ANIMATION_MANAGER.animate_result_sequence(root, groups)


static func play_button_sound() -> void:
	if GameSettings.button_sound_enabled and not GameSettings.master_muted:
		AudioManager.play_sfx("button")


static func play_first_animal_greeting() -> void:
	if (
		_animal_greeting_played
		or not GameSettings.effective_guide_enabled()
		or not GameSettings.subtitles_enabled
		or not GameSettings.animal_sounds_enabled
		or GameSettings.master_muted
	):
		return
	AudioManager.play_animal_sound(selected_character_id())
	_animal_greeting_played = true


static func add_companion_button(
	root: Control,
	rect: Rect2,
	message: String,
	hint_rect: Rect2,
	on_replay: Callable
) -> Button:
	var button := Button.new()
	button.name = "CompanionButton"
	button.position = rect.position
	button.custom_minimum_size = rect.size
	button.size = rect.size
	button.tooltip_text = "點擊角色重播提示"
	button.z_index = 20
	var image := TextureRect.new()
	image.name = "CharacterImage"
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	button.add_child(image)
	var colors := _palette(GameSettings.effective_color_theme())
	button.add_theme_stylebox_override(
		"normal",
		_button_style(colors.panel, colors.border, false)
	)
	button.add_theme_stylebox_override(
		"hover",
		_button_style(colors.hover, colors.accent, false)
	)
	button.pressed.connect(func() -> void:
		if (
			not GameSettings.effective_guide_enabled()
			or not GameSettings.subtitles_enabled
			or not GameSettings.replay_hint_enabled
		):
			return
		play_button_sound()
		AudioManager.play_animal_sound(selected_character_id())
		if on_replay.is_valid():
			on_replay.call()
		elif hint_rect.size.x > 0.0:
			show_hint(root, message, hint_rect)
	)
	root.add_child(button)
	_refresh_companion_button(button)
	UI_ANIMATION_MANAGER.register_button(root, button)
	return button


static func vibrate(event: String) -> void:
	if not GameSettings.haptics_enabled or OS.get_name() != "Android":
		return
	var strength: int = int({"low": 1, "medium": 2, "high": 3}.get(GameSettings.haptics_strength, 2))
	var duration := 0
	match event:
		"perfect":
			duration = 12 * strength
		"miss":
			duration = 18 * strength
		"select":
			duration = 10 * strength
		"important", "test":
			duration = 12 * strength
	if duration > 0:
		Input.vibrate_handheld(duration)


static func show_auto_hint(root: Control, hint_id: String, message: String, rect: Rect2) -> void:
	if not GameSettings.effective_guide_enabled() or not GameSettings.subtitles_enabled:
		return
	if not GameSettings.effective_automatic_hints_enabled() or _shown_hints.has(hint_id):
		return
	_shown_hints[hint_id] = true
	show_hint(root, message, rect)


static func show_important_hint(root: Control, hint_id: String, message: String, rect: Rect2) -> void:
	if not GameSettings.effective_guide_enabled() or not GameSettings.subtitles_enabled:
		return
	if not GameSettings.effective_important_hints_enabled() or _shown_hints.has(hint_id):
		return
	_shown_hints[hint_id] = true
	show_hint(root, message, rect)


static func get_last_hint() -> String:
	return _last_hint


static func show_hint(root: Control, message: String, rect: Rect2) -> void:
	if not GameSettings.effective_guide_enabled() or not GameSettings.subtitles_enabled:
		return
	_last_hint = message
	if is_instance_valid(_active_hint):
		_active_hint.queue_free()

	var colors := _palette(GameSettings.effective_color_theme())
	var panel := PanelContainer.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.z_index = 50
	var style := StyleBoxFlat.new()
	style.bg_color = colors.panel
	style.border_color = colors.accent
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.content_margin_left = 12
	style.content_margin_top = 8
	style.content_margin_right = 12
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)

	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font_size := roundi(24.0 * GameSettings.effective_font_scale())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colors.text)
	var font := label.get_theme_font("font")
	var content_width := maxf(rect.size.x - 24.0, 1.0)
	var text_width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size).x
	var line_count := maxi(1, ceili(text_width / content_width))
	var required_height := ceilf(font.get_height(font_size) * line_count) + 16.0
	panel.size.y = maxf(rect.size.y, required_height)
	var viewport_size := root.get_viewport_rect().size
	panel.position.x = clampf(rect.position.x, 8.0, viewport_size.x - panel.size.x - 8.0)
	panel.position.y = clampf(rect.position.y, 8.0, viewport_size.y - panel.size.y - 8.0)
	panel.add_child(label)
	root.add_child(panel)
	_active_hint = panel

	var timer := root.get_tree().create_timer(5.0)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(panel):
			panel.queue_free()
	)


static func _apply_control(control: Control, colors: Dictionary, scale: float, large_targets: bool) -> void:
	if control is Button and control.name == "CompanionButton":
		_refresh_companion_button(control as Button)
	if control is ColorRect and control.name == "Background":
		(control as ColorRect).color = colors.background
	if control is Label or control is Button:
		var base_font_size: int
		if control.has_meta(FONT_SIZE_META):
			base_font_size = int(control.get_meta(FONT_SIZE_META))
		else:
			base_font_size = control.get_theme_font_size("font_size")
			control.set_meta(FONT_SIZE_META, base_font_size)
		control.add_theme_font_size_override("font_size", maxi(1, roundi(base_font_size * scale)))
		var preserve_button_style := control is Button and control.has_meta(PRESERVE_BUTTON_STYLE_META)
		if not preserve_button_style:
			var text_color: Color = colors.accent if control.name in ["Title", "PageTitle", "DifficultyTitle"] else colors.text
			control.add_theme_color_override("font_color", text_color)
		if control is Button:
			var button := control as Button
			if not preserve_button_style:
				button.add_theme_color_override("font_hover_color", colors.text)
				button.add_theme_color_override("font_pressed_color", colors.text)
				button.add_theme_color_override("font_focus_color", colors.text)
				_apply_button_style(button, colors)
			var base_minimum: Vector2
			if button.has_meta(MIN_SIZE_META):
				base_minimum = button.get_meta(MIN_SIZE_META)
			else:
				base_minimum = button.custom_minimum_size
				button.set_meta(MIN_SIZE_META, base_minimum)
			var target_minimum := base_minimum
			if large_targets:
				target_minimum.y = maxf(target_minimum.y, 80.0)
			button.custom_minimum_size = target_minimum
	elif control is PanelContainer:
		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = colors.panel
		panel_style.border_color = colors.border
		panel_style.set_border_width_all(2)
		panel_style.set_corner_radius_all(16)
		panel_style.content_margin_left = 18
		panel_style.content_margin_top = 14
		panel_style.content_margin_right = 18
		panel_style.content_margin_bottom = 14
		control.add_theme_stylebox_override("panel", panel_style)
	elif control is HSlider:
		var slider := control as HSlider
		var track_style := StyleBoxLine.new()
		track_style.color = colors.secondary
		track_style.thickness = 8
		var fill_style := StyleBoxLine.new()
		fill_style.color = colors.accent
		fill_style.thickness = 8
		var highlight_style := StyleBoxLine.new()
		highlight_style.color = colors.hover
		highlight_style.thickness = 8
		slider.add_theme_stylebox_override("slider", track_style)
		slider.add_theme_stylebox_override("grabber_area", fill_style)
		slider.add_theme_stylebox_override("grabber_area_highlight", highlight_style)
		var base_minimum: Vector2
		if slider.has_meta(MIN_SIZE_META):
			base_minimum = slider.get_meta(MIN_SIZE_META)
		else:
			base_minimum = slider.custom_minimum_size
			slider.set_meta(MIN_SIZE_META, base_minimum)
		var target_minimum := base_minimum
		if large_targets:
			target_minimum.y = maxf(target_minimum.y, 72.0)
		slider.custom_minimum_size = target_minimum

	for child in control.get_children():
		if child is Control:
			_apply_control(child as Control, colors, scale, large_targets)


static func _apply_button_style(button: Button, colors: Dictionary) -> void:
	var primary := button.name in ["StartButton", "ConfirmButton", "RetryButton", "ResumeButton"]
	var normal := _button_style(colors.primary if primary else colors.secondary, colors.border, false)
	var hover := _button_style(colors.hover, colors.accent, false)
	var pressed := _button_style(colors.selected, colors.text, true)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", pressed)


static func _button_style(fill: Color, border: Color, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4 if selected else 2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 14
	style.content_margin_top = 8
	style.content_margin_right = 14
	style.content_margin_bottom = 8
	return style


static func _refresh_companion_button(button: Button) -> void:
	var character_id := selected_character_id()
	var character_path := _character_path(character_id)
	var texture: Texture2D
	if not character_path.is_empty() and ResourceLoader.exists(character_path):
		texture = load(character_path) as Texture2D
	var image := button.get_node("CharacterImage") as TextureRect
	image.texture = texture
	button.visible = (
		texture != null
		and GameSettings.effective_guide_enabled()
		and GameSettings.subtitles_enabled
		and GameSettings.replay_hint_enabled
	)
	if not character_path.is_empty():
		button.tooltip_text = "點擊%s重播提示" % _character_label(character_id)


static func selected_character_id() -> String:
	for character in CHARACTER_CATALOG:
		if character.id == GameSettings.selected_character:
			return GameSettings.selected_character
	if GameSettings.selected_character != DEFAULT_CHARACTER_ID:
		GameSettings.selected_character = DEFAULT_CHARACTER_ID
		GameSettings.save_settings()
	return DEFAULT_CHARACTER_ID


static func _character_path(character_id: String) -> String:
	for character in CHARACTER_CATALOG:
		if character.id == character_id:
			return str(character.path)
	return ""


static func _character_label(character_id: String) -> String:
	for character in CHARACTER_CATALOG:
		if character.id == character_id:
			return str(character.label)
	return "角色"


static func _palette(theme_name: String) -> Dictionary:
	match theme_name:
		"high_contrast":
			return {
				"background": Color(0.0, 0.0, 0.0, 1.0),
				"panel": Color(0.06, 0.06, 0.06, 1.0),
				"text": Color(1.0, 1.0, 1.0, 1.0),
				"accent": Color(1.0, 0.88, 0.15, 1.0),
				"primary": Color(0.0, 0.28, 0.72, 1.0),
				"secondary": Color(0.12, 0.12, 0.12, 1.0),
				"selected": Color(0.0, 0.32, 0.78, 1.0),
				"hover": Color(0.0, 0.42, 0.86, 1.0),
				"border": Color(1.0, 0.88, 0.15, 1.0)
			}
		"warm":
			return {
				"background": Color(0.16, 0.11, 0.08, 1.0),
				"panel": Color(0.25, 0.18, 0.12, 1.0),
				"text": Color(1.0, 0.94, 0.82, 1.0),
				"accent": Color(1.0, 0.76, 0.42, 1.0),
				"primary": Color(0.49, 0.25, 0.12, 1.0),
				"secondary": Color(0.32, 0.23, 0.16, 1.0),
				"selected": Color(0.57, 0.30, 0.14, 1.0),
				"hover": Color(0.62, 0.34, 0.16, 1.0),
				"border": Color(1.0, 0.76, 0.42, 1.0)
			}
		_:
			return {
				"background": Color(0.06, 0.09, 0.15, 1.0),
				"panel": Color(0.11, 0.16, 0.23, 1.0),
				"text": Color(0.96, 0.98, 1.0, 1.0),
				"accent": Color(0.45, 0.84, 0.83, 1.0),
				"primary": Color(0.16, 0.42, 0.72, 1.0),
				"secondary": Color(0.16, 0.22, 0.31, 1.0),
				"selected": Color(0.12, 0.39, 0.68, 1.0),
				"hover": Color(0.24, 0.52, 0.78, 1.0),
				"border": Color(0.45, 0.84, 0.83, 1.0)
			}
