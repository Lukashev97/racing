extends SceneTree
## Каждая трасса кампании: godot --headless --path . --fixed-fps 120 -s tests/place_check.gd -- --chapter=canyon
## Без --chapter проверяет все. Геометрия, потом два круга гонки автопилотов.
var fails := 0


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chapter="):
			only = a.get_slice("=", 1)
	for ch: int in main.Campaign.CHAPTERS.size():
		var c: GDScript = main.Campaign.CHAPTERS[ch]
		if only in ["", c.ID]:
			await place(main, ch, c)
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)


func place(main: Node, ch: int, c: GDScript) -> void:
	var t0 := Time.get_ticks_msec()
	main.go_to(ch)
	var t: Track = main.track
	print("%s: %d м, построена за %d мс" % [c.ID, t.length, Time.get_ticks_msec() - t0])
	check(t.length > 2200.0 and t.length < 5000.0, "длина круга")
	var tight := 0.0
	var steep := 0.0
	var near := INF
	for i in t.n:
		tight = maxf(tight, absf(t.curv[i]))
		steep = maxf(steep, absf(t.fwd[i].y))
		for k in range(i + 1, t.n):
			if mini(k - i, t.n - k + i) * t.seg > 90.0 and absf(t.pos[i].y - t.pos[k].y) < 9.0:
				near = minf(near, Vector2(t.pos[i].x - t.pos[k].x, t.pos[i].z - t.pos[k].z).length())
	check(1.0 / tight > 28.0, "самый крутой поворот: радиус %d м" % (1.0 / tight))
	check(steep < 0.16, "самый крутой уклон %d%%" % (steep * 100.0))
	check(near > Track.WIDTH + 6.0, "дорога нигде не задевает саму себя: ближе всего %d м" % near)
	for r: Array in c.RAMPS:
		var bend := 0.0
		for k in range(-6, 30):
			bend = maxf(bend, absf(t.curv[posmod(r[0] + k, t.n)]))
		check(bend < 0.0075, "после трамплина %d есть куда сесть (изгиб %.4f)" % [r[0], bend])
	main.bot_test = true
	main.chapter = ch
	main.event = {mode = "race", laps = 2, rivals = [0, 1, 2, 3], about = "", goals = []}
	main._load_garage()
	main._start([1])
	main.me.pace = 1.0
	main._awarded = true  # это не заезд кампании, звёзды не нужны
	var slow := INF
	var low := 0
	while main.finished.size() < 5 and main.clock < 240.0:
		await physics_frame
		if main.clock > 8.0 and not main.finished.has(1):
			slow = minf(slow, main.me.speed())
			low += int(main.me.speed() < 25.0 and not main.me.wrecked)
	check(main.finished.size() == 5, "все пятеро проехали два круга: %s" % [main.finished.values().map(func(x: float) -> String: return "%.1f" % x)])
	check(low < 120, "автопилот нигде не застревал: самая малая скорость %d км/ч" % (slow * 3.6))
	print("  возвратов на трассу: ", main.cars.values().map(func(x: Car) -> int: return x.resets), ", нокдаунов ", main.knocks)
	main.event = {}
	main._clear_cars()
