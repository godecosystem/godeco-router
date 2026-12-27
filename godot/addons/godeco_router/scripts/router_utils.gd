class_name GodecoRouterUtils
extends RefCounted

## Stateless mechanics shared by [GodecoRouter] and (in a future pass) overlay navigation.
## Every function here takes whatever state it needs as parameters instead of reading globals.

## Splits [param raw_url] into a path and decoded string query parameters.
static func parse_url(raw_url: String) -> Dictionary:
	var query_params: Dictionary[String, String] = {}
	var url: String = raw_url
	if "?" in raw_url:
		var parts: PackedStringArray = raw_url.split("?", true, 1)
		url = parts[0]
		for pair: String in parts[1].split("&"):
			var kv: PackedStringArray = pair.split("=", true, 1)
			if kv.size() == 2: query_params[kv[0].uri_decode()] = kv[1].uri_decode()
	return {"path": url, "query_params": query_params}

## Builds a canonical URL from [param path] and query parameters sorted by key.
static func build_url(path: String, query_params: Dictionary[String, String]) -> String:
	var keys: PackedStringArray = query_params.keys()
	keys.sort()
	var pairs := PackedStringArray()
	for key: String in keys:
		pairs.append("%s=%s" % [key.uri_encode(), query_params[key].uri_encode()])
	return normalize_url(path) + ("?" + "&".join(pairs) if not pairs.is_empty() else "")

## Copies [param value] into a dictionary with string keys and values.
static func to_string_dictionary(value: Dictionary) -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	for key: Variant in value:
		result[String(key)] = String(value[key])
	return result

## Normalizes [param path] to one leading slash and no trailing slash, except for root.
static func normalize_url(path: String) -> String:
	var clean: String = path.simplify_path().strip_edges()
	while clean.begins_with("/"):
		clean = clean.trim_prefix("/")
	while clean.ends_with("/"):
		clean = clean.trim_suffix("/")
	return "/" + clean if clean != "" else "/"

## Joins route [param segments] before [param idx] into a slash-separated filesystem path.
static func get_path_up_to(segments: PackedStringArray, idx: int) -> String:
	return "/".join(segments.slice(0, idx))

## Converts a route filesystem path to a URL while removing parenthesized group segments.
static func fs_path_to_url(fs_path: String) -> String:
	if fs_path == "":
		return "/"

	var filtered_parts: PackedStringArray = []
	for segment: String in fs_path.split("/", false):
		if not (segment.begins_with("(") and segment.ends_with(")")):
			filtered_parts.append(segment)

	if filtered_parts.is_empty():
		return "/"

	return "/" + "/".join(filtered_parts)

## Returns a page scene's route-relative filesystem path, or an empty string when it is outside
## [param base_path] or is not named [param page_name].
static func scene_path_to_fs_path(scene_path: String, base_path: String, page_name: String) -> String:
	while base_path.ends_with("/") and not base_path.ends_with("://"):
		base_path = base_path.trim_suffix("/")
	var base_prefix: String = base_path
	if not base_prefix.ends_with("/"):
		base_prefix += "/"
	if not scene_path.begins_with(base_prefix):
		return ""
	if not is_page_scene(scene_path, page_name):
		return ""

	var base_dir: String = scene_path.get_base_dir() + "/"
	return base_dir.trim_prefix(base_path)

## Tries each of [param extensions] in order under [param dir_abs]/[param name].[ext];
## asserts if more than one extension exists for the same name (ambiguous route).
static func resolve_scene(dir_abs: String, name: String, extensions: PackedStringArray) -> String:
	var found: String = ""
	var match_count: int = 0
	for ext: String in extensions:
		var candidate: String = dir_abs.path_join("%s.%s" % [name, ext])
		if FileAccess.file_exists(candidate):
			match_count += 1
			if found == "":
				found = candidate
	assert(match_count <= 1, 'GodecoRouterUtils: multiple scene extensions found for "%s" in "%s" — only one may exist.' % [name, dir_abs])
	return found

## Returns whether [param path] has the configured layout scene basename.
static func is_layout_scene(path: String, layout_name: String) -> bool:
	return path.get_file().get_basename() == layout_name

## Returns whether [param path] has the configured page scene basename.
static func is_page_scene(path: String, page_name: String) -> bool:
	return path.get_file().get_basename() == page_name

## Finds the descendant [GodecoRouterSlot] beneath [param node] and asserts when none exists.
static func find_slot(node: Node) -> Node:
	var nested_slot: GodecoRouterSlot = node.find_child("GodecoRouterSlot", true, false)
	assert(nested_slot, 'GodecoRouterUtils: slot could not be found in node "%s".' % node)
	return nested_slot

## Adds [param child] immediately when possible or defers insertion when [param parent] is in-tree.
static func attach_child_safe(parent: Node, child: Node) -> void:
	if parent.is_inside_tree():
		parent.call_deferred("add_child", child)
	else:
		parent.add_child(child)

## Mounts [param new_node] by replacing a [GodecoRouterSlot] or appending beneath a runtime outlet.
static func mount_into_outlet(outlet: Node, new_node: Node) -> void:
	if outlet is GodecoRouterSlot:
		replace_slot_safe(outlet, new_node)
	else:
		attach_child_safe(outlet, new_node)

## Replaces an authored slot with [param new_node] while preserving its sibling index.
static func replace_slot_safe(slot_node: Node, new_node: Node) -> void:
	var slot_parent: Node = slot_node.get_parent()
	assert(slot_parent, 'GodecoRouterUtils: slot "%s" must have a parent.' % slot_node)

	var old_index: int = slot_node.get_index()
	do_replace_slot(slot_parent, slot_node, new_node, old_index)

