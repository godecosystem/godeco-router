## Godeco Router

As a Godot game grows—across title screens, settings menus, shops, and levels—keeping every screen in one giant scene or maintaining custom scene-switching scripts quickly gets messy. **Godeco Router** solves this with folder-based screen navigation and shared layouts for **Godot 4.8**.

Give each screen its own `+page.tscn` scene inside `res://routes/`, wrap shared UI like top bars or HUDs in `+layout.tscn` scenes, and switch screens anywhere with a single `GodecoRouter.goto()` call.

## Why choose Godeco Router

- **Folder-based screens**: Turn your folder layout into clean screen addresses like `/settings` or `/shop/items` without hand-writing scene tables.
- **Shared layouts with `GodecoRouterSlot`**: Keep a persistent menu background, top bar, or HUD across every screen in a folder and its subfolders instead of duplicating UI nodes.
- **Clean grouping and dynamic addresses**: Group screens with `(menu)` or `(game)` folders without adding them to the address, and capture changing values with `[slug]`, `[id=type]` matchers, or `[...rest]` folders.
- **Built-in navigation history**: Move backward and forward between screens with `GodecoRouter.back()` and `GodecoRouter.forward()`, with configurable history limits and query parameters.
- **Project-owned configuration**: Store your router settings in `res://godeco_router.config.tres` outside `addons/` so updating the addon never overwrites your setup.

## How it looks

<!-- godeco:tree -->

```text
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
    +layout.tscn
  +layout.tscn
```

Switch between screens from any script:

```gdscript
GodecoRouter.goto("/settings")
GodecoRouter.goto("/shop/items?promo=fall")

if GodecoRouter.can_go_back():
	await GodecoRouter.back()
```

## Quick installation

<!-- godeco:steps -->

1. **Copy the addon into your project**

   Download a release ZIP or copy `godot/addons/godeco_router` into your project at `res://addons/godeco_router`.

2. **Enable the plugin in Godot 4.8**

   Open **Project > Project Settings > Plugins** and enable **Godeco Router**. This registers the `GodecoRouter` autoload, adds the `GodecoRouterSlot` node, and creates the `godecosystem/router/config_path` Project Setting.

3. **Create your router config file**

   Create a `GodecoRouterConfig` resource at `res://godeco_router.config.tres` (or copy `res://addons/godeco_router/default.config.tres` there).

## Documentation

Read the full guides on the [Godecosystem documentation site](https://godecosystem.github.io/godecosystem/docs/router), or browse them in this repository:

- [Introduction](docs/getting-started/introduction.md) — why Godeco Router exists and how folder-based screens work.
- [Quick Start](docs/getting-started/quick-start.md) — install the addon and switch between your first two screens.
- [Packaged addon README](godot/addons/godeco_router/README.md) — full API reference, signals, and license details.

## Run the checks

This repository contains the addon source in `godot/addons/godeco_router` and its Godot 4.8 development project in `godot/project.godot`.

With Godot 4.8 available on `PATH`, run these commands from the repository root:

```powershell
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco_router/tests/run_probes.gd
```

## Prepare a release

The **Test and build** workflow runs on pushes and pull requests. It imports the project, runs the router test probes, and uploads an addon ZIP.

Run **Prepare release** manually on `main` to repeat those checks and create a draft GitHub Release. Review the release notes and ZIP, then publish the draft yourself.

The first release is `v1.0.0`. After a stable release is published, Conventional Commits determine the next version:

| Commit prefix or footer | Version bump |
| --- | --- |
| `fix:` | Patch release |
| `feat:` | Minor release |
| `feat!:` or `BREAKING CHANGE:` footer | Major release |
| Any other commit | Listed in release notes; defaults to a patch release |

> [!IMPORTANT]
> The workflow will not create a second draft for a commit that already has a release. Before retrying, remove or resolve any conflicting draft or version tag.

The release ZIP contains `addons/godeco_router/` and its license. During a release build, the version number is written to `plugin.cfg` inside the packaged copy while the source file stays unchanged.

## Part of Godecosystem

Godeco Router is part of the [Godecosystem](https://github.com/godecosystem) suite of Godot 4.8 addons: [Commands](https://github.com/godecosystem/godeco-commands), [Git Version](https://github.com/godecosystem/godeco-git-version), [Router](https://github.com/godecosystem/godeco-router), [Settings](https://github.com/godecosystem/godeco-settings), and [UI](https://github.com/godecosystem/godeco-ui).
