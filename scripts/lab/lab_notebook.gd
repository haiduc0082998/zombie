class_name LabNotebook
extends RefCounted
## Sổ tay thí nghiệm (L): số đo ở bàn thí nghiệm, chuyện cơ thể gặp phải và điều người chơi tự ghi.
## Sổ chỉ chép điều đã quan sát, không kết luận thay người chơi; họ tự đánh dấu từng mục.

signal changed

enum Kind { SAMPLE, EVENT, NOTE }
enum Mark { NONE, GOOD, BAD }

const MAX_ENTRIES := 40
const MARK_NAMES: Array[String] = ["chưa rõ", "tin được", "đáng ngờ"]

## Mới nhất ở cuối. {kind, time, mark, text, item, state, values: {dụng cụ: số}}
var entries: Array[Dictionary] = []


## Ghi một số đo. Đo tiếp cùng mẫu, cùng tình trạng thì thêm vào mục đang có. Trả về mục đó.
func record(item: ItemData, tool_id: StringName, value: float, time: String) -> Dictionary:
	var entry := find_sample(item)
	if entry.is_empty():
		entry = {"kind": Kind.SAMPLE, "time": time, "mark": Mark.NONE, "text": item.display_name, "item": String(item.id),
				"state": item.state_text(), "print": _print_of(item), "values": {}}
		_add(entry)
	entry["values"][tool_id] = value
	changed.emit()
	return entry


## Mục của đúng mẫu này; rỗng nếu chưa đo lần nào.
func find_sample(item: ItemData) -> Dictionary:
	var wanted := _print_of(item)
	for i in range(entries.size() - 1, -1, -1):
		if entries[i]["kind"] == Kind.SAMPLE and entries[i]["item"] == String(item.id) and entries[i]["print"] == wanted:
			return entries[i]
	return {}


## Mẫu cùng loại đo ngay trước mục này, để so trước và sau khi xử lý.
func previous_of(entry: Dictionary, item_id: StringName) -> Dictionary:
	var before := entries.find(entry) if entry else entries.size()
	for i in range(before - 1, -1, -1):
		if entries[i]["kind"] == Kind.SAMPLE and entries[i]["item"] == String(item_id):
			return entries[i]
	return {}


func add_event(text: String, time: String) -> void:
	_add({"kind": Kind.EVENT, "time": time, "mark": Mark.NONE, "text": text})
	changed.emit()


func add_note(text: String, time: String) -> void:
	text = text.strip_edges()
	if text:
		_add({"kind": Kind.NOTE, "time": time, "mark": Mark.NONE, "text": text})
		changed.emit()


func cycle_mark(entry: Dictionary) -> void:
	entry["mark"] = (entry["mark"] + 1) % Mark.size()
	changed.emit()


static func describe(entry: Dictionary) -> String:
	if entry["kind"] != Kind.SAMPLE:
		return "%s  %s%s" % [entry["time"], "" if entry["kind"] == Kind.EVENT else "Ghi chú: ", entry["text"]]
	var parts: PackedStringArray = []
	for tool_id: StringName in LabTools.LIST:
		if entry["values"].has(tool_id):
			parts.append("%s %s" % [(LabTools.LIST[tool_id][2] as String).to_lower(), LabTools.text(tool_id, entry["values"][tool_id])])
	return "%s  %s%s\n%s" % [entry["time"], entry["text"], " (%s)" % (entry["state"] as String).to_lower() if entry["state"] else "", "; ".join(parts)]


func pack() -> Array:
	return entries.duplicate(true)


func unpack(saved: Array) -> void:
	entries.assign(saved.duplicate(true))
	changed.emit()


func _add(entry: Dictionary) -> void:
	entries.append(entry)
	if entries.size() > MAX_ENTRIES:
		entries.pop_front()


# Nước để lâu, đồ ăn ôi thêm thì tính là mẫu khác; chênh lệch nhỏ thì vẫn là mẫu cũ.
static func _print_of(item: ItemData) -> String:
	var parts: PackedStringArray = [item.state_text()]
	var sample := item.sample()
	for key: String in sample:
		parts.append(str(snappedf(sample[key], 5.0 if key != "acidity" else 0.5)))
	return "|".join(parts)
