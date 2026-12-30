---
title: Prepared Routes
description: Preload heavy screens ahead of time and optionally keep their UI state alive between visits.
---

## Preload a screen

Heavy screens—such as a large inventory, world map, or level select—can cause a noticeable pause if Godot loads them only after the player clicks. Call `GodecoRouter.preload_route()` ahead of time to start loading a screen in the background:

```gdscript
var result: Error = GodecoRouter.preload_route("/settings")
if result != OK:
    push_warning("Could not request preparation for /settings.")
```

`preload_route()` returns immediately. Scene files load on a background thread, while instantiating the scene and running `_ready()` happen on Godot's main thread after any active visual transition finishes. If the player calls `goto()` for the same address while preparation is already running, `goto()` waits for it and uses the prepared screen.

> [!NOTE]
> A return value of `OK` means the address matches a known page and is active, queued, loading, or already ready—it does **not** mean preparation has finished. An unknown address returns `ERR_DOES_NOT_EXIST`.

### Extra setup

If a screen needs extra setup that uses `await` (such as loading item icons or reading save data), add a `_prepare_route()` method to the page script. Godeco Router waits for `_prepare_route()` after `_ready()` finishes and before marking the screen ready.

> [!WARNING]
> A prepared page is already inside the running scene tree even before the player navigates to it. Do not assume inside `_ready()` or `_prepare_route()` that the page is currently visible on screen.

## Keep screen state

Pass `true` as the second argument to keep the page node alive after the player leaves it—useful for preserving scroll positions, selected tabs, or search filters:

```gdscript
var result: Error = GodecoRouter.preload_route("/settings", true)
if result != OK:
    push_warning("Could not keep /settings prepared.")
```

When you leave a kept page, Godeco Router hides the page node and pauses its processing instead of freeing it. The next visit reuses the same page node and its UI state (though its surrounding layouts may be rebuilt).

> [!TIP]
> Godeco Router caches each cleaned-up address and sorted query string separately, so `/shop?tab=weapons` and `/shop?tab=armor` are treated as two different prepared pages.

## Manage prepared screens

| Method | What it does |
| --- | --- |
| `preload_route(url)` | Queues a screen to load and prepare in the background once. |
| `preload_route(url, true)` | Prepares the screen and keeps its page node alive between visits. |
| `unpreload_route(url)` | Cancels queued loading, frees an inactive prepared page, or stops keeping it alive. Returns `ERR_DOES_NOT_EXIST` if that exact URL has no saved preparation state. |
| `clear_preload_cache()` | Cancels all queued preparation, stops keeping pages alive, and frees every prepared page that is not currently shown. |
