extends UIPort
## Functional in-game HUD (1280x720 landscape). Written by B so the round is playable;
## C owns scenes/ui and can restyle or replace it - keep the UIPort calls/signals.
##
## Pause: top-right button, ESC (ui_cancel) or the Android back button.
## The root and labels ignore the mouse so taps reach the playfield underneath.

const W := 1280.0

var _title_label: Label
var _score_label: Label
var _combo_label: Label
var _judge_label: Label
var _pause_button: Button
var _judge_tween: Tween
var _judge_generation := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label = _make_label(Rect2(24, 12, 296, 124), 26, HORIZONTAL_ALIGNMENT_LEFT)
	_title_label.modulate = Color.WHITE
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.clip_text = true                      # stay left of the MV frame
	_title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_score_label = _make_label(Rect2(24, 142, 296, 90), 54, HORIZONTAL_ALIGNMENT_LEFT)
	_combo_label = _make_label(Rect2(0, 392, W, 64), 44, HORIZONTAL_ALIGNMENT_CENTER)
	_judge_label = _make_label(Rect2(0, 456, W, 180), 58, HORIZONTAL_ALIGNMENT_CENTER)

	_pause_button = Button.new()
	_pause_button.text = "暫停"
	_pause_button.position = Vector2(W - 176, 16)
	_pause_button.size = Vector2(160, 88)
	_pause_button.add_theme_font_size_override("font_size", 30)
	_pause_button.focus_mode = Control.FOCUS_NONE     # Space/Enter must not trigger it
	var pause_style := StyleBoxFlat.new()
	pause_style.bg_color = Color(0.22, 0.49, 0.77, 1)
	pause_style.border_width_left = 2
	pause_style.border_width_top = 2
	pause_style.border_width_right = 2
	pause_style.border_width_bottom = 2
	pause_style.border_color = Color(0.65, 0.89, 0.95, 1)
	pause_style.corner_radius_top_left = 12
	pause_style.corner_radius_top_right = 12
	pause_style.corner_radius_bottom_left = 12
	pause_style.corner_radius_bottom_right = 12
	_pause_button.add_theme_stylebox_override("normal", pause_style)
	var pause_hover_style := StyleBoxFlat.new()
	pause_hover_style.bg_color = Color(0.30, 0.59, 0.88, 1)
	pause_hover_style.border_width_left = 2
	pause_hover_style.border_width_top = 2
	pause_hover_style.border_width_right = 2
	pause_hover_style.border_width_bottom = 2
	pause_hover_style.border_color = Color(1, 1, 1, 1)
	pause_hover_style.corner_radius_top_left = 12
	pause_hover_style.corner_radius_top_right = 12
	pause_hover_style.corner_radius_bottom_left = 12
	pause_hover_style.corner_radius_bottom_right = 12
	_pause_button.add_theme_stylebox_override("hover", pause_hover_style)
	_pause_button.pressed.connect(_request_pause)
	_pause_button.pressed.connect(UIPreferences.play_button_sound)
	add_child(_pause_button)
	set_score(0)
	UIPreferences.apply_to_scene(self)
	UIPreferences.show_important_hint(
		self,
		"game_start",
		"準備好了嗎？跟著音樂節奏點擊！",
		Rect2(24, 244, 296, 96)
	)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if GameState.current_state == GameState.Flow.PLAYING:
			get_viewport().set_input_as_handled()
			_request_pause()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:   # Android back button
		if GameState.current_state == GameState.Flow.PLAYING:
			_request_pause()


func _request_pause() -> void:
	# deferred: the pause overlay sees the same ESC/back event and must not
	# immediately resume a pause that started during this event
	pause_requested.emit.call_deferred()


# ---- UIPort --------------------------------------------------------------------------

func set_song_info(song_id: String, difficulty: String) -> void:
	var title := song_id
	for s in AudioManager.get_song_catalog():
		if str(s.get("id", "")) == song_id:
			title = str(s.get("title", song_id))
	_title_label.text = "%s · %s" % [title, difficulty.capitalize()]
	_combo_label.text = ""
	_judge_label.text = ""


func set_score(value: int) -> void:
	_score_label.text = "%07d" % value


func show_judgement(result: Dictionary) -> void:
	var j := str(result.get("judgement", "NONE"))
	if j == "NONE":
		return
	if j == "PERFECT":
		UIPreferences.vibrate("perfect")
	elif j == "MISS":
		UIPreferences.vibrate("miss")
	var combo := int(result.get("combo", 0))
	_combo_label.text = "%d combo" % combo if combo > 1 else ""
	var text := str({"PERFECT": "完美", "GOOD": "很棒", "MISS": "加油"}.get(j, j))
	if j != "MISS":
		text += "\n%+d ms" % roundi(float(result.get("delta_sec", 0.0)) * 1000.0)
	var colors := {"PERFECT": Color(1, 0.9, 0.3), "GOOD": Color(0.5, 1, 0.6), "MISS": Color(1, 0.4, 0.4)}
	if _judge_tween and _judge_tween.is_valid():
		_judge_tween.kill()
	_judge_generation += 1
	var current_generation := _judge_generation
	_judge_label.text = text
	_judge_label.modulate = colors.get(j, Color.WHITE)
	var animation_mode := GameSettings.effective_animation_mode()
	if animation_mode == "off":
		var timer := get_tree().create_timer(1.0)
		timer.timeout.connect(func() -> void:
			if current_generation == _judge_generation and is_instance_valid(_judge_label):
				_judge_label.text = ""
		)
		return
	_judge_tween = create_tween()
	var fade_duration := 0.9 if animation_mode == "reduced" else 0.5
	_judge_tween.tween_property(_judge_label, "modulate:a", 0.0, fade_duration)


func set_paused(paused: bool) -> void:
	_pause_button.visible = not paused


func _make_label(rect: Rect2, font_size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 1))
	l.add_theme_constant_override("outline_size", 3)
	add_child(l)
	return l
