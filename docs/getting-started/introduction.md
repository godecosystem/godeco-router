---
title: What is Godeco Router?
description: Organize Godot scenes into routes and shared layouts with Godeco Router.
---

## What is Godeco Router?

Godeco Router brings file-based routing to Godot, inspired by [SvelteKit](https://svelte.dev/docs/kit/routing). A page scene's folder determines its URL, and layout scenes provide shared UI around pages.

Below is an example project. On the website, you can expand the `(game)` group folder to see its routes:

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

By default, `+page.tscn` defines a navigable page and `+layout.tscn` wraps pages in its folder and descendants. Each layout needs a `GodecoRouterSlot` node where the next layout or page is mounted.

Parenthesized folders such as `(menu)` organize scenes without becoming part of the URL. In this example, the settings page is `/settings`, not `/menu/settings`. Each page must have a unique URL after group names are removed.

## Why Is This Useful?

Without file-based routing, managing multiple related scenes (like audio, gameplay, and controls settings) often means creating one big scene and writing scripts to show or hide each part. This can get complicated and tightly coupled.

With Godeco Router, each page is a separate scene. A `+layout.tscn` can provide shared UI, and `GodecoRouter.goto()` navigates between pages.

## Ready to Dive In?

Follow the [Quick Start](./quick-start.md) to create and navigate between your first pages.

