extends RefCounted
## Кампания: заезды первой главы, звёзды и машины, отобранные у боссов.
## Без class_name по той же причине, что и lang.gd.

const FILE := "user://campaign.cfg"
const BOSS_STARS := 9  # столько звёзд из 15 открывают босса
const PRIZE := "p72"
# mode: race гонка, out на вылет, hunt охота. rivals: номера из BOTS. power: прибавка к их силе.
# Цель: [что считаем, сколько, надпись]. Каждая цель это звезда, собирать их можно за несколько попыток.
const EVENTS := [
	{title = "Разминка", mode = "race", laps = 2, rivals = [0, 1, 2, 3], power = -0.03,
		about = "Гонка на два круга против всех четверых",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["drift", 1000, "Проехать 1000 м в заносе"]]},
	{title = "В полёте", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = -0.015,
		about = "Гонка на три круга. Трамплины дают ускорение",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["ramps", 8, "Прыгнуть с восьми трамплинов"]]},
	{title = "На вылет", mode = "out", rivals = [0, 1, 2, 3], power = -0.01,
		about = "Первый вылет через 40 секунд, дальше каждые 20 выбывает последний",
		goals = [["place", 3, "Остаться в тройке"], ["place", 1, "Остаться последним на трассе"], ["knocks", 1, "Сбить соперника"]]},
	{title = "Охота", mode = "hunt", time = 90.0, rivals = [0, 1, 2, 3], power = -0.01, anger = 2.5,
		about = "90 секунд: побеждает тот, кто собьёт больше всех",
		goals = [["knocks", 2, "Сбить двоих"], ["place", 1, "Сбить больше всех"], ["knocks", 4, "Сбить четверых"]]},
	{title = "Без ошибок", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = 0.01, anger = 1.3,
		about = "Гонка на три круга. Соперники быстрее и злее",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["clean", 0, "Ни разу не разбиться"]]},
	{title = "Дуэль со Штормом", mode = "race", laps = 3, rivals = [3], power = 0.02, anger = 1.5, boss = true,
		about = "Один на один, три круга. Победите, и его De Tomaso P72 ваша",
		goals = [["place", 1, "Победить Шторма"], ["knocks", 1, "Сбить Шторма"], ["clean", 0, "Ни разу не разбиться"]]},
]

static var _masks := []  # заезд -> биты выполненных целей


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"  # проверки не читают и не меняют успехи игрока


static func masks() -> Array:
	if _masks.is_empty():
		var file := ConfigFile.new()
		if not _headless():
			file.load(FILE)
		for k in EVENTS.size():
			_masks.append(int(file.get_value("canyon", str(k), 0)) & 7)
	return _masks


## Добавить выполненные цели к прежним.
static func add(id: int, mask: int) -> void:
	masks()[id] |= mask
	if _headless():
		return
	var file := ConfigFile.new()
	for k in EVENTS.size():
		file.set_value("canyon", str(k), _masks[k])
	file.save(FILE)


static func stars(id: int) -> int:
	var m: int = masks()[id]
	return (m & 1) + (m >> 1 & 1) + (m >> 2 & 1)


static func total(with_boss := true) -> int:
	var sum := 0
	for k in EVENTS.size():
		if with_boss or not EVENTS[k].has("boss"):
			sum += stars(k)
	return sum


static func is_open(id: int) -> bool:
	if EVENTS[id].has("boss"):
		return total(false) >= BOSS_STARS
	return id == 0 or stars(id - 1) > 0


static func beaten() -> bool:
	return masks()[EVENTS.size() - 1] & 1


## Машины, на которых можно ехать в кампании.
static func owned() -> Array:
	return ["w1", PRIZE] if beaten() else ["w1"]
