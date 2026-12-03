extends RefCounted

const LANE_COUNT := 3
const BOSS_FLOOR := 7
const TREASURE_FLOOR := 4
const REST_FLOOR := 6
const MAP_STREAM := 0x41435431
const FLEXIBLE_FLOORS := [1, 2, 3, 5]
const ROOM_WEIGHTS := ["fight", "fight", "fight", "fight", "event", "event", "shop", "elite"]

static func generate(seed: int, shared_rest := true) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ MAP_STREAM
	var floors: Array = []
	for floor_index in range(BOSS_FLOOR):
		var floor_rooms: Array[Dictionary] = []
		for lane in range(LANE_COUNT):
			floor_rooms.append(_room(floor_index, lane, _fixed_kind(floor_index)))
		floors.append(floor_rooms)
	floors.append([_room(BOSS_FLOOR, 1, "boss")])

	# Every lane advances straight. A neighbor pair can have one diagonal in
	# either direction because the two diagonals would cross each other.
	for floor_index in range(BOSS_FLOOR - 1):
		var lanes: Array = floors[floor_index]
		var first_boundary := rng.randi_range(0, LANE_COUNT - 2)
		_link_boundary(lanes, floor_index + 1, first_boundary, rng)
		if rng.randi_range(0, 1) == 1:
			_link_boundary(lanes, floor_index + 1, 1 - first_boundary, rng)
		for room in lanes:
			room["next"].sort()
	for room in floors[BOSS_FLOOR - 1]:
		room["next"].append(_id(BOSS_FLOOR, 1))

	# Keep a fight route available while making all three optional room types
	# discoverable. Reserve their locations before filling the remaining cells
	# so a random room cannot invalidate a later required room.
	var fight_lane := rng.randi_range(0, LANE_COUNT - 1)
	var special_kinds := ["shop", "elite", "event"]
	for floor_index in FLEXIBLE_FLOORS:
		floors[floor_index][fight_lane]["kind"] = "fight"
		if floor_index < TREASURE_FLOOR:
			var lane := (fight_lane + rng.randi_range(1, LANE_COUNT - 1)) % LANE_COUNT
			floors[floor_index][lane]["kind"] = special_kinds.pop_at(rng.randi_range(0, special_kinds.size() - 1))

	for floor_index in FLEXIBLE_FLOORS:
		for room in floors[floor_index]:
			if not room["kind"].is_empty():
				continue
			var allowed: Array[String] = []
			for kind in ROOM_WEIGHTS:
				if kind not in ["shop", "elite"] or not _adjacent_kind(floors, floor_index, room, kind):
					allowed.append(kind)
			room["kind"] = allowed[rng.randi_range(0, allowed.size() - 1)]
	if shared_rest:
		# Every route reaches the same rest choice before the boss.
		var rest: Dictionary = floors[REST_FLOOR][1]
		floors[REST_FLOOR] = [rest]
		for room in floors[REST_FLOOR - 1]:
			room["next"].assign([rest.id])
	return floors

static func _id(floor_index: int, lane: int) -> String:
	return "f%d-l%d" % [floor_index, lane]

static func _fixed_kind(floor_index: int) -> String:
	match floor_index:
		0:
			return "fight"
		TREASURE_FLOOR:
			return "treasure"
		REST_FLOOR:
			return "rest"
	return ""

static func _room(floor_index: int, lane: int, kind: String) -> Dictionary:
	var next_rooms: Array[String] = []
	if floor_index < BOSS_FLOOR - 1:
		next_rooms.append(_id(floor_index + 1, lane))
	return {"id": _id(floor_index, lane), "kind": kind, "lane": lane, "next": next_rooms}

static func _link_boundary(lanes: Array, next_floor: int, left_lane: int, rng: RandomNumberGenerator) -> void:
	var right_lane := left_lane + 1
	if rng.randi_range(0, 1) == 0:
		lanes[left_lane]["next"].append(_id(next_floor, right_lane))
	else:
		lanes[right_lane]["next"].append(_id(next_floor, left_lane))

static func _adjacent_kind(floors: Array, floor_index: int, room: Dictionary, kind: String) -> bool:
	for previous in floors[floor_index - 1]:
		if previous["kind"] == kind and room["id"] in previous["next"]:
			return true
	for following in floors[floor_index + 1]:
		if following["kind"] == kind and following["id"] in room["next"]:
			return true
	return false
