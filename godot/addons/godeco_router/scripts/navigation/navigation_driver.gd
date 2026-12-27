extends RefCounted

const NAVIGATION_HISTORY_SCRIPT: Script = preload("res://addons/godeco_router/scripts/navigation/navigation_history.gd")
const PAGE_CONTEXT_META: StringName = &"_router_page_context"

enum HistoryAction { PUSH, BACK, FORWARD }

var page: GodecoPage

var _host: Node
var _config: GodecoRouterConfig
var _route_index: RefCounted
var _prepared_store: RefCounted
var _scene_extensions: PackedStringArray
var _history: RefCounted
var _active_routes: Dictionary[String, GodecoRoute] = {}
var _is_navigating: bool = false
var _navigation_target_url: String = ""

func _init(host: Node, config: GodecoRouterConfig, route_index: RefCounted, scene_extensions: PackedStringArray, initial_page: GodecoPage) -> void:
	_host = host
	_config = config
	_route_index = route_index
	_scene_extensions = scene_extensions
	page = initial_page
	_history = NAVIGATION_HISTORY_SCRIPT.new(_config.history_max_size)

func set_prepared_store(prepared_store: RefCounted) -> void:
	_prepared_store = prepared_store

func bootstrap() -> void:
	var current: Node = _host.get_tree().current_scene
	if current == null:
		return
	var fs_path: String = GodecoRouterUtils.scene_path_to_fs_path(current.scene_file_path, _config.base_path, _config.page_name)
	if fs_path == "":
		return
	_bootstrap_current_scene(current, GodecoRouterUtils.fs_path_to_url(fs_path))

func _bootstrap_current_scene(current: Node, url: String) -> void:
	await goto(url)
	if is_instance_valid(current) and page.url == url:
		current.queue_free()

func get_page(node: Node) -> GodecoPage:
	var current: Node = node
	while current != null:
		if current.has_meta(PAGE_CONTEXT_META):
			return current.get_meta(PAGE_CONTEXT_META) as GodecoPage
		current = current.get_parent()
	return null

func goto(raw_url: String) -> void:
	await _navigate(raw_url, HistoryAction.PUSH)

func back() -> void:
	if not can_go_back():
		return
	await _navigate(_history.peek_back(), HistoryAction.BACK)

func forward() -> void:
	if not can_go_forward():
		return
	await _navigate(_history.peek_forward(), HistoryAction.FORWARD)

func can_go_back() -> bool:
	return _history.can_go_back()

func can_go_forward() -> bool:
	return _history.can_go_forward()

func is_navigation_active() -> bool:
	return _is_navigating

func is_active_url(canonical_url: String) -> bool:
	return canonical_url == _navigation_target_url or canonical_url == _get_current_canonical_url()

func _navigate(raw_url: String, history_action: HistoryAction) -> void:
	if _is_navigating:
		return
	_is_navigating = true
	await _navigate_unlocked(raw_url, history_action)
	_navigation_target_url = ""
	_is_navigating = false

