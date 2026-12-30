extends SceneTree
## Проверка езды без окна: godot --headless --fixed-fps 120 -s tests/drive_check.gd
var fails := 0
var main: Node


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func ticks(k: int) -> void:
	for i in k:
		await physics_frame


func setup(i: int, side: float, speed: float) -> Car:
	var c: Car = main.me
	c.set_physics_process(false)  # управление задаёт тест
	c.locked = false
	c.nitro = 0.5
	c.steer = 0.0
	c.throttle = 1.0
	c.brake = 0.0
	c.want_drift = false
	c.want_nitro = false
	c.place(main.track.pose(i, side), posmod(i, main.track.n), speed)
	await ticks(3)
	return c


## Ровная площадка вдали от трассы.
func pad(speed: float) -> Car:
	var c := await setup(0, 0, 0)
	c.place(Transform3D(Basis(), Vector3(0, -99.4, 0)), 0, speed)
	if c.armor > 0.0:  # осталась с прошлого заезда
		c.armor = 0.0
		c._set_armor(false)
	await ticks(3)
	return c


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var t: Track = main.track
	var slab := BoxShape3D.new()
	slab.size = Vector3(3000, 2, 3000)
	t._static(slab, Transform3D(Basis(), Vector3(0, -101, 0)))
	var tight := 0.0
	var slope := 0.0
	for i in t.n:
		tight = maxf(tight, absf(t.curv[i]))
		slope = maxf(slope, absf(t.fwd[i].y))
	print("трасса: %.0f м, мин. радиус %.0f м, макс. уклон %.0f%%" % [t.length, 1 / tight, slope * 100])
	check(1 / tight > 35.0, "повороты проходимы")

	main.bot_test = true
	main.rivals = 0
	if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--car=")):
		main.model = "w1"  # а не та, что сохранена в настройках
	main.play_solo()
	var c: Car = main.me
	await ticks(400)
	check(absf(c.global_position.y - 0.6) < 0.1 and c.speed() < 0.1, "на старте стоит ровно (y=%.2f)" % c.global_position.y)
	var top := 0.0
	var t100 := -1.0
	while not main.finished.has(1) and main.clock < 260.0:
		await physics_frame
		top = maxf(top, c.speed())
		if t100 < 0 and c.speed() > 27.8:
			t100 = main.clock
	check(main.finished.has(1), "автопилот проехал 3 круга за %.1f с" % main.finished.get(1, -1.0))
	check(c.resets == 0, "без возвратов на трассу (%d)" % c.resets)
	check(top * 3.6 > 320, "максимум %.0f км/ч, разгон до 100 за %.1f с" % [top * 3.6, t100])

	var canyon: Canyon = t.find_children("*", "Node3D", false, false).filter(func(x: Node) -> bool: return x is Canyon)[0]
	var low := INF
	for i in t.n:
		for side: float in [-10.0, -5.0, 0.0, 5.0, 10.0]:
			# Высота самой сетки: между её узлами рельеф идёт по прямой.
			var q := t.pos[i] + t.right[i] * side
			var cell := Vector2(floorf(q.x / Canyon.CELL), floorf(q.z / Canyon.CELL)) * Canyon.CELL
			for c4: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var node := cell + c4 * Canyon.CELL
				low = minf(low, q.y - canyon.height(node.x, node.y))
	check(low > 0.0, "рельеф нигде не выше дороги, запас %.2f м" % low)
	var blocked := 0
	for mi in canyon.find_children("*", "MeshInstance3D", false, false):
		for f3: Vector3 in mi.mesh.get_faces():
			var i := t.nearest(f3) if canyon.road_at(f3.x, f3.z).x < 12.0 else -1
			if i >= 0:
				var d: Vector3 = f3 - t.pos[i]
				blocked += int(absf(d.dot(t.right[i])) < 10.5 and d.dot(t.up[i]) > 0.0 and d.dot(t.up[i]) < 9.0)
	check(blocked == 0, "проезд под арками свободен: лишних точек %d" % blocked)
	var g: Control = main.hud._gauges
	var box := Rect2(Vector2.ZERO, g.MAP).grow(-10.0)
	check(Array(g._path).all(func(q: Vector2) -> bool: return box.has_point(q)), "трасса целиком помещается на миникарте")
	check(g.on_map(t.pos[10]).y < g.on_map(t.pos[0]).y, "старт на карте смотрит вверх")
	check(is_equal_approx(g.dial_angle(99999.0), g.START + g.SWEEP) and g.dial_angle(0.0) == g.START, "стрелка не выходит за шкалу")
	c = await setup(-20, 0, 60)
	c.want_nitro = true
	c.nitro = 1.0
	await ticks(300)
	check(c.speed() > 85.0, "нитро разгоняет выше обычного предела: %.0f км/ч" % (c.speed() * 3.6))

	for boost: bool in [false, true]:
		c = await pad(0)
		c.nitro = 1.0
		c.want_nitro = boost
		var marks := {100: 0.0, 200: 0.0, 280: 0.0}
		for k in 3600:
			await physics_frame
			for m: int in marks:
				if marks[m] == 0.0 and c.speed() * 3.6 >= m:
					marks[m] = (k + 1) / 120.0
		print("  разгон, нитро=%s: до 100 за %.1f с, до 200 за %.1f с, до 280 за %.1f с" % [boost, marks[100], marks[200], marks[280]])
		check(marks[100] > (1.3 if boost else 2.4) and marks[100] < 3.5, "разгон быстрый, но не мгновенный")
	for kmh: int in [150, 290]:
		c = await pad(kmh / 3.6)
		var from := c.linear_velocity
		for k in 120:
			c.steer = move_toward(c.steer, 1.0, Car.STEER_IN / 120.0)
			await physics_frame
		var deg := rad_to_deg(from.angle_to(c.linear_velocity))
		print("  руль на %d км/ч: %.0f град за первую секунду" % [kmh, deg])
		if kmh == 290:
			check(deg > 30.0, "на большой скорости руль острый")

	# Занос и обычный поворот на ровном месте: сравниваем, насколько повернул вектор скорости.
	var turned := {}
	for drift: bool in [false, true]:
		c = await pad(55)
		var v0 := c.linear_velocity
		c.steer = 1.0
		c.want_drift = drift
		var worst := 0.0
		for k in 96:
			await physics_frame
			worst = maxf(worst, absf(c.slip))
		turned[drift] = rad_to_deg(v0.angle_to(c.linear_velocity))
		print("  занос=%s: поворот %.0f град, угол скольжения до %.0f град, скорость %.0f -> %.0f" % [drift, turned[drift], rad_to_deg(worst), v0.length() * 3.6, c.speed() * 3.6])
		if drift:
			check(c.drifting and worst > 0.3 and worst < 1.0, "занос держится")
			check(c.speed() > 45.0, "в заносе скорость сохраняется")
			c.steer = 0.0
			c.want_drift = false
			await ticks(100)
			check(not c.drifting and absf(c.slip) < 0.09, "выход из заноса ровный (%.1f град)" % rad_to_deg(c.slip))
	check(turned[true] > turned[false] * 1.15, "занос поворачивает круче обычной езды")

	# x=5.5: по центру трамплина, x=2.2: одной стороной по краю
	for x: float in [main.track.chapter.RAMPS[0][1], 2.2]:
		c = await setup(0, 0, 0)
		c.place(Transform3D(Basis(), Vector3(x, 0.6, 110)), 10, 70)
		var air := 0
		var peak := 0.0
		var lean := 1.0
		for k in 330:
			await physics_frame
			air += int(not c.grounded)
			peak = maxf(peak, c.global_position.y)
			lean = minf(lean, c.global_basis.y.y)
		print("  трамплин x=%.1f: %.2f с в воздухе, высота %.1f м, наклон до %.0f град" % [x, air / 120.0, peak, rad_to_deg(acos(lean))])
		if x > 5.0:
			check(air > 60 and peak > 3.0, "прыжок получается")
		check(c.global_basis.y.y > 0.95 and c.grounded and c.speed() > 60.0, "приземлился на колёса и едет дальше")

	c = await setup(10, 0, 80)
	c.steer = 0.7
	var out := 0.0
	for k in 360:
		await physics_frame
		var i := t.nearest(c.global_position)
		out = maxf(out, absf((c.global_position - t.pos[i]).dot(t.right[i])))
	check(out < Track.WIDTH / 2 and c.global_basis.y.y > 0.8, "стена держит на 290 км/ч (до %.1f м от центра), дальше %.0f км/ч" % [out, c.speed() * 3.6])
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)
