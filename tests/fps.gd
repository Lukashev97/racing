extends SceneTree
## Частота кадров по секундам: godot --path . -s tests/fps.gd
func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.bot_test = true
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for n: int in [0, 4]:
		main.rivals = n
		main.play_solo()
		main.clock = 0.0
		for sec in 7:
			var f0 := Engine.get_frames_drawn()
			var t0 := Time.get_ticks_usec()
			var worst := 0
			var gpu := 0.0
			var cpu := 0.0
			var last := t0
			while Time.get_ticks_usec() - t0 < 1000000:
				await process_frame
				var now := Time.get_ticks_usec()
				worst = maxi(worst, now - last)
				last = now
				gpu = maxf(gpu, RenderingServer.viewport_get_measured_render_time_gpu(vp))
				cpu = maxf(cpu, RenderingServer.viewport_get_measured_render_time_cpu(vp))
			print("соперников %d, секунда %d: %d кадров/с, худший кадр %.0f мс | макс: видеокарта %.1f, рендер %.1f, физика %.1f, скрипты %.1f мс" % [n, sec, Engine.get_frames_drawn() - f0, worst / 1000.0, gpu, cpu, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000])
	print("окно %s, 3D рисуется в %.0f%%, режим %d" % [root.size, root.scaling_3d_scale * 100, root.mode])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a.get_slice("=", 1).path_join("mode_%d_race.png" % root.mode))
			main.to_menu()
			await create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a.get_slice("=", 1).path_join("mode_%d_menu.png" % root.mode))
	quit()
