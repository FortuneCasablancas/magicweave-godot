@tool
extends EditorPlugin
## Adds and removes the "Magicweave" autoload and registers the project settings.

const AUTOLOAD_NAME := "Magicweave"
const AUTOLOAD_PATH := "res://addons/magicweave/magicweave.gd"

## Project settings the autoload falls back to when connect_player() options leave a key out.
## The client key ships in the build by design; never put a server credential here.
const SETTINGS: Array[Dictionary] = [
	{"name": "magicweave/base_url", "default": ""},
	{"name": "magicweave/client_id", "default": ""},
	{"name": "magicweave/client_secret", "default": ""},
	{"name": "magicweave/realtime_url", "default": ""},
]


static func register_settings() -> void:
	for s in SETTINGS:
		var key: String = s["name"]
		if not ProjectSettings.has_setting(key):
			ProjectSettings.set_setting(key, s["default"])
		ProjectSettings.set_initial_value(key, s["default"])
		ProjectSettings.set_as_basic(key, true)
		ProjectSettings.add_property_info({"name": key, "type": TYPE_STRING})


func _enter_tree() -> void:
	register_settings()


func _enable_plugin() -> void:
	register_settings()
	add_autoload_singleton(AUTOLOAD_NAME, AUTOLOAD_PATH)


func _disable_plugin() -> void:
	# Settings stay: a game's client id must survive turning the plugin off and on.
	remove_autoload_singleton(AUTOLOAD_NAME)
