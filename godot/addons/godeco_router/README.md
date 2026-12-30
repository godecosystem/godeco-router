## Godeco Router

Use Godeco Router when managing many screens in one scene or writing custom scene-switching code becomes hard to maintain. It gives each screen its own scene, organizes them with folders, and shares common UI through layouts.

For example, a `+page.tscn` scene in `routes/shop/items/` opens at `/shop/items`, and a `+layout.tscn` scene wraps shared UI around every page in its folder and subfolders. By default, Godeco Router scans `res://routes/` (you can customize `GodecoRouterConfig.base_path` with or without a trailing `/`) and places each page and layout inside `GodecoRouterSlot` placeholders as the player switches screens. The development project targets Godot 4.8.

## Installation

<!-- godeco:steps -->

1. **Copy the addon into your project**

   Copy `addons/godeco_router` into your project's `addons` folder.

2. **Enable the plugin**

   In Godot, open **Project > Project Settings > Plugins** and enable **Godeco Router**. This registers the `GodecoRouter` autoload, adds the `GodecoRouterSlot` node type, and creates the `godecosystem/router/config_path` Project Setting.

3. **Create your router config file**

   Create a new `GodecoRouterConfig` resource at `res://godeco_router.config.tres` (or copy `res://addons/godeco_router/default.config.tres` there) and edit it in the Inspector. To store the config file in a different folder, set **Godecosystem > Router > Config Path** (`godecosystem/router/config_path`) in **Project > Project Settings**.

> [!NOTE]
> **Upgrading from an older version:** Rename the old `Router` autoload to `GodecoRouter`, update scripts that reference it, and replace any `RouterSlot` nodes in your scenes with `GodecoRouterSlot`. If you previously edited `res://addons/godeco_router/router_config.tres`, copy it to `res://godeco_router.config.tres` or point `godecosystem/router/config_path` to it.

> [!WARNING]
> If the configured settings file is missing, Godeco Router prints a warning and uses its bundled `default.config.tres`. When exporting only selected scenes or resources, include your custom settings file and any resources it references in your export preset. Always disable the plugin before deleting its folder so Godot can cleanly remove the autoload and custom node type.

## Addon folder overview

- `scripts/` — the `GodecoRouter` public interface, `GodecoRouterConfig`, `GodecoRouterSlot`, and shared helpers.
- `scripts/navigation/` — screen-switching, history, and preloading internals.
- `scripts/routing/` — folder scanning and route/page data types.
- `scripts/metadata/` — optional metadata resource types (`GodecoRouteMetadataEntry`, `GodecoRoutePageMetadata`, and `GodecoRouteLayoutMetadata`).
- `icons/` — the editor icon for `GodecoRouterSlot`.

Only the public API documented below is supported for game projects; internal scripts inside subfolders may change.

## Find and open screens

Each folder inside your routes folder can hold a `+layout` scene, a `+page` scene, or both. When a page sits inside subfolders, Godeco Router wraps it in every parent `+layout` scene from outermost to innermost. Add a `GodecoRouterSlot` node inside each layout to mark where the page or next layout should appear.

| Folder pattern | Purpose |
| --- | --- |
| `(group)` | Organizes screens and shares a layout without adding the folder name to the address. |
| `[name]` | Captures one changing part of the address (for example, `/articles/[slug]`). |
| `[name=type]` | Captures one part only when approved by a matcher script in `res://params/type.gd`. |
| `[...name]` | Captures the rest of the address (must be the final folder in the path). |

Matcher scripts are small helper scripts that extend `RefCounted` and implement `match(value: String) -> bool`. When matching an address, Godeco Router checks exact folder names first, then matcher folders, ordinary parameter folders, and finally `[...name]` rest folders.

```gdscript
GodecoRouter.goto("/shop/items?promo=fall")
GodecoRouter.get_route("/shop/items")   # GodecoRouteInfo, or null if unknown
GodecoRouter.get_available_routes()     # Every page address pattern, sorted
```

