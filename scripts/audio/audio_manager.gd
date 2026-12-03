extends AudioPort
## Working AudioPort implementation (local files) so the real rhythm core can be played.
## Written by B as a starting point for D: D owns this file and may rewrite it freely,
## as long as docs/interfaces.md (AudioPort) keeps holding.
##
## Song files live in res://charts/<song_id>.json (format: docs/rhythm_core.md).
## Song time:
##   - starts at -LEAD_IN (silence), the music starts when time reaches audio.offset
##   - while music plays: system clock, gently pulled toward the audio clock
##     (playback position + time since last mix - output latency), so it never jumps
##   - frozen while paused, continues from the same place on resume

const SONG_FILES := [
	"res://charts/monkey_dancing.json",
	"res://charts/demo_local.json",
]
const ANIMAL_SOUND_PATHS := {
	"dog": "res://assets/audio/animal_sounds/mixkit-dog-barking-twice-1.wav",
	"cow": "res://assets/audio/animal_sounds/mixkit-cow-moo-in-the-barn-1751.wav",
	"goat": "res://assets/audio/animal_sounds/mixkit-farm-goat-baa-1763.wav",
	"horse": "res://assets/audio/animal_sounds/mixkit-scared-horse-neighing-85.wav",
	"owl": "res://assets/audio/animal_sounds/mixkit-owl-in-a-forest-2466.wav",
	"pig": "res://assets/audio/animal_sounds/mixkit-pig-grunting-3.wav",
	"monkey": "res://assets/audio/animal_sounds/mixkit-cartoon-monkey-mocking-and-giggling-108.wav",
}
const BACKGROUND_MUSIC_BUS := "BackgroundMusic"
const BACKGROUND_MUSIC_FADE_SEC := 0.22
const BACKGROUND_MUSIC_TRACKS := [
	{
		"id": "vaporware",
		"label": "電子氛圍",
		"path": "res://assets/audio/background_music/003_Vaporware.mp3",
	},
	{
		"id": "first_light",
		"label": "晨光微粒",
		"path": "res://assets/audio/background_music/first_light_particles.wav",
	},
	{
		"id": "forget_me_not",
		"label": "勿忘我（F 大調）",
		"path": "res://assets/audio/background_music/forget_me_not_in_f_major.ogg",
	},
]
const LEAD_IN := 1.0              # seconds of silence before song time 0
const SFX_VOICES := 4
const UI_SFX_VOICES := 2

var _songs := {}                  # song_id -> full song file Dictionary
var _catalog: Array = []
var _player: AudioStreamPlayer
var _sfx: Array = []
var _sfx_next := 0
var _ui_sfx: Array = []
var _ui_sfx_next := 0
var _animal_player: AudioStreamPlayer
var _animal_streams: Dictionary = {}
var _animal_last_play_msec := -10000
var _animal_last_character_id := ""
var _background_music_player: AudioStreamPlayer
var _background_music_streams: Dictionary = {}
var _background_music_bus_index := -1
var _background_music_id := ""
var _background_music_tween: Tween
var _background_music_generation := 0
var _hit_stream: AudioStreamWAV

var _song_id := ""
var _playing := false
var _paused := false
var _finished := false
var _audio_offset := 0.0
var _audio_started := false
var _duration := 0.0
var _start_usec := 0
var _start_time := 0.0
var _bias := 0.0
var _synced := false
var _frozen_time := 0.0
var _music_volume := 1.0
var _sfx_volume := 1.0
var _ui_sfx_volume := 1.0


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_player.finished.connect(_on_music_finished)
	_hit_stream = _make_click()
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.stream = _hit_stream
		add_child(p)
		_sfx.append(p)
	for i in UI_SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.stream = _hit_stream
		add_child(p)
		_ui_sfx.append(p)
	_animal_player = AudioStreamPlayer.new()
	_animal_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_animal_player)
	_ensure_background_music_bus()
	_background_music_player = AudioStreamPlayer.new()
	_background_music_player.name = "BackgroundMusicPlayer"
	_background_music_player.bus = BACKGROUND_MUSIC_BUS
	_background_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	_background_music_player.finished.connect(_on_background_music_finished)
	add_child(_background_music_player)
	for character_id in ANIMAL_SOUND_PATHS:
		var path: String = ANIMAL_SOUND_PATHS[character_id]
		if not ResourceLoader.exists(path):
			push_warning("Animal sound not found: " + path)
			continue
		var stream := load(path) as AudioStream
		if stream == null:
			push_error("Could not load animal sound: " + path)
			continue
		_animal_streams[character_id] = stream
	for path in SONG_FILES:
		_load_song_file(path)
	GameSettings.load_settings()
	set_music_volume(GameSettings.music_volume)
	set_background_music_volume(GameSettings.background_music_volume)
	set_sfx_volume(GameSettings.sfx_volume)
	set_ui_sfx_volume(GameSettings.button_sound_volume)
	set_animal_sound_volume(GameSettings.animal_sounds_volume)
	GameState.state_changed.connect(_on_game_state_changed)
	call_deferred("sync_background_music")


