class_name GodecoRouteMetadataEntry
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
	assert(_metadata, 'GodecoRouter: failed to load metadata for route owner "%s" at "%s".' % [route_id, resource_path])
	if owner_type == OwnerType.PAGE:
		assert(_metadata is GodecoRoutePageMetadata, 'GodecoRouter: page metadata at "%s" must extend GodecoRoutePageMetadata.' % resource_path)
	else:
		assert(_metadata is GodecoRouteLayoutMetadata, 'GodecoRouter: layout metadata at "%s" must extend GodecoRouteLayoutMetadata.' % resource_path)
	return _metadata
