class_name GodecoRouteInfo
extends RefCounted

var url: String
var route_id: String
var pattern: GodecoRoutePattern
var page_metadata: GodecoRouteMetadataEntry
var layout_metadata: Array[GodecoRouteMetadataEntry] = []

## Loads and returns this route's page metadata. When [param expected_type] is provided, asserts
## that the resource extends that script.
func get_page_metadata(expected_type: Script = null) -> GodecoRoutePageMetadata:
	assert(page_metadata, 'GodecoRouter: route "%s" has no page metadata.' % route_id)
	var metadata: GodecoRoutePageMetadata = page_metadata.get_metadata() as GodecoRoutePageMetadata
	if expected_type:
		assert(is_instance_of(metadata, expected_type), 'GodecoRouter: page metadata for route "%s" must extend %s.' % [route_id, expected_type.get_global_name()])
	return metadata

## Loads and returns inherited layout metadata from outermost to innermost layout.
func get_layout_metadata() -> Array[GodecoRouteLayoutMetadata]:
	var result: Array[GodecoRouteLayoutMetadata] = []
	for entry: GodecoRouteMetadataEntry in layout_metadata:
		result.append(entry.get_metadata() as GodecoRouteLayoutMetadata)
	return result
