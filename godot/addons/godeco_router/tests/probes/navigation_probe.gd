extends SceneTree

const ROUTER_CONFIG_SCRIPT: Script = preload("res://addons/godeco_router/scripts/router_config.gd")
const SLOT_SCRIPT: Script = preload("res://addons/godeco_router/scripts/slot.gd")
const ROUTE_INDEX_SCRIPT: Script = preload("res://addons/godeco_router/scripts/routing/route_index.gd")
const PREPARED_ROUTE_STORE_SCRIPT: Script = preload("res://addons/godeco_router/scripts/navigation/prepared_route_store.gd")
const NAVIGATION_DRIVER_SCRIPT: Script = preload("res://addons/godeco_router/scripts/navigation/navigation_driver.gd")
const SCENE_EXTENSIONS: PackedStringArray = ["tscn", "scn"]
const RESOURCE_EXTENSIONS: PackedStringArray = ["tres", "res"]
const FIXTURE_ROOT: String = "user://godeco-router-nav-probe"

class GodecoTransitionTarget extends Node:
	func on_transition() -> void:
		pass

class GodecoRouterHarness extends Node:
	signal before_navigate(navigation: GodecoNavigation)
	signal before_transition(navigation: GodecoNavigation)
	signal after_navigate(navigation: GodecoNavigation)

	var page: GodecoPage = GodecoPage.new()
	var route_index: RefCounted
	var prepared_store: RefCounted
	var navigation_driver: RefCounted

	func setup(config: GodecoRouterConfig) -> void:
		route_index = ROUTE_INDEX_SCRIPT.new(config, SCENE_EXTENSIONS, RESOURCE_EXTENSIONS)
		route_index.build()
		navigation_driver = NAVIGATION_DRIVER_SCRIPT.new(self, config, route_index, SCENE_EXTENSIONS, page)
		prepared_store = PREPARED_ROUTE_STORE_SCRIPT.new(
			self,
			config,
			route_index,
			SCENE_EXTENSIONS,
			navigation_driver.is_navigation_active,
			navigation_driver.is_active_url,
		)
		navigation_driver.set_prepared_store(prepared_store)

	func goto(url: String) -> void:
		await navigation_driver.goto(url)

	func back() -> void:
		await navigation_driver.back()

	func forward() -> void:
		await navigation_driver.forward()

	func can_go_back() -> bool:
		return navigation_driver.can_go_back()

	func can_go_forward() -> bool:
		return navigation_driver.can_go_forward()

	func is_navigating() -> bool:
		return navigation_driver.is_navigation_active()

	func preload_route(url: String, keep_alive: bool = false) -> Error:
		return prepared_store.request(url, keep_alive)

	func unpreload_route(url: String) -> Error:
		return prepared_store.unpreload(url)

var _failures: PackedStringArray = []
var _router: GodecoRouterHarness
var _root_layout: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	_remove_fixture()
	_build_fixture()
	var config: GodecoRouterConfig = ROUTER_CONFIG_SCRIPT.new()
	config.base_path = FIXTURE_ROOT + "/"
	config.auto_bootstrap = false
	_check(config.base_path == FIXTURE_ROOT, "a trailing slash is removed from the configured base path")

	_router = GodecoRouterHarness.new()
	root.add_child(_router)
	_router.setup(config)
	_test_route_index()
	await _test_initial_navigation()
	await _test_dynamic_and_shared_layout_navigation()
	await _test_cancel_and_hold()
	await _test_concurrent_transitions()
	await _test_invalidated_transition()
	await _test_caller_managed_preparation()
	await _test_preparation_contract()
	await _test_persistent_preparation()
	await _test_history_serialization()

	_router.free()
	_remove_fixture()
	if _failures.is_empty():
		print("Godeco Router navigation probe passed.")
		quit()
	else:
		for failure: String in _failures:
			push_error(failure)
		quit(1)

func _test_route_index() -> void:
	_check(_router.route_index.get_available_routes().has("/shop/[slug]"), "route index lists dynamic patterns")
	var resolved: Dictionary = _router.route_index.resolve("/shop/first%20item")
	_check(not resolved.is_empty(), "route index resolves a concrete dynamic URL")
	_check(resolved.route.route_id == "shop/[slug]", "dynamic resolution retains the filesystem route ID")
	_check(resolved.params == {"slug": "first item"}, "dynamic resolution decodes route parameters")