## Adds [param incoming] beside [param outgoing] without removing either node.
## Returns the outgoing node's index for the later committed replacement.
static func stage_sibling(outgoing: Node, incoming: Node) -> int:
	var parent: Node = outgoing.get_parent()
	assert(parent, 'GodecoRouterUtils: outgoing node "%s" must have a parent.' % outgoing)
	var outgoing_index: int = outgoing.get_index()
	parent.add_child(incoming)
	parent.move_child(incoming, mini(outgoing_index + 1, parent.get_child_count() - 1))
	return outgoing_index

## Finishes a staged sibling replacement after its transition has completed.
static func commit_sibling(outgoing: Node, incoming: Node, outgoing_index: int, free_outgoing: bool = true) -> void:
	var parent: Node = incoming.get_parent()
	if is_instance_valid(outgoing):
		if outgoing.get_parent() == parent:
			parent.remove_child(outgoing)
		if free_outgoing:
			outgoing.queue_free()
	if is_instance_valid(parent):
		parent.move_child(incoming, mini(outgoing_index, parent.get_child_count() - 1))

## Performs an immediate slot replacement under [param parent] at [param old_index].
static func do_replace_slot(parent: Node, old_slot: Node, new_node: Node, old_index: int) -> void:
	if not is_instance_valid(parent) or not is_instance_valid(new_node):
		return

	if is_instance_valid(old_slot):
		parent.remove_child(old_slot)
		old_slot.queue_free()

	parent.add_child(new_node)
	parent.move_child(new_node, mini(old_index, parent.get_child_count() - 1))

## Prefixes route-node names with their scene role in debug builds.
static func apply_debug_route_name(node: Node, layout_name: String, page_name: String) -> void:
	if not OS.is_debug_build():
		return

	var scene_path: String = node.scene_file_path
	var debug_prefix: String = ""
	if is_page_scene(scene_path, page_name):
		debug_prefix = page_name
	elif is_layout_scene(scene_path, layout_name):
		debug_prefix = layout_name

	if debug_prefix == "" or node.name.begins_with(debug_prefix):
		return

	node.name = "%s %s" % [debug_prefix, node.name]

## Adds [param node] to an active-route map using its scene path.
static func register_route_entry(node: Node, active_routes: Dictionary) -> void:
	var route: GodecoRoute = GodecoRoute.new()
	route.node = node
	active_routes[node.scene_file_path] = route

static func instantiate_scene(scene_path: String) -> Node:
	var scene: PackedScene = load(scene_path) as PackedScene
	if scene == null:
		push_error('GodecoRouter: failed to load scene "%s".' % scene_path)
		return null
	var instance: Node = scene.instantiate()
	if instance == null:
		push_error('GodecoRouter: failed to instantiate scene "%s".' % scene_path)
	return instance

## Builds the layout chain for [param new_segments] starting at [param start_index] (exclusive of
## everything at/before it), then the final page scene. Continues an already-started chain via
## [param initial_root]/[param initial_parent] (used when a root layout was built beforehand).
## Returns {} on failure, else {"root": Node, "page": Node}.
static func build_branch(
	new_segments: PackedStringArray,
	start_index: int,
	base_path: String,
	config: GodecoRouterConfig,
	extensions: PackedStringArray,
	active_routes: Dictionary,
	initial_parent: Node = null,
	initial_root: Node = null,
	prepared_page_instance: Node = null
) -> Dictionary:
	var first_new_node: Node = initial_root
	var current_parent: Node = initial_parent

	for depth: int in range(start_index + 1, new_segments.size() + 1):
		var layout_segment: String = get_path_up_to(new_segments, depth)
		var layout_path: String = resolve_scene(base_path.path_join(layout_segment), config.layout_name, extensions)
		if layout_path == "":
			continue

		var layout_instance: Node = instantiate_scene(layout_path)
		if layout_instance == null:
			_free_unmounted_branch(first_new_node, prepared_page_instance)
			return {}
		apply_debug_route_name(layout_instance, config.layout_name, config.page_name)
		register_route_entry(layout_instance, active_routes)

		if first_new_node == null:
			first_new_node = layout_instance
		else:
			mount_into_outlet(current_parent, layout_instance)

		current_parent = find_slot(layout_instance)

	var route_path: String = get_path_up_to(new_segments, new_segments.size())
	var page_path: String = resolve_scene(base_path.path_join(route_path), config.page_name, extensions)
	if page_path == "":
		push_error("GodecoRouterUtils: missing page scene at '%s'" % base_path.path_join(route_path))
		_free_unmounted_branch(first_new_node, prepared_page_instance)
		return {}

	var page_instance: Node = null
	if prepared_page_instance:
		assert(is_instance_valid(prepared_page_instance), "GodecoRouterUtils: prepared page instance is not a valid node.")
		assert(prepared_page_instance.scene_file_path == page_path, "GodecoRouterUtils: prepared page instance must have the same path as the expected page.\nprepared page path: %s\npage path: %s" % [prepared_page_instance.scene_file_path, page_path])
		page_instance = prepared_page_instance
	else:
		page_instance = instantiate_scene(page_path)
		if page_instance == null:
			_free_unmounted_branch(first_new_node, prepared_page_instance)
			return {}

	apply_debug_route_name(page_instance, config.layout_name, config.page_name)
	register_route_entry(page_instance, active_routes)

	if first_new_node == null:
		first_new_node = page_instance
	else:
		mount_into_outlet(current_parent, page_instance)

	return {"root": first_new_node, "page": page_instance}

static func _free_unmounted_branch(branch: Node, prepared_page: Node) -> void:
	if is_instance_valid(branch):
		branch.free()
	if is_instance_valid(prepared_page):
		prepared_page.free()
