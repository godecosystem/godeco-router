extends SceneTree

const RouterScript = preload("res://addons/godeco_router/scripts/router.gd")
const CONFIG_PATH_SETTING: String = "godecosystem/router/config_path"
const DEFAULT_CONFIG_PATH: String = "res://godeco_router.config.tres"
const FALLBACK_CONFIG_PATH: String = "res://addons/godeco_router/default.config.tres"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var original_path: Variant = ProjectSettings.get_setting(CONFIG_PATH_SETTING, null)
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	var config_path: String = "user://godeco-router-config-probe-%d.tres" % OS.get_process_id()
	var config := GodecoRouterConfig.new()
	config.base_path = "res://addons/godeco_router/tests"
	config.auto_bootstrap = false
	config.layout_name = "custom-layout"
	if ResourceSaver.save(config, config_path) != OK:
		push_error("Could not save GodecoRouter configuration fixture.")
		quit(1)
		return
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, config_path)
	var router: Node = RouterScript.new()
	root.add_child(router)
	var loaded_config: GodecoRouterConfig = router.get("_config") as GodecoRouterConfig
	var passed: bool = loaded_config != null and loaded_config.layout_name == "custom-layout"
	router.free()
	var fallback: GodecoRouterConfig = load(FALLBACK_CONFIG_PATH) as GodecoRouterConfig
	var original_base_path: String = fallback.base_path
	var original_auto_bootstrap: bool = fallback.auto_bootstrap
	fallback.base_path = "res://addons/godeco_router/tests"
	fallback.auto_bootstrap = false
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, "res://missing-router-config.tres")
	router = RouterScript.new()
	root.add_child(router)
	passed = passed and router.get("_config") == fallback
	router.free()
	fallback.base_path = original_base_path
	fallback.auto_bootstrap = original_auto_bootstrap
	ProjectSettings.set_setting(CONFIG_PATH_SETTING, original_path)
	var cleanup_error: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(config_path))
	if cleanup_error != OK:
		push_error("Could not remove GodecoRouter configuration fixture: %d" % cleanup_error)
		quit(1)
		return
	if not passed:
		push_error("GodecoRouter did not load the configured resource.")
		quit(1)
		return
	print("GodecoRouter config path probe passed.")
	quit()
