extends RefCounted

const Characters = preload("res://scripts/characters.gd")

# Follow asks for one immediately preceding card of the listed type. Every
# conditional still leaves a base action, so the player can break the pattern
# to block, change targets, or save Energy.
static func _effect(kind: String, amount: int) -> Dictionary:
	return {"kind": kind, "amount": amount}

static func _hit(amount: int, hits: int = 1) -> Dictionary:
	var effect := _effect("attack", amount)
	if hits > 1:
		effect["hits"] = hits
	return effect

static func _status(target: String, status: String, amount: int) -> Dictionary:
	return {"kind": "status", "target": target, "status": status, "amount": amount}

static func _follow(after: String, effects: Array) -> Dictionary:
	return {"kind": "follow", "after": after, "effects": effects}

# Dimmed effects need at least one living Weak enemy when they resolve.
static func _dimmed(effects: Array) -> Dictionary:
	return {"kind": "dimmed", "effects": effects}

static func _motes(amount: int) -> Dictionary:
	return {"kind": "create", "card": "mothMote", "amount": amount}

# Grows with the Dust Motes played so far in the fight.
static func _per_mote(kind: String, amount: int, bonus: int, limit: int) -> Dictionary:
	return {"kind": kind, "amount": amount, "bonus": bonus, "limit": limit}

# Festering effects need one living enemy with at least this much Poison.
static func _fester(poison: int, effects: Array) -> Dictionary:
	return {"kind": "fester", "amount": poison, "effects": effects}

static func _area_status(status: String, amount: int) -> Dictionary:
	return {"kind": "area_status", "status": status, "amount": amount}

