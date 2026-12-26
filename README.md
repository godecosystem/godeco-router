# Godeco Router

The Godot addon is in `godot/addons/godot-router`. Its existing API,
installation instructions, tests, and license are documented in the
[addon README](godot/addons/godot-router/README.md).

This project targets a fresh 1.0.0 release. It is not a published release.

## Test

With Godot 4.7.1 on `PATH`:

```powershell
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://addons/godot-router/tests/run-probes.gd
```

## Releases

The **Test and build** workflow imports the project, runs the router probes,
and uploads an addon ZIP. **Prepare release** is run manually on `main`; it
reruns the same checks and builds before creating a draft GitHub Release.
Review its notes and package, then publish the draft yourself.

The first release is `v1.0.0`. After a stable release is published, Conventional
Commits determine the next version: `fix:` is a patch, `feat:` is a minor, and
`feat!:` or a `BREAKING CHANGE:` footer is a major. Other commits are included
in the notes and default to a patch. An already-released commit creates no
draft. Resolve any existing draft or conflicting version tag before retrying.

The release ZIP contains `addons/godot-router/` and its license. Its
`plugin.cfg` is stamped with the release version in the packaged copy; the
source file is not changed. The build workflow uses the source version for
non-release CI artifacts. Uploading these workflows to GitHub does not publish
a release automatically.
