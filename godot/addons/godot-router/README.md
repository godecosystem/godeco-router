# Godot Router

Godot Router is a file-based routing system for Godot 4.x, inspired by SvelteKit. Routes are plain
folders under a configurable base path (`res://routes/` by default); a folder's `+layout` and
`+page` scenes are discovered automatically and mounted into `RouterSlot` nodes as the player
navigates between URLs.

`RouterConfig.base_path` accepts paths with or without a trailing slash; both forms are normalized
to the same route root.

## Installation

1. Copy `addons/godot-router` into the project.
2. Enable **Godot Router** under **Project > Project Settings > Plugins**.
3. Adjust `res://addons/godot-router/router_config.tres` if the defaults don't fit (base path,
   parameter matcher path, history size, scene names, metadata suffix, or auto-bootstrap).

The plugin installs the `Router` autoload and registers the `RouterSlot` custom type. Disable the
plugin before deleting its folder so Godot can perform that cleanup.

## Folder structure

- `scripts/core/` — the public `Router` facade, `RouterConfig`, stateless `RouterUtils`,
  `RouterSlot`, and `Navigation` (a single navigation transaction).
- `scripts/internal/` — route indexing, prepared-route storage, and navigation execution. These
  implementation scripts are tested directly but are not part of the public addon API.
- `scripts/route/` — `Route`, `RouteInfo`, and `Page`, the data model describing a resolved route
  and the router's current page.
- `scripts/metadata/` — `RouteMetadataEntry`, `RoutePageMetadata`, and `RouteLayoutMetadata`, the
  optional per-route metadata resources.
- `icons/` — the `RouterSlot` editor icon.

## Routing

A route folder may contain a `+layout` scene, a `+page` scene, or both. Layouts nest: navigating
into a deeper folder mounts each ancestor layout's `+layout` scene (each containing a `RouterSlot`
child) before mounting the final `+page`. Folders wrapped in parentheses (e.g. `(menu)`) group
routes without affecting the URL.

```gdscript
Router.goto("/shop/items?promo=fall")
Router.get_route("/shop/items")   # RouteInfo, or null if unknown
Router.get_available_routes()     # every navigable URL, sorted
```

Parameterized folders follow SvelteKit-style syntax: `[name]` captures one segment,
`[...name]` captures the remaining path, and `[name=type]` accepts values approved by
`res://params/type.gd`. Matcher scripts extend `RefCounted` and implement
`match(value: String) -> bool`. Static routes take priority over matcher parameters, then plain
parameters, then rest parameters. `get_available_routes()` lists patterns such as
`/articles/[slug]`; `get_route()` and `has_route()` also accept concrete URLs.

`Router.page.params` contains decoded route parameters. Query-string values are separate in
`Router.page.query_params`.

## Navigation history

Successful navigation stores the normalized path and query string in a bounded session history.
`RouterConfig.history_max_size` defaults to 50; set it to 0 to disable tracking.

```gdscript
if Router.can_go_back():
  await Router.back()
if Router.can_go_forward():
  await Router.forward()
```

Back and Forward run the normal navigation signals and holds. A cancelled traversal leaves the
history cursor unchanged, and a new successful `goto()` after Back clears the forward branch.
Calls at history boundaries or while another navigation is active are safe no-ops. The capability
checks are useful for disabled UI states, but callers do not need to guard Back or Forward for safety.

`goto()`, `back()`, and `forward()` may be called without `await` from input callbacks. Await them
only when subsequent code depends on the navigation being fully committed:

```gdscript
Router.goto("/settings")
var arrived: bool = await Router.goto("/history")
```

`Router.before_navigate` and `Router.after_navigate` fire around each navigation. A
`before_navigate` listener may call `navigation.cancel()` to abort it, or `navigation.hold(cb)` to
delay it until `cb` resolves. `hold()` only registers work and is not awaited itself. Holds run
sequentially, and each callback must await its own asynchronous work. After all holds finish,
Router presents their visual state for one rendered frame before mounting the incoming branch;
fullscreen covers therefore do not need their own `process_frame` or `frame_post_draw` waits:

```gdscript
func _on_before_navigate(navigation: Navigation) -> void:
  navigation.hold(func() -> void:
    await save_game()
  )
```

## Prepared routes