`get_available_routes()` returns patterns such as `/articles/[slug]`; `get_route()` and `has_route()` also accept real addresses such as `/articles/first-post`.

Captured path values live in `GodecoRouter.page.params`, and optional query-string values (after `?`) live separately in `GodecoRouter.page.query_params`. Inside `_ready()` of a newly opening page, call `GodecoRouter.get_page(self)` to read that page's own data.

## Go back and forward

Successful screen changes save the address and query string in memory while the game runs. `GodecoRouterConfig.history_max_size` defaults to `50` entries; set it to `0` to turn history off.

```gdscript
if GodecoRouter.can_go_back():
    await GodecoRouter.back()
if GodecoRouter.can_go_forward():
    await GodecoRouter.forward()
```

- `back()` and `forward()` run the same signals and waits as `goto()`.
- The history position updates only when a screen change succeeds; cancelling or failing leaves it unchanged.
- After going back, a successful new `goto()` clears any saved forward entries.
- Calling `back()` or `forward()` at the start/end of history, or while another screen change is already running, does nothing.
- `can_go_back()` and `can_go_forward()` reflect saved history even while a screen is changing; check `is_navigating()` separately to disable UI controls during a change.

You can call `goto()`, `back()`, and `forward()` without `await` from an input handler, or use `await` to wait for the attempt to finish (waiting does not guarantee the change succeeded):

```gdscript
GodecoRouter.goto("/settings")
await GodecoRouter.goto("/history")
```

Godeco Router warns on unknown paths, while cancellation, history boundaries, and overlapping requests stay silent. Use `has_route()` to check whether an address exists before opening it.

## React to navigation signals

Godeco Router emits three signals during a screen change:

- `before_navigate` — runs before loading the destination. Listeners can call `navigation.cancel()` to stop the change or `navigation.hold()` to wait for work (like saving).
- `before_transition` — runs when the new screen and its layouts are ready for a visual transition.
- `after_navigate` — runs after the page and history update. Navigation is still active during this signal, so new navigation requests from its listeners are ignored.

Connect signals to named functions. This example accepts the `GodecoNavigation` parameter even though it does not need it:

```gdscript
extends Node

func _ready() -> void:
    GodecoRouter.after_navigate.connect(_refresh_navigation_ui)

func _refresh_navigation_ui(_navigation: GodecoNavigation) -> void:
    update_navigation_buttons()
```

Replace `update_navigation_buttons()` with the function that refreshes your UI controls.

To wait for work before loading the next screen, register a named function with `navigation.hold()`. Holds run one after another, and after all holds finish, Godeco Router waits one rendered frame so any full-screen loading cover appears before the new page is added:

```gdscript
extends Node

func _ready() -> void:
    GodecoRouter.before_navigate.connect(_on_before_navigate)

func _on_before_navigate(navigation: GodecoNavigation) -> void:
    navigation.hold(_save_game)

func _save_game() -> void:
    await save_game()
```

Replace `save_game()` with your game's save function.

> [!WARNING]
> Do not `await` `navigation.hold()` or `navigation.transition()` directly. They only register functions to run later; put `await` inside the registered function itself.

## Prepare screens ahead of time

`GodecoRouter.preload_route(url)` starts loading a screen in the background and returns immediately. It returns `OK` when the address matches a known page (active, queued, loading, or ready), or `ERR_DOES_NOT_EXIST` when no page matches. `OK` does not mean loading has finished yet.

Scene files load on a background thread, while creating instances and calling `_ready()` happen on Godot's main thread after any active visual transition finishes. Calling `goto()` for the same address joins any preparation already running and reuses the prepared screen. Only a successful screen change updates `GodecoRouter.page`, history, and the visible screen.

Preparation requested while the first screen enters the scene tree finishes before the first `before_transition` signal, letting an intro cover hide initial setup while later requests continue in the background.

Pass `true` as the second argument to keep a page node and its UI state alive between visits:

```gdscript
GodecoRouter.preload_route("/history", true)
```

