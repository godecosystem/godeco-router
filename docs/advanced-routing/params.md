---
title: Route Parameters
description: Capture URL segments, query strings, and validate parameters with matchers.
---

## Dynamic segments

Put a `+page.tscn` inside a folder named `[name]` to capture one URL segment. For example, `routes/articles/[slug]/+page.tscn` matches `/articles/first-post`.

Inside that page or one of its descendants, use `GodecoRouter.get_page(self)` to read the incoming page context, including during `_ready()`:

```gdscript
func _ready() -> void:
    var context: GodecoPage = GodecoRouter.get_page(self)
    if context != null and context.params.has("slug"):
        print(context.params["slug"])
```

`GodecoRouter.page` holds the currently committed page. During a transition, use `GodecoRouter.get_page(self)` for the incoming page instead of assuming the global page has already changed. Both expose decoded string dictionaries.

## Rest parameters

A final `[...name]` segment captures the remaining path. For example, `routes/files/[...path]/+page.tscn` matches `/files/a/b`, with `params["path"]` set to `"a/b"`. It also matches `/files` with an empty value. Rest parameters must be the last segment.

## Matchers

Use `[name=matcher]` to restrict a segment. A route at `routes/items/[id=integer]/+page.tscn` uses `res://params/integer.gd` by default:

```gdscript title="params/integer.gd"
extends RefCounted

func match(value: String) -> bool:
    return value.is_valid_int()
```

The matcher folder is configurable through `params_path`. Matcher scripts are loaded when needed and must be instantiable and implement `match(value: String) -> bool`.

Static routes take priority over matcher parameters, then ordinary parameters, then rest parameters. Duplicate or ambiguous patterns are rejected.

## Query parameters

Query strings are separate from route parameters:

```gdscript
GodecoRouter.goto("/articles/first-post?tab=comments")
```

After navigation commits, `GodecoRouter.page.params["slug"]` is `"first-post"` and `GodecoRouter.page.query_params["tab"]` is `"comments"`. Query keys and values are URI-decoded strings; use `has()` before accessing optional keys.