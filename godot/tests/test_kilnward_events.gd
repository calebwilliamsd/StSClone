extends SceneTree

const Run = preload("res://scripts/act_run.gd")
const Campaign = preload("res://scripts/campaign.gd")
const Events = preload("res://scripts/campaign_events.gd")
const Content = preload("res://scripts/game_content.gd")
const Rules = preload("res://scripts/combat_rules.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	_verify_auction()
	_verify_trough()
	_verify_press()
	_verify_region_scope()
	print("Kilnward event checks: %d total, %d failed" % [checks, failures])
	quit(0 if failures == 0 else 1)

func _check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("FAIL: " + label)

func _event(id: String, resources: Dictionary = {}) -> RefCounted:
	# Stage a legal room entry with controlled inventory and HP to probe each branch.
	for seed in range(32):
		var run := Run.new(seed)
		run.state.act = 1
		run._open_act()
		run.state.merge(resources.duplicate(true), true)
		for floor in run.state.map:
			for node in floor:
				if node.kind != "event":
					continue
				var room: Dictionary = run._rooms[node.id]
				if run._event_offers(room).get("event_id", Events.ASH_COLLECTOR) != id:
					continue
				var parents: Array = run.state.map[room.floor - 1].filter(func(parent): return node.id in parent.next)
				run.state.current = parents[0].id
				if run.enter(node.id).ok:
					return run
	push_error("No fixture for Kilnward event " + id)
	return null

func _choice(run: RefCounted, id: String) -> Dictionary:
	return run.state.offers.choices.filter(func(choice): return choice.id == id)[0]

func _unchanged_after_rejection(run: RefCounted, action: String, index := -1) -> bool:
	var before: Dictionary = run.state.duplicate(true)
	var journal: Array = run.journal.duplicate(true)
	return not run.choose_event(action, index).ok and run.state == before and run.journal == journal

func _verify_auction() -> void:
	var sale := _event("copper_auction", {"gold": 53, "hp": 53,
		"deck": ["bellHammer", {"card": "bellHammer", "upgraded": true}]})
	var rng: int = sale.state.rng
	_check("the Auction enables only the upgraded copy and rejects an unaffordable purchase",
		_choice(sale, "sell").indices == [1] and not _choice(sale, "buy").available
		and _unchanged_after_rejection(sale, "sell", 0) and _unchanged_after_rejection(sale, "buy"))
	_check("the sale grants 30 gold and 10 HP and removes only the selected upgraded copy",
		sale.choose_event("sell", 1).ok and sale.state.deck == ["bellHammer"] and sale.state.gold == 83 and sale.state.hp == 63
		and sale.state.rng == rng and sale.state.removals == 0 and sale.journal[-1].args == ["sell", 1])
	var purchase := _event("copper_auction", {"gold": 54})
	var relic: String = _choice(purchase, "buy").reward.relic
	var owned: Array = purchase.state.relics.duplicate()
	_check("an exact payment buys the disclosed unowned relic once",
		relic not in owned and _unchanged_after_rejection(purchase, "buy", 0) and purchase.choose_event("buy").ok
		and purchase.state.gold == 0 and purchase.state.relics == owned + [relic]
		and _unchanged_after_rejection(purchase, "buy"))
	var empty := _event("copper_auction", {"relics": Content.relics().keys(),
		"deck": [{"card": "bellHammer", "upgraded": true}]})
	_check("exhausted relic stock and selling the final card are unavailable",
		not _choice(empty, "buy").available and _choice(empty, "buy").reward.relic == null
		and not _choice(empty, "sell").available and empty.choose_event("leave").ok)

func _verify_trough() -> void:
	var belt := ["wardglass", null, "emberTonic"]
	var cool := _event("cooling_trough", {"hp": 57, "potions": belt})
	_check("the Trough shows capped recovery and only occupied exact potion slots",
		_choice(cool, "cool").reward.heal == 7 and _choice(cool, "cool").indices == [0, 2]
		and _unchanged_after_rejection(cool, "cool", 1) and _unchanged_after_rejection(cool, "cool"))
	_check("the healing bath consumes only the chosen potion and caps at maximum HP",
		cool.choose_event("cool", 2).ok and cool.state.hp == 64 and cool.state.maxHp == 64
		and cool.state.potions == ["wardglass", null, null] and cool.journal[-1].args == ["cool", 2])
	var discard := _event("cooling_trough", {"hp": 30, "potions": [null, "emberTonic", null]})
	_check("discarding the last potion disables the bath without changing its heal quote",
		_choice(discard, "cool").reward.heal == 16 and discard.discard_potion(1).ok
		and not _choice(discard, "cool").available and _choice(discard, "cool").reward.heal == 16
		and _unchanged_after_rejection(discard, "cool", 1))
	var full := _event("cooling_trough", {"potions": belt})
	_check("full health blocks the bath, and the brace trades current HP for maximum HP",
		_unchanged_after_rejection(full, "cool", 2) and full.choose_event("bank").ok
		and full.state.hp == 56 and full.state.maxHp == 69 and full.state.potions == belt)
	var low := _event("cooling_trough", {"hp": 8})
	_check("the hot brace cannot consume the last HP", not _choice(low, "bank").available
		and _unchanged_after_rejection(low, "bank"))
	var paid := _event("cooling_trough", {"hp": 40, "gold": 22})
	_check("the paid soak is an alternative when the potion belt is empty",
		not _choice(paid, "cool").available and _choice(paid, "soak").available
		and paid.choose_event("soak").ok and paid.state.hp == 52 and paid.state.gold == 0
		and paid.state.potions == [null, null, null])

func _verify_press() -> void:
	var hammer := {"card": "bellHammer", "upgraded": true}
	var press := _event("imprint_press", {"hp": 8, "deck": ["bellHammer", Events.SILT_KNOT, hammer]})
	_check("the Imprint Press excludes curses from the exact-slot copier",
		_choice(press, "copy").indices == [0, 2] and _unchanged_after_rejection(press, "copy", 1))
	_check("copying preserves the original and its upgrade in a separate deck entry",
		press.choose_event("copy", 2).ok and press.state.hp == 1
		and press.state.deck == ["bellHammer", Events.SILT_KNOT, hammer, hammer] and press.journal[-1].args == ["copy", 2])
	press.state.deck[3].upgraded = false
	_check("the copied card has independent upgrade state", press.state.deck[2].upgraded)
	var stamp := _event("imprint_press", {"hp": 7, "gold": 34})
	var printed: String = _choice(stamp, "stamp").reward.card
	var redraw := _event("imprint_press", {"hp": 28, "gold": 34})
	var rng: int = stamp.state.rng
	_check("seeded imprint stock is independent of current HP, and exact HP cannot buy a copy",
		printed == _choice(redraw, "stamp").reward.card and _choice(stamp, "stamp").detail.contains("+")
		and _unchanged_after_rejection(stamp, "copy", 0))
	_check("the paid impression enters the deck already upgraded without spending the reward RNG",
		stamp.choose_event("stamp").ok and stamp.state.gold == 0 and stamp.state.rng == rng
		and stamp.state.deck[-1] == {"card": printed, "upgraded": true})
	var rules := Rules.new()
	var combat := rules.start({"seed": 4, "encounter": "kiln_choir", "deck": [stamp.state.deck[-1]]})
	var card: Dictionary = rules.view(combat).hand[0]
	_check("the campaign impression supplies the upgraded card's combat effects",
		card.name == Content.cards()[printed].name + "+" and card.effects == Content.cards()[printed].upgrade.effects)

func _verify_region_scope() -> void:
	var collector := _event(Events.ASH_COLLECTOR)
	_check("a v43 Ash Collector retains the legacy three-choice offer and journal format",
		not collector.state.offers.has("choices") and collector.state.offers.gold.gold_gain == 40
		and collector.choose_event("leave").ok and collector.journal[-1].args == ["leave"])
	var exact := true
	for act in [0, 2]:
		var previous := Run.new(63, [], 3, 0, Campaign.LOCKWARDEN_VERSION)
		var current := Run.new(63, [], 3, 0, Campaign.KILNWARD_EVENTS_VERSION)
		for run in [previous, current]:
			run.state.act = act
			run._open_act()
		for floor in current.state.map:
			for room in floor:
				if room.kind == "event":
					exact = exact and previous._event_offers(previous._rooms[room.id]) == current._event_offers(current._rooms[room.id])
	_check("version 43 preserves the Tideworks and Mute Belfry event offers", exact)
