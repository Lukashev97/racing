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
	check(spots.size() == 15, "бустов на круге: %d" % spots.size())

	var s: Dictionary = kinds[Pickups.NITRO]
	put(me, s.i - 5, s.side, 40.0)
	await wait(0.05)
	me.nitro = 0.2
	await wait(0.7)
	check(me.nitro > 0.45 and me.nitro < 0.6, "баллон: нитро 20%% -> %d%%" % roundi(me.nitro * 100))
	check(not s.node.visible, "подобранный буст исчез")
	await wait(1.5)
	check(s.node.visible, "и вернулся")

	s = kinds[Pickups.ARMOR]
	var light := me.mass
	put(me, s.i - 5, s.side, 40.0)
	await wait(0.75)
	check(me.armor > 6.0 and me.mass > light * 1.4 and me._shield.visible, "щит: броня %.1f с, масса %d -> %d кг" % [me.armor, light, me.mass])
	put(foe, me.idx - 3, me.lateral(), 0.0)
	await wait(0.02)
	main._bumped(me, 60.0, true, -1)
	check(not me.wrecked, "в броне таран не сбивает")
	main._bumped(null, 60.0, false, 1)
	check(not me.wrecked, "и стена тоже")
	await wait(8.0)
	check(me.armor <= 0.0 and is_equal_approx(me.mass, light) and not me._shield.visible, "броня кончилась, масса прежняя")
	put(foe, me.idx - 3, me.lateral(), 0.0)
	await wait(0.02)
	main._bumped(me, 60.0, true, -1)
	check(me.wrecked, "без брони тот же удар сбивает")

	await wait(0.1)
	for speed: float in [40.0, 80.0, 108.0]:
		put(me, int((150.0 - 60.0) / main.track.seg), 5.5, speed)
		me.resets = 0
		me.armor = 0.0
		me.nitro = 0.0
		me.turbo = 0.0
		var top := 0.0
		var high := 0.0
		var used := false
		for k in 480:
			await physics_frame
			top = maxf(top, me.speed())
			high = maxf(high, me.global_position.y)
			used = used or me.turbo > 0.0
		check(used and top > minf(speed + 5.0, 108.0) and me.resets == 0 and not me.wrecked and absf(me.lateral()) < 10.0,
			"трамплин на %d км/ч: до %d км/ч, высота %.1f м, сел на дорогу" % [speed * 3.6, top * 3.6, high])
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)
