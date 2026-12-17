extends SceneTree

# How to play, the Library and the first-run hint.
const TitleScene = preload("res://scenes/title_screen.tscn")
const ActScene = preload("res://scenes/act_screen.tscn")
const HowToPlay = preload("res://scripts/how_to_play.gd")
const LibraryScreen = preload("res://scripts/library_screen.gd")
const PauseMenu = preload("res://scripts/pause_menu.gd")
const Content = preload("res://scripts/game_content.gd")
const ActRun = preload("res://scripts/act_run.gd")
const Characters = preload("res://scripts/characters.gd")
const Settings = preload("res://scripts/game_settings.gd")
const SliceText = preload("res://scripts/slice/slice_text.gd")
const Save = preload("res://scripts/run_save.gd")

var checks := 0
var failed := false

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await _check_tutorial()
	await _check_library()
	await _check_menus()
	await _check_first_run_hint()
	print("Learn checks passed: %d" % checks)
	quit(1 if failed else 0)

func _check_tutorial() -> void:
	var guide = HowToPlay.new()
	root.add_child(guide)
	guide.open()
	await process_frame
	_check(guide.visible and guide.page == 0, "How to play opens on its first page.")
	_check(guide.page_count() >= 6, "How to play has the planned pages.")
	_check(guide.back_button.disabled and not guide.next_button.disabled, "The first page can only go forward.")
	var titles := []
	for index in range(guide.page_count()):
		titles.append(guide.heading.text)
		_check(not guide.body.text.strip_edges().is_empty(), "Page %d has text." % (index + 1))
		_check(guide.page_label.text == "%d / %d" % [index + 1, guide.page_count()], "Page %d shows its number." % (index + 1))
		guide.next_button.pressed.emit()
	_check(guide.page == guide.page_count() - 1 and guide.next_button.disabled, "Next stops on the last page.")
	_check(titles.size() == guide.page_count() and titles.has("Fighting") and titles.has("Bending the rules"),
		"Every page has its own heading.")
	var all_text := ""
	for page in HowToPlay.PAGES:
		all_text += page.text
	for word in ["Energy", "Block", "intent", "Space", "Rare", "upgraded", "Relics", "Potions", "rest site",
			"merchant", "Events", "Retain", "Exhaust", "Poison", "Strength", "Weak", "Vulnerable", "Curses", "X card", "Peal", "Crucible", "Chrysalis", "Orrery"]:
		_check(all_text.contains(word), "How to play mentions %s." % word)
	guide.back_button.pressed.emit()
	_check(guide.page == guide.page_count() - 2 and not guide.next_button.disabled, "Back turns a page back.")
	guide.open()
	_check(guide.page == 0, "Opening again starts on the first page.")
	guide.queue_free()
	await process_frame

