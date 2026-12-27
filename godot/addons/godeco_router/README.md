# Godeco Router

Godeco Router is a file-based routing system for Godot, inspired by SvelteKit.
Its development project targets Godot 4.8.
Routes are plain folders under a configurable base path (`res://routes/` by default); a folder's `+layout` and `+page` scenes are discovered automatically and mounted into `GodecoRouterSlot` nodes as the player navigates between URLs.

`GodecoRouterConfig.base_path` accepts paths with or without a trailing slash; both forms are normalized to the same route root.

## Installation

1. Copy `addons/godeco_router` into the project.
2. Enable **Godeco Router** under **Project > Project Settings > Plugins**.
3. Optionally, copy `res://addons/godeco_router/default.config.tres` to `res://godeco_router.config.tres` and edit it in the Inspector.
   To use another location, set `godecosystem/router/config_path` in Project Settings.

The plugin installs the `GodecoRouter` autoload and registers the `GodecoRouterSlot` custom type.
When upgrading an existing project, rename the old `Router` autoload to `GodecoRouter` and replace its script references; replace authored `RouterSlot` node types with `GodecoRouterSlot`.
If the configured resource is missing, the addon warns and uses its bundled `default.config.tres`.
Projects that edited the former `res://addons/godeco_router/router_config.tres` should copy it to the new project path or configure its existing path.
For selected-scene or selected-resource exports, include a custom config resource and its dependencies in the export preset.
Disable the plugin before deleting its folder so Godot can perform that cleanup.

## Folder structure

- `scripts/` — the `GodecoRouter` facade, `GodecoRouterConfig`, `GodecoRouterSlot`, and shared utilities.
- `scripts/navigation/` — navigation transactions, execution, history, and prepared routes.
- `scripts/routing/` — route discovery, matching, and the route and page data models.
- `scripts/metadata/` — `GodecoRouteMetadataEntry`, `GodecoRoutePageMetadata`, and `GodecoRouteLayoutMetadata`, the optional per-route metadata resources.
- `icons/` — the `GodecoRouterSlot` editor icon.

The public API is described below; organizing a script in a feature folder does not make its implementation a supported public API.

## Routing

A route folder may contain a `+layout` scene, a `+page` scene, or both.
Layouts nest: navigating into a deeper folder mounts each ancestor layout's `+layout` scene (each containing a `GodecoRouterSlot` child) before mounting the final `+page`.
Folders wrapped in parentheses (e.g. `(menu)`) group routes without affecting the URL.

```gdscript
GodecoRouter.goto("/shop/items?promo=fall")
GodecoRouter.get_route("/shop/items")   # GodecoRouteInfo, or null if unknown
GodecoRouter.get_available_routes()     # every navigable URL, sorted
```

Parameterized folders follow SvelteKit-style syntax: `[name]` captures one segment, `[...name]` captures the remaining path, and `[name=type]` accepts values approved by `res://params/type.gd`.
Matcher scripts extend `RefCounted` and implement `match(value: String) -> bool`.
Static routes take priority over matcher parameters, then plain parameters, then rest parameters.
`get_available_routes()` lists patterns such as `/articles/[slug]`; `get_route()` and `has_route()` also accept concrete URLs.

`GodecoRouter.page.params` contains decoded route parameters.
Query-string values are separate in `GodecoRouter.page.query_params`.

## Navigation history

Successful navigation stores the normalized path and query string in a bounded session history.
`GodecoRouterConfig.history_max_size` defaults to 50; set it to 0 to disable tracking.

```gdscript
if GodecoRouter.can_go_back():
  await GodecoRouter.back()
if GodecoRouter.can_go_forward():
  await GodecoRouter.forward()
```

Back and Forward run the normal navigation signals and holds.
The history cursor changes only when navigation commits; cancellation or failure leaves it unchanged.
A new successful `goto()` after Back clears the forward branch.
Calls at history boundaries or while another navigation is active are safe no-ops.
`can_go_back()` and `can_go_forward()` report committed history even during navigation.
Use `is_navigating()` separately when controls must be disabled during a transition.

`goto()`, `back()`, and `forward()` may be called without `await` from input callbacks.
Awaiting waits for the attempt to finish, but does not imply it succeeded:

```gdscript
GodecoRouter.goto("/settings")
await GodecoRouter.goto("/history")
```

`GodecoRouter.before_navigate` fires before navigation, and `GodecoRouter.before_transition` fires when the incoming branch is ready for its visual handoff.
A successful navigation emits `after_navigate` synchronously after the page and history commit.
The navigation is still active during this signal, so requests made in its callbacks are ignored.
Unknown routes produce a warning; cancellation, history boundaries, and overlapping requests do not.
Use `has_route()` to check a URL without attempting navigation.

When a listener does not need the `GodecoNavigation` argument, use `unbind(1)`:

```gdscript
GodecoRouter.after_navigate.connect(_refresh_navigation_ui.unbind(1))
```

