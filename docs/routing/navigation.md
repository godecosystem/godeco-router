---
title: Navigation
description: Switch between screens, inspect available routes, and use back/forward history.
---

## Open a screen

Call `GodecoRouter.goto()` whenever a button press, shortcut, or game event should switch to another screen:

```gdscript
GodecoRouter.goto("/settings")
```

You can call `goto()` without `await` from a button handler, or write `await GodecoRouter.goto("/settings")` to wait until the screen change and any visual transition finish.

> [!NOTE]
> Waiting with `await` means the navigation attempt finished—not that it succeeded. Godeco Router prints a warning if no page matches the path, lets signal listeners cancel the change, and ignores new requests while another screen change is already running.

## Read the current page

After a screen finishes opening, `GodecoRouter.page` holds a `GodecoPage` object describing it:

| Property | What it contains |
| --- | --- |
| `url` | The page's address (for example, `"/settings"`). |
| `route_id` | The page's folder path relative to the routes folder (including any group folders). |
| `node` | The live scene instance of the page. |
| `params` | A dictionary of decoded values captured from parameter folders (such as `[slug]`). |
| `query_params` | A dictionary of decoded key-value pairs from after `?` in the address. |

> [!IMPORTANT]
> Inside `_ready()` of a page that is just opening—or during a transition—`GodecoRouter.page` still points to the previous screen. Call `GodecoRouter.get_page(self)` from the page or any of its child nodes to read the incoming page's own data.

## Inspect available routes

Use these helper methods to check which screens exist in your project without opening them:

| Method | What it returns |
| --- | --- |
| `GodecoRouter.get_available_routes()` | Every page address pattern sorted alphabetically, including patterns with parameters (for example, `"/items/[id]"`). |
| `GodecoRouter.get_routes(prefix)` | An array of `GodecoRouteInfo` objects under an optional folder-path prefix. Group folder names in parentheses are included in `prefix`. |
| `GodecoRouter.get_route(url)` | The `GodecoRouteInfo` for a matching page, or `null` if no page matches. |
| `GodecoRouter.has_route(url)` | `true` if the address matches a known page; otherwise `false`. |

## Go back or forward

Every successful screen change saves the cleaned-up address and query string in memory while the game is running. Use `back()` and `forward()` to wire up **Back** and **Forward** buttons in your menus:

```gdscript
if GodecoRouter.can_go_back() and not GodecoRouter.is_navigating():
    await GodecoRouter.back()
```

- Use `can_go_back()` and `can_go_forward()` to check whether an earlier or later screen exists in history. These report saved history even while a screen change is currently running.
- Use `is_navigating()` separately when you want to disable buttons while a screen is changing.
- History stores up to 50 entries by default; set `history_max_size` to `0` in your [Configuration](./configuration.md) to turn history off.
- If the player goes back and then opens a new screen with `goto()`, any saved forward entries are cleared.
- Reaching the start or end of history, cancelling navigation, or failing to open a page leaves the current history position unchanged.

To cancel screen changes, wait for saving, or play fade animations, see [Transitions](../advanced-routing/transitions.md).
