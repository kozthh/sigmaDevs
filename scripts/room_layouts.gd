extends RefCounted

const STANDARD_ROOMS: Array[Dictionary] = [
	{
		"name": "THE VEIN HALL",
		"subtitle": "A narrow artery through the infected stone.",
		"hazard": Vector2(640.0, 360.0),
		"hazard_radius": 72.0,
		"obstacles": [
			Rect2(330.0, 270.0, 110.0, 52.0),
			Rect2(840.0, 405.0, 110.0, 52.0),
			Rect2(570.0, 500.0, 140.0, 30.0)
		],
		"enemies": [
			{"kind": "stalker", "model": "fly", "position": Vector2(360.0, 205.0)},
			{"kind": "spitter", "position": Vector2(900.0, 235.0)},
			{"kind": "stalker", "model": "slime", "position": Vector2(670.0, 210.0)},
			{"kind": "stalker", "model": "fly", "position": Vector2(1030.0, 440.0)}
		]
	},
	{
		"name": "THE ASHEN CHAPEL",
		"subtitle": "Something still kneels beneath the cinders.",
		"hazard": Vector2(965.0, 330.0),
		"hazard_radius": 62.0,
		"obstacles": [
			Rect2(280.0, 245.0, 70.0, 120.0),
			Rect2(930.0, 245.0, 70.0, 120.0),
			Rect2(480.0, 390.0, 100.0, 42.0),
			Rect2(700.0, 390.0, 100.0, 42.0)
		],
		"enemies": [
			{"kind": "spitter", "position": Vector2(420.0, 205.0)},
			{"kind": "stalker", "model": "fly", "position": Vector2(650.0, 220.0)},
			{"kind": "stalker", "model": "slime", "position": Vector2(845.0, 210.0)},
			{"kind": "spitter", "position": Vector2(640.0, 320.0)},
			{"kind": "stalker", "model": "skeleton", "position": Vector2(1090.0, 455.0)}
		]
	},
	{
		"name": "THE FURNACE VEINS",
		"subtitle": "The walls breathe. The floor remembers.",
		"hazard": Vector2(400.0, 410.0),
		"hazard_radius": 76.0,
		"obstacles": [
			Rect2(460.0, 205.0, 65.0, 120.0),
			Rect2(760.0, 370.0, 65.0, 120.0),
			Rect2(575.0, 350.0, 130.0, 38.0)
		],
		"enemies": [
			{"kind": "stalker", "model": "worm", "position": Vector2(320.0, 210.0)},
			{"kind": "spitter", "position": Vector2(640.0, 210.0)},
			{"kind": "stalker", "model": "fly", "position": Vector2(960.0, 210.0)},
			{"kind": "spitter", "position": Vector2(870.0, 430.0)},
			{"kind": "stalker", "model": "bomb_squad", "position": Vector2(1060.0, 490.0)},
			{"kind": "stalker", "model": "slime", "position": Vector2(210.0, 460.0)}
		]
	}
]

const BOSS_ROOM: Dictionary = {
	"name": "FLIX'S PIT",
	"subtitle": "The many-mouthed guardian blocks the descent.",
	"hazard": Vector2(640.0, 410.0),
	"hazard_radius": 66.0,
	"obstacles": [
		Rect2(350.0, 290.0, 80.0, 80.0),
		Rect2(850.0, 290.0, 80.0, 80.0)
	],
	"enemies": [
		{"kind": "guardian", "model": "flix", "position": Vector2(640.0, 275.0)}
	]
}


static func for_seed(seed_value: int) -> Array[Dictionary]:
	var rooms: Array[Dictionary] = []
	for room in STANDARD_ROOMS:
		rooms.append(room.duplicate(true))

	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for index in range(rooms.size() - 1, 0, -1):
		var swap_index := random.randi_range(0, index)
		var room_to_swap := rooms[index]
		rooms[index] = rooms[swap_index]
		rooms[swap_index] = room_to_swap

	rooms.append(BOSS_ROOM.duplicate(true))
	return rooms
