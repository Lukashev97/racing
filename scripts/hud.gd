extends CanvasLayer
## Интерфейс гонки и главное меню.

signal solo
signal host
signal join(address: String)
signal fullscreen
signal graphics
signal car_step(step: int)
signal ready_toggled
signal leave
signal language(locale: String)
signal campaign
signal event_chosen(id: int)
signal chapter_step(step: int)

const Lang := preload("res://scripts/lang.gd")

const Campaign := preload("res://scripts/campaign.gd")
const YELLOW := Color(1.0, 0.85, 0.1)

var menu: Control
var race: Control
var status: Label
var address: LineEdit
var volume: HSlider
var _flags := {}
var _mode: Button
var _graphics: Button
var _board: Label
var _place: Label
var _lap: Label
var _drift: Label
var _big: Label
var _hint: Label
var _gauges: Control
var _boost: Label
var _results: PanelContainer
var _table: GridContainer
var _rows := []
var _boost_text := ""
var _boost_left := 0.0
var _drift_left := 0.0
var _main: Control
var _first: Button
var _lobby: Control
var _seats := []  # строки лобби: [имя и машина, готовность]
var _note: Label
var _agreed: Button
var _car_title: Label
var _car_note: Label
var _car_lock: Label  # как открыть машину
var _car_author: Label
var _car_bars := {}
var _campaign: Control
var _events := []  # кнопки заездов, у каждой ряд звёзд
var _stars_total: Label
var _chapter_title: Label
var _chapter := 0
var _about: Label
var _about_goals: VBoxContainer
var _goals: VBoxContainer


## Звезда рисуется сама: в шрифте её может не быть.
class Star extends Control:
	var state := 0:
		set(v):
			state = v
			queue_redraw()

	func _init(px: float) -> void:
		custom_minimum_size = Vector2(px, px)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var p := PackedVector2Array()
		var r := size.x / 2.0
		for k in 10:
			p.append(size / 2.0 + Vector2.from_angle(-PI / 2.0 + k * PI / 5.0) * r * (1.0 if k % 2 == 0 else 0.45))
		draw_colored_polygon(p, YELLOW if state > 0 else Color(1, 1, 1, 0.22) if state == 0 else Color(0.8, 0.2, 0.15, 0.8))


func _ready() -> void:
	race = _full()
	_place = _label(race, 34, Control.PRESET_TOP_LEFT, Vector2(40, 24))
	_board = _label(race, 20, Control.PRESET_TOP_LEFT, Vector2(42, 78))
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lap = _label(race, 30, Control.PRESET_TOP_RIGHT, Vector2(-40, 24))
	_drift = _label(race, 30, Control.PRESET_CENTER_RIGHT, Vector2(-60, -120))
	_big = _label(race, 110, Control.PRESET_CENTER, Vector2(0, -130))
	_hint = _label(race, 24, Control.PRESET_CENTER_BOTTOM, Vector2(0, -80))
	_build_results()
	_goals = VBoxContainer.new()
	race.add_child(_goals)
	_goals.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_goals.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_goals.offset_left = -40.0
	_goals.offset_right = -40.0
	_goals.offset_top = 122.0
	_boost = _label(race, 30, Control.PRESET_CENTER_BOTTOM, Vector2(400, -120))
	_gauges = preload("res://scripts/gauges.gd").new()
	race.add_child(_gauges)
	_build_menu()


func _full() -> Control:
	var c := Control.new()
	add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _label(parent: Control, size: int, preset: Control.LayoutPreset, offset: Vector2) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", YELLOW)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	l.set_anchors_preset(preset)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if preset in [Control.PRESET_TOP_RIGHT, Control.PRESET_CENTER_RIGHT]:
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	elif preset == Control.PRESET_TOP_LEFT:
		l.grow_horizontal = Control.GROW_DIRECTION_END
	l.offset_left = offset.x
	l.offset_right = offset.x
	l.offset_top = offset.y
	l.offset_bottom = offset.y
	return l


