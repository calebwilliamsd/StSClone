extends AcceptDialog

# A short guide in a few pages, opened from the title screen, the pause menu
# and the first-run hint. Back and Next turn the pages; Close leaves.

const Style = preload("res://scripts/slice/slice_style.gd")
# The picture above each page, from the room pictures.
const PICTURES := ["act_break", "reward", "event2", "treasure", "rest0", "event6", "victory"]
const PAGES := [
	{"title": "The climb", "text": """Pick a character and climb three acts: the Tideworks, Kilnward and the Mute Belfry.

Each act is a route map. Start at the bottom and choose one of the lit passages to the next room. Arrow keys move between open rooms, number keys pick one, and the mouse wheel looks further up the act.

Before the first room you choose a gift. Some have a price.

Rooms are fights, elites, rests, merchants, events and treasure. A boss waits at the top of each act. Beat the third boss to win the run. If your HP reaches 0, the run ends.

Your run is saved after every move, so you can quit and continue later."""},
	{"title": "Fighting", "text": """You start each turn with 3 Energy and draw 5 cards. Playing a card costs the Energy shown on it.

Attacks deal damage. Block stops damage until your next turn, then it is gone.

Each enemy shows its intent: what it plans to do on its turn, such as attack for a number, gain Block or weaken you. Use it to decide when to attack and when to defend.

When you are done, press End turn or Space. Your unplayed cards go to the discard pile, and the enemies act."""},
	{"title": "Cards and upgrades", "text": """After a fight you may add one of the offered cards to your deck, or take none. Later acts offer some cards already upgraded, and bosses offer rare ones.

Cards are Starter, Common, Uncommon or Rare. Rare cards turn up less often. Neutral cards can be used by every character.

Most cards can be upgraded once, at a rest site or by some events and relics. An upgraded card shows a + after its name and has better numbers or a lower cost.

A smaller deck draws its best cards more often, so not every card is worth taking."""},
	{"title": "Relics and potions", "text": """Relics are kept for the whole run and work on their own. Elites and strongboxes let you choose one of two. Bosses give the strongest, and you also find relics at merchants and in events. Some belong to one character.

Bargains are strong relics with a cost written on them.

Potions are used once, during a fight, from your potion belt. The belt only holds a few. Fights sometimes drop them and merchants sell them."""},
	{"title": "Rest, merchants and events", "text": """At a rest site, recover some HP or upgrade one card.

A merchant sells cards, potions and relics for gold, with one card at half price, and can remove a card from your deck. Each removal costs a little more than the last.

Events are short scenes with a choice. Read the costs: some give gold, HP, cards or relics, and some take them.

Fights pay gold, and elites pay more."""},
	{"title": "Bending the rules", "text": """Many cards change how a fight works. A few to know:

An X card spends all the Energy you have left and works once for each Energy spent.

Retain keeps a card in your hand at the end of the turn. Exhaust removes a card for the rest of the fight.

Strength adds damage to each hit. Weak cuts the attacks of whoever has it by a quarter, and Vulnerable makes attacks against them hit half again as hard.

Poison hurts an enemy at the start of its turn, then drops by 1.

Curses clog your deck, and some hurt you from your hand. A merchant can remove them."""},
	{"title": "The four characters", "text": """The Bellkeeper has a Bell. Each card you exhaust adds a Peal: brass for Attacks, silver for Skills, gold for Powers. Three Peals ring it for damage, Block and cards, and one of each pays double.

The Glasswright has a Crucible. Once per fight, fuse two cards in hand into one that does both. Cards add Heat, and at 10 Heat it vents: 8 damage to every enemy and 3 to you.

The Mothbinder has a Chrysalis. Wrap cards and let them wait. They hatch cheaper after 1 turn, stronger after 2, and after 3 they play twice.

The Starreader has an Orrery that shows the next three cards. Play the top one for 1 extra Energy. When all three share a cost, Eclipse plays them all for free, once per fight.

The Library on the title screen and in the pause menu lists every card, relic, potion and keyword."""},
]

var page := 0
var picture: TextureRect
var heading: Label
var body: RichTextLabel
var page_label: Label
var back_button: Button
var next_button: Button

func _init() -> void:
	title = "How to play"
	ok_button_text = "Close"
	process_mode = Node.PROCESS_MODE_ALWAYS
	min_size = Vector2i(700, 620)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	picture = TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.custom_minimum_size = Vector2(660, 130)
	column.add_child(picture)
	heading = Style.label("", "title", 26, Style.GOLD, 6)
	column.add_child(heading)
	body = RichTextLabel.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size = Vector2(660, 330)
	body.add_theme_font_size_override("normal_font_size", 17)
	column.add_child(body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	back_button = Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size.x = 96
	back_button.pressed.connect(previous_page)
	row.add_child(back_button)
	page_label = Label.new()
	page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(page_label)
	next_button = Button.new()
	next_button.text = "Next"
	next_button.custom_minimum_size.x = 96
	next_button.pressed.connect(next_page)
	row.add_child(next_button)
	show_page(0)

func open(first := 0) -> void:
	show_page(first)
	popup_centered()
	next_button.grab_focus.call_deferred()

func page_count() -> int:
	return PAGES.size()

func show_page(index: int) -> void:
	page = clampi(index, 0, PAGES.size() - 1)
	heading.text = PAGES[page].title
	picture.texture = load("res://assets/ui/rooms/%s.jpg" % PICTURES[page])
	body.text = PAGES[page].text
	page_label.text = "%d / %d" % [page + 1, PAGES.size()]
	back_button.disabled = page == 0
	next_button.disabled = page == PAGES.size() - 1

func next_page() -> void:
	show_page(page + 1)

func previous_page() -> void:
	show_page(page - 1)
