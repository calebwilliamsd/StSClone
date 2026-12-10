extends RefCounted

const Campaign = preload("res://scripts/campaign.gd")

# Original encounters for the regional rotations and the Underworks.
static func encounters() -> Dictionary:
	return {
		Campaign.SLAGWRIGHT: [_enemy(Campaign.SLAGWRIGHT_NAME, 72, [
			{"kind": "pour_mantle", "amount": 6, "mantle": 3}, _move("attack", 7, 2),
			{"kind": "slag_cast", "amount": 8, "per_mantle": 4}
		])],
		Campaign.BELFRY_WATCHMAN: [_enemy(Campaign.BELFRY_WATCHMAN_NAME, 70, [
			_move("attack", 11), _move("block", 10), _move("attack", 4, 3), _move("attack", 13)
		]).merged({"vigil": 2})],
		Campaign.KILN_COLOSSUS: [_enemy(Campaign.KILN_COLOSSUS_NAME, 72, [
			_move("attack", 11), _move("attack", 5, 2), _move("block", 8), _move("attack", 13)
		]).merged({"molten": 12, "molten_strength": 2})],
		Campaign.DROWNED_ANCHORITE: [_enemy(Campaign.DROWNED_ANCHORITE_NAME, 80, [
			_move("attack", 13), _move("block", 10), _move("attack", 4, 3), _move("strength", 2)
		]).merged({"moorings": 18})],
		Campaign.SILENT_VERGER: [_enemy(Campaign.SILENT_VERGER_NAME, 78, [
			_move("attack", 13), _move("attack", 4, 3), _move("block", 10), _move("strength", 2)
		]).merged({"censer": 3})],
		Campaign.REFLUX_SMELTER: [_enemy(Campaign.REFLUX_SMELTER_NAME, 76, [
			_move("attack", 13), _move("block", 12), _move("attack", 6, 2), _move("strength", 2)
		]).merged({"reflux": 2})],
		Campaign.BARNACLE_HULK: [_enemy(Campaign.BARNACLE_HULK_NAME, 72, [
			_move("attack", 12), _move("block", 11), _move("attack", 4, 3), _move("strength", 2)
		]).merged({"accrete": 2, "accrete_under": 5})],
		Campaign.TOWER_CLOCK: [_enemy(Campaign.BELFRY_CLOCK_NAME, 66, [
			_move("attack", 8), _move("block", 10), _move("attack", 5, 2)
		]).merged({"clock": 12, "midnight": 14})],
		Campaign.BELLOWS_TWINS: [
			_enemy(Campaign.EMBER_BELLOWS_NAME, 38, [_move("attack", 8), _move("block", 7), _move("attack", 4, 2)]).merged({"stoke": 6}),
			_enemy(Campaign.ASH_BELLOWS_NAME, 38, [_move("attack", 4, 2), _move("attack", 8), _move("block", 7)]).merged({"stoke": 6})],
		Campaign.WRECK_CREW: [
			_enemy(Campaign.DROWNED_DECKHAND_NAME, 12, [_move("attack", 5), _move("attack", 2, 2), _move("block", 4)]),
			_enemy(Campaign.DROWNED_BOSUN_NAME, 12, [_move("weak", 1), _move("attack", 5), _move("block", 4)]),
			_enemy(Campaign.WRECK_CAPTAIN_NAME, 46, [_move("attack", 9), _move("attack", 4, 2), _move("muster", 5)])],
		Campaign.DIRGE_MOURNERS: [
			_enemy(Campaign.HOLLOW_MOURNER_NAME, 18, [_move("attack", 6), _move("weak", 1), _move("attack", 3, 2)]).merged({"grief": 2}),
			_enemy(Campaign.VEILED_MOURNER_NAME, 18, [_move("block", 6), _move("attack", 6), _move("attack", 3, 2)]).merged({"grief": 2}),
			_enemy(Campaign.ASHEN_MOURNER_NAME, 18, [_move("attack", 3, 2), _move("block", 6), _move("attack", 6)]).merged({"grief": 2})],
		Campaign.EMBER_HUSKS: [
			_enemy(Campaign.EMBER_HUSK_NAME, 14, [_move("attack", 5), _move("attack", 3, 2), _move("block", 4)]).merged({"burst": 4}),
			_enemy(Campaign.CINDER_HUSK_NAME, 14, [_move("block", 4), _move("attack", 5), _move("attack", 3, 2)]).merged({"burst": 4}),
			_enemy(Campaign.KILN_TENDER_NAME, 22, [_move("attack", 7), _move("block", 6), _move("attack", 4, 2)])],
		Campaign.REEF_SHELLBACKS: [
			_enemy(Campaign.SHELLBACK_NAME, 30, [_move("attack", 8), _move("block", 6), _move("attack", 5, 2)]).merged({"shell": 5}),
			_enemy(Campaign.REEF_DARTER_NAME, 18, [_move("attack", 6), _move("weak", 1), _move("attack", 4, 2)])],
		Campaign.LANTERN_WAKE: [
			_enemy(Campaign.LULL_LANTERN_NAME, 30, [_move("lull", 2), _move("attack", 8), _move("block", 8)]),
			_enemy(Campaign.PALL_BEARER_NAME, 42, [_move("attack", 11), _move("block", 10), _move("attack", 6, 2)])],
		Campaign.SLAG_HOUNDS: [
			_enemy(Campaign.ASH_HOUND_NAME, 17, [{"kind": "pack", "amount": 4, "step": 2}, _move("block", 5), {"kind": "pack", "amount": 4, "step": 2}]),
			_enemy(Campaign.CINDER_HOUND_NAME, 17, [_move("block", 5), {"kind": "pack", "amount": 4, "step": 2}, {"kind": "pack", "amount": 4, "step": 2}]),
			_enemy(Campaign.CLINKER_HOUND_NAME, 17, [{"kind": "pack", "amount": 4, "step": 2}, {"kind": "pack", "amount": 4, "step": 2}, _move("block", 5)])],
		Campaign.MIMIC_POOL: [
			_enemy(Campaign.BRINE_MIMIC_NAME, 24, [
				{"kind": "mimic", "amount": 0, "attack": 8, "block": 8, "strength": 1, "weak": 1}, _move("block", 5),
				{"kind": "mimic", "amount": 0, "attack": 8, "block": 8, "strength": 1, "weak": 1}, _move("attack", 5)]),
			_enemy(Campaign.KELP_LURKER_NAME, 16, [_move("weak", 1), _move("attack", 5), _move("attack", 3, 2)])],
		Campaign.VESPER_THIEVES: [
			_enemy(Campaign.CANDLE_PILFERER_NAME, 24, [_move("pilfer", 7), _move("attack", 5), _move("pilfer", 7), _move("weak", 1)]),
			_enemy(Campaign.CLAPPER_BRUTE_NAME, 34, [_move("attack", 8), _move("block", 7), _move("attack", 5, 2)])],
		Campaign.KILN_SAPPERS: [
			_enemy(Campaign.KILN_SAPPER_NAME, 34, [_move("attack", 8), _move("block", 6), _move("attack", 4, 2)]),
			_enemy(Campaign.SLAG_BOMB_NAME, 22, [{"kind": "fuse", "amount": 2, "blast": 14},
				{"kind": "fuse", "amount": 1, "blast": 14}, _move("detonate", 14)])],
		Campaign.BRINE_LEECHES: [
			_enemy(Campaign.BRINE_LEECH_NAME, 30, [{"kind": "leech", "amount": 6}, _move("block", 6),
				{"kind": "leech", "amount": 6}, _move("weak", 1)]),
			_enemy(Campaign.WRACK_DRUDGE_NAME, 30, [_move("vulnerable", 1), _move("attack", 9), _move("block", 8)])],
		Campaign.HUSH_ABBESS: [_enemy(Campaign.HUSH_ABBESS_NAME, 88, [
			{"kind": "requiem", "amount": 16, "silence": 12}, _move("attack", 8, 2), _move("block", 12),
			{"kind": "requiem", "amount": 20, "silence": 15}, _move("strength", 2)
		])],
		Campaign.KNELL_ECHOES: [
			_enemy(Campaign.ROPE_TOLLER_NAME, 38, [
				_move("attack", 7), _move("block", 9), _move("attack", 5, 2), _move("strength", 2)
			]),
			_enemy(Campaign.ECHO_SHADE_NAME, 24, [
				{"kind": "echo", "amount": 4, "source": 0}, _move("weak", 1), {"kind": "echo", "amount": 4, "source": 0}
			])
		],
		Campaign.CASTING_CREW: [
			_enemy(Campaign.SLAG_DRIVER_NAME, 36, [
				{"kind": "hot_rivet", "amount": 8, "cap": 3}, _move("attack", 6),
				_move("block", 7), {"kind": "hot_rivet", "amount": 10, "cap": 3}
			]),
			_enemy(Campaign.DRAFT_SKIMMER_NAME, 27, [
				_move("attack", 4), {"kind": "draft_guard", "amount": 3, "cap": 2},
				_move("sear", 2), _move("attack", 6)
			])
		],
		Campaign.LOCKWARDEN: [{"name": Campaign.LOCKWARDEN_NAME, "hp": 66, "gate_seals": Campaign.LOCKWARDEN_SEALS, "moves": [
			{"kind": "gatefall", "amount": 8, "per_seal": 6}, _move("block", 10), _move("attack", 6, 2)
		]}],
		Campaign.TIDEGLASS_PATROL: [
			_enemy(Campaign.TIDEGLASS_CRAWLER_NAME, 32, [
				_move("attack", 6), {"kind": "undertow", "amount": 6, "limit": 5},
				_move("block", 6), {"kind": "undertow", "amount": 6, "limit": 5}
			]),
			_enemy(Campaign.SILT_LANTERN_NAME, 24, [
				_move("ward_ally", 7), _move("attack", 6), _move("ward_ally", 6), _move("weak", 1)
			])
		],
		"sluiceheart": [
			_enemy("The Sluiceheart", 112, [
				{"kind": "backpressure", "amount": 12, "step": 4, "limit": 3},
				_move("block", 12), _move("attack", 8, 2),
				{"kind": "backpressure", "amount": 16, "step": 4, "limit": 3}, _move("strength", 3)
			])
		],
		"saltcoil": [
			_enemy("The Saltcoil", 104, [
				{"kind": "sounding", "amount": 9, "surge": 9, "anchor": 1},
				_move("block", 13), _move("attack", 7, 2),
				{"kind": "sounding", "amount": 12, "surge": 9, "anchor": 1}, _move("strength", 1)
			]),
			_enemy("Tide Anchor", 25, [_move("block", 5), _move("attack", 7), _move("vulnerable", 1)])
		],
		"kiln_sentries": [
			_enemy("Cinder Porter", 27, [_move("attack", 8), _move("weak", 1), _move("attack", 6)]),
			_enemy("Kiln Warden", 33, [_move("block", 10), _move("attack", 9), _move("attack", 5, 2)])
		],
		"kiln_choir": [
			_enemy("Vent Canticle", 31, [_move("sear", 2), _move("attack", 9), _move("block", 7)]),
			_enemy("Ash Mendicant", 28, [_move("attack", 7), _move("strength", 1), _move("attack", 4, 2)])
		],
		"kiln_elite": [
			_enemy("Crucible Deacon", 66, [_move("block", 14), _move("sear", 3),
				_move("attack", 6, 3), _move("strength", 2)])
		],
		"furnace_cantor": [
			_enemy("Furnace Cantor", 126, [_move("sear", 4), _move("attack", 8, 2),
				_move("block", 14), _move("attack", 14)])
		],
		"kiln_matron": [
			_enemy("The Kiln Matron", 120, [
				{"kind": "refire", "amount": 3, "absorb": 5}, _move("attack", 20), _move("attack", 8, 2),
				{"kind": "refire", "amount": 2, "absorb": 5}, _move("attack", 14)
			])
		],
		"dross_saint": [
			_enemy("The Dross Saint", 136, [
				{"kind": "spill", "amount": 2, "card": "dross"}, _move("attack", 12, 2),
				_move("block", 13), {"kind": "spill", "amount": 1, "card": "dross"}, _move("attack", 19)
			])
		],
		"hollow_watch": [
			_enemy("Latch Wraith", 32, [_move("siphon", 1), _move("attack", 9), _move("block", 8)]),
			_enemy("Bell-Clasp", 35, [_move("attack", 8), _move("vulnerable", 1), _move("attack", 5, 2)])
		],
		"hollow_procession": [
			_enemy("Mute Pilgrim", 31, [_move("weak", 1), _move("attack", 9), _move("attack", 7)]),
			_enemy("Knell Effigy", 38, [_move("block", 11), _move("strength", 2), _move("attack", 10)])
		],
		"hollow_duet": [
			_enemy("Knellbearer", 42, [_move("attack", 11), _move("vulnerable", 1), _move("attack", 5, 2)]),
			_enemy("Veilwright", 32, [_move("ward_ally", 11), _move("attack", 8), _move("ward_ally", 9), _move("attack", 7)])
		],
		"hollow_elite": [
			_enemy("Chain Regent", 74, [_move("siphon", 1), _move("attack", 10, 2),
				_move("block", 15), _move("strength", 2)])
		],
		"hollow_crown": [
			_enemy("Hollow Crown", 149, [_move("siphon", 2), _move("attack", 16),
				_move("strength", 2), _move("attack", 6, 3)])
		],
		"mourning_harp": [
			_enemy("The Mourning Harp", 151, [
				{"kind": "aftertone", "amount": 10, "step": 3, "limit": 4},
				_move("block", 14), _move("attack", 8, 2),
				{"kind": "aftertone", "amount": 13, "step": 4, "limit": 4}, _move("strength", 2)
			])
		],
		"last_witness": [
			_enemy("The Last Witness", 154, [
				{"kind": "verdict", "amount": 23, "guard": 14}, _move("attack", 12, 2),
				_move("attack", 17), {"kind": "verdict", "amount": 27, "guard": 16}, _move("strength", 2)
			])
		],
		"still_engine": [
			_enemy("The Still Engine", 136, [
				{"kind": "return_stroke", "amount": 24, "threshold": 12, "recoil": 14},
				_move("attack", 9, 2), _move("block", 17), _move("strength", 2)])
		]
	}

static func _enemy(enemy_name: String, hp: int, moves: Array) -> Dictionary:
	return {"name": enemy_name, "hp": hp, "moves": moves}

static func _move(kind: String, amount: int, hits: int = 1) -> Dictionary:
	var move := {"kind": kind, "amount": amount}
	if hits != 1:
		move["hits"] = hits
	return move