func _check_library() -> void:
	var library = LibraryScreen.new()
	root.add_child(library)
	library.open()
	await process_frame
	_check(library.visible and library.tabs.get_tab_count() == 4, "The Library opens with four tabs.")
	_check(library.version == ActRun.VERSION, "The Library shows the current content version.")
	var cards := Content.cards(ActRun.VERSION)
	var expected := {}
	var total := 0
	for id in cards:
		if cards[id].get("introduced_in", 0) > ActRun.VERSION or ActRun.VERSION >= cards[id].get("retired_in", 1 << 30):
			continue
		total += 1
		if cards[id].type in ["status", "curse"]:
			continue
		var owner: String = cards[id].get("character", Characters.BELLKEEPER)
		expected[owner] = expected.get(owner, []) + [id]
	_check(library.shown_cards.size() == total and library.card_list.item_count == total,
		"The Cards tab lists every card at first.")
	for owner in Characters.IDS + [Characters.NEUTRAL]:
		library.card_owner.select(LibraryScreen.CARD_OWNERS.find(owner))
		library.card_owner.item_selected.emit(library.card_owner.selected)
		var shown: Array = library.shown_cards.duplicate()
		var wanted: Array = expected[owner].duplicate()
		shown.sort()
		wanted.sort()
		_check(shown == wanted and shown.size() >= 30, "The %s filter lists every %s card." % [owner, owner])
	for id in Characters.profile(Characters.GLASSWRIGHT).starter_basics:
		_check(library.card_rarity_of(id) == "starter", "%s is a starter card." % id)
	library.card_owner.select(0)
	library.card_rarity.select(LibraryScreen.RARITIES.find("rare"))
	library.card_rarity.item_selected.emit(library.card_rarity.selected)
	_check(not library.shown_cards.is_empty() and library.shown_cards.all(func(id): return cards[id].get("rarity") == "rare"),
		"The rarity filter shows only rare cards.")
	library.card_rarity.select(0)
	library.card_search.text = "bourdon strike"
	library.card_search.text_changed.emit(library.card_search.text)
	_check(library.shown_cards == ["bourdonStrike"], "Searching finds a card by name.")
	var details: String = library.card_details("bourdonStrike")
	_check(details.contains("2 Energy") and details.contains("Attack") and details.contains("Rare")
		and details.contains("Upgraded · Bourdon Strike+"), "A card shows cost, type, rarity and upgraded text.")
	_check(library.card_detail.get_parsed_text().contains("Bourdon Strike"), "Selecting a card shows it.")
	library.card_search.text = "no card is called this"
	library.card_search.text_changed.emit(library.card_search.text)
	_check(library.shown_cards.is_empty() and library.card_count.text == "0 cards", "A search with no match shows none.")
	library.card_search.text = "draw"
	library.card_search.text_changed.emit(library.card_search.text)
	_check(library.shown_cards.size() > 5, "Searching also reads card text.")
	library.card_search.text = ""
	library.card_search.text_changed.emit("")

	var relics := Content.relics()
	var live_relics := relics.keys().filter(func(id): return (relics[id].get("introduced_in", 0) <= ActRun.VERSION
		and ActRun.VERSION < relics[id].get("retired_in", 1 << 30)))
	_check(library.shown_relics.size() == live_relics.size() and library.relic_list.item_count == live_relics.size()
		and live_relics.size() > 50, "The Relics tab lists every relic a new run can find.")
	var retired := relics.keys().filter(func(id): return relics[id].get("retired_in", 1 << 30) <= ActRun.VERSION)
	_check(not retired.is_empty() and retired.all(func(id): return not library.shown_relics.has(id)),
		"Retired relics are left out.")
	library.relic_owner.select(LibraryScreen.RELIC_OWNERS.find(Characters.STARREADER))
	library.relic_owner.item_selected.emit(library.relic_owner.selected)
	_check(not library.shown_relics.is_empty() and library.shown_relics.all(func(id): return relics[id].get("character") == Characters.STARREADER),
		"The relic filter shows one character's relics.")
	library.relic_owner.select(0)
	library.relic_search.text = relics[live_relics[0]].name.to_upper()
	library.relic_search.text_changed.emit(library.relic_search.text)
	_check(library.shown_relics.has(live_relics[0]), "Searching finds a relic by name.")
	var potions := Content.potions()
	var live_potions := potions.keys().filter(func(id): return (potions[id].get("introduced_in", 0) <= ActRun.VERSION
		and ActRun.VERSION < potions[id].get("retired_in", 1 << 30)))
	_check(library.shown_potions.size() == live_potions.size() and library.potion_list.item_count == live_potions.size()
		and live_potions.size() > 10, "The Potions tab lists every potion.")
	_check(library.potion_details(live_potions[0]).contains(potions[live_potions[0]].description),
		"A potion shows its effect.")
	var entries := LibraryScreen.keyword_entries()
	var words := entries.map(func(entry): return entry[0])
	_check(entries.size() > 30 and library.keyword_text.get_parsed_text().contains("Refract:"), "The Keywords tab is filled.")
	_check(words.has("Block") and entries[words.find("Block")][1] == SliceText.KEYWORDS["Block"],
		"Keywords reuse the slice wording.")
	for word in ["Poison", "Retain", "Exhaust", "Fate", "Omen", "Pealing", "Twin", "Refract", "Heat", "Follow"]:
		_check(words.has(word), "The glossary explains %s." % word)
	_check(words.size() == entries.size() and words.duplicate().filter(func(word): return words.count(word) > 1).is_empty(),
		"Each keyword appears once.")
	library.open(3)
	_check(library.tabs.current_tab == 3, "The Library can open on a chosen tab.")
	library.queue_free()
	await process_frame

