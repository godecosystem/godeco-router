# Godeco Router

The Godot addon is in `godot/addons/godeco-router`.
Its API, installation instructions, tests, and license are documented in the [addon README](godot/addons/godeco-router/README.md).

This project targets a fresh 1.0.0 release.
It is not a published release.

## Testing

The project and build workflow target Godot 4.8.
The workflows have not yet been tested on GitHub.

Run the project checks with Godot 4.8 on `PATH`:

```powershell title="godot/addons/godeco-router/tests/run-probes.gd"
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godeco-router/tests/run-probes.gd
```

## Releases

The **Test and build** workflow runs on pushes and pull requests, imports the project, runs the router probes, and uploads an addon ZIP.
**Prepare release** is run manually on `main`; it reruns the same checks and builds before creating a draft GitHub Release.
Review its notes and package, then publish the draft yourself.

The first release is `v1.0.0`.
After a stable release is published, Conventional Commits determine the next version: `fix:` is a patch, `feat:` is a minor, and `feat!:` or a `BREAKING CHANGE:` footer is a major.
Other commits are included in the notes and default to a patch.
An already-released commit creates no draft.
Resolve any existing draft or conflicting version tag before retrying.

The release ZIP contains `addons/godeco-router/` and its license.
Its `plugin.cfg` is stamped with the release version in the packaged copy; the source file is not changed.
The build workflow uses the source version for non-release CI artifacts.
Uploading these workflows to GitHub does not publish a release automatically.
