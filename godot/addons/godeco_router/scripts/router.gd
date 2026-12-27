extends Node

## Fires before anything is loaded. Listeners may cancel or register sequential holds.
signal before_navigate(navigation: GodecoNavigation)

## Fires after the destination is committed and [member page] has been rebuilt.
signal after_navigate(navigation: GodecoNavigation)

## Fires once the incoming root is ready. Replacement navigation also provides the live outgoing
## sibling root. Listeners may register concurrent visual tracks.
signal before_transition(navigation: GodecoNavigation)

const _SCENE_EXTENSIONS: PackedStringArray = ["tscn", "scn"]
const _RESOURCE_EXTENSIONS: PackedStringArray = ["tres", "res"]
const _ROUTE_INDEX_SCRIPT: Script = preload("res://addons/godeco_router/scripts/routing/route_index.gd")
const _PREPARED_ROUTE_STORE_SCRIPT: Script = preload("res://addons/godeco_router/scripts/navigation/prepared_route_store.gd")
const _NAVIGATION_DRIVER_SCRIPT: Script = preload("res://addons/godeco_router/scripts/navigation/navigation_driver.gd")
const _CONFIG_PATH_SETTING: String = "godecosystem/router/config_path"
const _DEFAULT_CONFIG_PATH: String = "res://godeco_router.config.tres"
const _FALLBACK_CONFIG_PATH: String = "res://addons/godeco_router/default.config.tres"

var _config: GodecoRouterConfig
var _page: GodecoPage = GodecoPage.new()
var _route_index: RefCounted
var _prepared_store: RefCounted
var _navigation_driver: RefCounted

## Current page information.
var page: GodecoPage:
	get:
		return _page

func _ready() -> void:
	var configured_path: Variant = ProjectSettings.get_setting(_CONFIG_PATH_SETTING, _DEFAULT_CONFIG_PATH)
	if not configured_path is String or configured_path.is_empty():
		push_error("Godeco Router: the configured config path must be a non-empty resource path string.")
		return
	var config_path: String = configured_path
	if not ResourceLoader.exists(config_path):
		push_warning("Godeco Router: configuration not found at '%s'; using '%s'." % [
			config_path, _FALLBACK_CONFIG_PATH,
		])
		config_path = _FALLBACK_CONFIG_PATH
	_config = load(config_path) as GodecoRouterConfig
	if _config == null:
		push_error("Godeco Router: configuration must be a GodecoRouterConfig: %s" % config_path)
		return
	_route_index = _ROUTE_INDEX_SCRIPT.new(_config, _SCENE_EXTENSIONS, _RESOURCE_EXTENSIONS)
	_route_index.build()
	_navigation_driver = _NAVIGATION_DRIVER_SCRIPT.new(self, _config, _route_index, _SCENE_EXTENSIONS, _page)
	_prepared_store = _PREPARED_ROUTE_STORE_SCRIPT.new(
		self,
		_config,
		_route_index,
		_SCENE_EXTENSIONS,
		_navigation_driver.is_navigation_active,
		_navigation_driver.is_active_url,
	)
	_navigation_driver.set_prepared_store(_prepared_store)
	if _config.auto_bootstrap:
		_navigation_driver.bootstrap()

## Every navigable route URL (group folders stripped), sorted alphabetically.
func get_available_routes() -> PackedStringArray:
	return _route_index.get_available_routes()

## Every route under [param route_id_prefix], sorted by URL. The prefix uses filesystem route
## segments, so group folders remain queryable even though URLs omit them.
func get_routes(route_id_prefix: String = "") -> Array[GodecoRouteInfo]:
	return _route_index.get_routes(route_id_prefix)

## Returns the route descriptor matching [param raw_url], or null when no route matches.
func get_route(raw_url: String) -> GodecoRouteInfo:
	return _route_index.get_route(raw_url)

## Returns whether [param raw_url] matches a known static or parameterized route.
func has_route(raw_url: String) -> bool:
	return _route_index.has_route(raw_url)

## Returns the destination page context associated with [param node]'s route branch.
func get_page(node: Node) -> GodecoPage:
	return _navigation_driver.get_page(node)

## Requests preparation and returns immediately. [constant OK] means the valid route is active,
## queued, loading, or prepared; it does not mean preparation has completed.
func preload_route(raw_url: String, keep_alive: bool = false) -> Error:
	return _prepared_store.request(raw_url, keep_alive)

## Removes preparation or keep-alive intent for [param raw_url], freeing any inactive cached page.
## Returns [constant ERR_DOES_NOT_EXIST] when that URL has no preload state.
func unpreload_route(raw_url: String) -> Error:
	return _prepared_store.unpreload(raw_url)

## Frees every inactive prepared page and clears all keep-alive intent.
func clear_preload_cache() -> void:
	_prepared_store.clear()

## Attempts navigation to [param raw_url]. Awaiting waits for the attempt, not necessarily success.
func goto(raw_url: String) -> void:
	await _navigation_driver.goto(raw_url)

## Attempts navigation to the previous history entry. Does nothing at the boundary or during navigation.
func back() -> void:
	await _navigation_driver.back()

## Attempts navigation to the next history entry. Does nothing at the boundary or during navigation.
func forward() -> void:
	await _navigation_driver.forward()

## Returns whether a previous committed history entry exists, independent of navigation activity.
func can_go_back() -> bool:
	return _navigation_driver.can_go_back()

## Returns whether a next committed history entry exists, independent of navigation activity.
func can_go_forward() -> bool:
	return _navigation_driver.can_go_forward()

## Returns whether a navigation attempt is active, including during completion signals.
func is_navigating() -> bool:
	return _navigation_driver.is_navigation_active()
