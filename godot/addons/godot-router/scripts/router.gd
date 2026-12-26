extends Node

## Fires before anything is loaded. Listeners may cancel or register sequential holds.
signal before_navigate(navigation: Navigation)

## Fires after the destination is committed and [member page] has been rebuilt.
signal after_navigate(navigation: Navigation)

## Fires once the incoming root is ready. Replacement navigation also provides the live outgoing
## sibling root. Listeners may register concurrent visual tracks.
signal before_transition(navigation: Navigation)

const _SCENE_EXTENSIONS: PackedStringArray = ["tscn", "scn"]
const _RESOURCE_EXTENSIONS: PackedStringArray = ["tres", "res"]
const _ROUTE_INDEX_SCRIPT: Script = preload("res://addons/godot-router/scripts/routing/route-index.gd")
const _PREPARED_ROUTE_STORE_SCRIPT: Script = preload("res://addons/godot-router/scripts/navigation/prepared-route-store.gd")
const _NAVIGATION_DRIVER_SCRIPT: Script = preload("res://addons/godot-router/scripts/navigation/navigation-driver.gd")

var _config: RouterConfig = preload("res://addons/godot-router/router_config.tres")
var _page: Page = Page.new()
var _route_index: RefCounted
var _prepared_store: RefCounted
var _navigation_driver: RefCounted

## Current page information.
var page: Page:
	get:
		return _page

func _ready() -> void:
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
func get_routes(route_id_prefix: String = "") -> Array[RouteInfo]:
	return _route_index.get_routes(route_id_prefix)

## Returns the route descriptor matching [param raw_url], or null when no route matches.
func get_route(raw_url: String) -> RouteInfo:
	return _route_index.get_route(raw_url)

## Returns whether [param raw_url] matches a known static or parameterized route.
func has_route(raw_url: String) -> bool:
	return _route_index.has_route(raw_url)

## Returns the destination page context associated with [param node]'s route branch.
func get_page(node: Node) -> Page:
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

## Navigates to [param raw_url]. May be called without await; when awaited, returns after all holds,
## transition tracks, scene cleanup, history updates, and [signal after_navigate] complete.
func goto(raw_url: String) -> bool:
	return await _navigation_driver.goto(raw_url)

## Navigates to the previous history entry. Returns false at the boundary or during navigation.
func back() -> bool:
	return await _navigation_driver.back()

## Navigates to the next history entry. Returns false at the boundary or during navigation.
func forward() -> bool:
	return await _navigation_driver.forward()

## Returns whether a previous history entry can currently be navigated to.
func can_go_back() -> bool:
	return _navigation_driver.can_go_back()

## Returns whether a next history entry can currently be navigated to.
func can_go_forward() -> bool:
	return _navigation_driver.can_go_forward()