When you leave a kept page, Godeco Router hides it and pauses its processing. The next visit reuses the same page node (though its layouts may be rebuilt). Call `GodecoRouter.unpreload_route(url)` to cancel queued preparation, free an inactive prepared page, or stop keeping it alive (`OK` if state was removed, `ERR_DOES_NOT_EXIST` if none existed). Call `clear_preload_cache()` to clear all queued preparation and keep-alive state and free inactive prepared pages.

Pages that need extra setup using `await` can implement `_prepare_route()`; Godeco Router waits for it after `_ready()` and before marking the page ready. A prepared page is already inside the scene tree before it is shown, so its setup should not assume it is the currently visible screen. Each cleaned-up path and sorted query string is cached separately.

## Add visual transitions

Godeco Router emits `before_transition` when the new screen (`incoming_root`) and its layouts are ready. On the first screen change, `outgoing_root` (the screen being left) is `null`. When replacing an existing screen, both `outgoing_root` and `incoming_root` stay in the scene tree while transition functions run.

Connect `before_transition` to a named function, then register a named crossfade function using `.bind(navigation)`:

```gdscript
extends Node

func _ready() -> void:
    GodecoRouter.before_transition.connect(_on_before_transition)

func _on_before_transition(navigation: GodecoNavigation) -> void:
    if not navigation.outgoing_root is CanvasItem or not navigation.incoming_root is CanvasItem:
        return
    navigation.transition(_crossfade.bind(navigation))

func _crossfade(navigation: GodecoNavigation) -> void:
    var outgoing: CanvasItem = navigation.outgoing_root
    var incoming: CanvasItem = navigation.incoming_root
    var tween: Tween = create_tween().set_parallel()
    tween.tween_property(outgoing, "modulate:a", 0.0, 0.25)
    tween.tween_property(incoming, "modulate:a", 1.0, 0.25)
    await tween.finished
```

All transition functions run at the same time, and Godeco Router removes the old screen only after every transition finishes (or immediately if none were registered). `after_navigate`, `GodecoNavigation.complete`, and any awaited `goto()`/`back()`/`forward()` finish only after all transitions complete. `GodecoRouterSlot` is only a placeholder in your layout scene; the router replaces it rather than keeping it as a container at runtime.

> [!TIP]
> If a full-screen cover hides the screen swap and you do not animate the old screen, call `navigation.detach_outgoing()` during `before_transition`. Godeco Router removes the old screen before transitions start so its cameras and canvases do not affect the new screen. Do not use `detach_outgoing()` with crossfades or other animations that touch `outgoing_root`.

## Public API summary

The `GodecoRouter` autoload is the supported entry point for the addon:

| Category | Members |
| --- | --- |
| Signals | `before_navigate`, `before_transition`, `after_navigate` |
| State | Read-only `page` |
| Queries | `get_available_routes()`, `get_routes()`, `get_route()`, `has_route()`, `get_page()` |
| Navigation | `goto()`, `back()`, `forward()`, `can_go_back()`, `can_go_forward()`, `is_navigating()` |
| Preparation | `preload_route()`, `unpreload_route()`, `clear_preload_cache()` |

## Metadata

Place a `+page-metadata.tres` or `+layout-metadata.tres` resource next to a scene to attach typed data to that page or layout. Its script must extend `GodecoRoutePageMetadata` or `GodecoRouteLayoutMetadata`. Read it with `GodecoRouteInfo.get_page_metadata()` or `get_layout_metadata()`. Pages inherit metadata from their parent layouts.

## Testing

From the Godot project root, run the probe suite:

```powershell
godot --headless --path . --script res://addons/godeco_router/tests/run_probes.gd
```

The runner discovers every `.gd` probe directly inside `tests/probes/`, runs each in an isolated headless Godot process with a 60-second timeout, and reports all failures before returning a non-zero exit code. Under the headless display driver, `GodecoRouter.goto()` cannot wait on `RenderingServer.frame_post_draw` (since no frame is drawn), so it falls back to waiting an extra `process_frame`.

