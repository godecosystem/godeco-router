---
title: FAQ
description: Answers to common questions about Godeco Router.
---

## What is Godeco Router?

Godeco Router is a file-based routing addon for Godot, inspired by [SvelteKit](https://svelte.dev/docs/kit/routing). Folder names determine page URLs and layouts provide shared UI.

## How do I add a route?

Create a folder under `res://routes/` and save a `+page.tscn` scene inside it. See [Pages and Layouts](../routing/pages-and-layouts.md).

## How do I share UI between pages?

Add a `+layout.tscn` scene containing a `GodecoRouterSlot` node. The layout wraps pages in that folder and its descendants.

## How do I navigate between pages?

Call `GodecoRouter.goto("/path")`. See [Navigation](../routing/navigation.md) for history and completion behavior.

## How can a page read its route data?

Use `GodecoRouter.get_page(self)` inside a page or its descendants to read its route context. The public API does not provide `set_data()`; use your own application state or typed route metadata for other data.

## Can I use parameters in routes?

Yes. Path captures are available in `GodecoRouter.page.params`; query strings are in `GodecoRouter.page.query_params`. See [Route Parameters](../advanced-routing/params.md).

## What version of Godot does it target?

The development project targets Godot 4.8.

## Do I need to manually add the autoload?

No. Enabling the plugin adds `GodecoRouter` if it is not already configured.