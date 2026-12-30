---
title: Route Parameters
description: Reuse one page scene for changing path values, optional query strings, and validated parameters.
---

## Parameter folders

Instead of creating dozens of separate scenes for dozens of items, levels, or codex entries, you can create a **parameter folder** so one page scene handles many addresses—such as `/codex/fire-sword` and `/codex/iron-shield`.

<!-- godeco:tree -->
```text
routes/
  codex/
    [entry]/
      +page.tscn
  items/
    [id=integer]/
      +page.tscn
  files/
    [...path]/
      +page.tscn
```

| Folder pattern | What it matches | Priority |
| --- | --- | --- |
| Exact folder name (such as `settings`) | Only that exact word | 1st (highest) |
| `[name=matcher]` | One part of the address approved by a matcher script | 2nd |
| `[name]` | Any single part of the address | 3rd |
| `[...name]` | Everything left in the address (must be the last folder) | 4th (lowest) |

Godeco Router rejects duplicate or ambiguous folder patterns.

## Read parameter values

A folder named `[name]` captures one changing part of the address and stores it in the page's `params` dictionary as a decoded string.

Inside the page scene (or any child node inside it), call `GodecoRouter.get_page(self)` to read its parameters—including inside `_ready()`:

```gdscript title="routes/codex/[entry]/+page.gd"
extends Control

func _ready() -> void:
    var page_data: GodecoPage = GodecoRouter.get_page(self)
    if page_data != null and page_data.params.has("entry"):
        print(page_data.params["entry"])
```

> [!IMPORTANT]
> `GodecoRouter.page` always describes the last screen that finished opening. Inside `_ready()` or during a visual transition, use `GodecoRouter.get_page(self)` so you read the incoming screen's parameters instead of the old screen's.

## Capture the rest of a path

Place a folder named `[...name]` at the end of a folder path to capture everything that remains in the address.

For example, `routes/files/[...path]/+page.tscn` matches `/files/a/b` with `params["path"] == "a/b"`. It also matches `/files` with an empty string `""`. A `[...name]` folder must always be the last folder in its path.

## Validate with a matcher

Use `[name=matcher]` when a page should only accept certain values—for example, numbers for an item ID. A folder named `routes/items/[id=integer]/+page.tscn` looks for a matcher script at `res://params/integer.gd` by default:

```gdscript title="params/integer.gd"
extends RefCounted

func match(value: String) -> bool:
    return value.is_valid_int()
```

Each matcher script must extend `RefCounted` (or another class that can be created with `.new()`) and implement `match(value: String) -> bool`. Godeco Router loads matcher scripts on demand. You can change the matcher folder with `params_path` in [Configuration](../routing/configuration.md).

## Optional query strings

A **query string** is an optional list of `key=value` pairs added after `?` at the end of a page address—useful for selecting a tab, filter, or sort order without creating new folders:

```gdscript
GodecoRouter.goto("/codex/fire-sword?tab=stats")
```

After the screen opens, `params["entry"]` is `"fire-sword"` and `query_params["tab"]` is `"stats"`. Query keys and values are stored as decoded strings separate from `params`. Always check `query_params.has("tab")` before reading an optional key.