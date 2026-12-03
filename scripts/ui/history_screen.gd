extends Control
signal menu_requested
const Store = preload("res://scripts/core/history_store.gd")
const Chart = preload("res://scripts/ui/history_chart.gd")
var all_rows: Array[Dictionary] = []
var song_filter: OptionButton
var difficulty_filter: OptionButton
var period_filter: OptionButton
var summary: Label
var details: Label
var chart: Control
func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("151b2b")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 32
	scroll.offset_right = -32
	scroll.offset_top = 16
	scroll.offset_bottom = -16
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	var heading := Label.new()
	heading.text = "歷史成績 · 長期準確率"
	heading.add_theme_font_size_override("font_size", 38)
	content.add_child(heading)
	var filters := HBoxContainer.new()
	content.add_child(filters)
	all_rows = Store.load_rounds()
	song_filter = _option(filters, "全部歌曲")
	difficulty_filter = _option(filters, "全部難度")
	period_filter = _option(filters, "全部紀錄")
	period_filter.add_item("最近 10 局")
	period_filter.add_item("最近 30 局")
	var songs: Array[String] = []
	var difficulties: Array[String] = []
	for row in all_rows:
		if not songs.has(row.song):
			songs.append(row.song)
		if not difficulties.has(row.difficulty):
			difficulties.append(row.difficulty)
	for song in songs:
		song_filter.add_item(song if not song.is_empty() else "未知歌曲")
		song_filter.set_item_metadata(song_filter.item_count - 1, song)
	for difficulty in difficulties:
		difficulty_filter.add_item(str({"easy":"簡單", "normal":"普通", "challenge":"挑戰"}.get(difficulty, difficulty)))
		difficulty_filter.set_item_metadata(difficulty_filter.item_count - 1, difficulty)
	summary = Label.new()
	summary.add_theme_font_size_override("font_size", 26)
	content.add_child(summary)
	chart = Chart.new()
	chart.custom_minimum_size = Vector2(0, 300)
	content.add_child(chart)
	details = Label.new()
	details.add_theme_font_size_override("font_size", 24)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(details)
	var back := Button.new()
	back.text = "返回主選單"
	back.custom_minimum_size.y = 60
	back.add_theme_font_size_override("font_size", 28)
	content.add_child(back)
	back.pressed.connect(func() -> void: menu_requested.emit())
	_refresh(0)
func _option(parent: HBoxContainer, title: String) -> OptionButton:
	var option := OptionButton.new()
	option.add_item(title)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.custom_minimum_size.y = 56
	option.add_theme_font_size_override("font_size", 24)
	parent.add_child(option)
	option.item_selected.connect(_refresh)
	return option
func _refresh(_index: int) -> void:
	var rows: Array[Dictionary] = []
	for row in all_rows:
		if song_filter.selected > 0 and row.song != song_filter.get_selected_metadata():
			continue
		if difficulty_filter.selected > 0 and row.difficulty != difficulty_filter.get_selected_metadata():
			continue
		var item := row.duplicate()
		item["number"] = rows.size() + 1
		rows.append(item)
	var limit := 10 if period_filter.selected == 1 else (30 if period_filter.selected == 2 else rows.size())
	if rows.size() > limit:
		rows = rows.slice(rows.size() - limit)
	var total := 0.0
	var best := 0.0
	for row in rows:
		total += float(row.accuracy)
		best = maxf(best, float(row.accuracy))
	var mean := total / maxi(rows.size(), 1)
	chart.set_rows(rows, mean)
	if rows.is_empty():
		summary.text = "遊戲次數：0"
		details.text = "完成一局遊戲後，成績將自動記錄。"
		return
	summary.text = "局數：%d    平均：%.1f%%    最高：%.1f%%" % [rows.size(), mean, best]
	details.text = "藍線：每局準確率　綠色虛線：平均\n最新：%s　%.1f%%\n首次至最新：%+.1f 個百分點" % [rows.back().date, rows.back().accuracy, float(rows.back().accuracy) - float(rows.front().accuracy)]
