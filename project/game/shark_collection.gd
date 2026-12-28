extends RefCounted

const SAVE := "user://shark_collection.cfg"
const DEFAULT := "reef"
const SKINS := {
	"reef": {"title": "Útesový žralok", "price": 0, "dead": preload("res://sprites/WhTipReef_Dead.png"), "frames": [
		preload("res://sprites/WhTipReef_Swim_1.png"),
		preload("res://sprites/WhTipReef_Swim_2.png"),
		preload("res://sprites/WhTipReef_Swim_3.png"),
	]},
	"wobegong": {"title": "Wobegong", "price": 2, "dead": preload("res://sprites/Wobegong_Dead.png"), "frames": [
		preload("res://sprites/Wobegong_Swim_1.png"),
		preload("res://sprites/Wobegong_Swim_2.png"),
		preload("res://sprites/Wobegong_Swim_3.png"),
	]},
	"hammer": {"title": "Kladivohlav", "price": 4, "dead": preload("res://sprites/GrHammerHead_Dead.png"), "frames": [
		preload("res://sprites/GrHammerHead_Swim_1.png"),
		preload("res://sprites/GrHammerHead_Swim_2.png"),
		preload("res://sprites/GrHammerHead_Swim_3.png"),
	]},
	"spark": {"title": "SparkShark", "price": 6, "dead": preload("res://sprites/SparkShark_Dead.png"), "frames": [
		preload("res://sprites/SparkShark_Swim_1.png"),
		preload("res://sprites/SparkShark_Swim_2.png"),
		preload("res://sprites/SparkShark_Swim_3.png"),
	]},
}

static var pearls := 0
static var owned := [DEFAULT]
static var selected := DEFAULT


static func _static_init() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE) != OK:
		return
	var balance = config.get_value("player", "pearls", 0)
	if balance is int:
		pearls = maxi(0, balance)
	var unlocked = config.get_value("player", "owned", [])
	if unlocked is Array:
		for id in SKINS:
			if id != DEFAULT and id in unlocked:
				owned.append(id)
	var active = config.get_value("player", "selected", DEFAULT)
	if active in owned:
		selected = active


static func earn_pearl() -> Error:
	return _save(pearls + 1, selected)


static func equip(id: String) -> Error:
	if not SKINS.has(id):
		return ERR_INVALID_PARAMETER
	var price: int = 0 if id in owned else SKINS[id].price
	if price > pearls:
		return ERR_UNAVAILABLE
	return _save(pearls - price, id)


# Only update the live balance once the whole transaction is on disk.
static func _save(balance: int, id: String) -> Error:
	var unlocked := owned.duplicate()
	if id not in unlocked:
		unlocked.append(id)
	var config := ConfigFile.new()
	config.set_value("player", "pearls", balance)
	config.set_value("player", "owned", unlocked)
	config.set_value("player", "selected", id)
	var error := config.save(SAVE + ".tmp")
	if error == OK:
		error = DirAccess.rename_absolute(SAVE + ".tmp", SAVE)
	if error == OK:
		pearls = balance
		owned = unlocked
		selected = id
	return error
