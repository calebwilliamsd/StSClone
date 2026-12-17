extends AcceptDialog

# The Library: every card, relic and potion a new run can meet, and a glossary
# of keywords. It reads the content of the current version, and card text comes
# from the same helper the route map uses.

const Content = preload("res://scripts/game_content.gd")
const ActRun = preload("res://scripts/act_run.gd")
const Characters = preload("res://scripts/characters.gd")
const CardText = preload("res://scripts/card_text.gd")
const SliceText = preload("res://scripts/slice/slice_text.gd")

const CombatCard = preload("res://scripts/combat_card.gd")
const RelicIcon = preload("res://scripts/ui/relic_icon.gd")
const PotionArt = preload("res://scripts/ui/potion_art.gd")
const BattleUI = preload("res://scripts/combat_lab.gd")
const GOLD := Color("#edcf9b")
const ALL := "all"
const SHARED := "shared"
const OTHER := "other"
const CARD_OWNERS := [ALL, Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER,
	Characters.STARREADER, Characters.NEUTRAL, OTHER]
const RARITIES := [ALL, "starter", "common", "uncommon", "rare", "special"]
const RELIC_OWNERS := [ALL, SHARED, Characters.BELLKEEPER, Characters.GLASSWRIGHT, Characters.MOTHBINDER,
	Characters.STARREADER]
const TYPE_ORDER := ["attack", "skill", "power", "status", "curse"]
const RARITY_ORDER := ["starter", "common", "uncommon", "rare", "special"]
# Words the slice glossary already explains are taken from it, in this order.
const SLICE_WORDS := ["Energy", "Block", "Strength", "Dexterity", "Vulnerable", "Weak", "Exhaust", "Retain", "Copper Splinter"]
const KEYWORDS := [
	["Intent", "What an enemy plans to do on its next turn."],
	["Break", "Removing all of an enemy's Block. Some enemies lose a charged attack when their Block breaks."],
	["Upgrade", "A card can be upgraded once for better numbers or a lower cost. Upgraded cards show a +."],
	["X", "An X card spends all the Energy you have left and works once for each Energy spent."],
	["Ethereal", "Exhausts if it is still in your hand at the end of your turn."],
	["Unplayable", "Cannot be played. It only takes up room in your hand."],
	["Poison", "Deals its amount as damage at the start of the holder's turn, then drops by 1."],
	["Scorch", "Like Poison: deals its amount at the start of the holder's turn, then drops by 1."],
	["Refract", "Your next Attack hits every enemy."],
	["Twin", "Your next card plays twice."],
	["Mirror", "The next hit on you bounces back at the attacker."],
	["Turncoat", "The enemy's attack hits its ally instead of you."],
	["Fate", "At the next dawn the marked enemy loses again the HP it lost since it was marked, up to a limit."],
	["Autoplay", "The top card of your draw pile plays itself for free."],
	["Recast", "Your newest exhausted cards return to hand, free this turn. Made cards stay gone."],
	["Pealing", "A bonus if this is at least the Nth card you played this turn."],
	["Wind", "Every Retain card in your hand counts N more turns held."],
	["Set", "Up to that much of your Block lasts into your next turn."],
	["Kept Block", "A bonus if Set kept Block for you this turn."],
	["Cracked", "A bonus if an enemy is Vulnerable."],
	["Heat", "The Glasswright's resource. It stays between turns, up to 6 unless a card raises the cap."],
	["Temper", "Spends the listed Heat for a bonus, only if you hold all of it."],
	["Quench", "Spends Heat for 2 Block each."],
	["Brimming", "A bonus if you hold at least that much Heat. The Heat is not spent."],
	["Cold", "A bonus if you hold no Heat."],
	["Annealed", "A bonus if you have at least that much Block."],
	["Alight", "A bonus if an enemy has Scorch."],
	["Glass Shard", "A free attack that deals 4 damage and exhausts."],
	["Follow", "A bonus if the card played just before this one, this turn, was of the listed type."],
	["Pattern", "A bonus for playing card types in the listed order. Your last cards from the previous turn count."],
	["Pupate", "Sets the top card of your discard pile aside. It returns later, upgraded and free that turn."],
	["Spread", "Copies the target's Poison onto every other enemy."],
	["Festering", "A bonus if an enemy has at least that much Poison."],
	["Dimmed", "A bonus if an enemy is Weak."],
	["Dust Mote", "A free skill that gives 2 Block, applies 1 Poison and exhausts."],
	["Omen", "An effect you set now that happens at the start of your next turn."],
	["Far Omen", "An Omen that takes two turns to arrive."],
	["Unseal", "Makes the front waiting Omen happen now."],
	["Rechart", "Moves the newest Omen to the front of the queue."],
	["Wax", "Raises the damage and Block of every waiting Omen."],
	["Burn", "Removes Omens from the front without resolving them. A Far Omen counts as two."],
	["Fulfilled", "A bonus if an Omen came true this turn."],
	["Aligned", "A bonus while at least that many Omens are waiting."],
	["Bargain", "A strong relic with a cost written on it."],
]

