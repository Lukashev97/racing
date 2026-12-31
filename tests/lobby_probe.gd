extends SceneTree
## Одна сторона проверки лобби, запускается из lobby_check.py.
var main: Node


func say(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", "хост: " if hosting else "друг: ", text)


func until(cond: Callable, what: String, sec := 12.0) -> void:
	var end := Time.get_ticks_msec() + sec * 1000.0
	while not cond.call() and Time.get_ticks_msec() < end:
		await process_frame
	if not cond.call():
		say(false, "не дождались: " + what)
		quit(1)
		await create_timer(9.0).timeout


var hosting := "--host" in OS.get_cmdline_user_args()


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var my_id := func() -> int: return main.multiplayer.get_unique_id()
	var pal := func() -> int: return main.multiplayer.get_peers()[0]
	await process_frame
	main.Campaign.everything = true  # чтобы сменить машину на любую
	if hosting:
		say(main.lobby and main.cars.is_empty() and main.hud._lobby.visible, "создал игру: лобби, а не гонка")
		main.set_ready(true)
		await create_timer(0.5).timeout
		say(main.cars.is_empty(), "готов один, без друга: гонки нет")
		main.set_ready(false)
	await until(func() -> bool: return main.lobby and main._picks.size() == 2, "оба в лобби")
	say(main._picks[pal.call()] == ("p72" if hosting else "one1"), "видна машина друга")
	if hosting:
		main.set_ready(true)
		await until(func() -> bool: return main._picks[pal.call()] != "p72", "друг сменил машину")
		say(main.cars.is_empty(), "друг не готов: гонки нет")
		say(main.hud._seats[1][0].text.contains(Specs.CARS[main._picks[pal.call()]].title), "новая машина друга на экране")
	else:
		await until(func() -> bool: return main._agreed.get(1, false), "хост готов")
		await create_timer(0.5).timeout
		say(main.cars.is_empty() and main.hud._seats[1][1].text == "ГОТОВ", "видно, что хост готов, гонки ещё нет")
		main.hud.car_step.emit(1)
		await create_timer(0.5).timeout
		main.set_ready(true)
	await until(func() -> bool: return main.cars.size() == 6, "старт")
	say(not main.hud.menu.visible and not main.lobby, "оба готовы: гонка началась")
	print("CARS ", main.cars.keys().map(func(id: int) -> String: return "%d:%s" % [mini(id, 2), main.cars[id].model]))
	say(main.me.model == main.model, "еду на выбранной машине")
	main.back_to_lobby.rpc()
	await create_timer(5.0 if hosting else 4.5).timeout
	say(main.me != null, "посреди гонки в лобби не выкидывает")
	main.me.travel = main.LAPS * main.track.length
	await until(func() -> bool: return main.finished.has(my_id.call()) and main.finished.has(pal.call()), "оба финишировали")
	await create_timer(0.5).timeout
	if not hosting:
		main.back_to_lobby.rpc()
	await until(func() -> bool: return main.lobby, "вернулись в лобби")
	await create_timer(0.5).timeout
	say(main.cars.is_empty() and main._agreed.values().count(true) == 0 and main._picks.size() == 2, "после финиша снова лобби, никто не готов")
	if hosting:
		await until(func() -> bool: return main.multiplayer.get_peers().is_empty(), "друг вышел")
		await process_frame
		say(main.lobby and main._picks.size() == 1 and "отключился" in main.hud._note.text, "друг вышел: лобби ждёт дальше")
	print("КОНЕЦ")
	quit()
