---
title: Pages and Layouts
description: Define routes with page scenes and share UI through nested layouts.
---

## Pages

By default, Godeco Router scans `res://routes/` for scenes named `+page.tscn` or `+page.scn`. The folder path determines the page URL:

| Scene | URL |
| --- | --- |
| `routes/+page.tscn` | `/` |
| `routes/settings/+page.tscn` | `/settings` |
| `routes/settings/audio/+page.tscn` | `/settings/audio` |

A folder can contain a page, a layout, both, or neither. Only folders with a page define navigable routes. Scene names and the route root are configurable; see [Configuration](./configuration.md).

## Layouts

Add a `+layout.tscn` or `+layout.scn` to share a scene around pages in that folder and its descendants. Place a `GodecoRouterSlot` node named `GodecoRouterSlot` inside each layout where its child layout or page should appear. The slot is a placeholder and is replaced during navigation.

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

In this example, `/settings/audio` uses the root layout and the settings layout, in that order. Shared ancestor layouts stay mounted when navigating between their child pages.

Use [Group Folders](../advanced-routing/groups.md) to share layouts without adding URL segments, or [Route Parameters](../advanced-routing/params.md) for dynamic paths.
