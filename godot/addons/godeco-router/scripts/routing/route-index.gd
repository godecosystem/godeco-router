extends RefCounted

const ROUTE_PATTERN_SCRIPT: Script = preload("res://addons/godeco-router/scripts/routing/route-pattern.gd")
const MATCHER_REGISTRY_SCRIPT: Script = preload("res://addons/godeco-router/scripts/routing/matcher-registry.gd")

var _config: RouterConfig
var _scene_extensions: PackedStringArray
var _resource_extensions: PackedStringArray
var _routes_by_url: Dictionary[String, RouteInfo] = {}
var _dynamic_routes: Array[RouteInfo] = []
var _matchers: RefCounted

func _init(
	config: RouterConfig,
	scene_extensions: PackedStringArray,
	resource_extensions: PackedStringArray,
) -> void:
	_config = config
	_scene_extensions = scene_extensions
	_resource_extensions = resource_extensions

func build() -> void:
	_routes_by_url.clear()
	_dynamic_routes.clear()
	_matchers = MATCHER_REGISTRY_SCRIPT.new(_config.params_path)
	_scan_route_dir(_config.base_path, "", [])
	_dynamic_routes.sort_custom(_is_route_more_specific)

func get_available_routes() -> PackedStringArray:
	var routes: PackedStringArray = _routes_by_url.keys()
	routes.sort()
	return routes

func get_routes(route_id_prefix: String = "") -> Array[RouteInfo]:
	var prefix: String = route_id_prefix.trim_prefix("/").trim_suffix("/")
	var routes: Array[RouteInfo] = []
	for url: String in _routes_by_url:
		var route: RouteInfo = _routes_by_url[url]
		if prefix == "" or route.route_id == prefix or route.route_id.begins_with(prefix + "/"):
			routes.append(route)
	routes.sort_custom(func(a: RouteInfo, b: RouteInfo) -> bool: return a.url < b.url)
	return routes

func get_route(raw_url: String) -> RouteInfo:
	var parsed: Dictionary = RouterUtils.parse_url(raw_url)
	var resolved: Dictionary = resolve(RouterUtils.normalize_url(parsed.path))
	return resolved.get("route")

func has_route(raw_url: String) -> bool:
	return get_route(raw_url) != null

func resolve(url_path: String) -> Dictionary:
	if _routes_by_url.has(url_path):
		return {"route": _routes_by_url[url_path], "params": {}}
	for route: RouteInfo in _dynamic_routes:
		var matched: Dictionary = route.pattern.match(url_path, _matchers)
		if not matched.is_empty():
			return {"route": route, "params": matched.params}
	return {}

func _scan_route_dir(abs_dir: String, rel_dir: String, inherited_layout_metadata: Array[RouteMetadataEntry]) -> void:
	var dir: DirAccess = DirAccess.open(abs_dir)
	if dir == null:
		push_error('Router: could not open route directory "%s".' % abs_dir)
		return

	var page_match: String = ""
	var layout_match: String = ""
	var child_directories: PackedStringArray = []
	dir.list_dir_begin()
	while true:
		var entry: String = dir.get_next()
		if entry == "":
			break
		if entry.begins_with("."):
			continue

		var next_abs: String = abs_dir.path_join(entry)
		if dir.current_is_dir():
			child_directories.append(entry)
		elif RouterUtils.is_page_scene(entry, _config.page_name) and entry.get_extension() in _scene_extensions:
			assert(page_match == "", 'Router: multiple page scenes found for "%s" in "%s" (found "%s" and "%s").' % [_config.page_name, abs_dir, page_match, entry])
			page_match = entry
		elif RouterUtils.is_layout_scene(entry, _config.layout_name) and entry.get_extension() in _scene_extensions:
			assert(layout_match == "", 'Router: multiple layout scenes found for "%s" in "%s".' % [_config.layout_name, abs_dir])
			layout_match = entry
	dir.list_dir_end()

	var layout_metadata: Array[RouteMetadataEntry] = inherited_layout_metadata.duplicate()
	if layout_match != "":
		var layout_metadata_path: String = _resolve_metadata(abs_dir, _config.layout_name)
		if layout_metadata_path != "":
			layout_metadata.append(_make_metadata_entry(RouteMetadataEntry.OwnerType.LAYOUT, rel_dir, layout_metadata_path))

	if page_match != "":
		var url: String = RouterUtils.fs_path_to_url(rel_dir)
		assert(not _routes_by_url.has(url), 'Router: duplicate URL "%s" produced by route folders "%s" and "%s".' % [url, _routes_by_url[url].route_id if _routes_by_url.has(url) else "", rel_dir])
		var route: RouteInfo = RouteInfo.new()
		route.url = url
		route.route_id = rel_dir
		route.pattern = ROUTE_PATTERN_SCRIPT.create(url, rel_dir)
		route.layout_metadata = layout_metadata.duplicate()
		var page_metadata_path: String = _resolve_metadata(abs_dir, _config.page_name)
		if page_metadata_path != "":
			route.page_metadata = _make_metadata_entry(RouteMetadataEntry.OwnerType.PAGE, rel_dir, page_metadata_path)
		_routes_by_url[url] = route
		if route.pattern.is_dynamic:
			for existing: RouteInfo in _dynamic_routes:
				assert(existing.pattern.structure_key() != route.pattern.structure_key(), 'Router: ambiguous route patterns "%s" and "%s".' % [existing.route_id, route.route_id])
			_dynamic_routes.append(route)

	child_directories.sort()
	for child_directory: String in child_directories:
		var child_rel: String = rel_dir.path_join(child_directory) if rel_dir != "" else child_directory
		_scan_route_dir(abs_dir.path_join(child_directory), child_rel, layout_metadata)

func _is_route_more_specific(first: RouteInfo, second: RouteInfo) -> bool:
	var first_key: PackedInt32Array = first.pattern.precedence_key()
	var second_key: PackedInt32Array = second.pattern.precedence_key()
	var shared_size: int = mini(first_key.size(), second_key.size())
	for index: int in shared_size:
		if first_key[index] != second_key[index]:
			return first_key[index] > second_key[index]
	if first_key.size() != second_key.size():
		return first_key.size() > second_key.size()
	return first.url < second.url

func _resolve_metadata(abs_dir: String, owner_name: String) -> String:
	var basename: String = owner_name + _config.metadata_suffix
	var found: String = ""
	for extension: String in _resource_extensions:
		var candidate: String = abs_dir.path_join("%s.%s" % [basename, extension])
		if ResourceLoader.exists(candidate):
			assert(found == "", 'Router: multiple metadata resources found for "%s" in "%s".' % [basename, abs_dir])
			found = candidate
	return found

func _make_metadata_entry(owner_type: RouteMetadataEntry.OwnerType, route_id: String, resource_path: String) -> RouteMetadataEntry:
	var entry: RouteMetadataEntry = RouteMetadataEntry.new()
	entry.owner_type = owner_type
	entry.route_id = route_id
	entry.resource_path = resource_path
	return entry