extends SceneTree
## Кампания: godot --headless --path . --fixed-fps 120 -s tests/campaign_check.gd
var fails := 0
var main: Node


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func wait(sec: float) -> void:
	for k in int(sec * 120):
		await physics_frame


## Начать заезд и перемотать обратный отсчёт.
func go(id: int) -> void:
	main.open_campaign()
	main.play_event(id)
	main.clock = 0.0
	await physics_frame


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	root.size = Vector2i(1920, 1080)
	await process_frame
	var C: GDScript = main.Campaign
	var count: int = C.EVENTS
	main.bot_test = true
	main.model = "one1"

	main.open_campaign()
	await wait(0.1)
	check(range(count).filter(func(k: int) -> bool: return C.is_open(0, k)) == [0], "сначала открыт только первый заезд")
	check(main.model == "w1", "в кампании едем на своей машине")
	main.hud.car_step.emit(1)
	check(main.model == "w1", "чужую машину выбрать нельзя")
	main.play_event(count - 1)
	check(main.me == null, "закрытый заезд не запускается")
	var box: Control = main.hud._events[0].get_parent()
	check(box.size.y <= root.get_visible_rect().size.y, "экран кампании помещается на 16:9: %d" % box.size.y)

	await go(0)
	main.me.travel = 2 * main.track.length
	await wait(0.1)
	check(main._place(1) == 1 and C.masks(0)[0] == 3 and C.is_open(0, 1) and not C.is_open(0, 2), "победа в гонке: две звезды из трёх, открыт второй заезд")
	main.open_campaign()
	check(main.me == null and main.hud._campaign.visible and main.hud._events[0].get_child(0).get_child(1).state == 1, "после заезда снова список, звёзды видны")
	await go(0)
	main.stats.drift = 5000.0
	main.finish.rpc(-1, 1.0)
	main.finish.rpc(-2, 1.0)
	main.finish.rpc(-3, 1.0)
	main.me.travel = 2 * main.track.length
	await wait(0.1)
	check(C.masks(0)[0] == 7, "недостающая звезда добавилась, прежние не пропали")

	C._masks[0][1] = 1
	await go(2)
	await wait(41.0)
	check(main.cars.size() == 4 and main._gone.size() == 1 or main.finished.has(1), "через 40 секунд выбыл первый, машин %d" % main.cars.size())
	while not main.finished.has(1):
		await physics_frame
	var rows: Array = main._results()
	check(rows.size() == 5 and rows.map(func(r: Array) -> String: return r[0]) == ["1", "2", "3", "4", "5"], "на вылет: %s" % [rows.map(func(r: Array) -> String: return " ".join(PackedStringArray([r[0], r[1], r[3]])))])
	check(rows[main._place(1) - 1][5], "игрок в таблице на своём месте: %d" % main._place(1))
	await wait(3.0)
	check(main.hud._results.visible, "после конца игра идёт дальше без ошибок")

	await go(2)
	main.me.travel = -5000.0
	main.clock = 39.99
	await wait(0.1)
	check(main.finished.has(1) and main._place(1) == 5 and main.cars.size() == 5, "последним был игрок: заезд окончен, пятое место")
	check(main._results().map(func(r: Array) -> String: return r[0]) == ["1", "2", "3", "4", "5"], "игрок выбыл, у остальных места с первого по четвёртое")

	C._masks[0][2] = 1
	await go(3)
	check(main._place(1) == 5, "охота: без сбитых победы нет")
	main.cars[-1].global_position = main.me.global_position + Vector3.UP * 3.0
	main.knock.rpc(1, -1, Vector3.ZERO)
	check(main.kills.get(1) == 1 and main._place(1) == 1, "сбитый засчитан")
	main.clock = 89.99
	await wait(0.1)
	check(main.finished.has(1) and C.masks(0)[3] == 2, "90 секунд вышли, звезда за победу")
	var had: int = main.kills[1]
	main.cars[-2].wrecked = false
	main.cars[-2].global_position = main.me.global_position + Vector3.UP * 3.0
	main.knock.rpc(1, -2, Vector3.ZERO)
	check(main.kills[1] == had, "после конца счёт не меняется")

	C._masks[0][4] = 1
	check(not C.is_open(0, 5), "босс закрыт: звёзд %d" % C.total(0, false))
	C._masks[0][2] = 7
	C._masks[0][1] = 7
	check(C.is_open(0, 5), "босс открыт: звёзд %d" % C.total(0, false))
	await go(5)
	check(main.cars.size() == 2 and main.cars[-4].model == "p72", "дуэль: только Шторм на своей P72")
	main.me.travel = 3 * main.track.length
	await wait(0.1)
	check(C.owned() == ["w1", "p72"] and "P72" in main.hint, "босс побеждён, машина ваша")
	main.open_campaign()
	main.hud.car_step.emit(1)
	check(main.model == "p72", "P72 можно выбрать в кампании")
	main.to_menu()
	check(main.model == "one1" and not main.campaign and main.hud._main.visible, "в главном меню вернулась своя машина")
	main.play_solo()
	check(main.track.chapter.ID == "canyon", "обычная гонка идёт в каньоне")
	check(main.event.is_empty() and main.cars.size() == 5 and main._laps() == 3 and main._goals().is_empty(), "обычная гонка прежняя")

	C._masks[0][5] = 0
	main.open_campaign()
	main.hud.chapter_step.emit(1)
	check(main.track.chapter.ID == "city" and main.pickups.track == main.track and main.pickups.spots.size() == 8, "вторая глава: переехали в город, бусты на месте")
	check(range(6).all(func(k: int) -> bool: return not C.is_open(1, k)), "вторая глава закрыта, пока Шторм не побеждён")
	main.play_event(0)
	check(main.event.is_empty(), "закрытый заезд не запускается")
	C._masks[0][5] = 1
	check(C.is_open(1, 0) and not C.is_open(1, 1) and not C.is_open(1, 5), "победа над Штормом открыла первый заезд")
	C._masks[1] = [7, 7, 1, 1, 1, 0]
	check(C.is_open(1, 5), "Гром открыт: звёзд %d" % C.total(1, false))
	await go(5)
	check(main.cars.size() == 2 and main.cars[-3].model == "revuelto", "дуэль: только Гром на своём Revuelto")
	main.me.travel = 3 * main.track.length
	await wait(0.1)
	check(C.owned() == ["w1", "p72", "revuelto"] and "Revuelto" in main.hint and C.masks(0)[5] == 1, "Гром побеждён, машина ваша, первая глава не тронута")
	main.open_campaign()
	main.hud.chapter_step.emit(-1)
	check(main.chapter == 0 and main.track.chapter.ID == "canyon", "вернулись к первой главе")
	main.to_menu()
	C._masks = range(C.CHAPTERS.size()).map(func(_c: int) -> Array: return [7, 7, 7, 7, 7, 1])
	check(C.owned().size() == 5 and C.owned().all(func(m: String) -> bool: return m in Specs.ORDER and C.owned().count(m) == 1), "четыре босса побеждены, все пять машин ваши: %s" % [C.owned()])
	for ch: int in C.CHAPTERS.size():
		main.chapter = ch
		main.open_campaign()
		await go(5)
		var boss: int = -1 - C.CHAPTERS[ch].EVENTS[5].rivals[0]
		check(main.track.chapter == C.CHAPTERS[ch] and main.cars.size() == 2 and main.cars[boss].model == C.CHAPTERS[ch].PRIZE, "глава %d: босс на машине, которую отдаёт" % (ch + 1))
	main.to_menu()
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)
