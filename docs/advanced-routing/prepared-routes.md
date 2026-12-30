---
title: Prepared Routes
description: Prepare page scenes ahead of navigation and optionally keep them alive.
---

## Prepare a route

`preload_route()` requests preparation and returns immediately:

```gdscript
var result: Error = GodecoRouter.preload_route("/settings")
if result != OK:
    push_warning("Could not request preparation for /settings.")
```

`OK` means the route is valid and active, queued, loading, or prepared; it does not mean preparation is complete. An unknown route returns `ERR_DOES_NOT_EXIST`. Scene resources load on a background thread, while instantiation and `_ready()` run on the main thread. A matching `goto()` joins pending work and claims the prepared page.

Pages may implement `_prepare_route()` for additional asynchronous setup. The router awaits it after `_ready()` before caching the page. Prepared pages are real in-tree instances, so their setup should not assume they are already the committed page.

## Keep a page alive

Pass `true` as the second argument to preserve a page instance across visits:

```gdscript
var result: Error = GodecoRouter.preload_route("/settings", true)
if result != OK:
    push_warning("Could not keep /settings prepared.")
```

When leaving a kept-alive page, the router parks its leaf node hidden and non-processing. A later visit reuses that node and its state; route layouts may be rebuilt. Cache identity includes the normalized path and sorted query string.

`unpreload_route(url)` removes queued or cached preparation and keep-alive intent for that URL. It returns `ERR_DOES_NOT_EXIST` if no preload state exists. `clear_preload_cache()` clears all preparation and keep-alive intent, freeing inactive prepared instances.
