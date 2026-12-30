---
title: Navigation Transitions
description: Pause, cancel, or animate screen changes with navigation signals.
---

## Hook into a screen change

Use navigation signals when your game needs to save progress before leaving a screen, block a screen change if the player has unsaved edits, or play a fade or slide animation between screens.

Every screen change sends three signals in order, each passing a `GodecoNavigation` object:

1. `before_navigate` runs before the destination screen is loaded. Call `navigation.cancel()` to stop the screen change, or call `navigation.hold()` to register work that must finish first (such as saving or showing a loading cover).
2. `before_transition` runs once the new screen and its layouts are ready. Call `navigation.transition()` to register visual animations.
3. `after_navigate` runs after the new screen and history have updated. Navigation is still active during this signal, so calling `goto()`, `back()`, or `forward()` inside an `after_navigate` listener is ignored.

On the very first screen change after launch, `navigation.from` is `null`; `navigation.to` always describes the destination screen. After `after_navigate`, a successful change also emits `navigation.complete`.

## Pause or cancel navigation

Connect to `before_navigate` when you need to check a condition or run work that uses `await` before loading the next screen:

```gdscript
extends Node

func _ready() -> void:
    GodecoRouter.before_navigate.connect(_on_before_navigate)

func _on_before_navigate(navigation: GodecoNavigation) -> void:
    navigation.hold(_save_progress)

func _save_progress() -> void:
    await save_game()
```

Replace `save_game()` with your game's save function. Registered holds run one after another. After all holds finish, Godeco Router waits one rendered frame so any visual changes (such as a full-screen loading cover) appear on screen before it adds the new page and layouts.

> [!WARNING]
> Never `await` `navigation.hold()` or `navigation.transition()` directly. Both methods only register a function to run later. Put `await` inside the registered function itself; if a registered function returns without waiting, Godeco Router treats it as finished right away.

## Animate a visual transition

During `before_transition`, `navigation.incoming_root` is the new screen (and its new layouts), and `navigation.outgoing_root` is the screen you are leaving. On the very first screen change, `outgoing_root` is `null`. When replacing an existing screen, both roots sit in the scene tree at the same time so you can animate them together.

Attach this script to a persistent node (such as an autoload) to fade in each incoming screen. Connect `before_transition` to a named function, then register a named animation function using `.bind(incoming)` to pass the incoming node:

```gdscript
extends Node

func _ready() -> void:
    GodecoRouter.before_transition.connect(_on_before_transition)

func _on_before_transition(navigation: GodecoNavigation) -> void:
    if not navigation.incoming_root is CanvasItem:
        return
    var incoming: CanvasItem = navigation.incoming_root
    incoming.modulate.a = 0.0

    navigation.transition(_fade_in.bind(incoming))

func _fade_in(incoming: CanvasItem) -> void:
    var tween: Tween = create_tween()
    tween.tween_property(incoming, "modulate:a", 1.0, 0.25)
    await tween.finished
```

All registered transition functions run at the same time. Godeco Router removes the old screen only after every transition function finishes. If no transition functions are registered, the old screen is replaced immediately.

> [!TIP]
> If a full-screen loading cover already hides the screen swap and you do not animate the old screen, call `navigation.detach_outgoing()` inside `before_transition`. Godeco Router will remove the old screen before transitions start so its cameras or canvases cannot interfere with the new screen. Do **not** call `detach_outgoing()` for crossfades or any animation that uses `outgoing_root`.
