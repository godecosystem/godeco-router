class_name GodecoMatcherRegistry
extends RefCounted

var params_path: String
var _matchers: Dictionary[String, Object] = {}

func _init(path: String) -> void:
	params_path = path.trim_suffix("/")

## Returns whether the matcher named [param name] accepts [param value]. Matcher scripts are
## loaded lazily from [member params_path] and reused for subsequent checks.
func matches(name: String, value: String) -> bool:
	var matcher: Object = _get_matcher(name)
	return matcher.match(value)

func _get_matcher(name: String) -> Object:
	if _matchers.has(name):
		return _matchers[name]
	var path: String = params_path.path_join(name + ".gd")
	assert(ResourceLoader.exists(path), 'GodecoRouter: matcher "%s" was not found at "%s".' % [name, path])
	var script: Script = load(path)
	assert(script != null and script.can_instantiate(), 'GodecoRouter: matcher "%s" could not be instantiated.' % name)
	var matcher: Object = script.new()
	assert(matcher.has_method("match"), 'GodecoRouter: matcher "%s" must implement match(value: String) -> bool.' % name)
	_matchers[name] = matcher
	return matcher