func _build_menu() -> void:
	menu = _full()
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.62)
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 700.0
	var box := _column("RACING")
	_main = box.get_parent()
	_build_flags(box)
	_first = _button(box, "Кампания", func() -> void: campaign.emit())
	_button(box, "Ехать одному", func() -> void: solo.emit())
	_button(box, "Создать игру для друга", func() -> void: host.emit())
	address = LineEdit.new()
	address.placeholder_text = "IP-адрес друга"
	address.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.add_theme_font_size_override("font_size", 22)
	address.text_submitted.connect(func(t: String) -> void: join.emit(t))
	box.add_child(address)
	_button(box, "Подключиться", func() -> void: join.emit(address.text))
	var pair := HBoxContainer.new()
	box.add_child(pair)
	_mode = _button(pair, "", func() -> void: fullscreen.emit())
	_graphics = _button(pair, "", func() -> void: graphics.emit())
	for b: Button in [_mode, _graphics]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 21)
	var row := HBoxContainer.new()
	box.add_child(row)
	var name_label := Label.new()
	name_label.text = "Громкость"
	name_label.add_theme_font_size_override("font_size", 19)
	row.add_child(name_label)
	volume = HSlider.new()
	volume.max_value = 1.0
	volume.step = 0.05
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_theme_constant_override("separation", 16)
	row.add_child(volume)
	_button(box, "Выйти из игры", func() -> void: get_tree().quit())
	box.add_child(preload("res://scripts/updater.gd").new())
	status = _label(box, 20, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var keys := _label(box, 18, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	keys.add_theme_color_override("font_color", Color(0.85, 0.87, 0.9))
	keys.text = "Влево и вправо: выбрать машину\nWASD или стрелки: езда\nПробел в повороте: занос    Shift: нитро\nR: вернуться на трассу    Enter: рестарт    Esc: меню    F: экран    M: звук\n\nГеймпад: RT газ, LT тормоз, X занос, A нитро, Y возврат\nСиний баллон: нитро    Зелёный щит: броня    Трамплин: ускорение"
	_first.grab_focus()
	_build_lobby()
	_build_campaign()
	_build_garage()


func _build_flags(box: Control) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	box.move_child(row, 0)
	box.get_child(1).reparent(row)  # в одной строке с названием: на экране 16:9 меню и так во всю высоту
	for locale: String in Lang.FLAGS:
		var b := _button(row, "", func() -> void: language.emit(locale))
		b.icon = Lang.flag(locale)
		b.expand_icon = true
		b.custom_minimum_size = Vector2(72, 50)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.tooltip_text = {"ru": "Русский", "en": "English"}[locale]
		_flags[locale] = b


## Выбранный флаг яркий и в жёлтой рамке.
func show_language(locale: String) -> void:
	for key: String in _flags:
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color(1, 1, 1, 0.08)
		frame.set_corner_radius_all(6)
		frame.set_content_margin_all(5)
		frame.set_border_width_all(3 if key == locale else 0)
		frame.border_color = YELLOW
		for state in ["normal", "hover", "pressed"]:
			_flags[key].add_theme_stylebox_override(state, frame)
		_flags[key].self_modulate.a = 1.0 if key == locale else 0.55


## Столбик по центру тёмной полосы слева.
func _column(heading: String) -> VBoxContainer:
	var center := CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	center.offset_right = 700.0
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.custom_minimum_size.x = 460
	center.add_child(box)
	_label(box, 64, Control.PRESET_TOP_LEFT, Vector2.ZERO).text = heading
	return box


func _build_lobby() -> void:
	var box := _column("ЛОББИ")
	_lobby = box.get_parent()
	_lobby.hide()
	for k in 2:
		var panel := PanelContainer.new()
		var back := StyleBoxFlat.new()
		back.bg_color = Color(1, 1, 1, 0.08)
		back.set_corner_radius_all(10)
		back.set_content_margin_all(14)
		panel.add_theme_stylebox_override("panel", back)
		box.add_child(panel)
		var row := HBoxContainer.new()
		panel.add_child(row)
		var who := Label.new()
		who.add_theme_font_size_override("font_size", 24)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		var state := Label.new()
		state.add_theme_font_size_override("font_size", 24)
		row.add_child(state)
		_seats.append([who, state])
	_agreed = _button(box, "Готов", func() -> void: ready_toggled.emit())
	_button(box, "Выйти из лобби", func() -> void: leave.emit())
	_note = _label(box, 22, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tip := _label(box, 18, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	tip.add_theme_color_override("font_color", Color(0.85, 0.87, 0.9))
	tip.text = "Влево и вправо: выбрать машину"


## Что показать на тёмной полосе: "main", "lobby" или "campaign".
func show_page(page: String) -> void:
	_lobby.visible = page == "lobby"
	_campaign.visible = page == "campaign"
	_main.visible = page == "main"
	if page != "campaign":
		(_agreed if page == "lobby" else _first).grab_focus()


func _build_campaign() -> void:
	var box := _column("КАМПАНИЯ")
	_campaign = box.get_parent()
	_campaign.hide()
	box.custom_minimum_size.x = 580
	var row_top := HBoxContainer.new()
	box.add_child(row_top)
	_button(row_top, "◀", func() -> void: chapter_step.emit(-1)).custom_minimum_size.x = 56
	_chapter_title = _label(row_top, 28, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	_chapter_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(row_top, "▶", func() -> void: chapter_step.emit(1)).custom_minimum_size.x = 56
	_stars_total = _label(box, 22, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	for k in Campaign.EVENTS:
		var b := _button(box, "", func() -> void: event_chosen.emit(k))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 52
		b.focus_entered.connect(_show_about.bind(k))
		b.mouse_entered.connect(_show_about.bind(k))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_right = -14.0
		row.alignment = BoxContainer.ALIGNMENT_END
		for i in 3:
			row.add_child(Star.new(24.0))
		_events.append(b)
	_about = _label(box, 21, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size.y = 68
	_about_goals = VBoxContainer.new()
	_about_goals.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_about_goals)
	_button(box, "Назад", func() -> void: leave.emit())


func show_campaign(chapter: int, focus: int) -> void:
	_chapter = chapter
	_chapter_title.text = tr("Глава %d. %s") % [chapter + 1, tr(Campaign.CHAPTERS[chapter].TITLE)]
	_stars_total.text = tr("Звёзд: %d из %d") % [Campaign.total(chapter), Campaign.EVENTS * 3]
	for k in _events.size():
		_events[k].disabled = not Campaign.is_open(chapter, k)
		_events[k].text = "  %d.  %s" % [k + 1, tr(Campaign.CHAPTERS[chapter].EVENTS[k].title)]
		for i in 3:
			_events[k].get_child(0).get_child(i).state = int(i < Campaign.stars(chapter, k))
	_events[focus].grab_focus()
	_show_about(focus)


func _show_about(k: int) -> void:
	var e: Dictionary = Campaign.CHAPTERS[_chapter].EVENTS[k]
	_about.text = e.about
	if not Campaign.chapter_open(_chapter):
		_about.text = "Глава откроется победой над боссом прошлой"
	elif not Campaign.is_open(_chapter, k):
		_about.text = tr("Откроется за %d звёзд в заездах 1-5, сейчас %d") % [Campaign.BOSS_STARS, Campaign.total(_chapter, false)] if e.has("boss") else tr("Сначала получите звезду в прошлом заезде")
	_fill_goals(_about_goals, range(3).map(func(i: int) -> Array: return [tr(e.goals[i][2]), Campaign.masks(_chapter)[k] >> i & 1]), false)


## Цели текущего заезда под временем; пусто: спрятать.
func show_goals(rows: Array) -> void:
	_goals.visible = not rows.is_empty()
	_fill_goals(_goals, rows, true)


func _fill_goals(to: VBoxContainer, rows: Array, star_last: bool) -> void:
	for k in rows.size():
		if k >= to.get_child_count():
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_END if star_last else BoxContainer.ALIGNMENT_BEGIN
			row.add_theme_constant_override("separation", 10)
			to.add_child(row)
			var l := Label.new()
			l.add_theme_font_size_override("font_size", 19)
			l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
			l.add_theme_constant_override("outline_size", 6)
			row.add_child(l)
			row.add_child(Star.new(20.0))
			if not star_last:
				row.move_child(l, 1)
		for c in to.get_child(k).get_children():
			if c is Star:
				if c.state != rows[k][1]:
					c.state = rows[k][1]
			else:
				c.text = rows[k][0]


## Строка: [имя, машина, готов? или null, если ещё не подключился]. Первая всегда своя.
func show_seats(rows: Array, note: String) -> void:
	for k in rows.size():
		_seats[k][0].text = "%s\n%s" % [tr(rows[k][0]), tr(rows[k][1])]
		_seats[k][1].text = "" if rows[k][2] == null else "ГОТОВ" if rows[k][2] else "не готов"
		_seats[k][1].add_theme_color_override("font_color", Color(0.45, 1.0, 0.55) if rows[k][2] else Color(0.65, 0.68, 0.73))
	_agreed.text = "Не готов" if rows[0][2] else "Готов"
	_note.text = note


## Карточка выбранной машины справа внизу.
func _build_garage() -> void:
	var card := PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.03, 0.06, 0.72)
	back.set_corner_radius_all(14)
	back.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", back)
	menu.add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_right = -40.0
	card.offset_bottom = -36.0
	card.custom_minimum_size.x = 760
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	_arrow(row, "◀", -1)
	_car_title = _label(row, 36, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	_car_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arrow(row, "▶", 1)
	_car_note = _label(box, 20, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	_car_note.add_theme_color_override("font_color", Color(0.9, 0.92, 0.95))
	_car_lock = _label(box, 20, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	_car_lock.add_theme_color_override("font_color", YELLOW)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for title: String in ["Скорость", "Разгон", "Управление", "Занос", "Тормоза", "Масса"]:
		var l := Label.new()
		l.text = title
		l.add_theme_font_size_override("font_size", 19)
		grid.add_child(l)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.step = 0.01
		bar.custom_minimum_size = Vector2(0, 12)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new()
		fill.bg_color = YELLOW
		fill.set_corner_radius_all(6)
		var rest := fill.duplicate()
		rest.bg_color = Color(1, 1, 1, 0.14)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", rest)
		grid.add_child(bar)
		_car_bars[title] = bar
	_car_author = _label(box, 15, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	_car_author.add_theme_color_override("font_color", Color(0.75, 0.77, 0.8))


func _arrow(row: Control, text: String, step: int) -> void:
	var b := _button(row, text, func() -> void: car_step.emit(step))
	b.custom_minimum_size.x = 64
	b.focus_mode = Control.FOCUS_NONE  # с клавиатуры и геймпада машину меняют влево и вправо


func show_car(model: String) -> void:
	var s: Dictionary = Specs.CARS[model]
	_car_title.text = s.title
	_car_note.text = s.note
	_car_lock.text = _lock_text(model)
	_car_author.text = tr("Модель: %s, Sketchfab, CC BY 4.0, изменена") % s.author
	var values := {"Скорость": [s.top, 0.84, 1.05], "Разгон": [s.accel, 0.7, 1.15], "Управление": [s.grip, 0.8, 1.22],
		"Занос": [s.drift * s.angle * s.charge, 0.4, 2.5], "Тормоза": [s.brake, 0.75, 1.28], "Масса": [s.mass, 0.72, 1.25]}
	for title: String in values:
		var v: Array = values[title]
		_car_bars[title].value = clampf((v[0] - v[1]) / (v[2] - v[1]), 0.08, 1.0)


func _lock_text(model: String) -> String:
	if Campaign.has(model):
		return ""
	var ch := Specs.rank(model)
	var k := Specs.ORDER.find(model) % Specs.CLASS
	var title := tr(Campaign.CHAPTERS[ch].TITLE)
	if k == 0:
		return tr("Закрыта. Откроется вместе с главой «%s»") % title
	if k == Specs.CLASS - 1:
		return tr("Закрыта. Победите босса главы «%s»") % title
	return tr("Закрыта. Нужно звёзд в заездах 1-5 главы «%s»: %d, сейчас %d") % [title, Campaign.CAR_STARS[k - 1], Campaign.total(ch, false)]


func _button(box: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 42
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	box.add_child(b)
	return b


func update_race(car: Car, place: int, total: int, corner: String, big: String, hint: String, board: String, dt: float) -> void:
	_board.text = board
	_gauges.show_race(car, car.rivals, dt)
	_place.text = tr("%d/%d МЕСТО") % [place, total] if total > 1 else ""
	_lap.text = corner
	_big.text = big
	_big.add_theme_font_size_override("font_size", 110 if big.length() < 9 else 56)
	_hint.text = hint
	_boost_left -= dt
	var lines := PackedStringArray()
	if car.turbo > 0.0:
		lines.append(tr("УСКОРЕНИЕ!"))
	elif _boost_left > 0.0 and _boost_text != "":
		lines.append(_boost_text)
	if car.armor > 0.0:
		lines.append(tr("БРОНЯ %d с") % ceili(car.armor))
	_boost.text = "\n".join(lines)
	_boost.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55) if car.armor > 0.0 else Color(0.5, 0.85, 1.0))
	if car.drifting:
		_drift_left = 1.5
		_drift.text = tr("ЗАНОС\n%d м") % roundi(car.drift_m)
	_drift_left -= dt
	_drift.modulate.a = clampf(_drift_left * 2.0, 0, 1)


## Во время показа машины приборы не нужны, а после финиша место и отрывы видны в таблице.
func show_instruments(on: bool) -> void:
	for c: Control in [_gauges, _boost, _drift, _lap]:
		c.visible = on
	for c: Control in [_board, _place]:
		c.visible = on and not _results.visible


func _build_results() -> void:
	_results = PanelContainer.new()
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.03, 0.06, 0.72)
	back.set_corner_radius_all(14)
	back.set_content_margin_all(18)
	_results.add_theme_stylebox_override("panel", back)
	_results.position = Vector2(32, 24)
	_results.hide()
	race.add_child(_results)
	_table = GridContainer.new()
	_table.columns = 5
	_table.add_theme_constant_override("h_separation", 22)
	_table.add_theme_constant_override("v_separation", 6)
	_results.add_child(_table)


## Таблица заезда. Строка: [место, имя, машина, время, отставание, это мы?]; пусто: спрятать.
func show_results(rows: Array, heads := ["Место", "", "Машина", "Время", "Отставание", false]) -> void:
	_results.visible = not rows.is_empty()
	if rows == _rows:
		return
	_rows = rows
	for c in _table.get_children():
		_table.remove_child(c)
		c.queue_free()
	for row: Array in [heads] + rows:
		for k in 5:
			var l := Label.new()
			l.text = row[k]
			var head: bool = row[0] == "Место"
			l.add_theme_font_size_override("font_size", 15 if head else 21)
			l.add_theme_color_override("font_color", YELLOW if row[5] else Color(0.65, 0.68, 0.73) if head else Color.WHITE)
			if k == 0:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			elif k > 2:
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			_table.add_child(l)
	_results.reset_size()


func show_boost(text: String) -> void:
	_boost_text = text
	_boost_left = 1.2


func show_graphics(fast: bool) -> void:
	_graphics.text = "Графика: быстро" if fast else "Графика: красиво"


func show_mode(full: bool) -> void:
	_mode.text = "Экран: полный" if full else "Экран: окно"


static func clock(t: float) -> String:
	t = maxf(t, 0.0)
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]
