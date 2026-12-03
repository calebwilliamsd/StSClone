extends SceneTree

const ActMap = preload("res://scripts/act_map.gd")
const ROOM_KINDS := ["fight", "elite", "shop", "event", "treasure", "rest", "boss"]

func _structural_error(floors: Array) -> String:
	if floors.size() != 8:
		return "Expected seven route floors and one boss floor"
	var rooms_by_id := {}
	var observed_kinds := {}
	for floor_index in range(floors.size()):
		var floor_rooms: Array = floors[floor_index]
		var is_boss_floor := floor_index == 7
		var shared_floor := floor_index >= 6
		if floor_rooms.size() != (1 if shared_floor else 3):
			return "Unexpected lane count on floor %d" % floor_index
		for position in range(floor_rooms.size()):
			var room: Dictionary = floor_rooms[position]
			if not room.get("id") is String or room["id"].is_empty() or rooms_by_id.has(room["id"]):
				return "Invalid or duplicate room ID on floor %d" % floor_index
			if room.get("lane") != (1 if shared_floor else position) or not room.get("next") is Array:
				return "Invalid room lane or routes at " + room["id"]
			if room.get("kind") not in ROOM_KINDS:
				return "Invalid room kind at " + room["id"]
			match room["kind"]:
				"boss":
					if not is_boss_floor or not room["next"].is_empty():
						return "Boss must be the only terminal room"
				"treasure":
					if floor_index != 4:
						return "Treasure must occupy floor five"
				"rest":
					if floor_index != 6:
						return "Rest must occupy floor seven"
			if floor_index == 0 and room["kind"] != "fight":
				return "Every path must open with combat"
			if floor_index == 4 and room["kind"] != "treasure":
				return "Every route must offer treasure"
			if floor_index == 6 and room["kind"] != "rest":
				return "Every route must offer rest"
			if is_boss_floor and room["kind"] != "boss":
				return "Last floor must have a boss"
			rooms_by_id[room["id"]] = {"room": room, "floor": floor_index}
			observed_kinds[room["kind"]] = true
	if observed_kinds.size() != ROOM_KINDS.size():
		return "Map omits one or more room types"
	return _routes_error(floors, rooms_by_id)

func _routes_error(floors: Array, rooms_by_id: Dictionary) -> String:
	var path_counts := {}
	var safe_route := {}
	for room in floors[0]:
		path_counts[room["id"]] = 1
		safe_route[room["id"]] = true
	for floor_index in range(floors.size() - 1):
		var destinations := []
		for room in floors[floor_index]:
			var source: String = room["id"]
			if not path_counts.has(source) or room["next"].is_empty():
				return "Unreachable room or dead end at " + source
			var seen := {}
			for target in room["next"]:
				if target in seen or not rooms_by_id.has(target):
					return "Duplicate or absent destination at " + source
				seen[target] = true
				var destination: Dictionary = rooms_by_id[target]
				var target_room: Dictionary = destination["room"]
				if destination["floor"] != floor_index + 1 or absi(room["lane"] - target_room["lane"]) > 1:
					return "Edge must advance one floor and move at most one lane at " + source
				if room["kind"] in ["shop", "elite"] and room["kind"] == target_room["kind"]:
					return "Repeated %s across edge %s to %s" % [room["kind"], source, target]
				for prior in destinations:
					if prior["source"] < room["lane"] and prior["target"] > target_room["lane"]:
						return "Crossing routes between floors %d and %d" % [floor_index, floor_index + 1]
				destinations.append({"source": room["lane"], "target": target_room["lane"]})
				path_counts[target] = path_counts.get(target, 0) + path_counts[source]
				if safe_route.has(source) and target_room["kind"] in ["fight", "treasure", "rest", "boss"]:
					safe_route[target] = true
	var boss_id: String = floors.back()[0]["id"]
	if path_counts.get(boss_id, 0) <= 6 or not safe_route.has(boss_id):
		return "Boss needs several routes and a route that skips special rooms"
	return ""

func _initialize() -> void:
	var failures := 0
	var valid_seeds := 0
	var topologies := {}
	var room_placements := {}
	var test_seeds := range(9999)
	test_seeds.append(4294967295)
	for sample_seed in test_seeds:
		var floors := ActMap.generate(sample_seed)
		var issue := _structural_error(floors)
		if not issue.is_empty() or floors != ActMap.generate(sample_seed):
			failures += 1
			push_error("Seed %d: %s" % [sample_seed, "Map generation was not reproducible" if issue.is_empty() else issue])
			if failures == 5:
				break
			continue
		valid_seeds += 1
		var links: Array = []
		var kinds: Array[String] = []
		for floor_rooms in floors:
			for room in floor_rooms:
				links.append(room["next"])
				kinds.append(room["kind"])
		topologies[JSON.stringify(links)] = true
		room_placements[JSON.stringify(kinds)] = true
	if failures == 0 and (topologies.size() < 256 or room_placements.size() < 256):
		failures += 1
		push_error("Insufficient topology or room placement variety")
	seed(1234)
	var expected := randi()
	seed(1234)
	ActMap.generate(42)
	if randi() != expected:
		failures += 1
		push_error("Map generation changed the global RNG stream")
	print("Act map: %d reproducible seeds, %d distinct route layouts, %d distinct room layouts, %d failures"
		% [valid_seeds, topologies.size(), room_placements.size(), failures])
	quit(0 if failures == 0 else 1)
