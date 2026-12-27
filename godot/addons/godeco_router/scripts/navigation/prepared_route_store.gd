extends RefCounted

signal request_updated(canonical_url: String)

const PAGE_CONTEXT_META: StringName = &"_router_page_context"

var _host: Node
var _config: GodecoRouterConfig
var _route_index: RefCounted
var _scene_extensions: PackedStringArray
var _is_navigation_active: Callable
var _is_active_url: Callable
var _entries: Dictionary[String, Dictionary] = {}
var _persistent_routes: Dictionary[String, bool] = {}
var _next_request_id: int = 1

func _init(
	host: Node,
	config: GodecoRouterConfig,
	route_index: RefCounted,
	scene_extensions: PackedStringArray,
	is_navigation_active: Callable,
	is_active_url: Callable,
) -> void:
	_host = host
	_config = config
	_route_index = route_index
	_scene_extensions = scene_extensions
	_is_navigation_active = is_navigation_active
	_is_active_url = is_active_url

func request(raw_url: String, keep_alive: bool = false) -> Error:
	var request_data: Dictionary = _resolve_request(raw_url)
	if request_data.is_empty():
		return ERR_DOES_NOT_EXIST
	var canonical_url: String = request_data.canonical_url
	if keep_alive:
		_persistent_routes[canonical_url] = true
	if _is_active_url.call(canonical_url):
		return OK
	if _entries.has(canonical_url):
		return OK

	var request_id: int = _next_request_id
	_next_request_id += 1
	_entries[canonical_url] = {
		"id": request_id,
		"status": "queued",
		"cancelled": false,
		"claimed": false,
		"node": null,
		"page": request_data.page,
		"page_path": request_data.page_path,
		"packed_scene": null,
	}
	call_deferred("prepare", canonical_url, request_id)
	return OK

