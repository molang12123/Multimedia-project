
extends UIPort

@onready var rank_label: Label = $Background/Scroll/Content/RankLabel
@onready var score_label: Label = $Background/Scroll/Content/ScoreLabel
@onready var title_label: Label = $Background/Scroll/Content/Title
@onready var score_title: Label = $Background/Scroll/Content/ScoreTitle
@onready var accuracy_title: Label = $Background/Scroll/Content/AccuracyTitle

@onready var perfect_value: Label = $Background/Scroll/Content/StatsContainer/PerfectValue
@onready var great_value: Label = $Background/Scroll/Content/StatsContainer/GreatValue
@onready var miss_value: Label = $Background/Scroll/Content/StatsContainer/MissValue

@onready var accuracy_label: Label = $Background/Scroll/Content/AccuracyLabel

@onready var retry_button: Button = $Background/Scroll/Content/Buttons/RetryButton
@onready var song_select_button: Button = $Background/Scroll/Content/Buttons/SongSelectButton
@onready var menu_button: Button = $Background/Scroll/Content/Buttons/MenuButton


var _report: Dictionary = {}
var _result: Dictionary = {}
@onready var chart = $Background/Scroll/Content/AccuracyChart
@onready var average_label: Label = $Background/Scroll/Content/AverageLabel
@onready var save_button: Button = $Background/Scroll/Content/Buttons/SaveButton
@onready var save_status: Label = $Background/Scroll/Content/SaveStatus

func _ready() -> void:
	save_button.pressed.connect(_save_report)
	retry_button.pressed.connect(_on_retry_pressed)
	song_select_button.pressed.connect(_on_song_select_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

	UIPreferences.apply_to_scene(self)
	set_result(GameState.current_result)
	UIPreferences.animate_result_sequence(
		self,
		[
			[title_label],
			[rank_label],
			[score_title, score_label, accuracy_title, accuracy_label],
			[
				$Background/Scroll/Content/StatsContainer/PerfectTitle,
				perfect_value,
				$Background/Scroll/Content/StatsContainer/GreatTitle,
				great_value,
				$Background/Scroll/Content/StatsContainer/MissTitle,
				miss_value
			],
			[retry_button, song_select_button, menu_button, save_button]
		]
	)
	UIPreferences.show_auto_hint(
		self,
		"results",
		"做得很好！要不要再挑戰一次？",
		Rect2(24, 620, 272, 76)
	)
	UIPreferences.add_companion_button(
		self,
		Rect2(1152, 420, 112, 148),
		"做得很好！要不要再挑戰一次？",
		Rect2(980, 112, 280, 104),
		Callable(self, "_on_companion_hint_requested")
	)


# A 模組透過 UIPort 呼叫
func set_result(result: Dictionary) -> void:
	visible = true

	var score: int = int(result.get("score", 0))
	var perfect: int = int(result.get("perfect", 0))
	var great: int = int(result.get("good", 0))
	var miss: int = int(result.get("miss", 0))
	var total: int = int(result.get("total_notes", perfect + great + miss))
	var accuracy: float = 100.0 * (perfect + great) / maxi(total, 1)

	score_label.text = "%06d" % score
	perfect_value.text = str(perfect)
	great_value.text = str(great)
	miss_value.text = str(miss)

	accuracy_label.text = "%.2f%%" % accuracy

	rank_label.text = _calculate_rank(accuracy)
	_result = result.duplicate(true)
	_report = result.get("accuracy_report", {})
	chart.set_report(_report)
	average_label.text = "平均準確率：%.2f%%  |  實線：每10秒  虛線：平均" % accuracy
	save_button.disabled = int(_report.get("total", 0)) == 0
	save_status.text = "已自動記錄至歷史成績" if bool(result.get("history_saved", false)) else ""


func _calculate_rank(accuracy: float) -> String:
	if accuracy >= 95.0:
		return "S"
	elif accuracy >= 90.0:
		return "A"
	elif accuracy >= 80.0:
		return "B"
	elif accuracy >= 70.0:
		return "C"
	else:
		return "D"


func _on_retry_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		restart_requested.emit()
	)


func _on_menu_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		menu_requested.emit()
	)


func _on_song_select_pressed() -> void:
	UIPreferences.play_button_sound()
	UIPreferences.transition(self, func() -> void:
		song_select_requested.emit()
	)


func _on_companion_hint_requested() -> void:
	UIPreferences.show_hint(
		self,
		"做得很好！要不要再挑戰一次？",
		Rect2(980, 112, 280, 104)
	)


func _save_report() -> void:
	UIPreferences.play_button_sound()
	if bool(_result.get("history_saved", false)):
		save_status.text = "成績已保存（歷史紀錄不重複新增）"
		save_button.disabled = true
		return
	var err := DirAccess.make_dir_recursive_absolute("user://accuracy_reports")
	if err != OK:
		save_status.text = "無法建立保存資料夾"
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "user://accuracy_reports/%s_%s.json" % [stamp, str(Time.get_ticks_usec())]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		save_status.text = "保存失敗：無法開啟檔案"
		return
	var data := _result.duplicate(true)
	data["saved_at"] = Time.get_datetime_string_from_system()
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		save_status.text = "保存失敗：寫入錯誤"
		return
	save_status.text = "成績已保存"
	save_button.disabled = true
