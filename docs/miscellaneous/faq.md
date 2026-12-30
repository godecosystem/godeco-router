---
title: FAQ
description: Answers to common questions about Godeco Router.
---

## What does it do?

Godeco Router helps when managing many screens in one scene or writing custom scene-switching code becomes messy. It lets you put each screen in its own scene, organize them with folders, and share common UI across screens with layouts.

## Add a new screen?

Create a folder inside `res://routes/` and save a `+page.tscn` scene inside it. The folder path becomes the screen's address. See [Pages and Layouts](../routing/pages-and-layouts.md).

## Share UI between screens?

Add a `+layout.tscn` scene to a folder and place a `GodecoRouterSlot` node inside it. That layout automatically wraps every page in the same folder and its subfolders. See [Pages and Layouts](../routing/pages-and-layouts.md).

## Switch between screens?

Call `GodecoRouter.goto("/path")`, such as `GodecoRouter.goto("/settings")`. See [Navigation](../routing/navigation.md) for back/forward history and details on waiting for a screen change to finish.

## Read route info in a screen?

Call `GodecoRouter.get_page(self)` inside the page scene or any of its child nodes to get its `GodecoPage` data (including its address and parameters). The addon does not include a `set_data()` helper—use your own game state or [Route Metadata](../advanced-routing/metadata.md) to attach extra data to screens.

## Pass values in an address?

Yes. Changing parts of the path (like `/items/sword`) are available in `params`, and optional values after `?` (like `?tab=stats`) are available in `query_params`. See [Route Parameters](../advanced-routing/params.md).

## Supported Godot version?

The development project targets Godot 4.8.

## Manual autoload needed?

No. Enabling the **Godeco Router** plugin automatically adds the `GodecoRouter` autoload if it is not already present.