static func cards() -> Dictionary:
	return {
		"mothNick": {
			"name": "Nick", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(6)],
			"upgrade": {"effects": [_hit(9)]}
		},
		"mothGuard": {
			"name": "Fold the Wings", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 5)],
			"upgrade": {"effects": [_effect("block", 8)]}
		},
		"mothStitch": {
			"name": "Serrated Stitch", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [_hit(5), _follow("skill", [_hit(6)])],
			"upgrade": {"effects": [_hit(6), _follow("skill", [_hit(8)])]}
		},
		"mothScreen": {
			"name": "Silk Screen", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("block", 5), _follow("attack", [_effect("block", 4)])],
			"upgrade": {"effects": [_effect("block", 7), _follow("attack", [_effect("block", 5)])]}
		},
		"mothSeamRipper": {
			"name": "Seam Ripper", "type": "attack", "rarity": "common", "cost": 1,
			"effects": [{"kind": "attack_guard", "amount": 4, "bonus": 6}, _follow("skill", [_hit(4)])],
			"upgrade": {"effects": [{"kind": "attack_guard", "amount": 5, "bonus": 8},
				_follow("skill", [_hit(5)])]}
		},
		"mothCutLacing": {
			"name": "Cut Lacing", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_effect("strip_block", 8), _follow("attack", [_effect("draw", 1)])],
			"upgrade": {"effects": [_effect("strip_block", 10), _follow("attack", [_effect("draw", 2)])]}
		},
		"mothSnapThread": {
			"name": "Snap Thread", "type": "attack", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"effects": [_hit(3), _follow("skill", [_hit(4)])],
			"upgrade": {"effects": [_hit(4), _follow("skill", [_hit(5)])]}
		},
		"mothHammerKnot": {
			"name": "Hammer Knot", "type": "attack", "rarity": "rare", "cost": 2,
			"effects": [_hit(13), _follow("attack", [_hit(5, 2)])],
			"upgrade": {"effects": [_hit(16), _follow("attack", [_hit(6, 2)])]}
		},
		"mothPinwheel": {
			"name": "Pinwheel", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_effect("area", 4), _follow("attack", [_effect("area", 4)])],
			"upgrade": {"effects": [_effect("area", 5), _follow("attack", [_effect("area", 6)])]}
		},
		"mothSlipstitch": {
			"name": "Slipstitch", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"effects": [_effect("block", 2), _follow("attack", [_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 4), _follow("attack", [_effect("draw", 2)])]}
		},
		"mothTension": {
			"name": "Draw Taut", "type": "power", "rarity": "rare", "cost": 1,
			"effects": [_status("self", "strength", 1), _follow("skill", [_status("self", "strength", 1)])],
			"upgrade": {"effects": [_status("self", "strength", 1),
				_follow("skill", [_status("self", "strength", 2)])]}
		},
		"mothNightDust": {
			"name": "Night Dust", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_status("enemy", "poison", 3), _follow("attack", [_status("enemy", "weak", 2)])],
			"upgrade": {"effects": [_status("enemy", "poison", 5),
				_follow("attack", [_status("enemy", "weak", 2)])]}
		},
		"mothPollen": {
			"name": "Pollen Needle", "type": "attack", "rarity": "uncommon", "cost": 1,
			"effects": [_hit(4), _follow("skill", [_status("enemy", "poison", 4)])],
			"upgrade": {"effects": [_hit(6), _follow("skill", [_status("enemy", "poison", 5)])]}
		},
		"mothNest": {
			"name": "Silk Nest", "type": "skill", "rarity": "uncommon", "cost": 1, "retain": true,
			"effects": [_effect("block", 5), _follow("skill", [_effect("block", 4), _effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 7),
				_follow("skill", [_effect("block", 4), _effect("draw", 1)])]}
		},
		"mothDarkVeil": {
			"name": "Sable Veil", "type": "skill", "rarity": "common", "cost": 1,
			"effects": [_status("enemy", "weak", 1), _effect("block", 4),
				_follow("skill", [_effect("block", 5)])],
			"upgrade": {"effects": [_status("enemy", "weak", 1), _effect("block", 5),
				_follow("skill", [_effect("block", 6)])]}
		},
		"mothLantern": {
			"name": "Lantern Cage", "type": "power", "rarity": "rare", "cost": 1,
			"effects": [_status("self", "dexterity", 1),
				_follow("skill", [_status("self", "dexterity", 1), _effect("block", 4)])],
			"upgrade": {"effects": [_status("self", "dexterity", 1),
				_follow("skill", [_status("self", "dexterity", 2), _effect("block", 4)])]}
		},
		"mothDrift": {
			"name": "Drift of Wings", "type": "skill", "rarity": "uncommon", "cost": 1,
			"effects": [_status("enemy", "poison", 2), _follow("skill", [_effect("block", 7)])],
			"upgrade": {"effects": [_status("enemy", "poison", 3), _follow("skill", [_effect("block", 9)])]}
		},
		"mothBalm": {
			"name": "Moth Balm", "type": "skill", "rarity": "uncommon", "cost": 1, "exhaust": true,
			"effects": [_effect("block", 7), _follow("attack", [_effect("heal", 4)])],
			"upgrade": {"effects": [_effect("block", 9), _follow("attack", [_effect("heal", 5)])]}
		},
		"mothTack": {
			"name": "Tack Stitch", "type": "attack", "rarity": "common", "cost": 0,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_hit(4), _follow("skill", [_effect("block", 2)])],
			"upgrade": {"effects": [_hit(5), _follow("skill", [_effect("block", 3)])]}
		},
		"mothDustfall": {
			"name": "Dustfall", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_status("enemy", "poison", 4)],
			"upgrade": {"effects": [_status("enemy", "poison", 6)]}
		},
		"mothCrossweave": {
			"name": "Crossweave", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_effect("block", 7), _effect("draw", 1)],
			"upgrade": {"effects": [_effect("block", 9), _effect("draw", 1)]}
		},
		"mothAwl": {
			"name": "Awl Thrust", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_hit(7), _follow("attack", [_status("enemy", "vulnerable", 1)])],
			"upgrade": {"effects": [_hit(9), _follow("attack", [_status("enemy", "vulnerable", 2)])]}
		},
		"mothFoilWings": {
			"name": "Foil Wings", "type": "skill", "rarity": "common", "cost": 2,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_effect("block", 12), _follow("attack", [_status("enemy", "weak", 1)])],
			"upgrade": {"effects": [_effect("block", 15), _follow("attack", [_status("enemy", "weak", 1)])]}
		},
		"mothBriarPiercer": {
			"name": "Briar Piercer", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [{"kind": "attack_poison", "amount": 7, "bonus": 6}],
			"upgrade": {"effects": [{"kind": "attack_poison", "amount": 9, "bonus": 8}]}
		},
		"mothSporefall": {
			"name": "Sporefall", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_status("enemy", "poison", 3), _follow("attack", [_status("enemy", "vulnerable", 1), _effect("draw", 1)])],
			"upgrade": {"effects": [_status("enemy", "poison", 4),
				_follow("attack", [_status("enemy", "vulnerable", 1), _effect("draw", 1)])]}
		},
		"mothRavel": {
			"name": "Ravel", "type": "skill", "rarity": "uncommon", "cost": 1, "retain": true, "exhaust": true,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_effect("block", 4), _follow("attack", [_effect("energy", 1), _effect("draw", 1)])],
			"upgrade": {"effects": [_effect("block", 6), _follow("attack", [_effect("energy", 1), _effect("draw", 2)])]}
		},
		"mothFanlash": {
			"name": "Fan Lash", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_effect("area", 5), _follow("skill", [_effect("block", 4)])],
			"upgrade": {"effects": [_effect("area", 7), _follow("skill", [_effect("block", 6)])]}
		},
		"mothSealedHem": {
			"name": "Sealed Hem", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_effect("strip_block", 7), _effect("block", 6)],
			"upgrade": {"effects": [_effect("strip_block", 10), _effect("block", 8)]}
		},
		"mothWideLoom": {
			"name": "Wide Loom", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_status("self", "strength", 1), _status("self", "dexterity", 1),
				_follow("attack", [_effect("block", 4), _effect("draw", 1)])],
			"upgrade": {"effects": [_status("self", "strength", 1), _status("self", "dexterity", 2),
				_follow("attack", [_effect("block", 4), _effect("draw", 1)])]}
		},
		"mothLastCocoon": {
			"name": "Last Cocoon", "type": "skill", "rarity": "rare", "cost": 2, "retain": true, "exhaust": true,
			"introduced_in": Characters.MOTHBINDER_REWARDS_VERSION,
			"effects": [_effect("block", 12), _effect("heal", 5), _follow("attack", [_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 15), _effect("heal", 7), _follow("attack", [_effect("draw", 2)])]}
		},
		"mothDarningLunge": {
			"name": "Darning Lunge", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION,
			"effects": [_follow("skill", [_effect("strip_block", 5)]), _hit(7)],
			"upgrade": {"effects": [_follow("skill", [_effect("strip_block", 7)]), _hit(9)]}
		},
		"mothGossamerGuard": {
			"name": "Gossamer Guard", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION,
			"effects": [_effect("block", 7), _follow("attack", [{"kind": "area_status", "status": "weak", "amount": 1}])],
			"upgrade": {"effects": [_effect("block", 9), _follow("attack", [{"kind": "area_status", "status": "weak", "amount": 1}])]}
		},
		"mothSporeRelay": {
			"name": "Spore Relay", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION,
			"effects": [_effect("block", 4), _status("enemy", "poison", 2), _follow("attack", [_effect("copy_poison", 3)])],
			"upgrade": {"effects": [_effect("block", 6), _status("enemy", "poison", 3),
				_follow("attack", [_effect("copy_poison", 4)])]}
		},
		"mothSoftLanding": {
			"name": "Soft Landing", "type": "skill", "rarity": "common", "cost": 0, "retain": true, "exhaust": true,
			"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION,
			"effects": [_effect("block", 3), _follow("attack", [_status("enemy", "poison", 2)])],
			"upgrade": {"effects": [_effect("block", 5), _follow("attack", [_status("enemy", "poison", 2)])]}
		},
		"mothWidowcut": {
			"name": "Widowcut", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION,
			"effects": [_hit(6), _follow("skill", [{"kind": "attack_poison", "amount": 3, "bonus": 4}])],
			"upgrade": {"effects": [_hit(8), _follow("skill", [{"kind": "attack_poison", "amount": 3, "bonus": 6}])]}
		},
		"mothSilkenRhythm": {
			"name": "Silken Rhythm", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.SILKEN_RHYTHM_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("follow_guard", 3)],
			"upgrade": {"effects": [_effect("block", 6), _effect("follow_guard", 4)]}
		},
		"mothLongStitch": {
			"name": "Long Stitch", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [{"kind": "attack_thread", "amount": 7, "bonus": 3}],
			"upgrade": {"effects": [{"kind": "attack_thread", "amount": 9, "bonus": 4}]}
		},
		"mothGatheredSilk": {
			"name": "Gathered Silk", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [{"kind": "block_thread", "amount": 7, "bonus": 3}],
			"upgrade": {"effects": [{"kind": "block_thread", "amount": 9, "bonus": 4}]}
		},
		"mothLooseThread": {
			"name": "Loose Thread", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [_hit(5), _follow("any", [_hit(5)])],
			"upgrade": {"effects": [_hit(6), _follow("any", [_hit(7)])]}
		},
		"mothHatching": {
			"name": "Hatching", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [_hit(6), _effect("burst_poison", 3)],
			"upgrade": {"effects": [_hit(9), _effect("burst_poison", 3)]}
		},
		"mothSwarm": {
			"name": "Shake the Wings", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [_effect("block", 5), {"kind": "create", "card": "mothMote", "amount": 2}],
			"upgrade": {"effects": [_effect("block", 6), {"kind": "create", "card": "mothMote", "amount": 3}]}
		},
		"mothMote": {
			"name": "Dust Mote", "plural": "Dust Motes", "type": "skill", "rarity": "common", "cost": 0, "exhaust": true, "combat_only": true,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [_effect("block", 2), _status("enemy", "poison", 1)]
		},
		"mothWeaversCount": {
			"name": "Weaver's Count", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [_effect("thread_reward", 2)],
			"upgrade": {"cost": 0, "effects": [_effect("thread_reward", 2)]}
		},
		"mothUnspool": {
			"name": "Unspool", "type": "attack", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [{"kind": "attack_thread_hits", "amount": 6, "limit": 4}],
			"upgrade": {"effects": [{"kind": "attack_thread_hits", "amount": 8, "limit": 4}]}
		},
		"mothHungryBrood": {
			"name": "Hungry Brood", "type": "power", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.LONG_THREAD_REWARDS_VERSION,
			"effects": [_effect("turn_poison", 2)],
			"upgrade": {"cost": 1, "effects": [_effect("turn_poison", 2)]}
		},
		"mothDuskCut": {
			"name": "Dusk Cut", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_hit(6), _status("enemy", "weak", 1)],
			"upgrade": {"effects": [_hit(9), _status("enemy", "weak", 1)]}
		},
		"mothMuffledStep": {
			"name": "Muffled Step", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_effect("block", 8), _dimmed([_effect("block", 3)])],
			"upgrade": {"effects": [_effect("block", 10), _dimmed([_effect("block", 4)])]}
		},
		"mothLampSnuffer": {
			"name": "Lamp Snuffer", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_hit(7), _dimmed([_hit(4)])],
			"upgrade": {"effects": [_hit(9), _dimmed([_hit(5)])]}
		},
		"mothSmotheringDust": {
			"name": "Smothering Dust", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_effect("block", 4), {"kind": "area_status", "status": "weak", "amount": 1}, {"kind": "area_status", "status": "poison", "amount": 2}],
			"upgrade": {"effects": [_effect("block", 5), {"kind": "area_status", "status": "weak", "amount": 1}, {"kind": "area_status", "status": "poison", "amount": 3}]}
		},
		"mothDustCloak": {
			"name": "Dust Cloak", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_effect("block", 4), _effect("weak_guard", 4)],
			"upgrade": {"effects": [_effect("block", 5), _effect("weak_guard", 6)]}
		},
		"mothFlicker": {
			"name": "Flicker", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_effect("block", 4), _dimmed([_effect("draw", 2)])],
			"upgrade": {"effects": [_effect("block", 7), _dimmed([_effect("draw", 2)])]}
		},
		"mothEclipseWings": {
			"name": "Eclipse Wings", "type": "skill", "rarity": "rare", "cost": 2, "exhaust": true,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_effect("block", 12), {"kind": "area_status", "status": "weak", "amount": 2}],
			"upgrade": {"effects": [_effect("block", 16), {"kind": "area_status", "status": "weak", "amount": 3}]}
		},
		"mothDrainLamp": {
			"name": "Drain the Lamp", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.DUSKVEIL_REWARDS_VERSION,
			"effects": [_effect("attack_drain", 12)],
			"upgrade": {"effects": [_effect("attack_drain", 16)]}
		},
		"mothPowderedNeedle": {
			"name": "Powdered Needle", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_hit(6), _motes(1)],
			"upgrade": {"effects": [_hit(9), _motes(1)]}
		},
		"mothDustShawl": {
			"name": "Dust Shawl", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_effect("block", 6), _motes(1)],
			"upgrade": {"effects": [_effect("block", 9), _motes(1)]}
		},
		"mothRisingCloud": {
			"name": "Rising Cloud", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_per_mote("attack_motes", 7, 2, 10)],
			"upgrade": {"effects": [_per_mote("attack_motes", 9, 2, 14)]}
		},
		"mothThickDust": {
			"name": "Thick Dust", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_per_mote("block_motes", 6, 2, 8)],
			"upgrade": {"effects": [_per_mote("block_motes", 8, 2, 10)]}
		},
		"mothWingbeat": {
			"name": "Wingbeat", "type": "skill", "rarity": "uncommon", "cost": 0, "exhaust": true,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_motes(2)],
			"upgrade": {"effects": [_motes(3)]}
		},
		"mothNursery": {
			"name": "Moth Nursery", "type": "power", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_motes(1), _effect("turn_mote", 1)],
			"upgrade": {"effects": [_motes(2), _effect("turn_mote", 1)]}
		},
		"mothGreatFlight": {
			"name": "Great Flight", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_per_mote("area_motes", 10, 2, 12)],
			"upgrade": {"effects": [_per_mote("area_motes", 13, 2, 16)]}
		},
		"mothGlitteringDust": {
			"name": "Glittering Dust", "type": "power", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.DUSTWING_REWARDS_VERSION,
			"effects": [_motes(1), _effect("mote_blast", 3)],
			"upgrade": {"effects": [_motes(1), _effect("mote_blast", 5)]}
		},
		"mothBlightBarb": {
			"name": "Blight Barb", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_hit(5), _status("enemy", "poison", 2), _fester(3, [_hit(4)])],
			"upgrade": {"effects": [_hit(7), _status("enemy", "poison", 2), _fester(3, [_hit(6)])]}
		},
		"mothSporeQuilt": {
			"name": "Spore Quilt", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_effect("block", 6), _fester(3, [_effect("block", 4)])],
			"upgrade": {"effects": [_effect("block", 8), _fester(3, [_effect("block", 5)])]}
		},
		"mothPuffball": {
			"name": "Puffball", "type": "skill", "rarity": "common", "cost": 0,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_area_status("poison", 1), _fester(4, [_effect("draw", 1)])],
			"upgrade": {"effects": [_area_status("poison", 2), _fester(4, [_effect("draw", 1)])]}
		},
		"mothRotLure": {
			"name": "Rot Lure", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_status("enemy", "poison", 4), _fester(6, [_effect("energy", 1)])],
			"upgrade": {"effects": [_status("enemy", "poison", 5), _fester(6, [_effect("energy", 1)])]}
		},
		"mothMildewShroud": {
			"name": "Mildew Shroud", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_effect("block", 8), _fester(4, [_area_status("weak", 1)])],
			"upgrade": {"effects": [_effect("block", 11), _fester(4, [_area_status("weak", 1)])]}
		},
		"mothCreepingRot": {
			"name": "Creeping Rot", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_effect("area", 5), _fester(4, [_area_status("poison", 2)])],
			"upgrade": {"effects": [_effect("area", 7), _fester(4, [_area_status("poison", 3)])]}
		},
		"mothBloomburst": {
			"name": "Bloomburst", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_hit(14), _fester(8, [_hit(10)])],
			"upgrade": {"effects": [_hit(18), _fester(8, [_hit(13)])]}
		},
		"mothDeepRot": {
			"name": "Deep Rot", "type": "skill", "rarity": "rare", "cost": 1, "exhaust": true,
			"introduced_in": Characters.ROTSILK_REWARDS_VERSION,
			"effects": [_status("enemy", "poison", 5), _fester(10, [_effect("energy", 2), _effect("draw", 1)])],
			"upgrade": {"effects": [_status("enemy", "poison", 7), _fester(10, [_effect("energy", 2), _effect("draw", 1)])]}
		},
		"mothGauzeJab": {
			"name": "Gauze Jab", "type": "attack", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ECLOSION_REWARDS_VERSION,
			"effects": [_hit(7), _dimmed([_motes(1)])],
			"upgrade": {"effects": [_hit(10), _dimmed([_motes(1)])]}
		},
		"mothAshVeil": {
			"name": "Ash Veil", "type": "skill", "rarity": "common", "cost": 1,
			"introduced_in": Characters.ECLOSION_REWARDS_VERSION,
			"effects": [_effect("block", 6), _dimmed([_area_status("poison", 1)])],
			"upgrade": {"effects": [_effect("block", 8), _dimmed([_area_status("poison", 2)])]}
		},
		"mothPupalShell": {
			"name": "Pupal Shell", "type": "skill", "rarity": "common", "cost": 0,
			"introduced_in": Characters.ECLOSION_REWARDS_VERSION,
			"effects": [_motes(1), _fester(3, [_effect("block", 5)])],
			"upgrade": {"effects": [_motes(1), _fester(3, [_effect("block", 7)])]}
		},
		"mothWitherLash": {
			"name": "Wither Lash", "type": "attack", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ECLOSION_REWARDS_VERSION,
			"effects": [_effect("area", 4), _follow("skill", [_area_status("weak", 1)])],
			"upgrade": {"effects": [_effect("area", 6), _follow("skill", [_area_status("weak", 1)])]}
		},
		"mothMolting": {
			"name": "Molting", "type": "skill", "rarity": "uncommon", "cost": 1,
			"introduced_in": Characters.ECLOSION_REWARDS_VERSION,
			"effects": [_area_status("weak", 1), _follow("skill", [_effect("draw", 2)])],
			"upgrade": {"effects": [_area_status("weak", 2), _follow("skill", [_effect("draw", 2)])]}
		},
		"mothImago": {
			"name": "Imago", "type": "attack", "rarity": "rare", "cost": 2,
			"introduced_in": Characters.ECLOSION_REWARDS_VERSION,
			"effects": [_hit(16), _dimmed([_status("enemy", "poison", 6)])],
			"upgrade": {"effects": [_hit(20), _dimmed([_status("enemy", "poison", 8)])]}
		},
		"mothFinalMolt": {
			"name": "Final Molt", "type": "skill", "rarity": "rare", "cost": 1,
			"introduced_in": Characters.ECLOSION_REWARDS_VERSION,
			"effects": [_area_status("poison", 3), _dimmed([_effect("draw", 2)])],
			"upgrade": {"effects": [_area_status("poison", 4), _dimmed([_effect("draw", 2)])]}
		}
	}