func _navigate_unlocked(raw_url: String, history_action: HistoryAction) -> void:
	var outgoing_canonical_url: String = _get_current_canonical_url()
	var parsed: Dictionary = GodecoRouterUtils.parse_url(raw_url)
	var url_path: String = GodecoRouterUtils.normalize_url(parsed.path)
	var query_params: Dictionary[String, String] = GodecoRouterUtils.to_string_dictionary(parsed.query_params)
	var resolved: Dictionary = _route_index.resolve(url_path)
	if resolved.is_empty():
		push_warning('GodecoRouter: no route matches "%s".' % raw_url)
		return
	var route: GodecoRouteInfo = resolved.route
	var params: Dictionary[String, String] = GodecoRouterUtils.to_string_dictionary(resolved.params)
	if url_path == page.url and params == page.params and query_params == page.query_params:
		return

	var route_path: String = route.route_id
	var new_segments: PackedStringArray = route_path.split("/", false)
	var old_segments: PackedStringArray = page.route_id.split("/", false)
	var div_idx: int = 0
	while div_idx < old_segments.size() and div_idx < new_segments.size() and old_segments[div_idx] == new_segments[div_idx]:
		div_idx += 1

	var navigation: GodecoNavigation = GodecoNavigation.new()
	navigation.to = _make_page(url_path, route_path, params, query_params)
	if page.url != "":
		navigation.from = _make_page(page.url, page.route_id, page.params, page.query_params)
	_host.before_navigate.emit(navigation)
	if navigation.is_cancelled:
		return
	var had_holds: bool = navigation._has_holds()
	await navigation._await_holds()
	if had_holds:
		await _await_render_frame()

	var canonical_url: String = GodecoRouterUtils.build_url(url_path, query_params)
	_navigation_target_url = canonical_url
	var prepared_page_instance: Node = await _prepared_store.claim(canonical_url)
	var target_slot: Node = _find_target_slot(old_segments, new_segments, div_idx)
	var first_new_node: Node = null
	var current_parent: Node = target_slot
	var incoming_routes: Dictionary[String, GodecoRoute] = {}
	if target_slot == null:
		var root_layout_path: String = _get_root_layout_path()
		if root_layout_path != "":
			var root_layout: Node = GodecoRouterUtils.instantiate_scene(root_layout_path)
			if root_layout == null:
				if is_instance_valid(prepared_page_instance):
					prepared_page_instance.free()
				return
			GodecoRouterUtils.apply_debug_route_name(root_layout, _config.layout_name, _config.page_name)
			GodecoRouterUtils.register_route_entry(root_layout, incoming_routes)
			first_new_node = root_layout
			current_parent = GodecoRouterUtils.find_slot(root_layout)

	var built: Dictionary = GodecoRouterUtils.build_branch(
		new_segments, div_idx, _config.base_path, _config, _scene_extensions,
		incoming_routes, current_parent, first_new_node, prepared_page_instance
	)
	if built.is_empty():
		return
	first_new_node = built.root
	var page_instance: Node = built.page
	navigation.to.node = page_instance
	page_instance.set_meta(PAGE_CONTEXT_META, navigation.to)

	var outgoing_index: int = -1
	if target_slot == null:
		GodecoRouterUtils.attach_child_safe(_host.get_tree().root, first_new_node)
	else:
		if first_new_node is CanvasItem:
			(first_new_node as CanvasItem).visible = false
		first_new_node.process_mode = Node.PROCESS_MODE_DISABLED
		outgoing_index = GodecoRouterUtils.stage_sibling(target_slot, first_new_node)

	if not first_new_node.is_node_ready():
		await first_new_node.ready
	if not page_instance.is_node_ready():
		await page_instance.ready
	if navigation.from == null:
		await _prepared_store.settle_pending()
	await _await_render_frame()

	navigation.outgoing_root = target_slot
	navigation.incoming_root = first_new_node
	_host.before_transition.emit(navigation)
	if target_slot != null and navigation._should_detach_outgoing():
		var outgoing_parent: Node = target_slot.get_parent()
		if outgoing_parent != null:
			outgoing_parent.remove_child(target_slot)
	first_new_node.process_mode = Node.PROCESS_MODE_INHERIT
	if first_new_node is CanvasItem:
		(first_new_node as CanvasItem).visible = true
	await navigation._await_transition()

	var parked_outgoing: bool = false
	if target_slot != null and _prepared_store.is_persistent(outgoing_canonical_url):
		parked_outgoing = _prepared_store.park(outgoing_canonical_url, page.node)
	for scene_path: String in incoming_routes:
		_active_routes[scene_path] = incoming_routes[scene_path]
	_prune_active_routes(new_segments)
	if target_slot != null:
		var outgoing_is_parked_page: bool = parked_outgoing and target_slot == page.node
		GodecoRouterUtils.commit_sibling(target_slot, first_new_node, outgoing_index, not outgoing_is_parked_page)
		await _host.get_tree().process_frame

	_rebuild_current_page(url_path, route_path, params, query_params)
	match history_action:
		HistoryAction.PUSH:
			_history.push(canonical_url)
		HistoryAction.BACK:
			_history.commit_back()
		HistoryAction.FORWARD:
			_history.commit_forward()
	_host.after_navigate.emit(navigation)
	navigation.complete.emit()

