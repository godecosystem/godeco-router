class_name GodecoRouterConfig
extends Resource

## Root folder scanned for routes.
@export_dir var base_path: String = "res://routes":
	set(value):
		while value.ends_with("/") and not value.ends_with("://"):
			value = value.trim_suffix("/")
		base_path = value

## Folder containing named route parameter matcher scripts.
@export_dir var params_path: String = "res://params":
	set(value):
		while value.ends_with("/") and not value.ends_with("://"):
			value = value.trim_suffix("/")
		params_path = value

## Filename (without extension) used for layout scenes, e.g. "+layout".
@export var layout_name: String = "+layout"

## Filename (without extension) used for page scenes, e.g. "+page".
@export var page_name: String = "+page"

## Appended to page/layout scene names to resolve optional metadata Resources.
## For example, the default creates "+page-metadata.tres" and "+layout-metadata.tres".
@export var metadata_suffix: String = "-metadata"

## Automatically navigate to whatever scene is already open on startup (e.g. Play Current Scene).
@export var auto_bootstrap: bool = true

## Maximum session navigation entries retained. Set to 0 to disable history.
@export_range(0, 10000) var history_max_size: int = 50
