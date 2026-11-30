extends Node2D
## A multi-step encounter: find the wreck, read the captain's log, find the chest,
## open its lock and take the reward.

const QuestSite = preload("res://quest_site.gd")
const WRECK_SCENE := preload("res://wreck.tscn")
const CHEST_SCENE := preload("res://chest.tscn")

enum Stage { FIND_WRECK, FIND_CHEST, DONE }

## How close the shark must get to start the task.
const TRIGGER_DISTANCE := 110.0
const MAX_ATTEMPTS := 2
const REWARD_POINTS := 5

const CHALLENGES := {
	Stage.FIND_WRECK: {
		"title": "Kapitánov denník",
		"count": 3,
		"needed": 2,
		"intro": "Odpovedz správne aspoň dvakrát a zistíš, kde je truhla.",
		"success": "Denník je prečítaný. Na minimape nájdi truhlu.",
		"failure": "Zápisy sa nedajú prečítať. Máš ešte jeden pokus.",
	},
	Stage.FIND_CHEST: {
		"title": "Zámok truhly",
		"count": 3,
		"needed": 3,
		"intro": "Truhlu otvoríš troma správnymi odpoveďami.",
		"opening_question": {
			"word": "biť",
			"consonant": "b",
			"sentence": "V rozprávke začal zvon b_ť na poplach.",
			"answer": "i",
			"hint": "Zvon vydáva zvuk, keď doň niečo udiera.",
			"explanation": "Zvon bije na poplach. Biť znamená udierať, preto píšeme i.",
		},
		"success": "Truhla je otvorená.",
		"failure": "Zámok nepovolil. Máš ešte jeden pokus.",
	},
}

var stage := Stage.DONE
var wreck: QuestSite
var chest: QuestSite
var failed_attempts := 0


func place_sites(wreck_spot: Dictionary, chest_spot: Dictionary) -> void:
	if wreck != null:
		remove_child(wreck)
		wreck.queue_free()
		remove_child(chest)
		chest.queue_free()
	wreck = _spawn(WRECK_SCENE, wreck_spot)
	chest = _spawn(CHEST_SCENE, chest_spot)
	chest.hide()
	stage = Stage.FIND_WRECK
	failed_attempts = 0
	_update_highlight()


func _spawn(scene: PackedScene, spot: Dictionary) -> QuestSite:
	var site := scene.instantiate() as QuestSite
	site.position = spot["position"]
	add_child(site)
	site.set_flipped(spot["flip"])
	return site


func current_site() -> QuestSite:
	match stage:
		Stage.FIND_WRECK:
			return wreck
		Stage.FIND_CHEST:
			return chest
	return null


func current_challenge() -> Dictionary:
	return CHALLENGES[stage]


func finish(passed: bool) -> Dictionary:
	var challenge: Dictionary = CHALLENGES[stage]
	if not passed:
		failed_attempts += 1
		if failed_attempts < MAX_ATTEMPTS:
			return {"message": challenge["failure"], "retry": true}
		return {
			"message": "Vrak aj truhla sa presunuli. Na minimape nájdeš nový vrak.",
			"retry": false,
			"relocate": true,
		}
	failed_attempts = 0
	if stage == Stage.FIND_WRECK:
		chest.show()
		stage = Stage.FIND_CHEST
	else:
		chest.set_open(true)
		stage = Stage.DONE
	_update_highlight()
	return {"message": challenge["success"], "retry": false}


func objective_text() -> String:
	match stage:
		Stage.FIND_WRECK:
			return "Výprava: nájdi potopený vrak (hnedá značka na minimape)."
		Stage.FIND_CHEST:
			return "Výprava: nájdi truhlu (zlatá značka na minimape)."
	return "Výprava splnená! Poklad je tvoj."


func _update_highlight() -> void:
	wreck.highlighted = stage == Stage.FIND_WRECK
	chest.highlighted = stage == Stage.FIND_CHEST