var version: int = ActRun.VERSION
var cards: Dictionary
var relics: Dictionary
var potions: Dictionary
var tabs: TabContainer
var card_owner: OptionButton
var card_rarity: OptionButton
var card_search: LineEdit
var card_list: ItemList
var card_stand: HBoxContainer
var relic_stand: Control
var relic_shown := ""
var potion_stand: Control
var potion_shown := ""
var card_detail: RichTextLabel
var card_count: Label
var relic_owner: OptionButton
var relic_search: LineEdit
var relic_list: ItemList
var relic_detail: RichTextLabel
var potion_list: ItemList
var potion_detail: RichTextLabel
var keyword_text: RichTextLabel
var shown_cards: Array = []
var shown_relics: Array = []
var shown_potions: Array = []

func _init() -> void:
	title = "Library"
	ok_button_text = "Close"
	process_mode = Node.PROCESS_MODE_ALWAYS
	min_size = Vector2i(880, 640)

# The content is read and the tabs are built on first use, so menus open fast.
func build() -> void:
	if tabs != null:
		return
	cards = Content.cards(version)
	relics = Content.relics()
	Content.note_kept_cards(relics, true)
	potions = Content.potions()
	tabs = TabContainer.new()
	tabs.custom_minimum_size = Vector2(840, 560)
	add_child(tabs)
	_build_cards()
	_build_relics()
	_build_potions()
	_build_keywords()
	refresh_cards()
	refresh_relics()

func open(tab := 0) -> void:
	build()
	tabs.current_tab = tab
	popup_centered()
	(card_search if tab == 0 else tabs.get_tab_bar()).grab_focus.call_deferred()

# ---- Content, as a new run of the current version sees it ----

func _live(entry: Dictionary) -> bool:
	return entry.get("introduced_in", 0) <= version and version < entry.get("retired_in", 1 << 30)

func card_ids() -> Array:
	var ids := cards.keys().filter(func(id): return _live(cards[id]))
	ids.sort_custom(_card_before)
	return ids

func _card_before(a: String, b: String) -> bool:
	var keys := [CARD_OWNERS.find(card_owner_of(a)), RARITY_ORDER.find(card_rarity_of(a)), cards[a].name]
	var others := [CARD_OWNERS.find(card_owner_of(b)), RARITY_ORDER.find(card_rarity_of(b)), cards[b].name]
	return keys < others

# Status and curse cards belong to no character.
func card_owner_of(id: String) -> String:
	var card: Dictionary = cards[id]
	if card.type in ["status", "curse"]:
		return OTHER
	return card.get("character", Characters.BELLKEEPER)

# Cards made during a fight and each character's basic cards never appear as
# rewards, as in ActRun's reward pool.
func card_rarity_of(id: String) -> String:
	var card: Dictionary = cards[id]
	if card.type in ["status", "curse"] or card.get("combat_only", false) or id == "copperSplinter":
		return "special"
	var owner := card_owner_of(id)
	if Characters.valid(owner) and id in Characters.profile(owner).starter_basics:
		return "starter"
	if card.has("rarity"):
		return card.rarity
	return "starter" if Characters.valid(owner) and id in Content.starting_deck(owner, true, true, Characters.LATEST_VERSION) else "common"

func filter_cards(owner: String, rarity: String, query: String) -> Array:
	var needle := query.strip_edges().to_lower()
	return card_ids().filter(func(id):
		return (owner == ALL or card_owner_of(id) == owner) \
			and (rarity == ALL or card_rarity_of(id) == rarity) \
			and (needle.is_empty() or _card_search_text(id).contains(needle)))

func _card_search_text(id: String) -> String:
	return (cards[id].name + "\n" + card_details(id)).to_lower()

func card_details(id: String) -> String:
	var card: Dictionary = cards[id]
	var text := "%s\n%s · %s" % [CardText.describe(cards, id), _owner_label(card_owner_of(id)), card_rarity_of(id).capitalize()]
	if card.get("unplayable", false):
		text += "\nUnplayable"
	if card.has("upgrade"):
		text += "\n\nUpgraded · %s+\n%s" % [card.name, CardText.describe(cards, id, true)]
	return text

