class_name GodecoRoutePattern
extends RefCounted

enum SegmentType {
	STATIC,
	PARAMETER,
	MATCHER,
	REST,
}

var url: String
var route_id: String
var segments: Array[Dictionary] = []
var is_dynamic: bool

## Parses [param pattern_url] into a route pattern associated with [param filesystem_route_id].
static func create(pattern_url: String, filesystem_route_id: String) -> GodecoRoutePattern:
	var pattern := GodecoRoutePattern.new()
	pattern.url = pattern_url
	pattern.route_id = filesystem_route_id
	pattern._parse()
	return pattern

## Matches a concrete [param path], returning decoded parameters or an empty dictionary.
func match(path: String, matchers: Object = null) -> Dictionary:
	var path_segments: PackedStringArray = path.trim_prefix("/").split("/", false)
	var params: Dictionary[String, String] = {}
	var path_index: int = 0

	for segment: Dictionary in segments:
		var type: SegmentType = segment.type
		if type == SegmentType.REST:
			var rest_parts: PackedStringArray = path_segments.slice(path_index)
			params[segment.name] = "/".join(rest_parts).uri_decode()
			path_index = path_segments.size()
			continue
		if path_index >= path_segments.size():
			return {}

		var value: String = path_segments[path_index].uri_decode()
		if type == SegmentType.STATIC:
			if value != segment.value:
				return {}
		elif type == SegmentType.MATCHER:
			if matchers == null or not matchers.matches(segment.matcher, value):
				return {}
			params[segment.name] = value
		else:
			params[segment.name] = value
		path_index += 1

	if path_index != path_segments.size():
		return {}
	return {"params": params}

## Returns per-segment precedence weights used to order competing dynamic routes.
func precedence_key() -> PackedInt32Array:
	var result := PackedInt32Array()
	for segment: Dictionary in segments:
		match segment.type as SegmentType:
			SegmentType.STATIC:
				result.append(3)
			SegmentType.MATCHER:
				result.append(2)
			SegmentType.PARAMETER:
				result.append(1)
			SegmentType.REST:
				result.append(0)
	return result

## Returns a parameter-name-independent signature used to detect ambiguous route patterns.
func structure_key() -> String:
	var parts := PackedStringArray()
	for segment: Dictionary in segments:
		match segment.type as SegmentType:
			SegmentType.STATIC:
				parts.append("s:%s" % segment.value)
			SegmentType.MATCHER:
				parts.append("m:%s" % segment.matcher)
			SegmentType.PARAMETER:
				parts.append("p")
			SegmentType.REST:
				parts.append("r")
	return "/".join(parts)

func _parse() -> void:
	var names: Dictionary[String, bool] = {}
	var raw_segments: PackedStringArray = url.trim_prefix("/").split("/", false)
	for index: int in raw_segments.size():
		var raw: String = raw_segments[index]
		var segment: Dictionary = _parse_segment(raw)
		if segment.type != SegmentType.STATIC:
			is_dynamic = true
			assert(_is_valid_name(segment.name), 'GodecoRouter: invalid route parameter name "%s" in "%s".' % [segment.name, route_id])
			assert(not names.has(segment.name), 'GodecoRouter: duplicate route parameter "%s" in "%s".' % [segment.name, route_id])
			names[segment.name] = true
		if segment.type == SegmentType.REST:
			assert(index == raw_segments.size() - 1, 'GodecoRouter: rest parameter must be the final segment in "%s".' % route_id)
		segments.append(segment)

func _parse_segment(raw: String) -> Dictionary:
	if not ("[" in raw or "]" in raw):
		return {"type": SegmentType.STATIC, "value": raw.uri_decode()}
	assert(raw.begins_with("[") and raw.ends_with("]") and raw.count("[") == 1 and raw.count("]") == 1, 'GodecoRouter: unsupported route segment "%s" in "%s".' % [raw, route_id])

	var inner: String = raw.trim_prefix("[").trim_suffix("]")
	assert(not inner.is_empty() and not inner.begins_with("["), 'GodecoRouter: unsupported route segment "%s" in "%s".' % [raw, route_id])
	if inner.begins_with("..."):
		return {"type": SegmentType.REST, "name": inner.trim_prefix("...")}
	if "=" in inner:
		var parts: PackedStringArray = inner.split("=", true, 1)
		assert(parts.size() == 2 and _is_valid_name(parts[1]), 'GodecoRouter: invalid matcher segment "%s" in "%s".' % [raw, route_id])
		return {"type": SegmentType.MATCHER, "name": parts[0], "matcher": parts[1]}
	return {"type": SegmentType.PARAMETER, "name": inner}

func _is_valid_name(value: String) -> bool:
	if value.is_empty() or not (value[0] == "_" or value[0].to_lower() in "abcdefghijklmnopqrstuvwxyz"):
		return false
	for character: String in value:
		if not (character == "_" or character.to_lower() in "abcdefghijklmnopqrstuvwxyz0123456789"):
			return false
	return true