func _check_menus() -> void:
	var title = TitleScene.instantiate()
	title.save_path = ""
	root.add_child(title)
	await process_frame
	var order: Array = title.buttons["new"].get_parent().get_children().filter(func(node): return node is Button)
	var help_at: int = order.find(title.buttons["help"])
	_check(help_at == order.find(title.buttons["new"]) + 1 and order.find(title.buttons["settings"]) > help_at,
		"How to play sits between New run and Settings.")
	_check(title.buttons["help"].text == "How to play" and title.buttons["library"].text == "Library",
		"The title screen has How to play and Library buttons.")
	title.buttons["help"].pressed.emit()
	_check(title.how_to_play.visible, "The title How to play button opens the guide.")
	title.how_to_play.hide()
	title.buttons["library"].pressed.emit()
	_check(title.library.visible and title.library.shown_cards.size() > 150, "The title Library button opens the Library.")
	title.library.hide()
	title.queue_free()

	var menu = PauseMenu.new()
	root.add_child(menu)
	menu.open()
	_check(menu.buttons.has("help") and menu.buttons.has("library"), "The pause menu has How to play and Library.")
	menu.buttons["help"].pressed.emit()
	_check(menu.how_to_play.visible and menu.how_to_play.process_mode == Node.PROCESS_MODE_ALWAYS,
		"The pause menu opens How to play while paused.")
	menu.how_to_play.hide()
	menu.buttons["library"].pressed.emit()
	_check(menu.library.visible and menu.library.process_mode == Node.PROCESS_MODE_ALWAYS,
		"The pause menu opens the Library while paused.")
	menu.library.hide()
	menu.how_to_play.open()
	menu.close()
	_check(not menu.how_to_play.visible and not menu.library.visible and not paused, "Resuming closes the guide.")
	menu.queue_free()
	await process_frame

func _check_first_run_hint() -> void:
	var settings_path := "user://test-learn-settings-%d.json" % Time.get_ticks_usec()
	var save_path := "user://test-learn-%d.dat" % Time.get_ticks_usec()
	_check(not Settings.defaults().has("seen_tutorial") and not Settings.tutorial_seen(settings_path),
		"A new player has not seen the guide.")
	var screen = ActScene.instantiate()
	screen.get_script().fixed_seed = "42"
	screen.save_path = save_path
	screen.ledger_path = ""
	screen.settings_path = settings_path
	screen.tutorial_hint_enabled = true
	root.add_child(screen)
	await process_frame
	await process_frame
	_check(screen.tutorial_hint != null and screen.tutorial_hint.visible, "The first new run offers How to play.")
	_check(Settings.tutorial_seen(settings_path), "The offer is remembered in the settings file.")
	screen.tutorial_hint.hide()
	screen.tutorial_hint.confirmed.emit()
	_check(screen.pause_menu.how_to_play.visible and screen.pause_menu.how_to_play.page == 0,
		"Accepting the offer opens the guide.")
	screen.pause_menu.how_to_play.hide()
	var stale := Settings.defaults()
	Settings.save_to(stale, settings_path)
	_check(Settings.tutorial_seen(settings_path), "An older settings window does not bring the offer back.")
	screen.restart_run()
	await process_frame
	_check(not screen.tutorial_hint.visible, "Later runs do not offer it again.")
	screen.queue_free()
	await process_frame
	Save.remove(save_path)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error("FAIL: " + message)
