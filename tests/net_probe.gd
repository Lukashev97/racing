extends SceneTree
## Одна сторона сетевой проверки, запускается из net_check.py.
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--as="):  # притвориться другой версией
			ProjectSettings.set_setting("application/config/version", a.get_slice("=", 1))
	create_timer(30.0).timeout.connect(quit)
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	var hosting := "--host" in OS.get_cmdline_user_args()
	var k := 0
	var knocks := 0
	var takes := 0
	var fired := false
	var started := false
	var quit_at := 0.0
	while true:
		await physics_frame
		k += 1
		if "--versions" in OS.get_cmdline_user_args():
			var text: String = main.hint + main.hud.status.text
			if "разные" in text or main.cars.size() == 6:
				print("VERSIONS ", text)
				await create_timer(0.5).timeout
				quit()
				return
			continue
		if main.lobby and main._picks.size() == 2 and not main._agreed.get(main.multiplayer.get_unique_id(), false):
			main.set_ready(true)
		if main.cars.size() == 6:
			if not started:
				print("CARS ", main.cars.keys().map(func(id: int) -> String: return "%s:%s:%s" % [mini(id, 2), main.cars[id].model, main.cars[id].paint]))
			started = true
			knocks = main.knocks
			takes = main.takes
			# По нокдауну с каждой стороны: друг сбивает соперника, потом хост сбивает друга.
			var pal: int = main.multiplayer.get_peers()[0] if hosting else main.multiplayer.get_unique_id()
			var near := -1
			for id: int in main.cars:
				if id < 0 and main.cars[id].global_position.distance_to(main.cars[pal].global_position) < main.cars[near].global_position.distance_to(main.cars[pal].global_position):
					near = id
			if not fired and main.clock > (7.0 if hosting else 3.0) and main.cars[near].global_position.distance_to(main.cars[pal].global_position) < 30.0:
				fired = true
				var by := near if hosting else pal
				var victim := pal if hosting else near
				main.knock.rpc(by, victim, Vector3(5, 0, 0))
			if k % 4 == 0:
				for id: int in main.cars:
					var c: Car = main.cars[id]
					var p := c.global_position
					print("P %.4f %d %d %.3f %.3f %.3f %.2f %.1f" % [Time.get_unix_time_from_system(), id, int(c.driver != Car.Driver.REMOTE), p.x, p.y, p.z, main.clock, c.speed()])
		if hosting and started and main.clock > 14.0:
			print("RTT %.0f KNOCKS %d TAKES %d" % [main.rtt * 1000, knocks, main.takes])
			quit()
			return
		if not hosting and started and main.me == null:
			print("RTT %.0f KNOCKS %d TAKES %d MENU %s" % [main.rtt * 1000, knocks, takes, main.hud.status.text])
			quit()
			return
