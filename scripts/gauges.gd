extends Control
## Миникарта слева внизу и спидометр справа внизу.

const MAP := Vector2(230, 250)
const MARGIN := 34.0
const RADIUS := 112.0
const START := deg_to_rad(140.0)  # ноль на шкале
const SWEEP := deg_to_rad(260.0)
const MAX_RPM := 9000.0
const RED := 8000.0
const YELLOW := Color(1.0, 0.85, 0.1)
const BLUE := Color(0.1, 0.65, 1.0)
const BACK := Color(0.02, 0.03, 0.06, 0.55)

var car: Car
var cars := {}
var _track: Track
var _path := PackedVector2Array()
var _origin := Vector2.ZERO
var _scale := 1.0
var _rpm := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_race(mine: Car, all: Dictionary, dt: float) -> void:
	if mine.track != _track:
		_fit(mine.track)
	car = mine
	cars = all
	_rpm = lerpf(_rpm, car.audio.rpm, 1.0 - exp(-20.0 * dt))
	queue_redraw()


## Вписывает трассу в прямоугольник карты: старт смотрит вверх.
func _fit(track: Track) -> void:
	_track = track
	_path.clear()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in track.pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	_scale = minf((MAP.x - 36.0) / (hi.x - lo.x), (MAP.y - 36.0) / (hi.y - lo.y))
	_origin = MAP / 2.0 - (lo + hi) / 2.0 * _scale
	for i in range(0, track.n, 3):
		_path.append(on_map(track.pos[i]))
	_path.append(_path[0])


## Точка мира на карте, отсчёт от левого верхнего угла карты.
func on_map(p: Vector3) -> Vector2:
	return _origin + Vector2(p.x, p.z) * _scale


func dial_angle(rpm: float) -> float:
	return START + SWEEP * clampf(rpm / MAX_RPM, 0.0, 1.0)


func _draw() -> void:
	if not is_instance_valid(car):
		return
	_draw_map(Vector2(MARGIN, size.y - MAP.y - MARGIN))
	_draw_dial(Vector2(size.x - RADIUS - MARGIN - 16.0, size.y - RADIUS - MARGIN + 6.0))


func _draw_map(at: Vector2) -> void:
	draw_set_transform(at)
	var panel := StyleBoxFlat.new()
	panel.bg_color = BACK
	panel.set_corner_radius_all(16)
	draw_style_box(panel, Rect2(Vector2.ZERO, MAP))
	draw_polyline(_path, Color(0, 0, 0, 0.6), 9.0, true)
	draw_polyline(_path, Color(0.85, 0.88, 0.92), 4.5, true)
	var t := car.track
	var side := Vector2(t.right[0].x, t.right[0].z) * 8.0
	draw_line(_path[0] - side, _path[0] + side, YELLOW, 3.0, true)
	for c: Car in cars.values():
		if c == car or c.is_queued_for_deletion():
			continue
		var p := on_map(c.global_position)
		var hot := c.ramming() or c._ram_seen
		draw_circle(p, 7.5 if hot else 6.0, Color(1, 0.1, 0.05) if hot else Color(0, 0, 0, 0.8), true, -1.0, true)
		draw_circle(p, 4.5, c.color.lerp(Color.WHITE, 0.15), true, -1.0, true)
	var f := -car.global_basis.z
	draw_set_transform(at + on_map(car.global_position), Vector2(f.x, f.z).angle())
	draw_colored_polygon([Vector2(13, 0), Vector2(-9, -9), Vector2(-5, 0), Vector2(-9, 9)], Color(0, 0, 0, 0.85))
	draw_colored_polygon([Vector2(10, 0), Vector2(-6.5, -6.5), Vector2(-3.5, 0), Vector2(-6.5, 6.5)], YELLOW)
	draw_set_transform(Vector2.ZERO)


func _draw_dial(at: Vector2) -> void:
	var font := get_theme_default_font()
	draw_circle(at, RADIUS + 14.0, BACK, true, -1.0, true)
	# Нитро: внешняя дуга
	draw_arc(at, RADIUS + 6.0, START, START + SWEEP, 64, Color(1, 1, 1, 0.12), 8.0, true)
	if car.nitro > 0.005:
		draw_arc(at, RADIUS + 6.0, START, START + SWEEP * car.nitro, 64, BLUE.lightened(0.45) if car.nitro_on else BLUE, 8.0, true)
	# Обороты: шкала в тысячах
	draw_arc(at, RADIUS - 8.0, START, dial_angle(RED), 48, Color(1, 1, 1, 0.35), 3.0, true)
	draw_arc(at, RADIUS - 8.0, dial_angle(RED), START + SWEEP, 16, Color(1, 0.15, 0.1), 5.0, true)
	for k in 10:
		var d := Vector2.from_angle(dial_angle(k * 1000.0))
		var hot := k * 1000.0 >= RED
		draw_line(at + d * (RADIUS - 8.0), at + d * (RADIUS - 19.0), Color(1, 0.3, 0.2) if hot else Color.WHITE, 2.5, true)
		_text(font, at + d * (RADIUS - 31.0), str(k), 15, Color(1, 0.4, 0.3) if hot else Color(0.85, 0.88, 0.92))
	var over := _rpm > RED
	var needle := Vector2.from_angle(dial_angle(_rpm))
	draw_line(at + needle * 46.0, at + needle * (RADIUS - 12.0), Color(1, 0.25, 0.15) if over else YELLOW, 4.0, true)
	_text(font, at + Vector2(0, -4), str(roundi(car.speed() * 3.6)), 44, Color.WHITE)
	_text(font, at + Vector2(0, 24), tr("км/ч"), 15, Color(0.8, 0.83, 0.88))
	_text(font, at + Vector2(0, RADIUS - 28.0), str(car.audio.gear + 1), 36, Color(1, 0.3, 0.2) if over else YELLOW)
	_text(font, at + Vector2(0, RADIUS - 4.0), tr("передача"), 12, Color(0.8, 0.83, 0.88))


## Текст с центром в точке.
func _text(font: Font, at: Vector2, text: String, px: int, color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var base := at + Vector2(-w / 2.0, (font.get_ascent(px) - font.get_descent(px)) / 2.0)
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
