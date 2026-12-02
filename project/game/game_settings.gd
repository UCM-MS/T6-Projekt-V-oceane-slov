extends RefCounted

const SETTINGS_PATH := "user://settings.cfg"
const MAP_SECTION := "map"
const TILE_BOUNDARIES_KEY := "show_tile_boundaries"
const DISPLAY_SECTION := "display"
const FULLSCREEN_KEY := "fullscreen"
const AUDIO_SECTION := "audio"

static var tile_boundaries_enabled: bool = get_value(MAP_SECTION, TILE_BOUNDARIES_KEY, false) == true
static var fullscreen_enabled: Variant = get_value(DISPLAY_SECTION, FULLSCREEN_KEY, null)


static func show_tile_boundaries() -> bool:
	return tile_boundaries_enabled


static func save_tile_boundaries(enabled: bool) -> Error:
	tile_boundaries_enabled = enabled
	return set_value(MAP_SECTION, TILE_BOUNDARIES_KEY, enabled)


static func save_fullscreen(enabled: bool) -> Error:
	fullscreen_enabled = enabled
	return set_value(DISPLAY_SECTION, FULLSCREEN_KEY, enabled)


static func audio_volume(bus: StringName) -> float:
	return clampf(float(get_value(AUDIO_SECTION, String(bus).to_lower(), 100.0)), 0.0, 100.0)


static func save_audio_volume(bus: StringName, volume: float) -> Error:
	return set_value(AUDIO_SECTION, String(bus).to_lower(), volume)


static func get_value(section: String, key: String, default: Variant) -> Variant:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK or not config.has_section_key(section, key):
		return default
	return config.get_value(section, key, default)


static func set_value(section: String, key: String, value: Variant) -> Error:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value(section, key, value)
	return config.save(SETTINGS_PATH)
