---
description: Install Godeco Router and navigate between two Godot scenes.
---

## Setup

<!-- godeco:steps -->

1. **Install Godeco Router**

   Copy the addon's `addons/godeco_router` folder into your project's `addons` folder. The development project targets Godot 4.8.

2. **Enable the Addon**

   In Godot, go to **Project > Project Settings > Plugins** and enable **Godeco Router**. This registers the `GodecoRouter` autoload and `GodecoRouterSlot` node type.

3. **Create routes Folder**

   Create `res://routes/`, the default route root.

4. **Add a Page**

   Save a scene as `res://routes/+page.tscn` for `/`. Create a second scene at `res://routes/settings/+page.tscn` for `/settings`.

5. **Set Main Scene**

   In **Project > Project Settings > Application > Run > Main Scene**, select `res://routes/+page.tscn`. By default, the router bootstraps a selected page scene when the project starts.

6. **Navigate to Your Page**

   Connect a button's `pressed` signal to a script on the root page and navigate to the settings page:

   ```gdscript
   func _on_settings_button_pressed() -> void:
       GodecoRouter.goto("/settings")
   ```

Layouts are optional. To add shared UI, see [Pages and Layouts](../routing/pages-and-layouts.md). For configuration and startup options, see [Configuration](../routing/configuration.md).