func relic_ids() -> Array:
	var ids := relics.keys().filter(func(id): return _live(relics[id]))
	ids.sort_custom(func(a, b): return [RELIC_OWNERS.find(relic_owner_of(a)), relics[a].name] \
		< [RELIC_OWNERS.find(relic_owner_of(b)), relics[b].name])
	return ids

func relic_owner_of(id: String) -> String:
	return relics[id].get("character", SHARED)

func filter_relics(owner: String, query: String) -> Array:
	var needle := query.strip_edges().to_lower()
	return relic_ids().filter(func(id):
		return (owner == ALL or relic_owner_of(id) == owner) and (needle.is_empty()
			or (relics[id].name + "\n" + relics[id].description).to_lower().contains(needle)))

func relic_details(id: String) -> String:
	var relic: Dictionary = relics[id]
	var tags: Array[String] = [_owner_label(relic_owner_of(id))]
	if relic.get("starter_only", false):
		tags.append("Starting relic")
	if relic.get("bargain", false):
		tags.append("Bargain")
	return "%s\n%s" % [" · ".join(tags), relic.description]

func potion_ids() -> Array:
	var ids := potions.keys().filter(func(id): return _live(potions[id]))
	ids.sort_custom(func(a, b): return potions[a].name < potions[b].name)
	return ids

func potion_details(id: String) -> String:
	return "%d gold at a merchant\n%s" % [potions[id].price, potions[id].description]

# One line per keyword, slice wording first.
static func keyword_entries() -> Array:
	var entries := []
	for word in SLICE_WORDS:
		entries.append([word, SliceText.KEYWORDS[word]])
	entries.append_array(KEYWORDS)
	return entries

static func _owner_label(owner: String) -> String:
	match owner:
		SHARED:
			return "Any character"
		OTHER:
			return "Status or curse"
		Characters.NEUTRAL:
			return "Neutral"
		ALL:
			return "All"
	return Characters.profile(owner).label

# ---- Interface ----