# ---- AudioPort -----------------------------------------------------------------------

func get_song_catalog() -> Array:
	return _catalog.duplicate(true)


func load_chart(song_id: String, difficulty: String) -> Dictionary:
	if not _songs.has(song_id):
		return {}
	var song: Dictionary = _songs[song_id]
	var diffs: Dictionary = song.get("difficulties", {})
	var key := difficulty
	if not diffs.has(key) and key == "challenge" and diffs.has("hard"):
		key = "hard"
	if not diffs.has(key):
		return {}
	var chart := {
		"schema_version": int(song.get("schema_version", 2)),
		"song_id": song_id,
		"title": str(song.get("title", song_id)),
		"difficulty": difficulty,
		"duration_sec": float(song.get("duration_sec", 0.0)),
		"notes": (diffs[key] as Array).duplicate(true),
	}
	if song.get("video") is Dictionary:
		chart["video"] = (song["video"] as Dictionary).duplicate(true)
	return chart


func play_song(song_id: String) -> bool:
	if not _songs.has(song_id):
		return false
	stop_music()
	var song: Dictionary = _songs[song_id]
	var audio: Dictionary = song.get("audio", {})
	var stream: AudioStream = null
	var path := str(audio.get("path", ""))
	if path != "" and ResourceLoader.exists(path):
		stream = load(path)
	elif path != "":
		push_warning("Audio not found, playing silently: " + path)
	_player.stream = stream
	_audio_offset = float(audio.get("offset", 0.0))
	_duration = float(song.get("duration_sec", 0.0))
	if stream != null:
		_duration = maxf(_duration, stream.get_length() + _audio_offset)
	_song_id = song_id
	_audio_started = false
	_synced = false
	_bias = 0.0
	_finished = false
	_paused = false
	_start_time = -LEAD_IN
	_start_usec = Time.get_ticks_usec()
	_playing = true
	return true


func stop_music() -> void:
	_playing = false
	_paused = false
	_player.stream_paused = false
	_player.stop()
	stop_animal_sound()


func pause_music() -> void:
	if not _playing or _paused:
		return
	_frozen_time = get_song_time()
	_paused = true
	_player.stream_paused = true


func resume_music() -> void:
	if not _playing or not _paused:
		return
	_stop_background_music(false)
	stop_animal_sound()
	_paused = false
	_start_time = _frozen_time
	_start_usec = Time.get_ticks_usec()
	_bias = 0.0
	_synced = false                   # re-sync to the audio clock after it restarts
	_player.stream_paused = false


func get_song_time() -> float:
	if _paused:
		return _frozen_time
	if not _playing:
		return _frozen_time if _finished else 0.0
	return _sys_time() + _bias


func set_music_volume(value: float) -> void:
	_music_volume = clampf(value, 0.0, 1.0)
	var enabled := GameSettings.music_enabled and not GameSettings.master_muted
	_player.volume_db = _to_db(_music_volume if enabled else 0.0)


func get_background_music_catalog() -> Array:
	var catalog: Array = []
	for track in BACKGROUND_MUSIC_TRACKS:
		if ResourceLoader.exists(str(track.path)):
			catalog.append(track.duplicate())
	return catalog


func set_background_music_volume(value: float) -> void:
	if _background_music_bus_index < 0:
		return
	var enabled := GameSettings.background_music_enabled and not GameSettings.master_muted
	var volume := clampf(value, 0.0, 1.0) if enabled else 0.0
	AudioServer.set_bus_volume_linear(_background_music_bus_index, volume)


func sync_background_music() -> void:
	set_background_music_volume(GameSettings.background_music_volume)
	if not _background_music_allowed():
		_stop_background_music(false)
		return
	if not GameSettings.background_music_enabled or GameSettings.master_muted:
		_stop_background_music(false)
		return
	_play_background_music(GameSettings.selected_background_music)


