extends VBoxContainer

const GameSettings = preload("res://game_settings.gd")


func _ready() -> void:
	_bind_volume(%EffectsSlider, %EffectsValue, &"SFX")
	_bind_volume(%AmbientSlider, %AmbientValue, &"Ambient")


func _bind_volume(slider: HSlider, readout: Label, bus: StringName) -> void:
	var bus_index := AudioServer.get_bus_index(bus)
	var volume := GameSettings.audio_volume(bus)
	slider.set_value_no_signal(volume)
	_apply_volume(slider.value, bus_index, readout)
	slider.value_changed.connect(func(value: float) -> void:
		_apply_volume(value, bus_index, readout)
		$SaveHint.visible = GameSettings.save_audio_volume(bus, value) != OK
	)


func _apply_volume(volume: float, bus_index: int, readout: Label) -> void:
	if volume > 0.0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(volume / 100.0))
	AudioServer.set_bus_mute(bus_index, volume == 0.0)
	readout.text = "%d %%" % roundi(volume)
