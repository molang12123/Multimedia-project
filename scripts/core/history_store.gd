extends RefCounted
const DIR := "user://accuracy_reports"

static func save_round(result: Dictionary) -> Error:
	var report: Dictionary = result.get("accuracy_report", {})
	if int(report.get("total", 0)) <= 0:
		return ERR_INVALID_DATA
	var err := DirAccess.make_dir_recursive_absolute(DIR)
	if err != OK:
		return err
	var data := result.duplicate(true)
	data["saved_at"] = Time.get_datetime_string_from_system()
	var path := DIR + "/%s_%s.json" % [data.saved_at.replace(":", "-"), str(Time.get_ticks_usec())]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	err = file.get_error()
	file.close()
	return err

static func load_rounds() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var dir := DirAccess.open(DIR)
	if dir == null:
		return rows
	for name in dir.get_files():
		if not name.ends_with(".json"):
			continue
		var file := FileAccess.open(DIR + "/" + name, FileAccess.READ)
		if file == null:
			continue
		var data = JSON.parse_string(file.get_as_text())
		file.close()
		if not data is Dictionary:
			continue
		var report = data.get("accuracy_report", {})
		if not report is Dictionary or int(report.get("total", 0)) <= 0:
			continue
		var accuracy = report.get("average")
		if not (accuracy is float or accuracy is int) or float(accuracy) < 0.0 or float(accuracy) > 100.0:
			continue
		rows.append({"date": str(data.get("saved_at", name)), "file": name, "song": str(data.get("song_id", "")), "difficulty": str(data.get("difficulty", "")), "accuracy": float(accuracy)})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.file < b.file if a.date == b.date else a.date < b.date)
	return rows
