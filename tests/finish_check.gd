extends SceneTree
## После финиша: godot --headless --path . --fixed-fps 120 -s tests/finish_check.gd
var fails := 0
var main: Node


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func wait(sec: float) -> void:
	for k in int(sec * 120):
		await physics_frame


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	for win: bool in [true, false]:
		main.model = "w1"
		main.play_solo()
		var me: Car = main.me
		main.clock = 60.0
		await wait(0.05)
		check(me.driver == Car.Driver.PLAYER and not main.hud._results.visible and main.hud._gauges.visible, "новая гонка: рулит игрок, приборы на месте, таблицы нет")
		if not win:
			main.finish.rpc(-1, 59.0)
			main.finish.rpc(-2, 59.5)
		me.travel = main.LAPS * main.track.length
		await wait(1.0)
		check(me.driver == Car.Driver.BOT, "после финиша рулит автопилот")
		check((main.cam.show_t > 0.5) == win, "показ машины: %s" % ("идёт" if win else "только за победу"))
		var rows: Array = main._results()
		check(main.hud._results.visible and rows.size() == 5 and rows[0 if win else 2][5], "таблица: %s" % [rows.map(func(r: Array) -> String: return " ".join(PackedStringArray([r[0], r[1], r[3], r[4]])))])
		var from := me.travel
		await wait(25.0)
		check(me.travel - from > 800.0 and me.driver == Car.Driver.BOT and me.resets == 0, "автопилот проехал ещё %d м" % (me.travel - from))
		check(main.cam.global_position.is_finite() and absf(main.cam.global_position.distance_to(me.global_position)) < 400.0, "камера рядом")
	var shown: PackedStringArray = main.addresses([
		{"addresses": ["127.0.0.1"]}, {"addresses": ["192.168.0.5"]},
		{"addresses": ["100.88.1.2", "fd58:baa6:dead:0:0:0:0:1"]},
		{"addresses": ["100.90.1.2", "fd7a:115c:a1e0:0:0:0:0:7"]}])
	check(shown == PackedStringArray(["192.168.0.5", "100.88.1.2 (VPN, не Tailscale)", "100.90.1.2 (Tailscale)"]), "чужой VPN не подписан как Tailscale: %s" % shown)
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)
