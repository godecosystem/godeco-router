@tool
extends EditorPlugin

const AUTOLOAD_NAME: String = "GodecoRouter"
const AUTOLOAD_PATH: String = "res://addons/godeco_router/scripts/router.gd"
const SLOT_TYPE_NAME: String = "GodecoRouterSlot"
const SLOT_BASE_TYPE: String = "Node"
const SLOT_SCRIPT: Script = preload("res://addons/godeco_router/scripts/slot.gd")
const SLOT_ICON: Texture2D = preload("res://addons/godeco_router/icons/router_slot.svg")
const CONFIG_PATH_SETTING: String = "godecosystem/router/config_path"
const DEFAULT_CONFIG_PATH: String = "res://godeco_router.config.tres"

func _enter_tree() -> void:
	if not ProjectSettings.has_setting(CONFIG_PATH_SETTING):
		ProjectSettings.set_setting(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	ProjectSettings.set_initial_value(CONFIG_PATH_SETTING, DEFAULT_CONFIG_PATH)
	ProjectSettings.add_property_info({
		"name": CONFIG_PATH_SETTING,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_FILE,
		"hint_string": "*.tres,*.res",
	})
	# Ensure the GodecoRouter singleton exists when the plugin is enabled.
	if not ProjectSettings.has_setting("autoload/%s" % AUTOLOAD_NAME):
		add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)

	# Register GodecoRouterSlot in the Create Node dialog.
	add_custom_type(SLOT_TYPE_NAME, SLOT_BASE_TYPE, SLOT_SCRIPT, SLOT_ICON)

func _exit_tree() -> void:
	remove_custom_type(SLOT_TYPE_NAME)