func play_background_music_preview(track_id: String) -> bool:
	if not GameSettings.BACKGROUND_MUSIC_IDS.has(track_id):
		push_error("Unknown background music track: %s" % track_id)
		return false
	set_background_music_volume(GameSettings.background_music_volume)
	if (
		not GameSettings.background_music_enabled
		or GameSettings.master_muted
		or not _background_music_allowed()
	):
		_stop_background_music(false)
		return true
	return _play_background_music(track_id)


func stop_background_music() -> void:
	_stop_background_music(true)


func _ensure_background_music_bus() -> void:
	_background_music_bus_index = AudioServer.get_bus_index(BACKGROUND_MUSIC_BUS)
	if _background_music_bus_index >= 0:
		return
	AudioServer.add_bus()
	_background_music_bus_index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(_background_music_bus_index, BACKGROUND_MUSIC_BUS)
	AudioServer.set_bus_send(_background_music_bus_index, "Master")


func _background_music_allowed() -> bool:
	return (
		GameState.current_state not in [GameState.Flow.PLAYING, GameState.Flow.FREE_PLAY]
		and (not _playing or _paused)
	)


func _on_game_state_changed(_previous: int, current: int) -> void:
	if current in [GameState.Flow.PLAYING, GameState.Flow.FREE_PLAY]:
		_stop_background_music(false)
		stop_animal_sound()
	else:
		sync_background_music()


func _play_background_music(track_id: String) -> bool:
	var stream := _get_background_music_stream(track_id)
	if stream == null:
		return false
	if _background_music_player.playing and _background_music_id == track_id:
		return true

	_background_music_generation += 1
	var generation := _background_music_generation
	_kill_background_music_tween()
	if _background_music_player.playing:
		_background_music_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_background_music_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_background_music_tween.tween_property(
			_background_music_player,
			"volume_db",
			-80.0,
			BACKGROUND_MUSIC_FADE_SEC
		)
		_background_music_tween.finished.connect(
			_start_background_music_track.bind(track_id, stream, generation)
		)
	else:
		_start_background_music_track(track_id, stream, generation)
	return true


func _start_background_music_track(track_id: String, stream: AudioStream, generation: int) -> void:
	if generation != _background_music_generation or not _background_music_allowed():
		return
	if not GameSettings.background_music_enabled or GameSettings.master_muted:
		return
	_background_music_player.stop()
	_background_music_player.stream = stream
	_background_music_player.volume_db = -80.0
	_background_music_id = track_id
	_background_music_player.play()
	_background_music_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_background_music_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_background_music_tween.tween_property(
		_background_music_player,
		"volume_db",
		0.0,
		BACKGROUND_MUSIC_FADE_SEC
	)


func _stop_background_music(fade_out: bool) -> void:
	_background_music_generation += 1
	var generation := _background_music_generation
	_kill_background_music_tween()
	if not is_instance_valid(_background_music_player) or not _background_music_player.playing:
		_background_music_id = ""
		return
	if not fade_out:
		_background_music_player.stop()
		_background_music_player.volume_db = 0.0
		_background_music_id = ""
		return
	_background_music_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_background_music_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_background_music_tween.tween_property(
		_background_music_player,
		"volume_db",
		-80.0,
		BACKGROUND_MUSIC_FADE_SEC
	)
	_background_music_tween.finished.connect(func() -> void:
		if generation == _background_music_generation:
			_background_music_player.stop()
			_background_music_player.volume_db = 0.0
			_background_music_id = ""
	)


func _get_background_music_stream(track_id: String) -> AudioStream:
	if _background_music_streams.has(track_id):
		return _background_music_streams[track_id] as AudioStream
	for track in BACKGROUND_MUSIC_TRACKS:
		if str(track.id) != track_id:
			continue
		var path := str(track.path)
		if not ResourceLoader.exists(path):
			push_error("Background music not found: %s" % path)
			return null
		var stream := load(path) as AudioStream
		if stream == null:
			push_error("Could not load background music: %s" % path)
			return null
		if stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		elif stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
		_background_music_streams[track_id] = stream
		return stream
	return null


func _on_background_music_finished() -> void:
	if (
		_background_music_id.is_empty()
		or not _background_music_allowed()
		or not GameSettings.background_music_enabled
		or GameSettings.master_muted
	):
		return
	_background_music_player.play()


func _kill_background_music_tween() -> void:
	if is_instance_valid(_background_music_tween) and _background_music_tween.is_valid():
		_background_music_tween.kill()
	_background_music_tween = null