`Router.preload_route(url)` is a synchronous, fire-and-forget request. It returns `OK` when the
route is valid and already active, queued, loading, or prepared, and `ERR_DOES_NOT_EXIST` when no
route matches; it does not report preparation completion. Scene resources load on a background thread, while instantiation and `_ready()` remain
on the main thread after active visual navigation finishes. A matching `Router.goto()` joins work
already in progress and claims the resulting instance. Navigation remains the only operation that
updates `Router.page`, history, and the visible route.

Preparation requested while the initial route enters the tree is settled before the initial
`before_transition` signal. This keeps startup realization behind a fullscreen reveal while later
preload hints remain nonblocking.

Pass `true` as the second argument to keep the exact canonical URL alive across visits:

```gdscript
Router.preload_route("/history", true)
```

After navigation leaves that page, Router parks the initialized leaf hidden and non-processing.
The next visit reuses the same node and its UI state while rebuilding any cheap route layouts.
Call `Router.unpreload_route(url)` to cancel queued preparation, free an inactive prepared page, or
remove active keep-alive intent. It returns `OK` when state was removed and `ERR_DOES_NOT_EXIST`
when that exact URL has no preload state.

Pages with additional asynchronous setup may implement `_prepare_route()`; Router awaits it after
`_ready()` before caching the page. Explicitly prepared routes remain available until claimed,
unpreloaded, or cleared. `clear_preload_cache()` frees all retained instances, discards queued
realization, and clears keep-alive intent. Prepared pages are real
in-tree instances, so their setup must avoid acting like the committed route until navigation
claims them. Cache identity uses the normalized path plus its sorted query string.

## Scene transitions

Router emits `before_transition` once the incoming root is ready. On initial navigation,
`outgoing_root` is null and `incoming_root` is the newly mounted branch. During replacement, both
roots are live siblings until transition work completes. Listeners register visual tracks, which
run concurrently:

```gdscript
func _on_before_transition(navigation: Navigation) -> void:
  navigation.transition(func() -> void:
    var tween := create_tween().set_parallel()
    tween.tween_property(navigation.outgoing_root, "modulate:a", 0.0, 0.25)
    tween.tween_property(navigation.incoming_root, "modulate:a", 1.0, 0.25)
    await tween.finished
  )
```

Router frees the outgoing root only after the transition resolves. Without a transition callback,
replacement is immediate. `transition()` only registers the callback; callers do not await it.
The callback must await its tween (as above). Returning without awaiting tells Router that track is
already complete and permits immediate outgoing cleanup. `after_navigate`, `Navigation.complete`,
and an awaited navigation call occur only after every transition track completes. `RouterSlot`
remains a disposable authored placeholder and is not kept as a runtime route container.

A fullscreen cover that does not animate the outgoing branch may call
`navigation.detach_outgoing()` during `before_transition`. Router removes the outgoing branch from
the tree before tracks start, preventing its cameras and canvases from affecting the incoming
reveal. Do not use this option for crossfades or other tracks that animate `outgoing_root`.

## Public API

The `Router` autoload intentionally exposes only:

- Signals: `before_navigate`, `before_transition`, `after_navigate`.
- State: read-only `page`.
- Queries: `get_available_routes()`, `get_routes()`, `get_route()`, `has_route()`, `get_page()`.
- Navigation: `goto()`, `back()`, `forward()`, `can_go_back()`, `can_go_forward()`.
- Preparation: `preload_route()`, `unpreload_route()`, `clear_preload_cache()`.

## Metadata

A `+page-metadata.tres`/`+layout-metadata.tres` resource next to a scene attaches typed metadata
(extending `RoutePageMetadata`/`RouteLayoutMetadata`) to that route, retrievable via
`RouteInfo.get_page_metadata()`/`get_layout_metadata()`. Layout metadata is inherited by every
nested route.

## Testing

Run the probe suite with:

```powershell
godot --headless --path . --script res://addons/godot-router/tests/run-probes.gd
```

The runner discovers every `.gd` probe directly inside `tests/probes/`, runs each in an isolated
headless Godot process, terminates a probe after 60 seconds, and reports all failures before
returning a non-zero exit code. Under the headless display driver, `Router.goto()` cannot wait on
`RenderingServer.frame_post_draw` (no frame is ever drawn), so it falls back to waiting an extra
`process_frame` instead.

See `RELEASE_CHECKLIST.md` for the checks required before publishing a release.
