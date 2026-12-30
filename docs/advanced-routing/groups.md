---
title: Group Folders
description: Organize screens and share layouts using group folders that stay out of page addresses.
---

## How group folders work

Sometimes you want to group related screens—like menu screens with a menu layout and gameplay screens with a HUD layout—without making their addresses longer (for example, keeping `/settings` instead of `/menu/settings`).

Wrap any folder name in parentheses, such as `(menu)` or `(game)`, to make it a **group folder**. Group folders let you organize files and share a `+layout.tscn`, while Godeco Router leaves the group folder name out of the page address.

## Example folder structure

<!-- godeco:tree -->
<!-- godeco:tree-options
{"open": ["routes/(menu)", "routes/(game)"]}
-->
```text
routes/
  (menu)/
    settings/
      +page.tscn
    credits/
      +page.tscn
    +layout.tscn
  (game)/
    level-1/
      +page.tscn
    level-2/
      +page.tscn
    +layout.tscn
  loading/
    +page.tscn
  +layout.tscn
```

In this example:

- `/settings` and `/credits` use `(menu)/+layout.tscn` inside the root layout.
- `/level-1` and `/level-2` use `(game)/+layout.tscn` inside the root layout.
- `/loading` uses only the root layout.
- None of the addresses include `(menu)` or `(game)`.

## Avoid duplicate addresses

Because group folder names are left out of page addresses, a `+page.tscn` placed directly inside `routes/(menu)/` opens at `/`.

> [!WARNING]
> Only one page can own each address. Placing a `+page.tscn` directly in `(menu)` *and* directly in `(game)`—or also having `routes/+page.tscn`—maps multiple scenes to `/` and causes a duplicate-route error.

## Query pages in a group

Even though group folder names do not appear in page addresses, Godeco Router keeps them in each page's folder path (`route_id`). That means you can still query all screens in a single group:

```gdscript
var menu_routes: Array[GodecoRouteInfo] = GodecoRouter.get_routes("(menu)")
```