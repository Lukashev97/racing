extends SceneTree
## Соперники и столкновения: godot --headless --path . --fixed-fps 120 -s tests/race_check.gd -- --me=1.0
## --me: сила автопилота вместо игрока (0.85 слабый, 1.1 сильный)
var fails := 0
var main: Node


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func ticks(k: int) -> void:
	for i in k:
		await physics_frame


## Две машины на ровной площадке: наша a и соперник b.
func duel(ax: float, a_dir: float, av: float, az: float, bv: float, nitro: bool) -> Array:
	main.rivals = 1
	if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--car=")):
		main.model = "w1"  # а не та, что сохранена в настройках
	main.play_solo()
	main.clock = 5.0
	var a: Car = main.me
	var b: Car = main.cars[-1]
	for c: Car in [a, b]:
		c.driver = Car.Driver.PLAYER  # без автопилота, клавиши не нажаты
		c.travel = 0.0
	a.place(Transform3D(Basis(Vector3.UP, a_dir), Vector3(ax, -99.4, az)), 0, av)
	b.place(Transform3D(Basis(), Vector3(0, -99.4, 0)), 0, bv)
	if nitro:
		Input.action_press("nitro")
	b.nitro = 0.0
	var hurt := false
	var a_low := av
	for k in 90:
		await physics_frame
		hurt = hurt or b.wrecked
		a_low = minf(a_low, a.speed()) if k > 5 else av
	Input.action_release("nitro")
	return [a, b, hurt, a_low]


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var slab := BoxShape3D.new()
	slab.size = Vector3(3000, 2, 3000)
	main.track._static(slab, Transform3D(Basis(), Vector3(0, -101, 0)))

	# a слева (x<0) поворачивает вправо в b
	var r: Array = await duel(-3.0, -0.03, 60, 0, 60, false)
	check(not r[2] and r[0].global_basis.y.y > 0.98 and r[1].global_basis.y.y > 0.98, "лёгкое касание бортами: обе едут дальше")
	r = await duel(-4.0, -0.2, 60, 0, 60, true)
	check(r[2], "таран в борт с нитро сбивает")
	check(r[3] > 48.0 and not r[0].wrecked, "нападающий не теряет скорость (минимум %.0f км/ч)" % (r[3] * 3.6))
	r = await duel(0.0, 0.0, 70, 14, 45, false)
	check(r[2], "удар сзади на 90 км/ч быстрее сбивает")
	r = await duel(0.0, 0.0, 52, 9, 46, false)
	check(not r[2], "толчок сзади без нитро не сбивает")

	# То же самое, но соперник догоняет игрока.
	for gap: float in [30.0, 14.0]:
		r = await duel(0.3, 0.0, 45, -9, 45 + gap, false)
		check(not r[0].wrecked and r[0].global_basis.y.y > 0.95 and r[0].speed() > 46.0, "игрока сзади на %d км/ч быстрее не сбивает: %d -> %d км/ч" % [gap * 3.6, 162, r[0].speed() * 3.6])

	# Соперник рядом на прямой должен сам решиться на таран, а сбитого пощадить.
	main.rivals = 1
	main.play_solo()
	main.clock = 5.0
	var me: Car = main.me
	var foe: Car = main.cars[-1]
	me.set_physics_process(false)
	me.locked = false
	me.throttle = 0.7
	foe.nitro = 1.0
	foe._ram_cd = 0.0
	me.place(main.track.pose(33, 0), 33, 60)
	foe.place(main.track.pose(32, 4), 32, 60)
	me.travel = 33 * main.track.seg + main.track.length
	foe.travel = me.travel - 4
	var warned := 0
	for k in 420:
		await physics_frame
		me._update_progress(1.0 / 120)
		me.v_pre = me.linear_velocity
		warned += int(foe.ramming())
		if me.wrecked:
			break
	check(me.wrecked, "соперник таранит на прямой, предупреждение %.1f с" % (warned / 120.0))
	check(me.mercy > 10.0, "сбитого не трогают ещё %.0f с" % me.mercy)
	me.set_physics_process(true)

	main.rivals = 4
	main.bot_test = true
	main.play_solo()
	var power := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--me="):
			power = a.get_slice("=", 1).to_float()
	main.me.pace = power
	var laps := []
	var hurt := 0
	var aimed := [0, 0]  # попытки тарана: по игроку и по соперникам
	var busy := {}
	var was := false
	var drift_t := 0
	var near_t := 0
	var total := 0
	var top_tilt := 0
	var overlap := 0
	var swaps := 0
	var last := 0
	var hits := [0]
	for c: Car in main.cars.values():
		c.bumped.connect(func(o: Car, _f: float, _a: bool) -> void: hits[0] += int(o != null))
	var got := {}
	var fought := [0]
	main.pickups.touched.connect(func(id: int, _spot: int) -> void:
		got[id] = got.get(id, 0) + 1
		var c: Car = main.cars[id]
		fought[0] += int(main.cars.values().any(func(o: Car) -> bool: return o != c and o.global_position.distance_to(c.global_position) < 15.0)))
	while main.finished.size() < 5 and main.clock < 220.0:
		await physics_frame
		var list: Array = main.cars.values()
		var lead := 0
		if main.finished.is_empty():
			total += 1
			hurt += int(main.me.wrecked and not was)
			was = main.me.wrecked
			drift_t += int(main.cars[-1].drifting)
			var close := INF
			for id in range(-4, 0):
				close = minf(close, absf(main.cars[id].travel - main.me.travel))
			for id in range(-4, 0):
				var c: Car = main.cars[id]
				if c.ramming() and not busy.get(id, false):
					aimed[0 if c._ram == main.me else 1] += 1
				busy[id] = c.ramming()
			near_t += int(close < 40.0)
			if main.me.travel > (laps.size() + 1) * main.track.length:
				var gaps := range(-4, 0).map(func(id: int) -> int: return roundi(main.cars[id].travel - main.me.travel))
				gaps.sort()
				laps.append(gaps)
		for i in list.size():
			var c: Car = list[i]
			top_tilt += int(c.global_basis.y.y < 0.5 and not c.wrecked)
			if c.travel > list[lead].travel:
				lead = i
			for j in i:
				var off: Vector3 = c.global_position - list[j].global_position
				# Выше полуметра значит на крыше, а не внутри: корпус высотой 0.7 м.
				if not c.ghost and not list[j].ghost and off.length() < 1.2 and absf(off.y) < 0.5:
					overlap += 1
		if lead != last:
			swaps += 1
			last = lead
	var times: Array = main.finished.values()
	times.sort()
	check(times.size() == 5, "все 5 машин финишировали: %s" % [times.map(func(t: float) -> String: return "%.1f" % t)])
	if times.size() == 5:
		check(times[4] - times[0] < 25.0, "гонка плотная: разрыв %.1f с" % (times[4] - times[0]))
	check(overlap == 0, "машины не проходят друг сквозь друга (%d)" % overlap)
	check(top_tilt < 240, "лежат на боку без нокдауна %.1f с" % (top_tilt / 120.0))
	var resets := 0
	for c: Car in main.cars.values():
		resets += c.resets
		check(c.global_position.is_finite(), c.title + " место %d, возвратов %d" % [main._place(main.cars.find_key(c)), c.resets])
	print("  игрок силы %.2f: место %d, отрывы соперников по кругам %s м" % [power, main._place(1), laps])
	print("  соперник ближе 40 м %.0f%% времени, игрока сбили %d раз, Комета в заносе %.0f%% времени" % [100.0 * near_t / total, hurt, 100.0 * drift_t / total])
	check(near_t > total * 0.5, "борьба идёт больше половины гонки")
	check(hurt <= 5, "игрока сбивают не слишком часто")
	print("  попыток тарана: по игроку %d, друг по другу %d" % aimed)
	print("  бустов взято: Вы %d, соперники %s; рядом был конкурент у %d" % [got.get(1, 0), range(-4, 0).map(func(id: int) -> int: return got.get(id, 0)), fought[0]])
	print("  касаний %d, нокдаунов %d, смен лидера %d" % [hits[0], main.knocks, swaps])
	check(resets - main.knocks < 5, "соперники почти не застревают (%d лишних возвратов)" % (resets - main.knocks))
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)
