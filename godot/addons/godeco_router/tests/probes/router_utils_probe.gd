extends SceneTree

## Verifies GodecoRouterUtils' stateless helpers: URL parsing/normalization, group-folder stripping,
## scene-name matching, and extension resolution — no scene tree or GodecoRouter instance needed.
const ROUTER_UTILS: Script = preload("res://addons/godeco_router/scripts/router_utils.gd")

var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_test_parse_url()
	_test_build_url()
	_test_normalize_url()
	_test_fs_path_to_url()
	_test_get_path_up_to()
	_test_scene_name_checks()
	_test_resolve_scene()
	_test_scene_path_to_fs_path()

	if _failures.is_empty():
		print("Godeco Router utils probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _test_parse_url() -> void:
	var plain: Dictionary = ROUTER_UTILS.parse_url("/shop/items")
	_check(plain["path"] == "/shop/items" and plain["query_params"].is_empty(), "URLs without a query string have no query params")

	var queried: Dictionary = ROUTER_UTILS.parse_url("/shop?item=sword&qty=2")
	_check(queried["path"] == "/shop", "the path stops at the '?' separator")
	_check(queried["query_params"] == {"item": "sword", "qty": "2"}, "query pairs are parsed into a query params dictionary")

	var encoded: Dictionary = ROUTER_UTILS.parse_url("/search?q=hello%20world")
	_check(encoded["query_params"]["q"] == "hello world", "query values are URI-decoded")

	var malformed: Dictionary = ROUTER_UTILS.parse_url("/shop?flag")
	_check(malformed["query_params"].is_empty(), "query pairs without '=' are dropped")

func _test_build_url() -> void:
	var query_params: Dictionary[String, String] = {"z": "last", "a": "hello world"}
	_check(ROUTER_UTILS.build_url("shop/", query_params) == "/shop?a=hello%20world&z=last", "full URLs normalize paths and sort encoded query pairs")

func _test_normalize_url() -> void:
	_check(ROUTER_UTILS.normalize_url("") == "/", "an empty path normalizes to root")
	_check(ROUTER_UTILS.normalize_url("/") == "/", "root stays root")
	_check(ROUTER_UTILS.normalize_url("shop/items") == "/shop/items", "a missing leading slash is added")
	_check(ROUTER_UTILS.normalize_url("//shop//items//") == "/shop/items", "duplicate and trailing slashes collapse")
	_check(ROUTER_UTILS.normalize_url("/shop/../shop/items") == "/shop/items", "'..' segments simplify away")

func _test_fs_path_to_url() -> void:
	_check(ROUTER_UTILS.fs_path_to_url("") == "/", "an empty filesystem path maps to root")
	_check(ROUTER_UTILS.fs_path_to_url("shop/items") == "/shop/items", "plain segments pass through unchanged")
	_check(ROUTER_UTILS.fs_path_to_url("(levels)/world-1") == "/world-1", "group folders are stripped from the URL")
	_check(ROUTER_UTILS.fs_path_to_url("(menu)/(overlay)/pause") == "/pause", "consecutive group folders are all stripped")

func _test_get_path_up_to() -> void:
	var segments: PackedStringArray = ["shop", "items", "sword"]
	_check(ROUTER_UTILS.get_path_up_to(segments, 0) == "", "depth 0 yields an empty path")
	_check(ROUTER_UTILS.get_path_up_to(segments, 2) == "shop/items", "partial depth joins the leading segments")
	_check(ROUTER_UTILS.get_path_up_to(segments, 3) == "shop/items/sword", "full depth joins every segment")

func _test_scene_name_checks() -> void:
	_check(ROUTER_UTILS.is_page_scene("+page.tscn", "+page"), "a matching basename is recognized as a page scene")
	_check(not ROUTER_UTILS.is_page_scene("+layout.tscn", "+page"), "a layout scene is not mistaken for a page scene")
	_check(ROUTER_UTILS.is_layout_scene("+layout.tscn", "+layout"), "a matching basename is recognized as a layout scene")
	_check(not ROUTER_UTILS.is_layout_scene("+page.tscn", "+layout"), "a page scene is not mistaken for a layout scene")

func _test_resolve_scene() -> void:
	var directory: String = "user://godeco-router-utils-probe"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))

	_check(ROUTER_UTILS.resolve_scene(directory, "+page", ["tscn", "scn"]) == "", "a missing scene resolves to an empty path")

	var tscn_path: String = directory.path_join("+page.tscn")
	_write_file(tscn_path)
	_check(ROUTER_UTILS.resolve_scene(directory, "+page", ["tscn", "scn"]) == tscn_path, "the first matching extension is resolved")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(tscn_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(directory))

func _test_scene_path_to_fs_path() -> void:
	var base_path: String = "res://routes/"
	_check(ROUTER_UTILS.scene_path_to_fs_path("res://routes/+page.tscn", base_path, "+page") == "/", "the root page resolves to the root route instead of the empty sentinel")
	_check(ROUTER_UTILS.scene_path_to_fs_path("res://routes/shop/+page.tscn", base_path, "+page") == "/shop/", "a page scene under base_path resolves to its rooted route directory")
	_check(ROUTER_UTILS.scene_path_to_fs_path("res://other/shop/+page.tscn", base_path, "+page") == "", "scenes outside base_path resolve to an empty string")
	_check(ROUTER_UTILS.scene_path_to_fs_path("res://routes-old/+page.tscn", base_path, "+page") == "", "sibling paths sharing the base path prefix are outside the route root")
	_check(ROUTER_UTILS.scene_path_to_fs_path("res://routes/shop/+layout.tscn", base_path, "+page") == "", "non-page scenes resolve to an empty string")

func _write_file(path: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("")
	file.close()

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