func _test_initial_navigation() -> void:
	var observed_initial: Array[bool] = [false]
	var preparation_settled: Array[bool] = [false]
	_check(_router.preload_route("/about") == OK, "startup preparation is accepted before initial navigation")
	var transition_listener: Callable = func(navigation: GodecoNavigation) -> void:
		observed_initial[0] = navigation.from == null and navigation.outgoing_root == null and navigation.incoming_root != null and navigation.incoming_root.is_node_ready()
		preparation_settled[0] = _find_scene_node(_router, FIXTURE_ROOT.path_join("about/+page.tscn")) != null
	_router.before_transition.connect(transition_listener)
	await _router.goto("/")
	_router.before_transition.disconnect(transition_listener)
	_check(observed_initial[0], "initial before_transition receives a ready incoming root and no outgoing root")
	_check(preparation_settled[0], "startup preparation settles while the initial route remains covered")
	_check(_router.page.url == "/" and _router.page.node != null, "initial navigation commits the root page")
	_root_layout = _find_scene_node(root, FIXTURE_ROOT.path_join("+layout.tscn"))
	_check(_root_layout != null, "the root layout mounts once")
	_router.prepared_store.clear()
	await process_frame

func _test_dynamic_and_shared_layout_navigation() -> void:
	await _router.goto("/shop")
	var layout_path: String = FIXTURE_ROOT.path_join("shop/+layout.tscn")
	var shared_layout: Node = _find_scene_node(root, layout_path)
	_check(_find_scene_node(root, FIXTURE_ROOT.path_join("+layout.tscn")) == _root_layout, "child navigation preserves the root layout")
	await _router.goto("/shop/first%20item")
	var first_page: Node = _router.page.node
	_check(_router.page.params == {"slug": "first item"}, "navigation exposes decoded route params")
	_check(_find_scene_node(root, layout_path) == shared_layout, "dynamic navigation preserves the shared layout")
	await _router.goto("/shop/second")
	_check(_router.page.params == {"slug": "second"}, "same-pattern navigation refreshes params")
	_check(not is_instance_valid(first_page), "same-pattern navigation replaces the old leaf")
	await _router.goto("/about")
	_check(_find_scene_node(root, FIXTURE_ROOT.path_join("+layout.tscn")) == _root_layout, "cross-branch navigation preserves the root layout")

func _test_cancel_and_hold() -> void:
	var previous_url: String = _router.page.url
	await _router.goto("/missing")
	_check(_router.page.url == previous_url and not _router.is_navigating(), "an unknown route leaves the page unchanged")
	await _router.goto("/shop")
	_check(_router.page.url == "/shop", "navigation remains available after an unknown route")
	previous_url = _router.page.url
	var cancel_listener: Callable = func(navigation: GodecoNavigation) -> void: navigation.cancel()
	_router.before_navigate.connect(cancel_listener)
	await _router.goto("/about")
	_router.before_navigate.disconnect(cancel_listener)
	_check(_router.page.url == previous_url, "cancelled navigation leaves the page unchanged")

	var release_order: PackedStringArray = []
	var covered_frame_presented: Array[bool] = [false]
	var destination_added_after_cover: Array[bool] = [false]
	var node_added_listener: Callable = func(node: Node) -> void:
		if node.scene_file_path == FIXTURE_ROOT.path_join("about/+page.tscn"):
			destination_added_after_cover[0] = covered_frame_presented[0]
	node_added.connect(node_added_listener)
	var hold_listener: Callable = func(navigation: GodecoNavigation) -> void:
		navigation.hold(func() -> void:
			await create_timer(0.02).timeout
			release_order.append("first")
		)
		navigation.hold(func() -> void:
			release_order.append("second")
			process_frame.connect(func() -> void: covered_frame_presented[0] = true, CONNECT_ONE_SHOT)
		)
	_router.before_navigate.connect(hold_listener)
	await _router.goto("/about")
	_router.before_navigate.disconnect(hold_listener)
	node_added.disconnect(node_added_listener)
	_check(release_order == PackedStringArray(["first", "second"]), "holds run sequentially and await their callbacks")
	_check(destination_added_after_cover[0], "GodecoRouter presents a frame after holds before mounting the destination")

func _test_concurrent_transitions() -> void:
	var outgoing: Node = _router.page.node
	var completed: PackedStringArray = []
	var listener: Callable = func(navigation: GodecoNavigation) -> void:
		navigation.transition(func() -> void:
			await create_timer(0.04).timeout
			completed.append("slow")
		)
		navigation.transition(func() -> void:
			await create_timer(0.01).timeout
			completed.append("fast")
		)
	_router.before_transition.connect(listener)
	await _router.goto("/settings")
	_router.before_transition.disconnect(listener)
	_check(completed == PackedStringArray(["fast", "slow"]), "transition tracks start concurrently")
	_check(not is_instance_valid(outgoing), "outgoing nodes remain alive until all transition tracks finish")

