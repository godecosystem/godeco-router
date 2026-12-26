# Release Checklist

- Confirm `plugin.cfg` and `CHANGELOG.md` use the intended version.
- Run a headless editor import with the supported Godot version.
- Run `tests/run-probes.gd` to execute every probe in `tests/probes/`.
- Navigate through nested layouts, grouped route folders, and query-string params in a running
  project; confirm `before_navigate`/`after_navigate`, `cancel()`, and `hold()` behave as expected.
- Confirm page and layout metadata resolve and inherit correctly for nested routes.
- Disable and re-enable the plugin in a disposable project to verify autoload and `RouterSlot`
  custom-type cleanup and restore.
- Review new public API and configuration changes for README and changelog coverage.
- Package only addon-owned files and verify `LICENSE` is present.
