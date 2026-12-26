@tool
extends RefCounted

const CONFIG_PATH_SETTING: String = "godecosystem/router/config_path"
const DEFAULT_CONFIG_PATH: String = "res://godeco-router.config.tres"
const FALLBACK_CONFIG_PATH: String = "res://addons/godeco-router/default.config.tres"


static func register_setting() -> void:
	if not ProjectSettings.has_setting(CONFIG_PATH_SETTING):
		ProjectSettings.set_setting(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	ProjectSettings.set_initial_value(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	ProjectSettings.add_property_info({
		"name": CONFIG_PATH_SETTING,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.tres,*.res",
	})