A `before_navigate` listener may call `navigation.cancel()` to abort it, or `navigation.hold(cb)` to delay it until `cb` resolves.
`hold()` only registers work and is not awaited itself.
Holds run sequentially, and each callback must await its own asynchronous work.
After all holds finish, GodecoRouter presents their visual state for one rendered frame before mounting the incoming branch; fullscreen covers therefore do not need their own `process_frame` or `frame_post_draw` waits:

```gdscript
func _on_before_navigate(navigation: GodecoNavigation) -> void:
  navigation.hold(func() -> void:
    await save_game()
  )
```

## Prepared routes

`GodecoRouter.preload_route(url)` is a synchronous, fire-and-forget request.
It returns `OK` when the route is valid and already active, queued, loading, or prepared, and `ERR_DOES_NOT_EXIST` when no route matches; it does not report preparation completion.
Scene resources load on a background thread, while instantiation and `_ready()` remain on the main thread after active visual navigation finishes.
A matching `GodecoRouter.goto()` joins work already in progress and claims the resulting instance.
GodecoNavigation remains the only operation that updates `GodecoRouter.page`, history, and the visible route.

Preparation requested while the initial route enters the tree is settled before the initial `before_transition` signal.
This keeps startup realization behind a fullscreen reveal while later preload hints remain nonblocking.

Pass `true` as the second argument to keep the exact canonical URL alive across visits:

```gdscript
GodecoRouter.preload_route("/history", true)
```

After navigation leaves that page, GodecoRouter parks the initialized leaf hidden and non-processing.
The next visit reuses the same node and its UI state while rebuilding any cheap route layouts.
Call `GodecoRouter.unpreload_route(url)` to cancel queued preparation, free an inactive prepared page, or remove active keep-alive intent.
It returns `OK` when state was removed and `ERR_DOES_NOT_EXIST` when that exact URL has no preload state.

Pages with additional asynchronous setup may implement `_prepare_route()`; GodecoRouter awaits it after `_ready()` before caching the page.
Explicitly prepared routes remain available until claimed, unpreloaded, or cleared.
`clear_preload_cache()` frees all retained instances, discards queued realization, and clears keep-alive intent.
Prepared pages are real in-tree instances, so their setup must avoid acting like the committed route until navigation claims them.
Cache identity uses the normalized path plus its sorted query string.

## Scene transitions

GodecoRouter emits `before_transition` once the incoming root is ready.
On initial navigation, `outgoing_root` is null and `incoming_root` is the newly mounted branch.
During replacement, both roots are live siblings until transition work completes.
Listeners register visual tracks, which run concurrently:

```gdscript
func _on_before_transition(navigation: GodecoNavigation) -> void:
  navigation.transition(func() -> void:
    var tween := create_tween().set_parallel()
    tween.tween_property(navigation.outgoing_root, "modulate:a", 0.0, 0.25)
    tween.tween_property(navigation.incoming_root, "modulate:a", 1.0, 0.25)
    await tween.finished
  )
```

GodecoRouter frees the outgoing root only after the transition resolves.
Without a transition callback, replacement is immediate.
`transition()` only registers the callback; callers do not await it.
The callback must await its tween (as above).
Returning without awaiting tells GodecoRouter that the track is already complete and permits immediate outgoing cleanup.
`after_navigate`, `GodecoNavigation.complete`, and an awaited navigation call occur only after every transition track completes.
`GodecoRouterSlot` remains a disposable authored placeholder and is not kept as a runtime route container.

A fullscreen cover that does not animate the outgoing branch may call `navigation.detach_outgoing()` during `before_transition`.
GodecoRouter removes the outgoing branch from the tree before tracks start, preventing its cameras and canvases from affecting the incoming reveal.
Do not use this option for crossfades or other tracks that animate `outgoing_root`.

## Public API

The `GodecoRouter` autoload intentionally exposes only:

- Signals: `before_navigate`, `before_transition`, `after_navigate`.
- State: read-only `page`.
- Queries: `get_available_routes()`, `get_routes()`, `get_route()`, `has_route()`, `get_page()`.
- GodecoNavigation: `goto()`, `back()`, `forward()`, `can_go_back()`, `can_go_forward()`, `is_navigating()`.
- Preparation: `preload_route()`, `unpreload_route()`, `clear_preload_cache()`.

## Metadata

A `+page-metadata.tres`/`+layout-metadata.tres` resource next to a scene attaches typed metadata (extending `GodecoRoutePageMetadata`/`GodecoRouteLayoutMetadata`) to that route, retrievable via `GodecoRouteInfo.get_page_metadata()`/`get_layout_metadata()`.
Layout metadata is inherited by every nested route.

## Testing

From the Godot project root, run the probe suite with:

```powershell title="addons/godeco_router/tests/run_probes.gd"
godot --headless --path . --script res://addons/godeco_router/tests/run_probes.gd
```

The runner discovers every `.gd` probe directly inside `tests/probes/`, runs each in an isolated headless Godot process, terminates a probe after 60 seconds, and reports all failures before returning a non-zero exit code.
Under the headless display driver, `GodecoRouter.goto()` cannot wait on `RenderingServer.frame_post_draw` (no frame is ever drawn), so it falls back to waiting an extra `process_frame` instead.

