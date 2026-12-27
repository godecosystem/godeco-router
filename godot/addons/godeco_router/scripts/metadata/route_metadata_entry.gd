class_name RouteMetadataEntry
extends RefCounted

enum OwnerType {
	PAGE,
	LAYOUT,
}

var owner_type: OwnerType
var route_id: String
var resource_path: String

var _metadata: Resource
var _is_loaded: bool = false

## Lazily loads and type-checks the metadata resource referenced by [member resource_path].
func get_metadata() -> Resource:
	if _is_loaded:
		return _metadata

	_is_loaded = true
	_metadata = ResourceLoader.load(resource_path)
	assert(_metadata, 'Router: failed to load metadata for route owner "%s" at "%s".' % [route_id, resource_path])
	if owner_type == OwnerType.PAGE:
		assert(_metadata is RoutePageMetadata, 'Router: page metadata at "%s" must extend RoutePageMetadata.' % resource_path)
	else:
		assert(_metadata is RouteLayoutMetadata, 'Router: layout metadata at "%s" must extend RouteLayoutMetadata.' % resource_path)
	return _metadata
