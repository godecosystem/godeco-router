---
title: Navigation Transitions
description: Control navigation with signals, holds, and visual transitions.
---

## Navigation signals

The `GodecoRouter` autoload emits these signals with a `GodecoNavigation` argument:

1. `before_navigate` runs before loading. Call `navigation.cancel()` here to abort or register work with `navigation.hold(callback)` to delay navigation.
2. `before_transition` runs when the incoming branch is ready. Register visual tracks with `navigation.transition(callback)`.
3. `after_navigate` runs after the page and history commit. The navigation is still active during this signal, so new navigation requests in its callbacks are ignored.

`navigation.from` is `null` on the first navigation; `navigation.to` describes the destination. A successful navigation also emits `navigation.complete` after `after_navigate`.

Holds run sequentially. Register them without awaiting `hold()` itself; each callback must await its own asynchronous work. Once holds finish, the router presents their visual state for a rendered frame before mounting the incoming branch.

## Animate the handoff

Connect a listener to `GodecoRouter.before_transition`. The incoming root is ready; on replacement, the outgoing and incoming roots are live siblings. On the first navigation, `outgoing_root` is `null`.

```gdscript
func _on_before_transition(navigation: GodecoNavigation) -> void:
    if not navigation.incoming_root is CanvasItem:
        return
    var incoming: CanvasItem = navigation.incoming_root
    incoming.modulate.a = 0.0
    navigation.transition(func() -> void:
        var tween: Tween = create_tween()
        tween.tween_property(incoming, "modulate:a", 1.0, 0.25)
        await tween.finished
    )
```

Transition callbacks run concurrently. Register them without awaiting `transition()` itself, and await any tween or asynchronous work inside each callback. The router removes the outgoing branch only after all tracks complete. Without tracks, replacement is immediate.

For a fullscreen cover that does not animate the outgoing branch, `navigation.detach_outgoing()` removes it from the tree before tracks begin. Do not use this for a crossfade or another transition that animates `outgoing_root`.
