---
title: Configuration
description: Customize the routes folder, scene names, startup behavior, and history limit.
---

## Set up your configuration file

Godeco Router expects a project-owned `GodecoRouterConfig` resource (by default at `res://godeco_router.config.tres`) where you can customize your routes folder, scene names, startup behavior, and history limit.

<!-- godeco:steps -->

1. **Create or copy the config file**

   In Godot's **FileSystem** dock, create a new `GodecoRouterConfig` resource and save it at `res://godeco_router.config.tres`—or copy `res://addons/godeco_router/default.config.tres` to `res://godeco_router.config.tres`. Keep it outside `addons/godeco_router/` so addon updates never overwrite your settings.

2. **Edit the settings in the Inspector**

   Select `res://godeco_router.config.tres` in the **FileSystem** dock and adjust any properties in the Inspector.

3. **Change the file location if you prefer another folder**

   If you want to keep the config file somewhere else (such as `res://config/router.tres`), open **Project > Project Settings**, enable **Advanced Settings** if needed, and set **Godecosystem > Router > Config Path** (`godecosystem/router/config_path`) to the new resource path.

> [!WARNING]
> If no file exists at the configured path, Godeco Router prints a warning and falls back to its bundled `default.config.tres`. If a file *does* exist there, it must be a `GodecoRouterConfig` resource.

> [!IMPORTANT]
> When exporting your game using **Export selected scenes** or **Export selected resources**, remember to include your custom configuration file and any resources it references in your export preset.

## Available settings

| Property | Default | Purpose |
| --- | --- | --- |
| `base_path` | `res://routes` | Folder scanned for page and layout scenes (a trailing `/` is optional). |
| `params_path` | `res://params` | Folder containing scripts that check route parameter values. |
| `layout_name` | `+layout` | Base filename (without `.tscn` or `.scn`) used to find layout scenes. |
| `page_name` | `+page` | Base filename (without `.tscn` or `.scn`) used to find page scenes. |
| `metadata_suffix` | `-metadata` | Suffix added to page and layout names to find optional metadata resources. |
| `auto_bootstrap` | `true` | Automatically start routing from the startup scene when it is a page inside `base_path`. |
| `history_max_size` | `50` | Maximum number of visited screens saved in history; set to `0` to disable history. |

## Choose how routing starts

With `auto_bootstrap` enabled (the default), Godeco Router checks the scene Godot launches first. If that scene is a page inside `base_path`, the router automatically wraps it in its layouts and starts routing from there.

> [!NOTE]
> If your startup scene is outside `base_path` (for example, a custom splash screen), or if you turn `auto_bootstrap` off, start routing yourself by calling `GodecoRouter.goto()`. Godeco Router does not automatically remove a startup scene that is not one of its pages.