func _page(name: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = name
	page.add_theme_constant_override("separation", 8)
	tabs.add_child(page)
	return page

func _picker(row: HBoxContainer, label: String, values: Array, names: Callable) -> OptionButton:
	var caption := Label.new()
	caption.text = label
	row.add_child(caption)
	var picker := OptionButton.new()
	for value in values:
		picker.add_item(names.call(value))
	row.add_child(picker)
	return picker

func _split(page: VBoxContainer) -> Array:
	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(split)
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(320, 0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(list)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	split.add_child(side)
	# Pictures of the chosen entry stand here, above its words.
	var stand := HBoxContainer.new()
	stand.alignment = BoxContainer.ALIGNMENT_CENTER
	stand.add_theme_constant_override("separation", 20)
	side.add_child(stand)
	var detail := RichTextLabel.new()
	detail.custom_minimum_size = Vector2(440, 0)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("normal_font_size", 16)
	side.add_child(detail)
	return [list, detail, stand]

func _build_cards() -> void:
	var page := _page("Cards")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	page.add_child(row)
	card_owner = _picker(row, "Character", CARD_OWNERS, _owner_label)
	card_rarity = _picker(row, "Rarity", RARITIES, func(value): return str(value).capitalize())
	card_search = LineEdit.new()
	card_search.placeholder_text = "Search cards"
	card_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_search.clear_button_enabled = true
	row.add_child(card_search)
	card_owner.item_selected.connect(func(_index): refresh_cards())
	card_rarity.item_selected.connect(func(_index): refresh_cards())
	card_search.text_changed.connect(func(_text): refresh_cards())
	var parts := _split(page)
	card_list = parts[0]
	card_detail = parts[1]
	card_stand = parts[2]
	card_stand.custom_minimum_size.y = 284
	card_list.item_selected.connect(func(index): _show_card(shown_cards[index]))
	card_count = Label.new()
	card_count.add_theme_color_override("font_color", Color("#b9ad96"))
	page.add_child(card_count)

func refresh_cards() -> void:
	shown_cards = filter_cards(CARD_OWNERS[card_owner.selected], RARITIES[card_rarity.selected], card_search.text)
	card_list.clear()
	for id in shown_cards:
		var card: Dictionary = cards[id]
		card_list.add_item("%s  ·  %s Energy  ·  %s" % [card.name, CombatCard.cost_text(card), card_rarity_of(id).capitalize()])
	card_count.text = "%d card%s" % [shown_cards.size(), "" if shown_cards.size() == 1 else "s"]
	if shown_cards.is_empty():
		_stand_cards("")
		card_detail.text = "No card matches."
	else:
		card_list.select(0)
		_show_card(shown_cards[0])

# Shows the card itself, and its upgraded form beside it.
func _stand_cards(id: String) -> void:
	for child in card_stand.get_children():
		card_stand.remove_child(child)
		child.queue_free()
	if id.is_empty():
		return
	for upgraded in ([false, true] if cards[id].has("upgrade") else [false]):
		var face: Dictionary = cards[id].duplicate(true)
		face["card"] = id
		if upgraded:
			face.merge(cards[id].upgrade, true)
			face["name"] = cards[id].name + "+"
		var card := CombatCard.new()
		card.configure(face, BattleUI.effect_text(face.effects, cards, true), true, false, true)
		card.card_scale = 0.86
		card.focus_mode = Control.FOCUS_NONE
		card_stand.add_child(card)

func _stand_picture(stand: HBoxContainer, paint: Callable) -> Control:
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(170, 170)
	mark.draw.connect(paint.bind(mark))
	stand.add_child(mark)
	return mark

func _show_relic(index: int) -> void:
	var id: String = shown_relics[index]
	relic_shown = id
	relic_stand.queue_redraw()
	_show_entry(relic_detail, relics[id].name, relic_details(id))

func _show_potion(index: int) -> void:
	var id: String = shown_potions[index]
	potion_shown = id
	potion_stand.queue_redraw()
	_show_entry(potion_detail, potions[id].name, potion_details(id))

func _show_card(id: String) -> void:
	_stand_cards(id)
	card_detail.clear()
	card_detail.push_font_size(22)
	card_detail.push_color(GOLD)
	card_detail.add_text(cards[id].name)
	card_detail.pop()
	card_detail.pop()
	card_detail.add_text("\n" + card_details(id))

func _build_relics() -> void:
	var page := _page("Relics")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	page.add_child(row)
	relic_owner = _picker(row, "Character", RELIC_OWNERS, _owner_label)
	relic_search = LineEdit.new()
	relic_search.placeholder_text = "Search relics"
	relic_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relic_search.clear_button_enabled = true
	row.add_child(relic_search)
	relic_owner.item_selected.connect(func(_index): refresh_relics())
	relic_search.text_changed.connect(func(_text): refresh_relics())
	var parts := _split(page)
	relic_list = parts[0]
	relic_detail = parts[1]
	relic_stand = _stand_picture(parts[2], func(mark):
		if not relic_shown.is_empty():
			RelicIcon.paint(mark, mark.size * 0.5, relic_shown, 150.0))
	relic_list.fixed_icon_size = Vector2i(34, 34)
	relic_list.item_selected.connect(_show_relic)

func refresh_relics() -> void:
	shown_relics = filter_relics(RELIC_OWNERS[relic_owner.selected], relic_search.text)
	relic_list.clear()
	for id in shown_relics:
		relic_list.add_item(relics[id].name, RelicIcon.picture(id))
	if shown_relics.is_empty():
		relic_shown = ""
		relic_stand.queue_redraw()
		relic_detail.text = "No relic matches."
	else:
		relic_list.select(0)
		_show_relic(0)

func _build_potions() -> void:
	var page := _page("Potions")
	var parts := _split(page)
	potion_list = parts[0]
	potion_detail = parts[1]
	shown_potions = potion_ids()
	for id in shown_potions:
		potion_list.add_item(potions[id].name)
	potion_stand = _stand_picture(parts[2], func(mark):
		if not potion_shown.is_empty():
			PotionArt.paint(mark, mark.size * 0.5, potion_shown, false, false, 150.0))
	potion_list.item_selected.connect(_show_potion)
	if not shown_potions.is_empty():
		potion_list.select(0)
		_show_potion(0)

func _show_entry(detail: RichTextLabel, heading: String, text: String) -> void:
	detail.clear()
	detail.push_font_size(22)
	detail.push_color(GOLD)
	detail.add_text(heading)
	detail.pop()
	detail.pop()
	detail.add_text("\n" + text)

func _build_keywords() -> void:
	var page := _page("Keywords")
	keyword_text = RichTextLabel.new()
	keyword_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	keyword_text.add_theme_font_size_override("normal_font_size", 16)
	page.add_child(keyword_text)
	for entry in keyword_entries():
		keyword_text.push_bold()
		keyword_text.push_color(GOLD)
		keyword_text.add_text(entry[0])
		keyword_text.pop()
		keyword_text.pop()
		keyword_text.add_text(": %s\n" % entry[1])
