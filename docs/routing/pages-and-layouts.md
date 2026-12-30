---
title: Pages and Layouts
description: Organize game screens into page scenes and share UI across folders with nested layouts.
---

## Create pages

Putting every screen in its own scene keeps your project tidy and easy to edit. By default, Godeco Router scans `res://routes/` for scenes named `+page.tscn` or `+page.scn`.

Each folder path inside `res://routes/` becomes that screen's address (a slash-separated path you pass to `GodecoRouter.goto()`):

| Scene file | Page address |
| --- | --- |
| `routes/+page.tscn` | `/` |
| `routes/settings/+page.tscn` | `/settings` |
| `routes/settings/audio/+page.tscn` | `/settings/audio` |

A folder can hold a page, a layout, both, or neither. Only folders that contain a `+page` scene can be opened as a screen. To change the default routes folder or file names, see [Configuration](./configuration.md).

## Share UI with layouts

When several screens share the same UI—such as a menu background, top navigation bar, or settings sidebar—save a `+layout.tscn` or `+layout.scn` scene in their shared folder. That layout automatically wraps every page in the same folder and all of its subfolders.

Inside each layout scene, add a `GodecoRouterSlot` node where you want the child page (or the next nested layout) to appear. `GodecoRouterSlot` is just a placeholder in the editor; when the game runs, the router swaps it out for the active page or child layout.

<!-- godeco:tree -->
```text
routes/
  settings/
    audio/
      +page.tscn
    +layout.tscn
    +page.tscn
  +layout.tscn
  +page.tscn
```

In this example, opening `/settings/audio` places the audio page inside `settings/+layout.tscn`, which itself sits inside the root `routes/+layout.tscn`.

> [!TIP]
> When you switch between two pages that share a layout (for example, from `/settings` to `/settings/audio`), Godeco Router keeps the shared layout node alive in place instead of rebuilding it. Your sidebar, tabs, or background animations stay uninterrupted.

## Next steps

- Share layouts without adding folder names to page addresses using [Group Folders](../advanced-routing/groups.md).
- Reuse one page scene for changing values (like item IDs or level numbers) with [Route Parameters](../advanced-routing/params.md).
