extends SceneTree
## Характер машин: godot --headless --path . --fixed-fps 120 -s tests/cars_check.gd
## Автопилот каждой машины едет два круга один. Внутри класса машины разные, но выбирать можно любую;
## следующий класс быстрее прошлого.
var fails := 0


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func _initialize() -> void:
	var track := Track.new()
	root.add_child(track)
	track.ramps.clear()  # без ускорения: иначе быстрее та, что случайно заденет трамплин
	var cars := {}
	var laps := {}
	var hundred := {}
	var top := {}
	var drift := {}
	var time := 0.0
	for m in Specs.ORDER:
		var c := Car.new()
		c.track = track
		c.driver = Car.Driver.BOT
		c.model = m
		c.transform = track.pose(0, 0.0, 0.62)
		root.add_child(c)
		c.collision_layer = 0
		c.collision_mask = 1  # сквозь друг друга
		c._ghost_t = INF
		c.locked = false
		cars[m] = c
		top[m] = 0.0
		drift[m] = 0.0
	while laps.size() < cars.size() and time < 180.0:
		await physics_frame
		time += 1.0 / 120.0
		for m: String in cars:
			var c: Car = cars[m]
			top[m] = maxf(top[m], c.speed())
			if laps.has(m):
				continue
			drift[m] += float(c.drifting) / 120.0
			if not hundred.has(m) and c.speed() > 55.6:
				hundred[m] = time
			if c.travel > track.length * 2.0:
				laps[m] = time
	for m: String in cars:
		print("  %-8s два круга %.1f с, до 200 за %.1f с, максимум %.0f км/ч, в заносе %.1f с, возвратов %d" % [m, laps.get(m, INF), hundred.get(m, INF), top[m] * 3.6, drift[m], cars[m].resets])
		check(cars[m].resets == 0, m + " едет без возвратов")
	check(laps.size() == cars.size(), "все доехали")
	if laps.size() == cars.size():
		var was := INF
		for from in range(0, Specs.ORDER.size(), Specs.CLASS):
			var row := Specs.ORDER.slice(from, from + Specs.CLASS)
			var of := func(what: Dictionary) -> Array: return row.map(func(m: String) -> float: return what[m])
			var t: Array = of.call(laps)
			var mean: float = t.reduce(func(a: float, b: float) -> float: return a + b) / t.size()
			var name := "класс %d: " % (from / Specs.CLASS + 1)
			check(t.max() / t.min() < 1.035, name + "разница по кругу %.1f%%, выбирать можно любую" % ((t.max() / t.min() - 1.0) * 100.0))
			check(of.call(top).max() / of.call(top).min() > 1.015, name + "скорость разная")
			check(of.call(hundred).max() / of.call(hundred).min() > 1.05, name + "разгон разный")
			check(mean < was * 0.985, name + "в среднем %.1f с, быстрее прошлого" % mean)
			was = mean
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок %d" % fails)
	quit(fails)
