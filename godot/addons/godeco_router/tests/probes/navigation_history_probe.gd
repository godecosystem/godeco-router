extends SceneTree

const NAVIGATION_HISTORY: Script = preload("res://addons/godeco-router/scripts/navigation/navigation-history.gd")

func _initialize() -> void:
	var history: RefCounted = NAVIGATION_HISTORY.new(3)
	assert(not history.can_go_back())
	assert(not history.can_go_forward())

	history.push("/one")
	history.push("/two?mode=a")
	history.push("/three")
	assert(history.peek_back() == "/two?mode=a")
	history.commit_back()
	assert(history.peek_forward() == "/three")
	history.push("/branch")
	assert(not history.can_go_forward())

	history.push("/four")
	assert(history.entries == PackedStringArray(["/two?mode=a", "/branch", "/four"]))
	assert(history.index == 2)

	var disabled: RefCounted = NAVIGATION_HISTORY.new(0)
	disabled.push("/ignored")
	assert(disabled.entries.is_empty())

	print("Godeco Router navigation history probe passed.")
	quit()