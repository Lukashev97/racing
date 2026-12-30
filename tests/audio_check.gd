extends SceneTree
## Звук без колонок: пишет 22 секунды гонки и меряет громкость.
## godot --headless --path . -s tests/audio_check.gd -- --out=/папка
var fails := 0


func check(ok: bool, text: String) -> void:
	print("  ok    " if ok else "  FAIL  ", text)
	fails += int(not ok)


func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	AudioServer.set_bus_volume_linear(0, 1.0)
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	main.bot_test = true
	if not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--car=")):
		main.model = "w1"  # а не та, что сохранена в настройках
	main.play_solo()
	rec.set_recording_active(true)
	var au: Node = main.me.audio
	var t0 := Time.get_ticks_msec()
	var next := 0
	var note := []
	var worst_gap := 99.0
	var last_shift := 0.0
	var shifts := 0
	var top_rpm := 0.0
	var knocked := false
	while Time.get_ticks_msec() - t0 < 22000:
		await physics_frame
		var t := (Time.get_ticks_msec() - t0) / 1000.0
		top_rpm = maxf(top_rpm, au.rpm)
		if au.shifts != shifts:
			shifts = au.shifts
			worst_gap = minf(worst_gap, t - last_shift)
			last_shift = t
		if t > 18.0 and not knocked:
			knocked = true
			if main.me.global_position.distance_to(main.cars[-1].global_position) < 40:
				main.knock.rpc(1, -1, Vector3(4, 0, 0))
			else:
				main.me.wreck(Vector3(4, 0, 0))
		if t >= next:
			next += 1
			note.append("%3.0f км/ч, передача %d, %4.0f об%s%s%s" % [main.me.speed() * 3.6, au.gear + 1, au.rpm, ", занос" if main.me.drifting else "", ", нитро" if main.me.nitro_on else "", ", авария" if main.me.wrecked else ""])
	rec.set_recording_active(false)
	var wav := rec.get_recording()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			wav.save_to_wav(a.get_slice("=", 1).path_join("race.wav"))
	var data := wav.data
	var step := wav.mix_rate * (4 if wav.stereo else 2)
	var peak := 0.0
	var loud := []
	for s in mini(note.size(), data.size() / step):
		var sum := 0.0
		var count := 0
		for i in range(s * step, (s + 1) * step - 3, 12):
			var v := data.decode_s16(i) / 32768.0
			sum += v * v
			count += 1
			peak = maxf(peak, absf(v))
		loud.append(linear_to_db(maxf(sqrt(sum / count), 0.00001)))
		print("  %2d с  %5.1f дБ  %s" % [s, loud[-1], note[s]])
	check(loud.size() >= 20, "звук записан")
	check(peak < 0.99, "перегруза нет, пик %.2f" % peak)
	if loud.size() >= 18:
		check(loud.slice(6, 18).min() > -34.0 and loud.max() < -8.0, "громкость ровная: от %.0f до %.0f дБ" % [loud.slice(6, 18).min(), loud.max()])
	check(shifts >= 5 and worst_gap > 0.11, "передач переключено %d, самый короткий промежуток %.2f с" % [shifts, worst_gap])
	check(top_rpm < 9300.0, "обороты до %.0f" % top_rpm)
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(fails)
