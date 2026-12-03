extends Control
var report: Dictionary = {}

func _ready() -> void:
	resized.connect(queue_redraw)

func set_report(value: Dictionary) -> void:
	report = value
	queue_redraw()

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_style_box(_chart_background(), Rect2(Vector2.ZERO, size))
	var plot := Rect2(64, 12, maxf(size.x - 90, 1), maxf(size.y - 48, 1))
	var points: Array = report.get("points", [])
	if points.is_empty():
		draw_string(font, Vector2(20, 40), "沒有準確率資料", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
		return
	var end_time := maxf(10.0, float(points.back().end_sec))
	for v in [0, 25, 50, 75, 100]:
		var y: float = plot.end.y - plot.size.y * float(v) / 100.0
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), Color("344155"))
		draw_string(font, Vector2(4, y + 6), "%d%%" % v, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("c5d0df"))
	for i in range(5):
		var x := plot.position.x + plot.size.x * i / 4.0
		draw_string(font, Vector2(x - 16, plot.end.y + 22), "%.0fs" % (end_time * i / 4.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var avg_y := plot.end.y - plot.size.y * float(report.get("average", 0)) / 100.0
	draw_dashed_line(Vector2(plot.position.x, avg_y), Vector2(plot.end.x, avg_y), Color("8ce5b3"), 2.0, 8.0)
	var previous := Vector2.ZERO
	var previous_end := -1.0
	for p in points:
		var pos := Vector2(plot.position.x + plot.size.x * float(p.time_sec) / end_time, plot.end.y - plot.size.y * float(p.accuracy) / 100.0)
		if is_equal_approx(previous_end, float(p.start_sec)):
			draw_line(previous, pos, Color("78baff"), 3.0, true)
		draw_circle(pos, 4.0, Color("78baff"))
		previous = pos
		previous_end = float(p.end_sec)

func _chart_background() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("172436")
	style.set_corner_radius_all(10)
	return style
