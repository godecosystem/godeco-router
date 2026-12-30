---
title: Route Metadata
description: Attach typed resources to pages and layouts for route discovery.
---

## Define metadata

Metadata is optional. Create a resource script extending `GodecoRoutePageMetadata` for a page, or `GodecoRouteLayoutMetadata` for a layout. For example:

```gdscript title="route_info.gd"
class_name MenuPageMetadata
extends GodecoRoutePageMetadata

@export var label: String = ""
```

Create a resource using that script and save it next to its page as `+page-metadata.tres`. For layouts, use `+layout-metadata.tres`. The scene and metadata basenames follow the configured page name, layout name, and metadata suffix.

## Read metadata

`GodecoRouter.get_route()` returns a `GodecoRouteInfo`, which may have a `page_metadata` entry. Check that the entry exists before loading it:

```gdscript
var route: GodecoRouteInfo = GodecoRouter.get_route("/settings")
if route != null and route.page_metadata != null:
    var metadata: GodecoRoutePageMetadata = route.get_page_metadata()
```

`get_page_metadata()` loads the resource and checks that it extends `GodecoRoutePageMetadata`. You may pass a script to require a more specific type. `get_layout_metadata()` returns the available layout metadata resources from outermost to innermost. Metadata is inherited from layouts along the route's filesystem path and loaded when requested.

Use `GodecoRouter.get_routes()` to inspect multiple route descriptors, including routes that are not currently mounted.
