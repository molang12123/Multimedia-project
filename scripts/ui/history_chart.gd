extends Control
var rows: Array[Dictionary] = []
var average := 0.0
func _ready() -> void:
	resized.connect(queue_redraw)
func set_rows(value: Array[Dictionary], mean: float) -> void:
	rows = value
	average = mean
	queue_redraw()
func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color("172436"))
	if rows.is_empty():
		draw_string(font, Vector2(24, 55), "尚無遊戲紀錄", HORIZONTAL_ALIGNMENT_LEFT, -1, 30)
		return
	var plot := Rect2(85, 20, maxf(size.x - 125, 1), maxf(size.y - 65, 1))
	for v in [0, 25, 50, 75, 100]:
		var y := plot.end.y - plot.size.y * float(v) / 100.0
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color("45566d"))
		draw_string(font, Vector2(8, y + 7), "%d%%" % v, HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	var avg_y := plot.end.y - plot.size.y * average / 100.0
	draw_dashed_line(Vector2(plot.position.x, avg_y), Vector2(plot.end.x, avg_y), Color("8ce5b3"), 2.0, 8.0)
	var previous := Vector2.ZERO
	for i in range(rows.size()):
		var x := plot.position.x + plot.size.x * (float(i) + 0.5) / rows.size()
		var p := Vector2(x, plot.end.y - plot.size.y * float(rows[i].accuracy) / 100.0)
		if i > 0:
			draw_line(previous, p, Color("78baff"), 3.0, true)
		draw_circle(p, 5.0, Color("78baff"))
		if i == 0 or i == rows.size() - 1 or (rows.size() <= 12):
			draw_string(font, Vector2(x - 12, plot.end.y + 28), str(rows[i].number), HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		previous = p