func _test_invalidated_transition() -> void:
	var listener: Callable = func(navigation: GodecoNavigation) -> void:
		var target: GodecoTransitionTarget = GodecoTransitionTarget.new()
		navigation.transition(Callable(target, "on_transition"))
		target.free()
	_router.before_transition.connect(listener)
	var completed: Array[bool] = [false]
	_navigate_and_record("/about", completed)

	var deadline_msec: int = Time.get_ticks_msec() + 1000
	while not completed[0] and Time.get_ticks_msec() < deadline_msec:
		await process_frame
	_router.before_transition.disconnect(listener)
	_check(completed[0], "an invalidated transition callback does not stall navigation")
	await _router.goto("/settings")
	_check(_router.page.url == "/settings", "navigation remains available after an invalidated transition")

func _navigate_and_record(url: String, completed: Array[bool]) -> void:
	await _router.goto(url)
	completed[0] = true

func _test_caller_managed_preparation() -> void:
	_check(_router.preload_route("/about") == OK, "the first explicit preparation is accepted")
	_check(_router.preload_route("/shop") == OK, "the second explicit preparation is accepted")
	_check(_router.preload_route("/shop/first") == OK, "the third explicit preparation is accepted")
	await _router.prepared_store.settle_pending()
	_check(_find_scene_node(_router, FIXTURE_ROOT.path_join("about/+page.tscn")) != null, "the first explicit preparation remains cached")
	_check(_find_scene_node(_router, FIXTURE_ROOT.path_join("shop/+page.tscn")) != null, "the second explicit preparation remains cached")
	_check(_find_scene_node(_router, FIXTURE_ROOT.path_join("shop/[slug]/+page.tscn")) != null, "the third explicit preparation remains cached")
	_router.prepared_store.clear()
	await process_frame

func _test_preparation_contract() -> void:
	var about_path: String = FIXTURE_ROOT.path_join("about/+page.tscn")
	var error: Error = _router.preload_route("/about")
	_check(error == OK, "preload_route synchronously accepts a known route")
	_check(_router.preload_route("/missing") == ERR_DOES_NOT_EXIST, "preload_route reports an unknown route")
	_check(_find_scene_node(_router, about_path) == null, "preload_route does not instantiate synchronously")
	var prepared: Node = await _wait_for_prepared(about_path)
	_check(prepared != null and prepared.process_mode == Node.PROCESS_MODE_DISABLED, "preparation realizes a hidden disabled page")
	await _router.goto("/about")
	_check(_router.page.node == prepared, "navigation claims the matching prepared instance")
	await _router.goto("/shop")
	await _router.goto("/about")
	_check(_router.page.node != prepared, "one-shot preparation is consumed once")

func _test_persistent_preparation() -> void:
	_check(_router.preload_route("/about", true) == OK, "an active route accepts keep-alive intent")
	var persistent_page: Node = _router.page.node
	persistent_page.set_meta("preserved_state", "ready")
	await _router.goto("/shop")
	_check(persistent_page.get_parent() == _router, "leaving a persistent route parks its page under the cache host")
	await _router.goto("/about")
	_check(_router.page.node == persistent_page, "returning to a persistent route reuses its page")
	_check(persistent_page.get_meta("preserved_state") == "ready", "persistent preparation preserves page state")
	_check(_router.unpreload_route("/about") == OK, "an active route can drop its keep-alive intent")
	await _router.goto("/shop")
	await process_frame
	_check(not is_instance_valid(persistent_page), "a route is freed after dropping keep-alive intent")
	_check(_router.unpreload_route("/about") == ERR_DOES_NOT_EXIST, "unpreload_route reports absent preload state")

