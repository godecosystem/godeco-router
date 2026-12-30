---
title: Navigation
description: Navigate, inspect routes, and use session history.
---

## Navigate to a page

Call `GodecoRouter.goto()` with a URL:

```gdscript
GodecoRouter.goto("/settings")
```

You can await `goto()` to wait for the attempt and any transition to finish. Awaiting does not guarantee success: an unknown route warns, a listener may cancel navigation, and requests made while navigation is active are ignored.

After a successful navigation, `GodecoRouter.page` is the committed `GodecoPage`. Its `url` is the path, `route_id` is the route's filesystem path relative to the route root, `node` is the page instance, and `params` and `query_params` hold decoded strings. For the incoming page during its setup, use `GodecoRouter.get_page(self)` from the page or one of its descendants.

## Inspect available routes

- `GodecoRouter.get_available_routes()` returns sorted URL patterns, including dynamic patterns.
- `GodecoRouter.get_routes(prefix)` returns route descriptors under an optional filesystem route ID prefix. Group names remain in the prefix.
- `GodecoRouter.get_route(url)` returns the matching `GodecoRouteInfo`, or `null` if there is no match.
- `GodecoRouter.has_route(url)` checks whether a concrete URL matches a route.

## History

Successful navigations add the normalized path and query string to session history. Use `back()` and `forward()` to navigate through it:

```gdscript
if GodecoRouter.can_go_back() and not GodecoRouter.is_navigating():
    await GodecoRouter.back()
```

`can_go_forward()` and `forward()` provide the corresponding forward operations. History defaults to 50 entries; set `history_max_size` to `0` to disable it. A new successful `goto()` after going back discards the forward history. Boundaries, cancellation, and failed navigation do not move the history cursor.

See [Transitions](../advanced-routing/transitions.md) for navigation signals, cancellation, and visual handoffs.
