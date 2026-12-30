extends SceneTree
## Бусты: godot --headless --path . --fixed-fps 120 -s tests/boost_check.gd
var fails := 0
var main: Node


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func wait(sec: float) -> void:
	for k in int(sec * 120):
		await physics_frame


func put(c: Car, i: int, side: float, speed: float) -> void:
	c.place(main.track.pose(i, side, 0.62), posmod(i, main.track.n), speed)
	c.wrecked = false


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.rivals = 1
	main.model = "w1"
	main.play_solo()
	main.clock = 5.0
	var me: Car = main.me
	var foe: Car = main.cars[-1]
	foe.aggression = 0.0
	foe.bot_nitro = false
	put(foe, main.track.n / 2, 0.0, 0.0)
	var spots: Array = main.pickups.spots
	var kinds := {}
	for s: Dictionary in spots:
		kinds[s.kind] = s
	check(spots.size() == 8, "бустов на круге: %d" % spots.size())

	var s: Dictionary = kinds[Pickups.NITRO]
	put(me, s.i - 5, s.side, 40.0)
	await wait(0.05)
	me.nitro = 0.2
	await wait(0.7)
	check(me.nitro > 0.45 and me.nitro < 0.6, "баллон: нитро 20%% -> %d%%" % roundi(me.nitro * 100))
	check(not s.node.visible, "подобранный буст исчез")
	await wait(5.0)
	check(s.node.visible, "и вернулся")

	s = kinds[Pickups.ARMOR]
	var light := me.mass
	put(me, s.i - 5, s.side, 40.0)
	await wait(0.75)
	check(me.armor > 4.0 and me.mass > light * 1.4 and me._shield.visible, "щит: броня %.1f с, масса %d -> %d кг" % [me.armor, light, me.mass])
	put(foe, me.idx, me.lateral() + (2.4 if me.lateral() < 0.0 else -2.4), 0.0)
	await wait(0.02)
	main._bumped(me, 60.0, true, -1)
	check(not me.wrecked, "в броне таран не сбивает")
	main._bumped(null, 60.0, false, 1)
	check(not me.wrecked, "и стена тоже")
	await wait(5.0)
	check(me.armor <= 0.0 and is_equal_approx(me.mass, light) and not me._shield.visible, "броня кончилась, масса прежняя")
	put(foe, me.idx, me.lateral() + (2.4 if me.lateral() < 0.0 else -2.4), 0.0)
	await wait(0.02)
	main._bumped(me, 60.0, true, -1)
	check(me.wrecked, "без брони тот же удар сбивает")

	await wait(0.1)
	for r: Array in main.track.chapter.RAMPS:
		var line := ""
		var bad := ""
		for speed: float in [40.0, 80.0, 108.0]:
			put(me, r[0] - 5, r[1], speed)
			me.resets = 0
			me.armor = 0.0
			me.nitro = 0.0
			me.turbo = 0.0
			var top := 0.0
			var high := 0.0
			var used := false
			for k in 360:
				await physics_frame
				top = maxf(top, me.speed())
				high = maxf(high, (me.global_position - main.track.pos[me.idx]).y)
				used = used or me.turbo > 0.0
			line += "  %d -> %d км/ч, %.1f м" % [speed * 3.6, top * 3.6, high]
			if not used or top < minf(speed + 5.0, 108.0) or high < 2.0 or me.resets > 0 or me.wrecked or absf(me.lateral()) > 10.0:
				bad += " на %d км/ч" % (speed * 3.6)
		check(bad == "", "трамплин %d:%s%s" % [r[0], line, ", не вышло" + bad if bad else ""])
	# Приземлились сопернику на крышу: он сбит, а в броне нет.
	for shield: bool in [false, true]:
		put(foe, 30, 0.0, 60.0)
		foe.mercy = 0.0
		foe.armor = 0.0
		if shield:
			foe.give(Pickups.ARMOR)
		put(me, 30, 0.3, 60.0)
		me.place(main.track.pose(30, 0.3, 3.0), 30, 60.0)
		var hit := false
		for k in 120:
			await physics_frame
			hit = hit or foe.wrecked
		check(hit != shield and not me.wrecked, "прыжок на крышу: %s" % ("броня спасла" if shield else "соперник сбит"))
	# А соперник, упавший на игрока, пролетает сквозь него.
	me.armor = 0.0
	put(me, 30, 0.0, 60.0)
	put(foe, 30, 0.3, 60.0)
	foe.place(main.track.pose(30, 0.3, 3.0), 30, 60.0)
	var hurt := false
	for k in 240:
		await physics_frame
		hurt = hurt or me.wrecked
	check(not hurt and foe.global_position.y - me.global_position.y < 0.5, "соперник упал на крышу игрока: не сбил и не остался на ней")
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)