func set_sfx_volume(value: float) -> void:
	_sfx_volume = clampf(value, 0.0, 1.0)
	var enabled := GameSettings.judgement_sound_enabled and not GameSettings.master_muted
	for p in _sfx:
		p.volume_db = _to_db(_sfx_volume if enabled else 0.0)


func set_ui_sfx_volume(value: float) -> void:
	_ui_sfx_volume = clampf(value, 0.0, 1.0)
	var enabled := GameSettings.button_sound_enabled and not GameSettings.master_muted
	for p in _ui_sfx:
		p.volume_db = _to_db(_ui_sfx_volume if enabled else 0.0)


func set_animal_sound_volume(value: float) -> void:
	_animal_player.volume_db = _to_db(clampf(value, 0.0, 1.0))


func play_animal_sound(character_id: String) -> void:
	_play_animal_sound(character_id, false)


func preview_animal_sound(character_id: String) -> void:
	_play_animal_sound(character_id, true)


func stop_animal_sound() -> void:
	if is_instance_valid(_animal_player):
		_animal_player.stop()


func _play_animal_sound(character_id: String, ignore_cooldown: bool) -> void:
	if (
		not GameSettings.animal_sounds_enabled
		or GameSettings.master_muted
		or GameState.current_state in [GameState.Flow.PLAYING, GameState.Flow.FREE_PLAY]
		or (_playing and not _paused)
		or not _animal_streams.has(character_id)
	):
		return
	var now := Time.get_ticks_msec()
	if (
		not ignore_cooldown
		and character_id == _animal_last_character_id
		and now - _animal_last_play_msec < 1800
	):
		return
	_animal_player.stop()
	_animal_last_play_msec = now
	_animal_last_character_id = character_id
	_animal_player.stream = _animal_streams[character_id]
	_animal_player.play()


func play_sfx(sound_id: String) -> void:
	if GameSettings.master_muted:
		return
	if sound_id == "hit" and GameSettings.judgement_sound_enabled and _sfx_volume > 0.0:
		_sfx_next = _play_from_pool(_sfx, _sfx_next)
	elif sound_id == "button" and GameSettings.button_sound_enabled and _ui_sfx_volume > 0.0:
		_ui_sfx_next = _play_from_pool(_ui_sfx, _ui_sfx_next)


func _play_from_pool(players: Array, next_index: int) -> int:
	if players.is_empty():
		return next_index
	var player: AudioStreamPlayer = players[next_index]
	player.play()
	return (next_index + 1) % players.size()


# ---- clock ---------------------------------------------------------------------------

func _sys_time() -> float:
	return _start_time + (Time.get_ticks_usec() - _start_usec) / 1000000.0


func _process(_delta: float) -> void:
	if not _playing or _paused:
		return
	var t := get_song_time()
	if _player.stream == null:
		if t >= _duration and _duration > 0.0:
			_end_naturally(t)         # silent chart: finish on its duration
		return
	if not _audio_started:
		if t >= _audio_offset:
			_player.play(maxf(t - _audio_offset, 0.0))
			_audio_started = true
		return
	if not _player.playing:
		return
	var pos := _player.get_playback_position()
	if pos <= 0.0:
		return
	var audio_time := pos + AudioServer.get_time_since_last_mix() \
		- AudioServer.get_output_latency() + _audio_offset
	var measured := audio_time - _sys_time()
	if not _synced and _start_time < 0.0:
		_bias = measured              # first sync of a fresh song: snap (still in the lead-in)
		_synced = true
	else:
		# after a resume, or any later frame: blend in, so song time never steps backwards
		_synced = true
		_bias = lerpf(_bias, measured, 0.05)


func _on_music_finished() -> void:
	if _playing and not _paused:
		_end_naturally(get_song_time())


func _end_naturally(t: float) -> void:
	if _finished:
		return
	_frozen_time = t
	_playing = false
	_finished = true
	song_finished.emit()


# ---- helpers -------------------------------------------------------------------------

func _load_song_file(path: String) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary) or not parsed.has("difficulties"):
		push_error("Could not read song file: " + path)
		return
	var id := str(parsed.get("song_id", path.get_file().get_basename()))
	_songs[id] = parsed
	_catalog.append({"id": id, "title": str(parsed.get("title", id))})


func _to_db(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)


func _make_click() -> AudioStreamWAV:
	var rate := 44100
	var n := int(rate * 0.04)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := sin(TAU * 1200.0 * i / rate) * (1.0 - float(i) / n) * 0.6
		data.encode_s16(i * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w
