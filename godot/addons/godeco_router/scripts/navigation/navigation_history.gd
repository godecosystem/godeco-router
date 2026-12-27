class_name GodecoNavigationHistory
extends RefCounted

var max_size: int
var entries: PackedStringArray = []
var index: int = -1

func _init(limit: int = 50) -> void:
	max_size = maxi(limit, 0)

## Appends [param url] at the current cursor, discards its forward branch, and enforces
## [member max_size]. Does nothing when history is disabled.
func push(url: String) -> void:
	if max_size == 0:
		return
	if index < entries.size() - 1:
		entries = entries.slice(0, index + 1)
	entries.append(url)
	index = entries.size() - 1
	while entries.size() > max_size:
		entries.remove_at(0)
		index -= 1

## Returns whether an older history entry exists.
func can_go_back() -> bool:
	return index > 0

## Returns whether a newer history entry exists.
func can_go_forward() -> bool:
	return index >= 0 and index < entries.size() - 1

## Returns the previous URL without moving the history cursor, or an empty string at the boundary.
func peek_back() -> String:
	return entries[index - 1] if can_go_back() else ""

## Returns the next URL without moving the history cursor, or an empty string at the boundary.
func peek_forward() -> String:
	return entries[index + 1] if can_go_forward() else ""

## Moves the history cursor to the previously peeked entry.
func commit_back() -> void:
	assert(can_go_back())
	index -= 1

## Moves the history cursor to the next previously peeked entry.
func commit_forward() -> void:
	assert(can_go_forward())
	index += 1