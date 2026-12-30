extends SceneTree
## Кадры игры в папку: godot --path . -s tests/shots.gd -- --out=/папка
var out := "user://"


func snap(title: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(title + ".png"))


func wait(sec: float) -> void:
	await create_timer(sec).timeout


func fps(label: String) -> void:
	var f0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_msec()
	await wait(2.0)
	print("%s: %.0f кадров/с, физика %.1f мс из 8.3, отрисовка: %.1f мс" % [label, (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t0),
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0])


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.get_slice("=", 1)
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await wait(1.0)
	await snap("1_menu")
	main.play_solo()
	await wait(1.0)
	await snap("2_start")
	main.clock = 1.0
	Input.action_press("gas")
	await wait(3.5)
	await snap("3_pack")
	await fps("в группе")
	var b: Car = main.cars[-2]
	main.me.nitro = 1.0
	main.me.place(main.track.pose(b.idx - 1, b.lateral() - 3.2), b.idx - 1, b.speed() + 3.0)
	Input.action_press("nitro")
	Input.action_press("right")
	for k in 90:
		await physics_frame
		if main.knocks > 0:
			break
	print("нокдаун: ", main.knocks)
	Input.action_release("right")
	await wait(0.12)
	await snap("4_hit")
	await wait(0.35)
	await snap("5_knock")
	Input.action_release("nitro")
	await fps("после")
	# Соперник готовит таран: метка над ним краснеет.
	var foe: Car = main.cars[-3]
	main.me.mercy = 0.0
	main.me.place(main.track.pose(33, -2), 33, 60.0)
	foe.place(main.track.pose(34, 2.5), 34, 60.0)
	foe.nitro = 1.0
	foe._ram_cd = 0.0
	for k in 300:
		await physics_frame
		if foe._ram_ready > 0.1:
			break
	await snap("6_ram")
	print("таран: ", foe.ramming())
	quit()
