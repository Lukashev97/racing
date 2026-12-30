extends SceneTree
# Перевод полный: каждая русская надпись в коде есть в scripts/lang.gd, в английском меню нет русских букв.
const Lang := preload("res://scripts/lang.gd")
var fails := 0


func check(ok: bool, what: String) -> void:
	print("  ok    " if ok else "  FAIL  ", what)
	fails += int(not ok)


func seen(node: Node, rus: RegEx, out: Array) -> void:
	for c in node.get_children():
		if c is Control:
			var t: String = c.text if "text" in c else ""
			if c is LineEdit:
				t = c.placeholder_text
			if rus.search(c.atr(t)):
				out.append(c.atr(t))
		seen(c, rus, out)


func _initialize() -> void:
	var literal := RegEx.create_from_string("\"((?:[^\"\\\\\\n]|\\\\.)*)\"|#.*")
	var rus := RegEx.create_from_string("[А-Яа-яЁё]")
	var spec := RegEx.create_from_string("%[+0-9.]*[a-z%]")
	var used := {}
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "lang.gd":
			for m in literal.search_all(FileAccess.get_file_as_string("res://scripts/" + f)):
				var t := m.get_string(1).c_unescape()
				if rus.search(t) and t != "Русский":  # подсказка флага: язык на нём самом
					used[t] = f
	var EN: Dictionary = Lang.EN.duplicate()
	for c: GDScript in Lang.Campaign.CHAPTERS:
		check(c.EVENTS.size() == Lang.Campaign.EVENTS and c.EVENTS[-1].has("boss"), "%s: заездов сколько надо, последний с боссом" % c.TITLE)
		EN.merge(c.EN)
		used[c.TITLE] = c.ID
		for e: Dictionary in c.EVENTS:
			for t: String in [e.title, e.about] + e.goals.map(func(g: Array) -> String: return g[2]):
				used[t] = c.ID
	check(used.size() > 80, "надписей в коде: %d" % used.size())
	check(used.keys().filter(func(t: String) -> bool: return not t in EN).is_empty(), "без перевода: %s" % [used.keys().filter(func(t: String) -> bool: return not t in EN)])
	check(EN.keys().filter(func(t: String) -> bool: return not t in used).is_empty(), "лишние переводы: %s" % [EN.keys().filter(func(t: String) -> bool: return not t in used)])
	for t: String in EN:
		var a := spec.search_all(t).map(func(m: RegExMatch) -> String: return m.get_string())
		var b := spec.search_all(EN[t]).map(func(m: RegExMatch) -> String: return m.get_string())
		if a != b or rus.search(EN[t]):
			check(false, "подстановки или русские буквы: " + EN[t])

	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_language("ru")
	main.hud.show_mode(false)
	check(main.hud._first.atr(main.hud._first.text) == "Кампания", "русский: английский не подставляется как запасной")
	main.set_language("en")
	main.hud.show_seats([["Вы", "McLaren W1", true], ["Друг", "ещё не подключился", null]], "")
	main.hud.show_results([["1", "Комета", "McLaren W1", "едет", "", false]])
	var left := []
	seen(main.hud, rus, left)
	check(left.is_empty(), "в английском интерфейсе не осталось русского: %s" % [left])
	main.hud._first.grab_focus()
	var ev := InputEventAction.new()
	ev.action = "ui_right"
	ev.pressed = true
	var before: String = main.model
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	check(main.model != before and main.hud._first.has_focus(), "вправо в меню меняет машину, а не прыгает на флаг")
	root.size = Vector2i(1920, 1080)
	var updater: Node = main.hud._main.find_children("*", "HTTPRequest", true, false)[0].get_parent()
	updater._found = {version = "0.0.0", notes = "Русский текст. ".repeat(14) + "\n\n" + "English text. ".repeat(14)}
	for locale: String in ["en", "ru"]:
		main.set_language(locale)
		updater._show(updater.Step.READY, "Версия %s скачана, включится при следующем запуске\n%s", ["0.0.0", &"notes"])
		check(("English" in updater._status.text) == (locale == "en") and ("Русский" in updater._status.text) == (locale == "ru"), "%s: описание обновления на своём языке" % locale)
		for i in 3:
			await process_frame
		var box: Control = main.hud._first.get_parent()
		check(box.size.y <= root.get_visible_rect().size.y, "%s: меню помещается на экран 16:9: %d из %d" % [locale, box.size.y, root.get_visible_rect().size.y])
	main.set_language("ru")
	left.clear()
	seen(main.hud, rus, left)
	check(left.size() > 25, "обратно на русский: русских надписей %d" % left.size())
	print("ИТОГ: ", "всё в порядке" if fails == 0 else "ошибок: %d" % fails)
	quit(int(fails > 0))
