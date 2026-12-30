extends Node3D
## Звук одной машины: мотор с передачами, шины, нитро, ветер, удары.
## Своя машина звучит ровно, чужие слышны из своей точки в пространстве.

const GEARS: Array[float] = [15.0, 27.0, 41.0, 56.0, 71.0, 87.0, 118.0]  # скорость (м/с) у отсечки
const IDLE := 1100.0
const REDLINE := 8800.0
# Три записи мотора каждой машины, sounds/engine_low_w1.wav и так далее, и обороты, на которых они сделаны
const LAYERS := {"engine_low": 2500.0, "engine_mid": 5000.0, "engine_high": 8000.0}

# Громкость, дБ: для настройки баланса
const ENGINE := -10.0
const SCREECH := -3.0
const NITRO := -11.0
const WIND := -9.0
const SCRAPE := -14.0
const HIT := -1.0

var car: Car
var gear := 0
var rpm := IDLE
var shifts := 0
var _load := 0.0
var _shift_t := 0.0
var _cut := 0.0
var _air := 0.0
var _pops := 0
var _pop_t := 0.0
var _was_nitro := false
var _tone := 1.0
var _loops := {}
var _shots := []
var _next := 0


func _ready() -> void:
	car = get_parent()
	# Две одинаковые машины рядом не должны сливаться в один звук.
	_tone = 0.92 if car.own else 0.89 + 0.02 * (hash(car.title) % 5)
	for n: String in LAYERS.keys() + ["screech", "nitro_loop", "scrape"] + (["wind"] if car.own else []):
		var s: AudioStreamWAV = load("res://sounds/%s.wav" % (n + "_" + car.model if n in LAYERS else n))
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = roundi(s.get_length() * s.mix_rate)
		_loops[n] = _player()
		_loops[n].stream = s
		_loops[n].volume_db = -80.0
		if not car.own:  # вплотную чужая машина не громче своей
			_loops[n].max_db = {"screech": SCREECH - 3.0, "nitro_loop": NITRO, "scrape": SCRAPE}.get(n, ENGINE) - 3.0
		_loops[n].play(randf() * s.get_length())
	for k in 5:
		_shots.append(_player())
	car.bumped.connect(_bumped)


func _player() -> Node:
	if car.own:
		var flat := AudioStreamPlayer.new()
		add_child(flat)
		return flat
	var p := AudioStreamPlayer3D.new()
	p.unit_size = 9.0
	p.max_distance = 170.0
	p.max_db = 0.0
	p.attenuation_filter_cutoff_hz = 7000.0
	add_child(p)
	return p


func shot(sound: String, db := 0.0, pitch := 1.0) -> void:
	var p: Node = _shots[_next]
	_next = (_next + 1) % _shots.size()
	p.stream = load("res://sounds/%s.wav" % sound)
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func crash() -> void:
	shot("crash", HIT + 2.0, randf_range(0.92, 1.08))


func _bumped(other: Car, force: float, attacking: bool) -> void:
	if other == null or attacking or other.ghost:  # удар двух машин звучит один раз
		shot("hit_%d" % (randi() % 3), HIT + lerpf(-15.0, 0.0, clampf(force / 16.0, 0, 1)), randf_range(0.88, 1.12))


func _set_loop(n: String, db: float, amount: float, pitch := 1.0) -> void:
	var p: Node = _loops[n]
	p.volume_db = db + linear_to_db(clampf(amount, 0.0001, 1.0))
	p.pitch_scale = pitch


