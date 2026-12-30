---
title: Configuration
description: Configure route folders, scene names, startup, and history.
---

## Create a configuration

Copy `res://addons/godeco_router/default.config.tres` to `res://godeco_router.config.tres` and edit the copy in the Inspector. To use a different resource, set `godecosystem/router/config_path` in Project Settings.

If the configured file is missing, the router warns and uses the bundled default. A present configuration must be a `GodecoRouterConfig` resource. If exporting selected scenes or resources, include the custom configuration and its dependencies in the export preset.

## Options

| Property | Default | Purpose |
| --- | --- | --- |
| `base_path` | `res://routes` | Root folder scanned for routes |
| `params_path` | `res://params` | Folder containing parameter matcher scripts |
| `layout_name` | `+layout` | Layout scene basename |
| `page_name` | `+page` | Page scene basename |
| `metadata_suffix` | `-metadata` | Suffix for page and layout metadata resources |
| `auto_bootstrap` | `true` | Start routing from the selected page scene |
| `history_max_size` | `50` | Maximum history entries; `0` disables history |

With `auto_bootstrap` enabled, a startup scene that is a page under the route root is navigated to automatically. If the startup scene is not a route page, or if auto-bootstrap is disabled, start navigation explicitly with `GodecoRouter.goto()`. A non-route startup scene is not automatically removed by the router.
