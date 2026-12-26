class_name RouteInfo
extends RefCounted

var url: String
var route_id: String
var pattern: RoutePattern
var page_metadata: RouteMetadataEntry
var layout_metadata: Array[RouteMetadataEntry] = []

## Loads and returns this route's page metadata. When [param expected_type] is provided, asserts
## that the resource extends that script.
func get_page_metadata(expected_type: Script = null) -> RoutePageMetadata:
	assert(page_metadata, 'Router: route "%s" has no page metadata.' % route_id)
	var metadata: RoutePageMetadata = page_metadata.get_metadata() as RoutePageMetadata
	if expected_type:
		assert(is_instance_of(metadata, expected_type), 'Router: page metadata for route "%s" must extend %s.' % [route_id, expected_type.get_global_name()])
	return metadata

## Loads and returns inherited layout metadata from outermost to innermost layout.
func get_layout_metadata() -> Array[RouteLayoutMetadata]:
	var result: Array[RouteLayoutMetadata] = []
	for entry: RouteMetadataEntry in layout_metadata:
		result.append(entry.get_metadata() as RouteLayoutMetadata)
	return result
