
extends UIPort

@onready var score_label: Label = $HUDContainer/TopBar/ScoreContainer/ScoreLabel
@onready var pause_button: Button = $HUDContainer/TopBar/PauseButton
@onready var judgement_label: Label = $HUDContainer/JudgementContainer/JudgementLabel

func _ready() -> void:
	pause_button.pressed.connect(_on_pause_pressed)

	set_score(0)
	show_judgement({})


func _on_pause_pressed() -> void:
	pause_requested.emit()


# A 模組透過 UIPort 呼叫
func set_score(value: int) -> void:
	score_label.text = "%06d" % value


# A 模組透過 UIPort 呼叫
func show_judgement(result: Dictionary) -> void:
	var judgement: String = str(
		result.get("judgement", result.get("result", ""))
	)

	if judgement.is_empty():
		judgement_label.text = ""
	else:
		judgement_label.text = judgement.to_upper()


# A 模組透過 UIPort 呼叫
func set_paused(paused: bool) -> void:
	if paused:
		pause_button.text = "RESUME"
	else:
		pause_button.text = "PAUSE"