func _physics_process(dt: float) -> void:
	var v := absf(car.linear_velocity.dot(-car.global_basis.z))
	_update_engine(v, dt)
	var sliding := car.drifting and car.grounded
	var slide := clampf(absf(car.slip) * 2.2, 0.35, 1.0) if sliding else 0.0
	var p: Node = _loops.screech
	var now := db_to_linear(p.volume_db - SCREECH)
	_set_loop("screech", SCREECH, move_toward(now, slide, dt * 6.0), 0.9 + 0.2 * clampf(v / 80.0, 0, 1))
	if car.nitro_on and not _was_nitro:
		shot("nitro_start", NITRO + 7.0)
	_was_nitro = car.nitro_on
	now = db_to_linear(_loops.nitro_loop.volume_db - NITRO)
	_set_loop("nitro_loop", NITRO, move_toward(now, 1.0 if car.nitro_on else 0.0, dt * 4.0), 1.0 + 0.15 * v / 100.0)
	_set_loop("scrape", SCRAPE, car.scrape, 0.8 + 0.4 * clampf(v / 80.0, 0, 1))
	if car.own:
		_set_loop("wind", WIND, pow(clampf(v / 105.0, 0, 1), 2.0), 0.7 + 0.6 * v / 105.0)
	if car.grounded:
		if _air > 0.35:
			shot("land", HIT - 4.0 + 4.0 * minf(_air, 1.0))
		_air = 0.0
	elif not car.wrecked:
		_air += dt


func _update_engine(v: float, dt: float) -> void:
	_shift_t -= dt
	_cut -= dt
	if _shift_t <= 0.0:
		var up := gear < GEARS.size() - 1 and v > GEARS[gear] * 0.97
		var down := gear > 0 and v < GEARS[gear - 1] * 0.8
		if up or down:
			gear += 1 if up else -1
			shifts += 1
			_shift_t = 0.3 if up else 0.12
			_cut = 0.09 if up else 0.0
			if up and rpm > 7000.0 and randf() < 0.6:
				shot("pop", ENGINE + 2.0, randf_range(0.8, 1.1))
	var pedal := 1.0 if car.nitro_on else car.pedal
	var target := maxf(IDLE, REDLINE * v / GEARS[gear])
	if car.locked:
		target = IDLE + pedal * 5200.0 + (randf_range(-250, 250) if pedal > 0.1 else 0.0)
	elif gear == 0:
		target = maxf(target, 4200.0 * pedal)  # старт с пробуксовкой
	if car.drifting:
		target += 700.0
	if not car.grounded:
		target += 900.0 * pedal
	rpm = lerpf(rpm, minf(target, REDLINE * 1.04), 1.0 - exp(-16.0 * dt))
	var before := _load
	_load = move_toward(_load, pedal, dt * 7.0)
	if before > 0.6 and _load <= 0.6 and pedal < 0.2 and rpm > 5200.0:
		_pops = randi_range(1, 3)  # хлопки при сбросе газа
		if car.spec.turbo:
			shot("blowoff", ENGINE + 1.0, randf_range(0.9, 1.1))
	_pop_t -= dt
	if _pops > 0 and _pop_t <= 0.0:
		_pops -= 1
		_pop_t = randf_range(0.06, 0.16)
		shot("pop", ENGINE + 1.0, randf_range(0.75, 1.2))
	var amount := lerpf(0.42, 1.0, _load) * lerpf(0.6, 1.0, clampf(rpm / 7000.0, 0, 1))
	if _cut > 0.0:
		amount *= 0.35
	if car.wrecked:
		amount *= 0.3
	# Плавно переходим между тремя записями по логарифму оборотов.
	var names := LAYERS.keys()
	var x := log(maxf(rpm, 1.0))
	for k in names.size():
		var here := log(LAYERS[names[k]])
		var w := 1.0
		if k > 0 and x < here:
			w = clampf((x - log(LAYERS[names[k - 1]])) / (here - log(LAYERS[names[k - 1]])), 0, 1)
		elif k < names.size() - 1 and x > here:
			w = clampf((log(LAYERS[names[k + 1]]) - x) / (log(LAYERS[names[k + 1]]) - here), 0, 1)
		_set_loop(names[k], ENGINE + car.spec.loud, amount * sqrt(w), maxf(0.05, rpm / LAYERS[names[k]] * _tone))
