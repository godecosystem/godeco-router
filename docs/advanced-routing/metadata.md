---
title: Route Metadata
description: Attach typed Godot resources to pages and layouts so your game can inspect screen data without opening them.
---

## Add metadata to a screen

Sometimes your game needs extra information about a screen before opening it—such as a display title for a navigation menu, a music track, or whether the screen should show a back button. **Route metadata** lets you attach a typed Godot resource next to any `+page` or `+layout` scene so your code can read that data anytime.

<!-- godeco:tree -->
```text
routes/
  settings/
    +page.tscn
    +page-metadata.tres
  +layout.tscn
  +layout-metadata.tres
```

<!-- godeco:steps -->

1. **Create a metadata script**

   Create a GDScript class that extends `GodecoRoutePageMetadata` (for a page) or `GodecoRouteLayoutMetadata` (for a layout) and export the fields your game needs:

   ```gdscript title="menu_page_metadata.gd"
   class_name MenuPageMetadata
   extends GodecoRoutePageMetadata

   @export var label: String = ""
   ```

2. **Create and save the resource file**

   In the Godot FileSystem dock or Inspector, create a new resource using your script and fill in its fields. Save it next to the scene as `+page-metadata.tres` (for a page) or `+layout-metadata.tres` (for a layout). These filenames follow your configured `page_name`, `layout_name`, and `metadata_suffix` settings.

3. **Read the metadata in code**

   Look up the screen with `GodecoRouter.get_route()`, confirm that `page_metadata` is not `null`, and load it with `get_page_metadata()`:

   ```gdscript
   var route: GodecoRouteInfo = GodecoRouter.get_route("/settings")
   if route != null and route.page_metadata != null:
       var metadata: MenuPageMetadata = route.get_page_metadata(MenuPageMetadata) as MenuPageMetadata
       print(metadata.label)
   ```

> [!NOTE]
> Always check `route.page_metadata != null` before calling `route.get_page_metadata()`. Calling `get_page_metadata()` on a screen that has no metadata file triggers an assertion error.

## Layout metadata

`get_page_metadata()` loads the page's metadata resource on demand and verifies that it extends `GodecoRoutePageMetadata` (or the more specific script you pass in).

`get_layout_metadata()` loads all available layout metadata along the page's folder path, ordered from the outermost layout to the innermost one. Metadata resources are only loaded from disk when you ask for them.

## Build menus from metadata

Use `GodecoRouter.get_routes()` (with an optional folder prefix) to loop over many screens and read their metadata—even for screens that are not currently open.
