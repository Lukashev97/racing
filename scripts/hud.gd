extends CanvasLayer
## Интерфейс гонки и главное меню.

signal solo
signal host
signal join(address: String)
signal fullscreen

const YELLOW := Color(1.0, 0.85, 0.1)

var menu: Control
var race: Control
var status: Label
var address: LineEdit
var volume: HSlider
var _mode: Button
var _speed: Label
var _board: Label
var _place: Label
var _lap: Label
var _drift: Label
var _big: Label
var _hint: Label
var _nitro: ProgressBar
var _drift_left := 0.0


func _ready() -> void:
	race = _full()
	_place = _label(race, 34, Control.PRESET_TOP_LEFT, Vector2(40, 24))
	_board = _label(race, 20, Control.PRESET_TOP_LEFT, Vector2(42, 78))
	_board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_speed = _label(race, 54, Control.PRESET_CENTER_TOP, Vector2(0, 14))
	_lap = _label(race, 30, Control.PRESET_TOP_RIGHT, Vector2(-40, 24))
	_drift = _label(race, 30, Control.PRESET_CENTER_RIGHT, Vector2(-60, -120))
	_big = _label(race, 110, Control.PRESET_CENTER, Vector2(0, -130))
	_hint = _label(race, 24, Control.PRESET_CENTER_BOTTOM, Vector2(0, -80))
	_nitro = ProgressBar.new()
	_nitro.show_percentage = false
	_nitro.max_value = 1.0
	_nitro.step = 0.001
	_nitro.custom_minimum_size = Vector2(420, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.1, 0.65, 1.0)
	_nitro.add_theme_stylebox_override("fill", fill)
	race.add_child(_nitro)
	_nitro.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_nitro.position += Vector2(0, 92)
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
	shade.color = Color(0.02, 0.03, 0.06, 0.6)
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	menu.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.custom_minimum_size.x = 460
	center.add_child(box)
	var title := _label(box, 64, Control.PRESET_TOP_LEFT, Vector2.ZERO)
	title.text = "RACING"
	var first := _button(box, "Ехать одному", func() -> void: solo.emit())
	_button(box, "Создать игру для друга", func() -> void: host.emit())
	address = LineEdit.new()
	address.placeholder_text = "IP-адрес друга"
	address.alignment = HORIZONTAL_ALIGNMENT_CENTER
	address.add_theme_font_size_override("font_size", 22)
	address.text_submitted.connect(func(t: String) -> void: join.emit(t))
	box.add_child(address)
	_button(box, "Подключиться", func() -> void: join.emit(address.text))
	_mode = _button(box, "", func() -> void: fullscreen.emit())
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
	keys.text = "WASD или стрелки: езда\nПробел в повороте: занос    Shift: нитро\nR: вернуться на трассу    Enter: рестарт    Esc: меню    F: экран    M: звук\n\nГеймпад: RT газ, LT тормоз, X занос, A нитро, Y возврат"
	first.grab_focus()


func _button(box: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 48
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	box.add_child(b)
	return b


func update_race(car: Car, place: int, total: int, lap: int, laps: int, time: float, big: String, hint: String, board: String, dt: float) -> void:
	_board.text = board
	_speed.text = "%d км/ч" % roundi(car.speed() * 3.6)
	_place.text = "%d/%d МЕСТО" % [place, total] if total > 1 else ""
	_lap.text = "%d/%d КРУГ\n%s" % [clampi(lap, 1, laps), laps, clock(time)]
	_nitro.value = car.nitro
	_big.text = big
	_big.add_theme_font_size_override("font_size", 110 if big.length() < 9 else 56)
	_hint.text = hint
	if car.drifting:
		_drift_left = 1.5
		_drift.text = "ЗАНОС\n%d м" % roundi(car.drift_m)
	_drift_left -= dt
	_drift.modulate.a = clampf(_drift_left * 2.0, 0, 1)


func show_mode(full: bool) -> void:
	_mode.text = "Экран: полный" if full else "Экран: окно"


static func clock(t: float) -> String:
	t = maxf(t, 0.0)
	return "%d:%05.2f" % [int(t / 60.0), fmod(t, 60.0)]