func _test_history_serialization() -> void:
	var completed: Array[int] = [0]
	var back_available_after_goto: Array[bool] = [false]
	var forward_available_after_back: Array[bool] = [false]
	var active_after_navigation: Array[bool] = [false]
	var try_reentrant_back: Array[bool] = [true]
	var is_back_transition: Array[bool] = [false]
	var hold_listener: Callable = func(navigation: GodecoNavigation) -> void:
		navigation.hold(func() -> void: await create_timer(0.04).timeout)
	var after_listener: Callable = func(_navigation: GodecoNavigation) -> void:
		completed[0] += 1
		active_after_navigation[0] = _router.is_navigating()
		if is_back_transition[0]:
			forward_available_after_back[0] = _router.can_go_forward()
		else:
			back_available_after_goto[0] = _router.can_go_back()
		if try_reentrant_back[0]:
			_router.back()
	_router.after_navigate.connect(after_listener)
	await _router.goto("/shop?promo=fall")
	_check(back_available_after_goto[0], "after_navigate reports Back available after a new navigation commits")
	_check(active_after_navigation[0] and not _router.is_navigating(), "the navigation lock remains active during after_navigate and clears afterward")
	_check(_router.page.url == "/shop" and not _router.can_go_forward(), "a Back request during after_navigate does not change committed history")
	try_reentrant_back[0] = false
	completed[0] = 0
	var cancel_listener: Callable = func(navigation: GodecoNavigation) -> void: navigation.cancel()
	_router.before_navigate.connect(cancel_listener)
	await _router.back()
	_router.before_navigate.disconnect(cancel_listener)
	_check(_router.page.url == "/shop" and _router.page.query_params == {"promo": "fall"} and not _router.can_go_forward(), "cancelled Back leaves the page and history cursor unchanged")

	is_back_transition[0] = true
	_router.before_navigate.connect(hold_listener)
	_router.back()
	await process_frame
	_check(_router.is_navigating() and _router.can_go_back(), "history queries report committed history during navigation")
	await _router.back()
	_check(completed[0] == 0, "overlapping Back is a safe no-op")
	for _frame: int in range(120):
		if completed[0] == 1:
			break
		await process_frame
	_router.before_navigate.disconnect(hold_listener)
	_router.after_navigate.disconnect(after_listener)
	_check(completed[0] == 1, "Back spam starts one navigation transaction")
	_check(_router.can_go_forward(), "successful Back enables Forward")
	_check(forward_available_after_back[0], "after_navigate reports Forward available after Back commits")
	_router.before_navigate.connect(cancel_listener)
	var url_before_cancelled_forward: String = _router.page.url
	await _router.forward()
	_router.before_navigate.disconnect(cancel_listener)
	_check(_router.page.url == url_before_cancelled_forward and _router.can_go_forward(), "cancelled Forward leaves the page and history cursor unchanged")
	await _router.forward()
	_check(_router.page.query_params == {"promo": "fall"}, "Forward restores query parameters")

func _wait_for_prepared(scene_path: String) -> Node:
	for _frame: int in range(120):
		var candidate: Node = _find_scene_node(_router, scene_path)
		if candidate != null:
			return candidate
		await process_frame
	return null

func _find_scene_node(start: Node, scene_path: String) -> Node:
	if start.scene_file_path == scene_path:
		return start
	for child: Node in start.get_children():
		var found: Node = _find_scene_node(child, scene_path)
		if found != null:
			return found
	return null

func _build_fixture() -> void:
	_write_file(FIXTURE_ROOT.path_join("+layout.tscn"), _layout_scene_text())
	_write_file(FIXTURE_ROOT.path_join("+page.tscn"), _page_scene_text())
	_write_file(FIXTURE_ROOT.path_join("(menu)/+layout.tscn"), _layout_scene_text())
	_write_file(FIXTURE_ROOT.path_join("(menu)/settings/+page.tscn"), _page_scene_text())
	_write_file(FIXTURE_ROOT.path_join("shop/+layout.tscn"), _layout_scene_text())
	_write_file(FIXTURE_ROOT.path_join("shop/+page.tscn"), _page_scene_text())
	_write_file(FIXTURE_ROOT.path_join("shop/[slug]/+page.tscn"), _page_scene_text())
	_write_file(FIXTURE_ROOT.path_join("about/+page.tscn"), _page_scene_text())

func _layout_scene_text() -> String:
	return (
		'[gd_scene load_steps=2 format=3]\n\n'
		+'[ext_resource type="Script" path="%s" id="1"]\n\n' % SLOT_SCRIPT.resource_path
		+'[node name="Layout" type="Node"]\n\n'
		+'[node name="GodecoRouterSlot" type="Node" parent="."]\n'
		+'script = ExtResource("1")\n'
	)

func _page_scene_text() -> String:
	return '[gd_scene format=3]\n\n[node name="GodecoPage" type="Node"]\n'

func _write_file(path: String, contents: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(contents)
	file.close()

func _remove_fixture() -> void:
	var absolute_root: String = ProjectSettings.globalize_path(FIXTURE_ROOT)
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