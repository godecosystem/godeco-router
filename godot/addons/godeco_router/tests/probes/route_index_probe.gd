extends SceneTree

## Verifies RouteIndex's route-folder scanning: URL derivation (group-folder stripping), route
## lookup by URL/prefix, and layout/page metadata inheritance for nested routes.
const ROUTER_CONFIG_SCRIPT: Script = preload("res://addons/godeco_router/scripts/router_config.gd")
const ROUTE_INDEX_SCRIPT: Script = preload("res://addons/godeco_router/scripts/routing/route_index.gd")
const PAGE_METADATA_SCRIPT: Script = preload("res://addons/godeco_router/scripts/metadata/route_page_metadata.gd")
const LAYOUT_METADATA_SCRIPT: Script = preload("res://addons/godeco_router/scripts/metadata/route_layout_metadata.gd")
const SCENE_EXTENSIONS: PackedStringArray = ["tscn", "scn"]
const RESOURCE_EXTENSIONS: PackedStringArray = ["tres", "res"]
const FIXTURE_ROOT: String = "user://godeco-router-index-probe"
const MATCHER_ROOT: String = "user://godeco-router-index-params"

var _failures: PackedStringArray = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_remove_fixture()
	_build_fixture()

	var config: GodecoRouterConfig = ROUTER_CONFIG_SCRIPT.new()
	config.base_path = FIXTURE_ROOT
	config.params_path = MATCHER_ROOT
	config.auto_bootstrap = false
	var route_index: RefCounted = ROUTE_INDEX_SCRIPT.new(config, SCENE_EXTENSIONS, RESOURCE_EXTENSIONS)
	route_index.build()

	_check(route_index.get_available_routes() == PackedStringArray(["/about", "/files/[...path]", "/shop", "/shop/[id=integer]", "/shop/[slug]", "/shop/items"]), "route folders scan into sorted literal and parameterized URLs")
	_check(route_index.has_route("/shop") and route_index.has_route("/shop/items") and not route_index.has_route("/missing"), "has_route reports known and unknown URLs")
	_check(route_index.has_route("/shop/42"), "a concrete URL resolves through a named matcher route")
	_check(route_index.get_route("/shop/items").route_id == "(group)/shop/items", "a literal route takes precedence over dynamic siblings")
	_check(route_index.get_route("/shop/not-an-integer").route_id == "(group)/shop/[slug]", "a plain parameter route handles values rejected by a matcher")
	_check(route_index.get_route("/files/a/b").route_id == "files/[...path]", "a rest route captures multiple URL segments")

	var shop_route: GodecoRouteInfo = route_index.get_route("/shop")
	_check(shop_route != null and shop_route.route_id == "(group)/shop", "route_id retains the filesystem group folder")
	_check(shop_route.layout_metadata.size() == 1, "a route's own layout metadata is captured")
	_check(shop_route.page_metadata == null, "a route without page metadata leaves it unset")

	var items_route: GodecoRouteInfo = route_index.get_route("/shop/items")
	_check(items_route != null and items_route.layout_metadata.size() == 1, "layout metadata is inherited by nested routes")
	_check(items_route.page_metadata != null, "a route's own page metadata is captured")
	_check(is_instance_of(items_route.get_page_metadata(), PAGE_METADATA_SCRIPT), "page metadata resolves to a GodecoRoutePageMetadata instance")
	_check(is_instance_of(items_route.get_layout_metadata()[0], LAYOUT_METADATA_SCRIPT), "layout metadata resolves to GodecoRouteLayoutMetadata instances")

	var about_route: GodecoRouteInfo = route_index.get_route("/about")
	_check(about_route != null and about_route.layout_metadata.is_empty(), "routes with no ancestor layout metadata have an empty list")

	var group_routes: Array[GodecoRouteInfo] = route_index.get_routes("(group)/shop")
	_check(group_routes.map(func(route: GodecoRouteInfo) -> String: return route.url) == ["/shop", "/shop/[id=integer]", "/shop/[slug]", "/shop/items"], "get_routes includes literal and parameterized routes sorted by URL")
	_check(route_index.get_routes("about").size() == 1, "get_routes matches an exact route_id")

	_remove_fixture()
	if _failures.is_empty():
		print("Godeco Router route index probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _build_fixture() -> void:
	_write_file(MATCHER_ROOT.path_join("integer.gd"), "extends RefCounted\n\nfunc match(value: String) -> bool:\n\treturn value.is_valid_int()\n")
	_write_file(FIXTURE_ROOT.path_join("+layout.tscn"), "")
	_write_file(FIXTURE_ROOT.path_join("about/+page.tscn"), "")
	_write_file(FIXTURE_ROOT.path_join("(group)/shop/+page.tscn"), "")
	_write_file(FIXTURE_ROOT.path_join("(group)/shop/+layout.tscn"), "")
	_write_file(FIXTURE_ROOT.path_join("(group)/shop/+layout-metadata.tres"), _metadata_resource_text(LAYOUT_METADATA_SCRIPT))
	_write_file(FIXTURE_ROOT.path_join("(group)/shop/[slug]/+page.tscn"), "")
	_write_file(FIXTURE_ROOT.path_join("(group)/shop/[id=integer]/+page.tscn"), "")
	_write_file(FIXTURE_ROOT.path_join("(group)/shop/items/+page.tscn"), "")
	_write_file(FIXTURE_ROOT.path_join("(group)/shop/items/+page-metadata.tres"), _metadata_resource_text(PAGE_METADATA_SCRIPT))
	_write_file(FIXTURE_ROOT.path_join("files/[...path]/+page.tscn"), "")

func _metadata_resource_text(script: Script) -> String:
	return '[gd_resource type="Resource" load_steps=2 format=3]\n\n[ext_resource type="Script" path="%s" id="1"]\n\n[resource]\nscript = ExtResource("1")\n' % script.resource_path

func _write_file(path: String, contents: String) -> void:
	var absolute_dir: String = ProjectSettings.globalize_path(path.get_base_dir())
	DirAccess.make_dir_recursive_absolute(absolute_dir)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(contents)
	file.close()

func _remove_fixture() -> void:
	for fixture_path: String in [FIXTURE_ROOT, MATCHER_ROOT]:
		var absolute_root: String = ProjectSettings.globalize_path(fixture_path)
		if DirAccess.dir_exists_absolute(absolute_root):
			_remove_directory_recursive(absolute_root)

func _remove_directory_recursive(absolute_path: String) -> void:
	var directory: DirAccess = DirAccess.open(absolute_path)
	if not directory:
		return
	directory.list_dir_begin()
	var entry: String = directory.get_next()
	while not entry.is_empty():
		var entry_path: String = absolute_path.path_join(entry)
		if directory.current_is_dir():
			_remove_directory_recursive(entry_path)
		else:
			DirAccess.remove_absolute(entry_path)
		entry = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(absolute_path)

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
