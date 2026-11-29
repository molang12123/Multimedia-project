
extends UIPort

@onready var resume_button: Button = $Background/CenterContainer/Panel/Content/ResumeButton
@onready var restart_button: Button = $Background/CenterContainer/Panel/Content/RestartButton
@onready var menu_button: Button = $Background/CenterContainer/Panel/Content/MenuButton


func _ready() -> void:
	resume_button.pressed.connect(_on_resume_pressed)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

	visible = false


func _on_resume_pressed() -> void:
	resume_requested.emit()


func _on_restart_pressed() -> void:
	restart_requested.emit()


func _on_menu_pressed() -> void:
	menu_requested.emit()


# A 模組呼叫此方法控制暫停選單顯示
func set_paused(paused: bool) -> void:
	visible = paused
