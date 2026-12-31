extends RefCounted
## Кампания: главы, звёзды и открытые за них машины.
## Без class_name по той же причине, что и lang.gd.

# Новая глава: файл в chapters/ по образцу canyon.gd и строка здесь.
const CHAPTERS: Array[GDScript] = [
	preload("res://chapters/canyon.gd"),
	preload("res://chapters/city.gd"),
	preload("res://chapters/pass.gd"),
	preload("res://chapters/coast.gd"),
]
const FILE := "user://campaign.cfg"
const BOSS_STARS := 9  # столько звёзд из 15 открывают босса
const CAR_STARS: Array[int] = [3, 7, 11]  # столько звёзд из 15 открывают вторую, третью и четвёртую машину главы
const EVENTS := 6  # заездов в главе, последний с боссом

static var everything := false  # запуск с --open: всё открыто, чтобы посмотреть
static var _masks := []  # глава -> заезд -> биты выполненных целей


static func _headless() -> bool:
	return DisplayServer.get_name() == "headless"  # проверки не читают и не меняют успехи игрока


static func masks(ch: int) -> Array:
	if _masks.is_empty():
		var file := ConfigFile.new()
		if not _headless():
			file.load(FILE)
		for c in CHAPTERS:
			_masks.append(range(EVENTS).map(func(k: int) -> int: return int(file.get_value(c.ID, str(k), 0)) & 7))
	return _masks[ch]


## Добавить выполненные цели к прежним.
static func add(ch: int, id: int, mask: int) -> void:
	masks(ch)[id] |= mask
	if _headless() or everything:  # просмотр с --open успехи не меняет
		return
	var file := ConfigFile.new()
	file.load(FILE)  # звёзды глав, которых эта версия не знает, не теряем
	for c in CHAPTERS.size():
		for k in EVENTS:
			file.set_value(CHAPTERS[c].ID, str(k), _masks[c][k])
	file.save(FILE)


static func stars(ch: int, id: int) -> int:
	var m: int = masks(ch)[id]
	return (m & 1) + (m >> 1 & 1) + (m >> 2 & 1)


static func total(ch: int, with_boss := true) -> int:
	return range(EVENTS if with_boss else EVENTS - 1).reduce(func(sum: int, k: int) -> int: return sum + stars(ch, k), 0)


static func chapter_open(ch: int) -> bool:
	return everything or ch == 0 or beaten(ch - 1)


static func is_open(ch: int, id: int) -> bool:
	if everything or not chapter_open(ch):
		return everything
	if id == EVENTS - 1:
		return total(ch, false) >= BOSS_STARS
	return id == 0 or stars(ch, id - 1) > 0


static func beaten(ch: int) -> bool:
	return masks(ch)[EVENTS - 1] & 1


## Открытые машины, одни и те же во всех режимах. Первая в главе открывается вместе с главой,
## три за звёзды, последняя за победу над боссом.
static func owned() -> Array:
	return Specs.ORDER.filter(has)


static func has(model: String) -> bool:
	var k := Specs.ORDER.find(model)
	var ch := k / Specs.CLASS
	k %= Specs.CLASS
	if k == 0 or everything:
		return chapter_open(ch)
	return beaten(ch) if k == Specs.CLASS - 1 else total(ch, false) >= CAR_STARS[k - 1]
