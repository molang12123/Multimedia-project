extends RefCounted
## Collects final note judgements; bins by chart time, not frame time.
const BIN_SECONDS := 10.0
var events: Array[Dictionary] = []

func reset() -> void:
	events.clear()

func record(event: Dictionary) -> void:
	var judgement := str(event.get("judgement", "")).to_upper()
	if judgement in ["PERFECT", "GOOD", "MISS"]:
		events.append({"time_sec": maxf(0.0, float(event.get("time_sec", 0))), "judgement": judgement, "part": str(event.get("part", "head")), "lane": int(event.get("lane", -1)), "note_type": str(event.get("note_type", "")), "delta_sec": event.get("delta_sec", 0.0) if judgement != "MISS" else null})

func build() -> Dictionary:
	var bins: Dictionary = {}
	var hits := 0
	for event in events:
		var index := floori(float(event.time_sec) / BIN_SECONDS)
		if not bins.has(index):
			bins[index] = {"hits": 0, "total": 0}
		bins[index].total += 1
		if event.judgement != "MISS":
			bins[index].hits += 1
			hits += 1
	var keys := bins.keys()
	keys.sort()
	var points: Array = []
	for index in keys:
		var b: Dictionary = bins[index]
		points.append({"time_sec": (index + 0.5) * BIN_SECONDS, "start_sec": index * BIN_SECONDS, "end_sec": (index + 1) * BIN_SECONDS, "hits": b.hits, "total": b.total, "accuracy": 100.0 * b.hits / b.total})
	return {"bin_seconds": BIN_SECONDS, "average": 100.0 * hits / maxi(events.size(), 1), "total": events.size(), "points": points, "events": events.duplicate(true)}
