extends UIPort

const NAMES = ["Do", "Re", "Mi", "Fa", "Sol", "La", "Si", "Do↑"]
const MIDI = [60, 62, 64, 65, 67, 69, 71, 72]
const COLORS = ["e9a3a3", "f2c18c", "f1de91", "b9dba3", "a3d9d4", "a5c6eb", "c7b6e6", "e9a3a3"]
const INSTRUMENTS = ["鋼琴", "木琴", "鼓樂"]
var keys: Array[Button] = []
var voices: Array[AudioStreamPlayer] = []
var samples: Array[AudioStreamWAV] = []
var counts: Array[int] = [0,0,0,0,0,0,0,0]
var events: Array[Dictionary] = []
var fingers: Dictionary = {}
var instrument := 0
var voice_index := 0
var started := 0
var record_start := 0
var record_duration := 0.0
var recording := false
var playing := false
var play_start := 0
var play_index := 0
var metro_on := false
var metro_left := 0.0
var bpm := 60.0
var stats: Label
var status: Label
var record_button: Button
var play_button: Button
var save_button: Button
var metro_button: Button
var instrument_select: OptionButton
var click: AudioStreamWAV

func _ready() -> void:
	started = Time.get_ticks_msec()
	for kind in range(3):
		for note in range(8):
			samples.append(_sample(kind, note))
	click = _sample(3, 0)
	for i in range(24):
		var p := AudioStreamPlayer.new()
		add_child(p)
		voices.append(p)
	_build_ui()
	UIPreferences.apply_to_scene(self)

func _button(parent: Container, caption: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 25)
	parent.add_child(b)
	b.pressed.connect(action)
	b.pressed.connect(UIPreferences.play_button_sound)
	return b

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = Color("152337")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)
	var top := HBoxContainer.new()
	layout.add_child(top)
	_button(top, "返回主頁", func(): menu_requested.emit())
	var title := Label.new()
	title.text = "自由演奏"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 36)
	top.add_child(title)
	instrument_select = OptionButton.new()
	instrument_select.add_theme_font_size_override("font_size", 26)
	instrument_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for name in INSTRUMENTS:
		instrument_select.add_item(name)
	top.add_child(instrument_select)
	instrument_select.item_selected.connect(func(i: int): instrument = i)
	instrument_select.item_selected.connect(UIPreferences.play_button_sound)
	var keyboard := HBoxContainer.new()
	keyboard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	keyboard.add_theme_constant_override("separation", 7)
	layout.add_child(keyboard)
	for i in range(8):
		var key := Button.new()
		key.text = NAMES[i]
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key.focus_mode = Control.FOCUS_NONE
		key.add_theme_font_size_override("font_size", 32)
		key.add_theme_color_override("font_color", Color("172a36"))
		key.set_meta("ui_preserve_button_style", true)
		var style := StyleBoxFlat.new()
		style.bg_color = Color(COLORS[i])
		style.set_corner_radius_all(12)
		key.add_theme_stylebox_override("normal", style)
		keyboard.add_child(key)
		keys.append(key)
	var controls := HBoxContainer.new()
	layout.add_child(controls)
	metro_button = _button(controls, "節拍器：關", _toggle_metro)
	var speed := HSlider.new()
	speed.min_value = 30
	speed.max_value = 120
	speed.step = 5
	speed.value = bpm
	speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(speed)
	var speed_label := Label.new()
	speed_label.text = "60 BPM"
	speed_label.add_theme_font_size_override("font_size", 24)
	controls.add_child(speed_label)
	speed.value_changed.connect(func(v: float):
		bpm = v
		speed_label.text = "%d BPM" % int(v))
	var actions := HBoxContainer.new()
	layout.add_child(actions)
	record_button = _button(actions, "開始錄製", _toggle_record)
	play_button = _button(actions, "播放錄製", _toggle_play)
	save_button = _button(actions, "保存紀錄", _save)
	_button(actions, "清空統計", _reset)
	stats = Label.new()
	stats.add_theme_font_size_override("font_size", 23)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(stats)
	status = Label.new()
	status.text = "自由彈奏，不計分、不限時"
	status.add_theme_font_size_override("font_size", 22)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(status)
	_refresh()

func _input(event: InputEvent) -> void:
	if keys.is_empty():
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch(event.index, event.position)
		else:
			fingers.erase(event.index)
	elif event is InputEventScreenDrag:
		_touch(event.index, event.position)
	# Project already emulates touch from mouse; do not count mouse twice.
	elif not bool(ProjectSettings.get_setting("input_devices/pointing/emulate_touch_from_mouse", false)):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_touch(-1, event.position)
			else:
				fingers.erase(-1)
		elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_touch(-1, event.position)

func _touch(id: int, pos: Vector2) -> void:
	var hit := -1
	for i in range(keys.size()):
		if keys[i].get_global_rect().has_point(pos):
			hit = i
			break
	if hit == -1:
		fingers.erase(id)
		return
	if fingers.get(id, -1) != hit:
		fingers[id] = hit
		_note(hit, instrument, true)
	get_viewport().set_input_as_handled()