func prepare(canonical_url: String, request_id: int) -> void:
	var entry: Dictionary = _get_request(canonical_url, request_id)
	if entry.is_empty():
		return
	entry.status = "loading"
	var error: Error = ResourceLoader.load_threaded_request(entry.page_path, "PackedScene")
	if error != OK:
		_fail_request(canonical_url, request_id)
		return

	while ResourceLoader.load_threaded_get_status(entry.page_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await _host.get_tree().process_frame
		entry = _get_request(canonical_url, request_id)
		if entry.is_empty():
			return

	if ResourceLoader.load_threaded_get_status(entry.page_path) != ResourceLoader.THREAD_LOAD_LOADED:
		_fail_request(canonical_url, request_id)
		return
	var packed_scene := ResourceLoader.load_threaded_get(entry.page_path) as PackedScene
	if packed_scene == null:
		_fail_request(canonical_url, request_id)
		return
	entry.packed_scene = packed_scene
	entry.status = "loaded"
	request_updated.emit(canonical_url)

	while _is_navigation_active.call() and not bool(entry.claimed):
		await _host.get_tree().process_frame
		entry = _get_request(canonical_url, request_id)
		if entry.is_empty():
			return
	if not bool(entry.claimed):
		await _realize(canonical_url, request_id)

func claim(canonical_url: String) -> Node:
	if not _entries.has(canonical_url):
		return null
	var entry: Dictionary = _entries[canonical_url]
	entry.claimed = true
	while entry.status in ["queued", "loading", "realizing"]:
		await request_updated
		if not _entries.has(canonical_url):
			return null
		entry = _entries[canonical_url]
	if entry.status == "loaded":
		await _realize(canonical_url, int(entry.id))
		if not _entries.has(canonical_url):
			return null
		entry = _entries[canonical_url]
	if entry.status != "ready":
		return null

	var prepared_node: Variant = entry.node
	_remove_entry(canonical_url)
	if not is_instance_valid(prepared_node):
		return null
	var node := prepared_node as Node
	var parent: Node = node.get_parent()
	if parent != null:
		parent.remove_child(node)
	node.process_mode = Node.PROCESS_MODE_INHERIT
	if node is CanvasItem:
		(node as CanvasItem).visible = true
	return node

func settle_pending() -> void:
	var requests: Dictionary[String, int] = {}
	for canonical_url: String in _entries:
		var entry: Dictionary = _entries[canonical_url]
		if entry.status != "ready":
			requests[canonical_url] = int(entry.id)

	for canonical_url: String in requests:
		var request_id: int = requests[canonical_url]
		while true:
			var entry: Dictionary = _get_request(canonical_url, request_id)
			if entry.is_empty() or entry.status == "ready":
				break
			if entry.status == "loaded":
				await _realize(canonical_url, request_id)
				continue
			await _host.get_tree().process_frame

func is_persistent(canonical_url: String) -> bool:
	return _persistent_routes.has(canonical_url)

func park(canonical_url: String, node: Node) -> bool:
	if not is_instance_valid(node):
		return false
	var parent: Node = node.get_parent()
	if parent != null:
		parent.remove_child(node)
	node.process_mode = Node.PROCESS_MODE_DISABLED
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	_host.add_child(node)
	var instance_id: int = node.get_instance_id()
	_entries[canonical_url] = {
		"id": instance_id,
		"status": "ready",
		"cancelled": false,
		"claimed": false,
		"node": node,
		"page": null,
		"page_path": node.scene_file_path,
		"packed_scene": null,
	}
	node.tree_exited.connect(_on_prepared_tree_exited.bind(canonical_url, instance_id), CONNECT_ONE_SHOT)
	return true

func unpreload(raw_url: String) -> Error:
	var parsed: Dictionary = GodecoRouterUtils.parse_url(raw_url)
	var canonical_url: String = GodecoRouterUtils.build_url(
		GodecoRouterUtils.normalize_url(parsed.path),
		GodecoRouterUtils.to_string_dictionary(parsed.query_params),
	)
	var removed_intent: bool = _persistent_routes.erase(canonical_url)
	if _is_active_url.call(canonical_url):
		return OK if removed_intent else ERR_DOES_NOT_EXIST
	var had_entry: bool = _entries.has(canonical_url)
	if had_entry:
		_discard(canonical_url)
	return OK if removed_intent or had_entry else ERR_DOES_NOT_EXIST

func clear() -> void:
	var urls: PackedStringArray = _entries.keys()
	for canonical_url: String in urls:
		_discard(canonical_url)
	_persistent_routes.clear()

func _resolve_request(raw_url: String) -> Dictionary:
	var parsed: Dictionary = GodecoRouterUtils.parse_url(raw_url)
	var url_path: String = GodecoRouterUtils.normalize_url(parsed.path)
	var query_params: Dictionary[String, String] = GodecoRouterUtils.to_string_dictionary(parsed.query_params)
	var resolved: Dictionary = _route_index.resolve(url_path)
	if resolved.is_empty():
		return {}
	var route: GodecoRouteInfo = resolved.route
	var page_path: String = GodecoRouterUtils.resolve_scene(
		_config.base_path.path_join(route.route_id), _config.page_name, _scene_extensions
	)
	if page_path.is_empty():
		return {}
	var prepared_page: GodecoPage = GodecoPage.new()
	prepared_page.url = url_path
	prepared_page.route_id = route.route_id
	prepared_page.params = GodecoRouterUtils.to_string_dictionary(resolved.params)
	prepared_page.query_params = query_params.duplicate()
	return {
		"canonical_url": GodecoRouterUtils.build_url(url_path, query_params),
		"page": prepared_page,
		"page_path": page_path,
	}

func _realize(canonical_url: String, request_id: int) -> void:
	var entry: Dictionary = _get_request(canonical_url, request_id)
	if entry.is_empty() or entry.status != "loaded":
		return
	entry.status = "realizing"
	var packed_scene := entry.packed_scene as PackedScene
	var prepared_node: Node = packed_scene.instantiate()
	if prepared_node == null:
		_fail_request(canonical_url, request_id)
		return
	var prepared_page := entry.page as GodecoPage
	prepared_page.node = prepared_node
	prepared_node.set_meta(PAGE_CONTEXT_META, prepared_page)
	prepared_node.process_mode = Node.PROCESS_MODE_DISABLED
	if prepared_node is CanvasItem:
		(prepared_node as CanvasItem).visible = false
	_host.add_child(prepared_node)
	if not prepared_node.is_node_ready():
		await prepared_node.ready
	if prepared_node.has_method("_prepare_route"):
		await prepared_node.call("_prepare_route")

	entry = _get_request(canonical_url, request_id)
	if entry.is_empty():
		if is_instance_valid(prepared_node):
			prepared_node.queue_free()
		return
	entry.node = prepared_node
	entry.packed_scene = null
	entry.status = "ready"
	prepared_node.tree_exited.connect(
		_on_prepared_tree_exited.bind(canonical_url, request_id), CONNECT_ONE_SHOT
	)
	request_updated.emit(canonical_url)

func _get_request(canonical_url: String, request_id: int) -> Dictionary:
	if not _entries.has(canonical_url):
		return {}
	var entry: Dictionary = _entries[canonical_url]
	if int(entry.id) != request_id or bool(entry.cancelled):
		return {}
	return entry

func _fail_request(canonical_url: String, request_id: int) -> void:
	var entry: Dictionary = _get_request(canonical_url, request_id)
	if entry.is_empty():
		return
	push_error('GodecoRouter: failed to prepare scene "%s" for "%s".' % [entry.page_path, canonical_url])
	_remove_entry(canonical_url)
	request_updated.emit(canonical_url)

func _discard(canonical_url: String) -> void:
	if not _entries.has(canonical_url):
		return
	var entry: Dictionary = _entries[canonical_url]
	entry.cancelled = true
	var prepared_node: Variant = entry.node
	_remove_entry(canonical_url)
	if is_instance_valid(prepared_node):
		(prepared_node as Node).queue_free()
	request_updated.emit(canonical_url)

func _remove_entry(canonical_url: String) -> void:
	_entries.erase(canonical_url)

func _on_prepared_tree_exited(canonical_url: String, request_id: int) -> void:
	var entry: Dictionary = _get_request(canonical_url, request_id)
	if not entry.is_empty():
		_remove_entry(canonical_url)
