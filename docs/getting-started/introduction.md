---
title: Introduction
description: Organize Godot screens into folders, page scenes, and shared layouts with Godeco Router.
---

## Why use Godeco Router

As a Godot game grows—with a title screen, settings tabs, shop screens, and multiple levels—keeping every screen in one giant scene or writing custom scene-switching scripts quickly becomes messy and hard to change.

Godeco Router solves this by giving each screen its own scene and organizing them in folders. You switch screens with a single call to `GodecoRouter.goto()`, and share common UI (like a top bar, menu background, or HUD) using layout scenes instead of duplicating nodes.

## How folder-based screens work

Godeco Router scans a folder in your project (by default `res://routes/`) and turns each folder's path into a simple text address—called a **route** or **URL**—such as `/settings` or `/level-1`.

Here is an example project. On the website, expand the `(menu)` folder to see the screens inside it:

<!-- godeco:tree -->
<!-- godeco:tree-options
{"open": ["routes/(menu)"], "disabled": ["addons", "lib"]}
-->
```text
addons/
lib/
routes/
  (menu)/
    credits/
      +page.tscn
    settings/
      +page.tscn
    +layout.tscn
    +page.tscn
  (game)/
    level-1/
      +page.tscn
    level-2/
      +page.tscn
    level-3/
      +page.tscn
    +layout.tscn
  +layout.tscn
godeco_router.config.tres
project.godot
```

- A `+page.tscn` scene defines one screen you can open.
- A `+layout.tscn` scene wraps shared UI around every page in its folder and subfolders. Place a `GodecoRouterSlot` node inside each layout to mark where the page (or the next layout) should appear.
- Folders wrapped in parentheses, like `(menu)` or `(game)`, let you group screens and share a layout without adding that folder's name to the page address. In the example above, the settings screen opens at `/settings`, not `/menu/settings`.

> [!IMPORTANT]
> Every page must end up with a unique address after group folder names in parentheses are ignored.

## Next steps

Follow the [Quick Start](./quick-start.md) to install Godeco Router and switch between your first two screens.

