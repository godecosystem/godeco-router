# Changelog

## 2.0.0 - Unreleased

- Reorganized `scripts/` into `core/`, `route/`, and `metadata/` subfolders, and moved the
  `RouterSlot` icon into its own `icons/` folder.
- Added a probe-based test suite (`tests/run-probes.gd` + `tests/probes/`) covering `RouterUtils`,
  route scanning, and navigation lifecycle.
- Changed `Router.goto()` to skip the `RenderingServer.frame_post_draw` wait under the headless
  display driver, since it is never emitted there.
- Fixed navigation from the root page into a grouped route so it reuses the root layout and
  replaces the old page with the nested layout branch.
- Fixed layout discovery when `RouterConfig.base_path` has a trailing slash.
- Added required (`[name]`), rest (`[...name]`), and named-matcher (`[name=type]`) routes with
  deterministic static-first precedence.
- Added configurable bounded navigation history with `back()`, `forward()`, and `can_go_*()` APIs.
- Changed `Page.params` to contain route parameters; query-string values now use
  `Page.query_params`.
- Added opt-in persistent prepared routes with `preload_route(url, true)` and explicit release
  through `unpreload_route()`, preserving initialized page state across visits.
- Added hidden ready-instance preparation with `preload_route()`, automatic `goto()` reuse, a
  caller-managed prepared-route cache, and optional `_prepare_route()` completion hooks.
- Added sibling scene replacement and `before_transition`/`Navigation.transition()` so outgoing
  nodes remain alive until an awaitable visual transition completes.
- Changed `preload_route()` to a synchronous fire-and-forget request. Resource loading is threaded,
  matching navigation joins in-flight work, and scene realization waits for active transitions.
- Changed preload operations to return Godot `Error` values and removed implicit cache-size
  eviction; explicitly requested routes remain prepared until claimed, unpreloaded, or cleared.
- Initial navigation now settles preparation requested by the incoming page before transition
  tracks begin, keeping startup cache realization behind fullscreen reveals.
- Added `before_transition` to initial navigation with a null outgoing root and ready incoming root.
- Clarified that `hold()` and `transition()` register callbacks whose asynchronous work must be
  awaited inside the callback.
- Added `Navigation.detach_outgoing()` for fullscreen-covered swaps whose outgoing cameras or
  canvases must leave the tree before the incoming reveal starts.
- Moved the post-hold rendered-frame barrier into Router so fullscreen cover components only own
  their animation and pause behavior.
- Reduced `router.gd` to the public facade and moved route indexing, preparation, and navigation
  execution into internal collaborators.
