
extends UIPort

@onready var rank_label: Label = $Background/Content/RankLabel
@onready var score_label: Label = $Background/Content/ScoreLabel

@onready var perfect_value: Label = $Background/Content/StatsContainer/PerfectValue
@onready var great_value: Label = $Background/Content/StatsContainer/GreatValue
@onready var miss_value: Label = $Background/Content/StatsContainer/MissValue

@onready var accuracy_label: Label = $Background/Content/AccuracyLabel

@onready var retry_button: Button = $Background/Content/Buttons/RetryButton
@onready var menu_button: Button = $Background/Content/Buttons/MenuButton


func _ready() -> void:
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

	set_result(GameState.current_result)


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
	restart_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()
