# Godeco Router

The Godot addon is in `godot/addons/godot-router`. Its existing API,
installation instructions, tests, and license are documented in the
[addon README](godot/addons/godot-router/README.md).

This repository starts from the Itty-Bitty Dungeon working copy's unreleased
2.0.0 router. It is not a published release.

## Test

With Godot 4.7.1 on `PATH`:

```powershell
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godot-router/tests/run-probes.gd
```

## Local candidate package

Run `.\scripts\package.ps1` to create
`build\godeco-router-2.0.0-local.zip`. The archive contains the
`addons/godot-router` directory, including its license. It is a local
candidate, not a published release. The starter pilot was installed from this
package and must be replaced with a published package before a starter release.

Run the addon's release checklist and establish a release version, tag, and
GitHub release before distributing it as a published version.