func _find_target_slot(old_segments: PackedStringArray, new_segments: PackedStringArray, div_idx: int) -> Node:
	if div_idx < old_segments.size():
		return _find_first_active_node(old_segments, div_idx + 1)
	if page.url != "" and old_segments.is_empty() and not new_segments.is_empty():
		var root_page_path: String = GodecoRouterUtils.resolve_scene(_config.base_path, _config.page_name, _scene_extensions)
		if root_page_path != "" and _active_routes.has(root_page_path):
			return _active_routes[root_page_path].node
	elif div_idx > 0:
		var segment: String = GodecoRouterUtils.get_path_up_to(new_segments, div_idx)
		var page_path: String = GodecoRouterUtils.resolve_scene(_config.base_path.path_join(segment), _config.page_name, _scene_extensions)
		var layout_path: String = GodecoRouterUtils.resolve_scene(_config.base_path.path_join(segment), _config.layout_name, _scene_extensions)
		if page_path != "" and _active_routes.has(page_path):
			return _active_routes[page_path].node
		if layout_path != "" and _active_routes.has(layout_path):
			return _active_routes[layout_path].node
	return null

func _get_root_layout_path() -> String:
	return GodecoRouterUtils.resolve_scene(_config.base_path, _config.layout_name, _scene_extensions)

func _find_first_active_node(segments: PackedStringArray, start_depth: int) -> Node:
	for depth: int in range(start_depth, segments.size() + 1):
		var segment: String = GodecoRouterUtils.get_path_up_to(segments, depth)
		var directory: String = _config.base_path.path_join(segment)
		var layout_path: String = GodecoRouterUtils.resolve_scene(directory, _config.layout_name, _scene_extensions)
		if layout_path != "" and _active_routes.has(layout_path):
			return _active_routes[layout_path].node
		var page_path: String = GodecoRouterUtils.resolve_scene(directory, _config.page_name, _scene_extensions)
		if page_path != "" and _active_routes.has(page_path):
			return _active_routes[page_path].node
	return null

func _get_current_canonical_url() -> String:
	if page.url.is_empty():
		return ""
	return GodecoRouterUtils.build_url(page.url, page.query_params)

func _await_render_frame() -> void:
	await _host.get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		await _host.get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw

func _make_page(url: String, route_id: String, params: Dictionary[String, String], query_params: Dictionary[String, String]) -> GodecoPage:
	var target: GodecoPage = GodecoPage.new()
	target.url = url
	target.route_id = route_id
	target.params = params.duplicate()
	target.query_params = query_params.duplicate()
	return target

func _rebuild_current_page(url: String, route_id: String, params: Dictionary[String, String], query_params: Dictionary[String, String]) -> void:
	var page_path: String = GodecoRouterUtils.resolve_scene(_config.base_path.path_join(route_id), _config.page_name, _scene_extensions)
	var page_route: GodecoRoute = _active_routes[page_path]
	page.url = url
	page.route_id = route_id
	page.node = page_route.node
	page.params = params.duplicate()
	page.query_params = query_params.duplicate()

func _prune_active_routes(new_segments: PackedStringArray) -> void:
	var keys_to_remove: Array[String] = []
	var root_layout_path: String = _get_root_layout_path()
	for key: String in _active_routes:
		if key == root_layout_path:
			continue
		var route_path: String = key.get_base_dir().trim_prefix(_config.base_path)
		var route_segments: PackedStringArray = PackedStringArray()
		if route_path != "":
			route_segments = route_path.split("/", false)
		var is_on_path: bool = true
		for index: int in range(route_segments.size()):
			if index >= new_segments.size() or route_segments[index] != new_segments[index]:
				is_on_path = false
				break
		if is_on_path:
			if GodecoRouterUtils.is_page_scene(key, _config.page_name) and route_segments.size() < new_segments.size():
				keys_to_remove.append(key)
		else:
			keys_to_remove.append(key)
	for key: String in keys_to_remove:
		_active_routes.erase(key)
