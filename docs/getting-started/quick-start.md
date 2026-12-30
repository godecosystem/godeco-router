---
title: Quick Start
description: Install Godeco Router and switch between two Godot scenes with a button.
---

## Requirements

- A Godot 4.8 project.
- The `addons/godeco_router` folder from the addon.

## Set up your first screens

Follow these steps to create two separate screens and open one from the other with a button—no custom scene-switching code required.

<!-- godeco:steps -->

1. **Install Godeco Router**

   Copy the addon's `addons/godeco_router` folder into your project's `addons` folder.

2. **Enable the plugin**

   In Godot, open **Project > Project Settings > Plugins** and enable **Godeco Router**. This registers the global `GodecoRouter` autoload (so any script can call it directly), adds the `GodecoRouterSlot` node type, and creates the `godecosystem/router/config_path` Project Setting.

3. **Create your router config file**

   In Godot's **FileSystem** dock, right-click `res://`, create a new `GodecoRouterConfig` resource, and save it as `res://godeco_router.config.tres` (or copy `res://addons/godeco_router/default.config.tres` to `res://godeco_router.config.tres`).

   Keep this file outside `addons/godeco_router/` so updating the addon never overwrites your settings. If you want to store it in another folder, open **Project > Project Settings** (turn on **Advanced Settings** if needed) and set **Godecosystem > Router > Config Path** (`godecosystem/router/config_path`) to the new path.

4. **Create the routes folder**

   Create a folder at `res://routes/`. By default, `base_path` in your `GodecoRouterConfig` points here so Godeco Router knows where to scan for your screen scenes.

5. **Add two page scenes**

   Create a `Control` scene and save it as `res://routes/+page.tscn` for your starting screen (`/`). Create a second `Control` scene and save it as `res://routes/settings/+page.tscn` for your settings screen (`/settings`).

6. **Set your Main Scene**

   Open **Project > Project Settings > Application > Run > Main Scene** and choose `res://routes/+page.tscn`.

Your `routes` folder should now look like this:

<!-- godeco:tree -->
```text
routes/
  settings/
    +page.tscn
  +page.tscn
```

> [!TIP]
> Because `auto_bootstrap` is turned on by default in `GodecoRouterConfig`, you can also run any page scene directly with Godot's **Run Current Scene** button, and Godeco Router will start from that screen automatically.

## Switch screens with a button

<!-- godeco:steps -->

1. **Add a button**

   Add a `Button` node named `SettingsButton` to `res://routes/+page.tscn`.

2. **Connect the button**

   Attach this script to the scene's root `Control` node to connect the button's `pressed` signal to a named function:

   ```gdscript title="routes/+page.gd"
   extends Control

   @onready var settings_button: Button = $SettingsButton

   func _ready() -> void:
       settings_button.pressed.connect(_on_settings_button_pressed)

   func _on_settings_button_pressed() -> void:
       GodecoRouter.goto("/settings")
   ```

3. **Run the project**

   Click **SettingsButton**. Godot will switch to `res://routes/settings/+page.tscn`.

## Next steps

Layouts are optional—you can add them whenever multiple screens need shared UI.

- Learn how to build nested shared UI in [Pages and Layouts](../routing/pages-and-layouts.md).
- Change the routes folder, scene names, or startup behavior in [Configuration](../routing/configuration.md).