func _note(i: int, kind: int, live: bool) -> void:
	_sound(samples[kind * 8 + i])
	if live:
		counts[i] += 1
		if recording:
			events.append({"time": (Time.get_ticks_msec() - record_start) / 1000.0, "note": i, "instrument": kind})
	var key := keys[i]
	key.modulate = Color(1.4, 1.4, 1.4)
	var tween := create_tween()
	tween.tween_property(key, "modulate", Color.WHITE, 0.18)

func _sound(stream: AudioStreamWAV) -> void:
	var p := voices[voice_index]
	voice_index = (voice_index + 1) % voices.size()
	p.stream = stream
	p.volume_db = -80.0 if GameSettings.sfx_volume <= 0.001 else linear_to_db(GameSettings.sfx_volume) - 9.0
	p.play()

func _sample(kind: int, note: int) -> AudioStreamWAV:
	var rate := 22050
	var length := 0.65 if kind == 0 else (0.38 if kind == 1 else 0.16)
	var n := int(rate * length)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	var freq := 440.0 * pow(2.0, (MIDI[note] - 69.0) / 12.0)
	for i in range(n):
		var t := float(i) / rate
		var env := minf(t / 0.008, 1.0) * exp(-5.0 * t / length)
		var v := sin(TAU * freq * t)
		if kind == 0:
			v = 0.7 * v + 0.2 * sin(TAU * freq * 2.0 * t) + 0.1 * sin(TAU * freq * 3.0 * t)
		elif kind == 1:
			v = 0.8 * v + 0.2 * sin(TAU * freq * 3.9 * t)
		elif kind == 2:
			v = 0.7 * sin(TAU * (70.0 + note * 22.0) * t + 8.0 * (1.0 - exp(-40.0 * t))) + 0.3 * randf_range(-1.0, 1.0)
		else:
			v = sin(TAU * 1200.0 * t)
		bytes.encode_s16(i * 2, int(clampf(v * env * 0.7, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	return stream

func _toggle_metro() -> void:
	metro_on = not metro_on
	metro_left = 0.0
	metro_button.text = "節拍器：開" if metro_on else "節拍器：關"

func _toggle_record() -> void:
	if playing:
		return
	recording = not recording
	if recording:
		events.clear()
		record_start = Time.get_ticks_msec()
		record_duration = 0.0
		status.text = "錄製中…"
	else:
		record_duration = (Time.get_ticks_msec() - record_start) / 1000.0
		status.text = "錄製完成：%d 個音符" % events.size()
	record_button.text = "停止錄製" if recording else "開始錄製"
	_refresh()

func _toggle_play() -> void:
	if recording or events.is_empty():
		return
	playing = not playing
	if playing:
		play_start = Time.get_ticks_msec()
		play_index = 0
		status.text = "播放中…"
	else:
		status.text = "播放結束"
	play_button.text = "停止播放" if playing else "播放錄製"
	_refresh()

func _process(delta: float) -> void:
	if stats == null:
		return
	if metro_on:
		metro_left -= delta
		if metro_left <= 0.0:
			_sound(click)
			metro_left = 60.0 / bpm
	if playing:
		var elapsed := (Time.get_ticks_msec() - play_start) / 1000.0
		while play_index < events.size() and float(events[play_index]["time"]) <= elapsed:
			var e := events[play_index]
			_note(int(e["note"]), int(e["instrument"]), false)
			play_index += 1
		if elapsed >= record_duration and play_index >= events.size():
			_toggle_play()
	_refresh()

func _refresh() -> void:
	var seconds := int((Time.get_ticks_msec() - started) / 1000.0)
	var parts := PackedStringArray()
	var total := 0
	for i in range(8):
		total += counts[i]
		parts.append("%s:%d" % [NAMES[i], counts[i]])
	stats.text = "%02d:%02d   演奏 %d 次\n%s" % [seconds / 60, seconds % 60, total, "  ".join(parts)]
	play_button.disabled = recording or events.is_empty()
	record_button.disabled = playing
	save_button.disabled = recording or playing

func _reset() -> void:
	if recording or playing:
		status.text = "請先停止錄製或播放"
		return
	counts.fill(0)
	events.clear()
	record_duration = 0.0
	started = Time.get_ticks_msec()
	status.text = "已清空統計及錄製"
	_refresh()

func _save() -> void:
	var dir := "user://free_play_records"
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		status.text = "保存失敗：無法建立資料夾"
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "%s/%s_%d_%d.json" % [dir, stamp, Time.get_ticks_usec(), randi()]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		status.text = "保存失敗：無法開啟檔案"
		return
	file.store_string(JSON.stringify({"schema_version": 1, "saved_at": stamp, "session_seconds": (Time.get_ticks_msec() - started) / 1000.0, "counts": counts, "note_names": NAMES, "instrument_names": INSTRUMENTS, "record_duration": record_duration, "notes": events}, "\t"))
	file.flush()
	var err := file.get_error()
	file.close()
	status.text = "保存成功！" if err == OK else "保存失敗：寫入錯誤"

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and stats != null:
		if recording:
			_toggle_record()
		if playing:
			_toggle_play()
		if metro_on:
			_toggle_metro()
		fingers.clear()
		for p in voices:
			p.stop()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and stats != null:
		menu_requested.emit()