static func starting_deck(tideworks_starter := true) -> Array:
	return [
		"mothNick", "mothNick", "mothNick", "mothPinwheel" if tideworks_starter else "mothNick",
		"mothGuard", "mothGuard", "mothGuard", "mothScreen" if tideworks_starter else "mothGuard",
		"mothStitch", "mothScreen"
	]

static func deck_presets() -> Dictionary:
	return {
		"silksteel": [
			"mothNick", "mothNick", "mothGuard", "mothGuard", "mothStitch",
			"mothScreen", "mothSeamRipper", "mothCutLacing", "mothSnapThread",
			"mothHammerKnot", "mothPinwheel", "mothSlipstitch", "mothTension"
		],
		"nightspore": [
			"mothNick", "mothGuard", "mothGuard", "mothStitch", "mothScreen",
			"mothNightDust", "mothPollen", "mothNest", "mothDarkVeil", "mothLantern",
			"mothDrift", "mothBalm", "mothSeamRipper"
		],
		"sporeweave": [
			"mothTack", "mothDustfall", "mothCrossweave", "mothAwl", "mothFoilWings", "mothBriarPiercer",
			"mothSporefall", "mothRavel", "mothFanlash", "mothSealedHem", "mothWideLoom", "mothLastCocoon",
			"mothStitch", "mothScreen", "mothPollen"
		],
		"silkenrhythm": [
			"mothDarningLunge", "mothGossamerGuard", "mothSporeRelay", "mothSoftLanding", "mothWidowcut", "mothSilkenRhythm",
			"mothDustfall", "mothTack", "mothStitch", "mothScreen", "mothBriarPiercer", "mothFanlash", "mothCrossweave", "mothPinwheel"
		],
		"longthread": [
			"mothLongStitch", "mothGatheredSilk", "mothLooseThread", "mothHatching", "mothSwarm", "mothWeaversCount",
			"mothUnspool", "mothHungryBrood", "mothStitch", "mothScreen", "mothTack", "mothPinwheel", "mothDustfall", "mothCrossweave"
		],
		"duskveil": [
			"mothDuskCut", "mothMuffledStep", "mothLampSnuffer", "mothSmotheringDust", "mothDustCloak", "mothFlicker",
			"mothEclipseWings", "mothDrainLamp", "mothNick", "mothScreen", "mothStitch", "mothGossamerGuard", "mothDarkVeil", "mothPinwheel"
		],
		"dustwing": [
			"mothPowderedNeedle", "mothDustShawl", "mothRisingCloud", "mothThickDust", "mothWingbeat", "mothNursery",
			"mothGreatFlight", "mothGlitteringDust", "mothSwarm", "mothStitch", "mothScreen", "mothTack", "mothPinwheel", "mothBriarPiercer"
		],
		"rotsilk": [
			"mothBlightBarb", "mothSporeQuilt", "mothPuffball", "mothRotLure", "mothMildewShroud", "mothCreepingRot",
			"mothBloomburst", "mothDeepRot", "mothPollen", "mothNightDust", "mothStitch", "mothScreen", "mothTack", "mothPinwheel"
		],
		"eclosion": [
			"mothGauzeJab", "mothAshVeil", "mothPupalShell", "mothWitherLash", "mothMolting", "mothImago", "mothFinalMolt",
			"mothNick", "mothGuard", "mothStitch", "mothScreen", "mothPinwheel", "mothTack", "mothPollen"
		]
	}
