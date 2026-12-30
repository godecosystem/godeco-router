## Godeco Router

Godeco Router helps you organize Godot games that have many screens—such as menus, settings, shops, and levels—by giving each screen its own scene and sharing common UI through layouts.

This repository contains the addon source in `godot/addons/godeco_router`. For installation steps, public API details, and the addon license, see the [addon README](godot/addons/godeco_router/README.md).

> [!NOTE]
> This project is being prepared for version `1.0.0`. That release has not been published yet.

## Run the checks

The development project and build workflow target Godot 4.8. The GitHub workflows have not yet been tested on GitHub.

With Godot 4.8 available on `PATH`, run these commands from the `modules/godeco-router` folder:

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

The release ZIP contains `addons/godeco_router/` and its license. During a release build, the version number is written to `plugin.cfg` inside the packaged copy while the source file stays unchanged. Non-release build artifacts keep the source version, and uploading workflows to GitHub does not publish a release automatically.
