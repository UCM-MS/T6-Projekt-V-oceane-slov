extends Control

signal closed

const Paper = preload("res://menu/paper.gd")
const Database = preload("res://word_database.gd")
const WordGroups = preload("res://word_groups.gd")

var pending: Array[Dictionary] = []
@onready var importer: FileDialog = %Importer
@onready var exporter: FileDialog = %Exporter
@onready var confirm: ConfirmationDialog = %Confirm


func _ready() -> void:
	Paper.style_panel($Panel)
	Paper.style_button(%Close, Paper.CREAM, 17)
	Paper.style_button(%Import, Paper.GOLD, 19)
	Paper.style_button(%Export, Paper.CORAL, 19)
	%Close.pressed.connect(close)
	%Import.pressed.connect(func() -> void: importer.popup_centered_clamped(Vector2i(760, 460)))
	%Export.pressed.connect(func() -> void:
		exporter.current_file = "questions.json"
		exporter.popup_centered_clamped(Vector2i(760, 460))
	)
	for dialog: FileDialog in [importer, exporter]:
		dialog.filters = PackedStringArray(["*.json ; JSON"])
		var documents := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
		dialog.current_dir = documents if DirAccess.dir_exists_absolute(documents) else OS.get_user_data_dir()
	importer.file_selected.connect(_preview)
	exporter.file_selected.connect(_export)
	confirm.confirmed.connect(_apply)
	confirm.canceled.connect(pending.clear)


func open() -> void:
	show()
	_refresh()
	%Notice.text = Database.load_warning
	%Close.grab_focus()


func _refresh() -> void:
	%Summary.text = _summary(Database.categories())


func _summary(categories: Array[Dictionary]) -> String:
	var count := 0
	var names := PackedStringArray()
	for category in categories:
		count += category.questions.size()
		names.append(category.name)
	return "Počet otázok: %d    ·    Kategórie: %d\n%s" % [count, names.size(), ", ".join(names).left(110)]


func _preview(path: String) -> void:
	pending.clear()
	var result := Database.read_import(path)
	if not result.ok:
		%Notice.text = result.error
		return
	pending.assign(result.categories)
	confirm.dialog_text = _summary(pending) + "\n\nImport nahradí celú aktuálnu databázu. Pokračovať?"
	confirm.popup_centered(Vector2i(480, 200))


func _apply() -> void:
	var result := Database.apply_import(pending)
	if not result.ok:
		%Notice.text = result.error
		return
	WordGroups.correct_needed.clear()
	WordGroups.select_all()
	_refresh()
	%Notice.text = "Databáza bola načítaná." if WordGroups.save_selection() == OK else "Import prebehol, výber sa nepodarilo uložiť."


func _export(path: String) -> void:
	if path.get_extension().to_lower() != "json":
		path += ".json"
	var result := Database.export_file(path)
	%Notice.text = "Databáza bola uložená." if result.ok else result.error


func close() -> void:
	if importer.visible or exporter.visible or confirm.visible:
		return
	hide()
	closed.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
