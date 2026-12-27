extends SceneTree

const ROUTE_PATTERN: Script = preload("res://addons/godeco_router/scripts/routing/route_pattern.gd")

class GodecoFakeMatchers:
	extends RefCounted

	func matches(name: String, value: String) -> bool:
		return name == "integer" and value.is_valid_int()

func _initialize() -> void:
	var literal: RefCounted = ROUTE_PATTERN.create("/history/settings", "(menu)/history/settings")
	assert(not literal.is_dynamic)
	assert(not literal.match("/history/settings").is_empty())
	assert(literal.match("/history/other").is_empty())

	var required: RefCounted = ROUTE_PATTERN.create("/history/[slug]", "(menu)/history/[slug]")
	assert(required.match("/history/run-1").params == {"slug": "run-1"})
	assert(required.match("/history").is_empty())
	assert(required.match("/history/run-1/extra").is_empty())

	var matched: RefCounted = ROUTE_PATTERN.create("/runs/[id=integer]", "runs/[id=integer]")
	assert(matched.match("/runs/42", GodecoFakeMatchers.new()).params == {"id": "42"})
	assert(matched.match("/runs/nope", GodecoFakeMatchers.new()).is_empty())

	var rest: RefCounted = ROUTE_PATTERN.create("/files/[...path]", "files/[...path]")
	assert(rest.match("/files").params == {"path": ""})
	assert(rest.match("/files/a/b%20c").params == {"path": "a/b c"})
	assert(required.structure_key() == "s:history/p")
	assert(matched.precedence_key() == PackedInt32Array([3, 2]))

	print("Godeco Router route pattern probe passed.")
	quit()