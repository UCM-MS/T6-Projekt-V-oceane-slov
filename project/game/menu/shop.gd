extends PanelContainer

signal balance_changed

const Paper = preload("res://menu/paper.gd")
const Hover = preload("res://menu/hover_button.gd")
const Collection = preload("res://shark_collection.gd")

var cards: Dictionary[String, Button] = {}
var preview := ""


func _ready() -> void:
	Paper.style_panel(self)
	Paper.style_button(%ShopBack, Paper.CREAM, 18)
	Paper.style_button(%Equip, Paper.CORAL, 18)
	%Equip.pressed.connect(_equip)
	for id: String in Collection.SKINS:
		var card := Hover.new()
		card.custom_minimum_size = Vector2(260, 118)
		card.icon = Collection.SKINS[id].frames[0]
		card.expand_icon = true
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		Paper.style_button(card, Paper.CREAM, 16, 10)
		card.pressed.connect(select_skin.bind(id))
		%Skins.add_child(card)
		cards[id] = card


func select_skin(id: String) -> void:
	preview = id
	for key: String in cards:
		var item: Dictionary = Collection.SKINS[key]
		var status := "%d perly" % item.price if item.price < 5 else "%d perál" % item.price
		var tint := Paper.CREAM
		if key == Collection.selected:
			status = "Používaš"
			tint = Color("99e4c6")
		elif key in Collection.owned:
			status = "Vlastníš"
		cards[key].text = item.title + "  ·  " + status
		Paper.tint_button(cards[key], Paper.GOLD if key == preview else tint)
	cards[id].grab_focus()
	var price: int = Collection.SKINS[id].price
	var owned := id in Collection.owned
	%Equip.disabled = id == Collection.selected or (not owned and price > Collection.pearls)
	if id == Collection.selected:
		%Equip.text = "Aktívny vzhľad"
		%Info.text = "Vyber si žraloka na ďalší ponor."
	elif owned:
		%Equip.text = "Použiť"
		%Info.text = Collection.SKINS[id].title
	else:
		%Equip.text = "Kúpiť a použiť"
		if %Equip.disabled:
			%Info.text = "Perly nájdeš v truhliciach v jaskyniach."
		else:
			%Info.text = "Cena: %d  ·  Po kúpe ti zostane: %d" % [price, Collection.pearls - price]


func _equip() -> void:
	if Collection.equip(preview) != OK:
		%Info.text = "Výber sa nepodarilo uložiť. Skús to znova."
		return
	balance_changed.emit()
	select_skin(preview)
