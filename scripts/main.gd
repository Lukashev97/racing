extends Node3D
## Гонка целиком: меню, старт, круги, места и сеть.
## Каждый игрок сам считает свою машину и рассылает её состояние; старт даёт хост.

const LAPS := 3
const SETTINGS := "user://settings.cfg"
const MAX_PIXELS := 3.0e6  # больше точек 3D не рисуем, остальное дотягивает масштабирование
const FAST_PIXELS := 1.3e6
const COUNTDOWN := 3.5
const SPARE := "w1"  # когда машин не хватает на всех, повторяем эту: её кузов можно перекрасить
const PLAYER_BLUE := Color(0.05, 0.35, 0.9)
const SPARE_COLOR := Color(0.75, 0.78, 0.82)
# Соперники: имя, сила, полоса, агрессия. Машины им достаются из тех, что не взяли игроки.
# Их id отрицательные, считает их хост.
const BOTS := [
	["Комета", 1.0, -2.5, 0.6],
	["Вихрь", 0.99, 2.5, 0.8],
	["Гром", 0.98, -5.5, 1.4],
	["Шторм", 0.97, 5.5, 1.0]]
# Сила удара (м/с сближения), от которой соперника сбивает.
const KNOCK_NITRO := 6.0
const KNOCK := 13.0
const WALL_CRASH := 32.0
const REAR := 2.0  # м: нападающий настолько позади середины машины, значит удар в зад

var track: Track
var cam: Camera3D
var hud: CanvasLayer
var cars := {}  # id игрока -> Car
var finished := {}  # id игрока -> время
var me: Car
var clock := 0.0  # отрицательное значение: обратный отсчёт
var rtt := 0.05
var hint := ""
var blur: ShaderMaterial
var rivals := BOTS.size()
var _beep: AudioStreamPlayer
var _sun := DirectionalLight3D.new()
var _env := Environment.new()
var fast := false
var _count := 0
var knocks := 0  # всего нокдаунов за гонку
var takes := 0  # всего подобрано бустов
var pickups := Pickups.new()
var news := ""
var news_t := 0.0
var bot_test := false  # запуск с --bot: машину ведёт автопилот
var port := 7777  # запуск с --port=: проверки не мешают открытой игре
var fake_lag := 0.0  # запуск с --lag=80: искусственная задержка приёма, мс
var _tick := 0
var _online := false
var model := "w1"  # машина этого игрока
var _picks := {}  # id игрока -> машина
var _agreed := {}  # id игрока -> нажал «Готов»
var lobby := false  # выбираем машины перед гонкой по сети
var _menu_x := 0.0
var _engine := AudioStreamPlayer.new()  # мотор в меню
var _rev_tween: Tween
var _garage := []  # модели держим загруженными, иначе старт гонки подвисает
var _parade := Node3D.new()  # машины на экране меню


func _ready() -> void:
	for m in Specs.ORDER:
		ResourceLoader.load_threaded_request("res://cars/%s.glb" % m)
	_bind_keys()
	_world()
	track = Track.new()
	add_child(track)
	pickups.track = track
	pickups.cars = cars
	pickups.touched.connect(func(id: int, spot: int) -> void: take.rpc(id, spot))
	add_child(pickups)
	cam = preload("res://scripts/chase_cam.gd").new()
	add_child(cam)
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var rect := ColorRect.new()
	blur = ShaderMaterial.new()
	blur.shader = load("res://shaders/speed_blur.gdshader")
	rect.material = blur
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud = preload("res://scripts/hud.gd").new()
	add_child(hud)
	hud.solo.connect(play_solo)
	hud.host.connect(play_host)
	hud.join.connect(play_join)
	hud.ready_toggled.connect(func() -> void: set_ready(not _agreed.get(multiplayer.get_unique_id(), false)))
	hud.leave.connect(func() -> void: to_menu())
	hud.fullscreen.connect(func() -> void: set_fullscreen(not _is_full()))
	hud.race.hide()
	get_window().size_changed.connect(_fit_render)
	_load_screen_mode()
	_setup_graphics()
	_setup_audio()
	_setup_language()
	_setup_garage()
	_menu_view()
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connected_to_server.connect(_open_lobby)
	multiplayer.peer_connected.connect(func(id: int) -> void:
		hint = "" if lobby or me == null else "Друг подключился. Enter: в лобби"
		seat.rpc_id(id, model, _agreed.get(multiplayer.get_unique_id(), false)))
	multiplayer.connection_failed.connect(func() -> void: to_menu("Не удалось подключиться"))
	multiplayer.server_disconnected.connect(func() -> void: to_menu("Друг вышел из игры"))
	var mp := multiplayer as SceneMultiplayer
	mp.auth_callback = _check_version
	mp.peer_authenticating.connect(func(id: int) -> void: mp.send_auth(id, _version().to_utf8_buffer()))
	add_child(_parade)
	_read_args()
	_show_parade()


func _read_args() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			bot_test = true
		elif a.begins_with("--port="):
			port = a.get_slice("=", 1).to_int()
		elif a.begins_with("--lag="):
			fake_lag = a.get_slice("=", 1).to_float() / 1000.0
		elif a.begins_with("--car=") and a.get_slice("=", 1) in Specs.CARS:
			model = a.get_slice("=", 1)
	for a in OS.get_cmdline_user_args():
		if a == "--solo":
			play_solo()
		elif a == "--host":
			play_host()
		elif a.begins_with("--join="):
			play_join(a.get_slice("=", 1))


## Дождаться моделей. Обычно они уже загрузились, пока открыто меню.
func _load_garage() -> void:
	for m in Specs.ORDER.slice(_garage.size()):
		_garage.append(ResourceLoader.load_threaded_get("res://cars/%s.glb" % m))


## Машины перед камерой меню. Заодно видеокарта готовит их материалы до старта.
func _show_parade() -> void:
	while Specs.ORDER.any(func(m: String) -> bool: return ResourceLoader.load_threaded_get_status("res://cars/%s.glb" % m) == ResourceLoader.THREAD_LOAD_IN_PROGRESS):
		await get_tree().process_frame
	_load_garage()
	_parade.transform = track.pose(0, 0.0, 0.0)
	for k in _garage.size():
		var c: Node3D = _garage[k].instantiate()
		_parade.add_child(c)
		c.transform = _stand(k)


## Место машины в ряду. Все стоят под одним углом, а выбранная выезжает прямо вперёд:
## так машины не задевают друг друга ни стоя, ни на ходу. Ряд умещается между стенами.
func _stand(k: int) -> Transform3D:
	var turn := Basis(Vector3.UP, -0.55)
	var ahead := 2.8 if Specs.ORDER[k] == model else 0.0
	return Transform3D(turn, Vector3((k - (Specs.ORDER.size() - 1) / 2.0) * 3.2 - 0.6, 0, 0) + turn * Vector3.FORWARD * ahead)


func _menu_view() -> void:
	_parade.show()
	cam.fov = 60.0
	_aim_menu(1.0)


## Камера меню плавно переезжает к выбранной машине.
func _aim_menu(k: float) -> void:
	var at := track.pose(0, 0.0, 0.0)
	var x := _stand(Specs.ORDER.find(model)).origin.x
	_menu_x = lerpf(_menu_x, x, k)
	cam.global_position = at * Vector3(_menu_x - 0.6, 1.7, -9.6)
	cam.look_at(at * Vector3(_menu_x + 3.1, 0.5, 0))
	for n in _parade.get_child_count():
		var c: Node3D = _parade.get_child(n)
		c.transform = c.transform.interpolate_with(_stand(n), k)


## Выбранная машина коротко газует прямо в меню.
func _rev() -> void:
	if _rev_tween:
		_rev_tween.kill()
	_engine.stream = load("res://sounds/engine_mid_%s.wav" % model)
	_engine.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_engine.stream.loop_end = roundi(_engine.stream.get_length() * _engine.stream.mix_rate)
	_engine.volume_db = -11.0 + Specs.CARS[model].loud
	_engine.pitch_scale = 0.35
	_engine.play()
	_rev_tween = create_tween()
	_rev_tween.tween_property(_engine, "pitch_scale", 1.45, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_rev_tween.tween_property(_engine, "pitch_scale", 0.4, 0.9)
	_rev_tween.parallel().tween_property(_engine, "volume_db", -45.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_rev_tween.tween_callback(_engine.stop)


func _setup_garage() -> void:
	add_child(_engine)
	var file := ConfigFile.new()
	file.load(SETTINGS)
	var saved := str(file.get_value("car", "model", model))
	model = saved if saved in Specs.CARS else model
	hud.show_car(model)
	hud.car_step.connect(func(step: int) -> void:
		model = Specs.ORDER[posmod(Specs.ORDER.find(model) + step, Specs.ORDER.size())]
		hud.show_car(model)
		_rev()
		file.load(SETTINGS)
		file.set_value("car", "model", model)
		_save(file)
		if lobby:
			set_ready(false))  # другая машина: подтвердить заново


## Проверки идут без экрана и не должны менять настройки игрока.
func _save(file: ConfigFile) -> void:
	if DisplayServer.get_name() != "headless":
		file.save(SETTINGS)


func _setup_language() -> void:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	set_language(str(file.get_value("ui", "language", "ru")))
	hud.language.connect(func(locale: String) -> void:
		set_language(locale)
		file.load(SETTINGS)
		file.set_value("ui", "language", locale)
		_save(file))


func set_language(locale: String) -> void:
	locale = "en" if locale == "en" else "ru"
	preload("res://scripts/lang.gd").use(locale)
	hud.show_language(locale)
	hud.show_car(model)
	hud.status.text = ""


# --- Экран ----------------------------------------------------------------

func _is_full() -> bool:
	return get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]


func _load_screen_mode() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var args := OS.get_cmdline_user_args()
	var file := ConfigFile.new()
	file.load(SETTINGS)
	var full: bool = file.get_value("screen", "fullscreen", true)
	set_fullscreen(full and not "--windowed" in args or "--fullscreen" in args, false)


func set_fullscreen(on: bool, save := true) -> void:
	var win := get_window()
	if on:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		var area := DisplayServer.screen_get_usable_rect(win.current_screen)
		win.size = Vector2i(Vector2(area.size) * 0.8)
		win.position = area.position + (area.size - win.size) / 2
	hud.show_mode(on)
	if save:
		var file := ConfigFile.new()
		file.load(SETTINGS)
		file.set_value("screen", "fullscreen", on)
		_save(file)


func _setup_audio() -> void:
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	_beep = AudioStreamPlayer.new()
	_beep.volume_db = -8.0
	add_child(_beep)
	var file := ConfigFile.new()
	file.load(SETTINGS)
	var volume := clampf(float(file.get_value("audio", "volume", 0.8)), 0.0, 1.0)
	AudioServer.set_bus_volume_linear(0, volume)
	hud.volume.value = volume
	hud.volume.value_changed.connect(func(v: float) -> void:
		AudioServer.set_bus_volume_linear(0, v)
		AudioServer.set_bus_mute(0, false)
		file.load(SETTINGS)
		file.set_value("audio", "volume", v)
		_save(file)
		_beep.stream = load("res://sounds/beep.wav")
		_beep.play())


## «Быстро» для слабых видеокарт: меньше точек, тени ближе, без мягких затенений.
func _setup_graphics() -> void:
	var file := ConfigFile.new()
	file.load(SETTINGS)
	set_fast(bool(file.get_value("screen", "fast", false)))
	hud.graphics.connect(func() -> void:
		set_fast(not fast)
		file.load(SETTINGS)
		file.set_value("screen", "fast", fast)
		_save(file))


func set_fast(on: bool) -> void:
	fast = on
	_env.ssao_enabled = not on
	_env.glow_enabled = not on
	_sun.directional_shadow_max_distance = 110.0 if on else 260.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if on else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	get_window().anisotropic_filtering_level = Viewport.ANISOTROPY_16X  # настройка проекта с обновлением не приходит
	get_window().msaa_3d = Viewport.MSAA_DISABLED if on else Viewport.MSAA_4X
	get_window().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	hud.show_graphics(on)
	_fit_render()


func _fit_render() -> void:
	var win := get_window()
	var scale_3d := minf(1.0, sqrt((FAST_PIXELS if fast else MAX_PIXELS) / maxf(1.0, float(win.size.x) * win.size.y)))
	win.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale_3d < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	win.scaling_3d_scale = scale_3d


# --- Меню и подключение ---------------------------------------------------

func play_solo() -> void:
	_load_garage()
	_close_net()
	hint = ""
	_start([1])


func play_host() -> void:
	_load_garage()
	_close_net()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, 1) != OK:
		hud.status.text = tr("Порт %d занят: игра уже запущена?") % port
		return
	multiplayer.multiplayer_peer = peer
	_online = true
	_open_lobby()


func play_join(address: String) -> void:
	_load_garage()
	_close_net()
	address = address.strip_edges()
	if address.is_empty():
		hud.status.text = "Введите IP-адрес друга"
		return
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		hud.status.text = "Не получилось открыть этот адрес"
		return
	multiplayer.multiplayer_peer = peer
	_online = true
	hud.status.text = tr("Подключаемся к %s...") % address


func to_menu(message := "") -> void:
	_close_net()
	_show_menu()
	hud.status.text = message


func _show_menu() -> void:
	_clear_cars()
	_menu_view()
	hud.race.hide()
	hud.menu.show()
	hud.show_lobby(lobby)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_net() -> void:
	_online = false
	lobby = false
	hint = ""
	_picks.clear()
	_agreed.clear()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()


## Диапазон 100.64–100.127 берут и обычные VPN, поэтому Tailscale узнаём по его IPv6 на том же интерфейсе.
static func addresses(interfaces: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for net: Dictionary in interfaces:
		var all: Array = net.addresses
		var tailscale := all.any(func(a: String) -> bool: return a.to_lower().begins_with("fd7a:115c:a1e0"))
		for a: String in all:
			if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."):
				continue
			var second := int(a.get_slice(".", 1))
			if tailscale:
				a += " (Tailscale)"
			elif a.begins_with("100.") and second >= 64 and second < 128:
				a += " (%s)" % TranslationServer.translate("VPN, не Tailscale")
			out.append(a)
	return out


func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


## До начала игры обмениваемся версиями: разные версии не понимают друг друга.
func _check_version(id: int, data: PackedByteArray) -> void:
	var theirs := data.slice(0, 20).get_string_from_utf8()
	if theirs == _version():
		(multiplayer as SceneMultiplayer).complete_auth(id)
		return
	var text := tr("Версии игры разные: у друга %s, у вас %s. Обновитесь") % [theirs, _version()]
	if multiplayer.is_server():
		hint = text
		_show_seats()
	else:
		to_menu.call_deferred(text)


# --- Лобби ----------------------------------------------------------------

func _open_lobby() -> void:
	if lobby:
		return
	lobby = true
	hint = ""
	_picks[multiplayer.get_unique_id()] = model
	_show_menu()
	_show_seats()


func set_ready(on: bool) -> void:
	seat.rpc(model, on)


## Игрок сообщает всем свою машину и готовность. Когда готовы оба, хост даёт старт.
@rpc("any_peer", "reliable", "call_local")
func seat(car: String, is_set: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	_picks[id] = car if car in Specs.CARS else SPARE
	_agreed[id] = is_set
	_show_seats()
	var players := [1]
	players.append_array(multiplayer.get_peers())
	if lobby and multiplayer.is_server() and players.size() > 1 and players.all(func(p: int) -> bool: return _agreed.get(p, false)):
		_start(players)


func _show_seats() -> void:
	if not lobby:
		return
	var my_id := multiplayer.get_unique_id()
	var peers := multiplayer.get_peers()
	var rows := [["Вы", Specs.CARS[model].title, _agreed.get(my_id, false)]]
	var note := tr(hint)
	if peers.is_empty():
		rows.append(["Друг", "ещё не подключился", null])
		note += "\n" + tr("Ваш адрес для друга:") + "\n" + "\n".join(addresses(IP.get_local_interfaces()))
	else:
		rows.append(["Друг", Specs.CARS[_picks[peers[0]]].title if _picks.has(peers[0]) else "", _agreed.get(peers[0], false)])
		note += "\n" + tr("Задержка %d мс. Старт, когда готовы оба") % roundi(rtt * 1000.0)
	hud.show_seats(rows, note.strip_edges())


## Вернуться в лобби можно, когда никто из друзей уже не едет.
func _race_over() -> bool:
	var my_id := multiplayer.get_unique_id()
	var others := cars.keys().filter(func(id: int) -> bool: return id > 0 and id != my_id)
	return others.is_empty() or finished.has(my_id) and others.all(func(id: int) -> bool: return finished.has(id))


@rpc("any_peer", "reliable", "call_local")
func back_to_lobby() -> void:
	if me and _race_over():
		_open_lobby()


func _peer_left(id: int) -> void:
	_picks.erase(id)
	_agreed.erase(id)
	if cars.has(id):
		cars[id].queue_free()
		cars.erase(id)
	hint = "Друг отключился"
	_show_seats()


# --- Гонка ----------------------------------------------------------------

## Порядок на старте: соперники впереди, игроки догоняют.
func _grid(players: Array) -> Array:
	var ids := []
	for k in rivals:
		ids.append(-1 - k)
	return ids + players


func _start(players: Array) -> void:
	_picks[1] = model
	var ids := _grid(players)
	var taken := players.map(func(id: int) -> String: return _picks[id])
	var free := Specs.ORDER.filter(func(m: String) -> bool: return not m in taken)
	var models := ids.map(func(id: int) -> String:
		if id > 0:
			return _picks[id]
		return SPARE if free.is_empty() else free.pop_front())
	start_race.rpc(ids, models)


## Чья это машина: игрок отвечает за свою, хост ещё и за соперников.
func _owns(peer: int, id: int) -> bool:
	return cars.has(id) and (id == peer or (id < 0 and peer == 1))


@rpc("authority", "reliable", "call_local")
func start_race(ids: Array, models: Array) -> void:
	_clear_cars()
	hint = ""
	lobby = false
	_agreed.clear()
	var my_id := multiplayer.get_unique_id()
	for k in ids.size():
		var car := Car.new()
		car.track = track
		car.driver = Car.Driver.REMOTE
		car.rivals = cars
		car.pickups = pickups
		car.model = models[k]
		car.color = Specs.CARS[car.model].color
		if models.find(car.model) != k and ids[k] < 0 or models.count(car.model) > 1 and ids[k] > 1:
			car.color = SPARE_COLOR if ids[k] < 0 else PLAYER_BLUE
			car.paint = car.color
		if ids[k] < 0:
			var b: Array = BOTS[-1 - ids[k]]
			car.title = b[0]
			car.skill = b[1]
			car.bot_side = b[2]
			car.aggression = b[3]
			if multiplayer.is_server():
				car.driver = Car.Driver.BOT
		else:
			car.title = "Вы" if ids[k] == my_id else "Друг"
		car.bumped.connect(_bumped.bind(ids[k]))
		if ids[k] == my_id:
			car.own = true
			car.driver = Car.Driver.BOT if bot_test else Car.Driver.PLAYER
			me = car
		var i := posmod(-3 - k * 2, track.n)
		car.transform = track.pose(i, -3.5 if k % 2 == 0 else 3.5, 0.62)
		car.idx = i
		car.travel = i * track.seg - track.length
		add_child(car)
		cars[ids[k]] = car
	clock = -COUNTDOWN
	_count = 4
	if _online and not multiplayer.is_server():
		clock += rtt / 2.0
	cam.car = me
	cam.snap()
	hud.menu.hide()
	_parade.hide()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	hud.race.show()


func _clear_cars() -> void:
	for c: Car in cars.values():
		c.queue_free()
	cars.clear()
	finished.clear()
	knocks = 0
	takes = 0
	pickups.reset()
	news_t = 0.0
	me = null
	cam.car = null
	blur.set_shader_parameter("amount", 0.0)


@rpc("any_peer", "reliable", "call_local")
func finish(id: int, time: float) -> void:
	if _owns(multiplayer.get_remote_sender_id(), id) and not finished.has(id) and is_finite(time):
		finished[id] = time


## Решает машина нападающего: на его экране удар точно был.
func _bumped(other: Car, force: float, attacking: bool, id: int) -> void:
	var car: Car = cars.get(id)
	if car == null:
		return
	if car == me or other == me:
		cam.hit(force)
	if car.driver == Car.Driver.REMOTE or car.wrecked:
		return
	if other == null:
		if force > WALL_CRASH and car.armor <= 0.0:
			knock.rpc(id, id, Vector3.ZERO)
		return
	if other.ghost or other.armor > 0.0:
		return
	var off := other.global_position - car.global_position
	var player: bool = cars.find_key(other) > 0
	if not car.grounded and off.y < -0.5:  # приземлились на крышу
		if player:  # игрок этого не видит и увернуться не может: пролетаем сквозь него
			car.pass_through()
			return
		knock.rpc(id, cars.find_key(other), off.slide(Vector3.UP).normalized() * 5.0)
		return
	if not attacking:
		return
	if player and (other.global_basis.inverse() * off).z < -REAR:
		return  # в задний бампер игрока: толкает вперёд, но не сбивает
	var need := KNOCK_NITRO if car.nitro_on and not other.nitro_on else KNOCK
	if car.striking():
		need = KNOCK_NITRO
	elif id < 0 and player:
		need *= 1.6  # случайное касание соперника игрока почти не сбивает
	need *= other.mass / car.mass  # тяжёлую машину сбить труднее
	if force > need:
		knock.rpc(id, cars.find_key(other), off.normalized() * force * 0.5)


@rpc("any_peer", "reliable", "call_local")
func knock(by: int, victim: int, push: Vector3) -> void:
	if not _owns(multiplayer.get_remote_sender_id(), by) or not cars.has(victim) or not push.is_finite():
		return
	var a: Car = cars[by]
	var v: Car = cars[victim]
	if v.wrecked or a.global_position.distance_to(v.global_position) > 40.0:
		return
	knocks += 1
	v.wreck(push)
	if by == victim:
		if v == me:
			_say(tr("АВАРИЯ!"))
		return
	a.reward()
	if a == me:
		_say(tr("НОКДАУН! %s") % tr(v.title))
	elif v == me:
		_say(tr("Вас сбил %s") % tr(a.title))


@rpc("any_peer", "reliable", "call_local")
func take(id: int, spot: int) -> void:
	if not _owns(multiplayer.get_remote_sender_id(), id) or spot < 0 or spot >= pickups.spots.size():
		return
	if cars[id].global_position.distance_to(pickups.spots[spot].node.global_position) > 60.0:
		return
	takes += 1
	pickups.take(spot)
	cars[id].give(pickups.spots[spot].kind)
	if cars[id] == me:
		hud.show_boost(tr("НИТРО +%d%%") % roundi(Car.PICKUP_NITRO * 100.0) if pickups.spots[spot].kind == Pickups.NITRO else "")


func _say(text: String) -> void:
	news = text
	news_t = 1.8


func _physics_process(dt: float) -> void:
	_tick += 1
	var linked := _online and not multiplayer.get_peers().is_empty()
	if linked and _tick % 60 == 0:
		ping.rpc(Time.get_ticks_msec())
	if me == null:
		return
	clock += dt
	_countdown_sound()
	for c: Car in cars.values():
		c.locked = clock < 0.0
	var humans := []
	for id: int in cars:
		if id > 0:
			humans.append(cars[id].travel)
	humans.sort()
	humans.reverse()
	for id: int in cars:
		var c: Car = cars[id]
		if c.driver == Car.Driver.REMOTE:
			continue
		if c.travel >= LAPS * track.length and not finished.has(id):
			finish.rpc(id, clock)
			c.driver = Car.Driver.BOT
		if id < 0:
			# Держимся рядом с игроком: сильнее догоняем, слегка ждём. Вдвоём двое
			# соперников равняются на лидера, двое на второго игрока.
			var mark: float = humans[mini(-id % 2, humans.size() - 1)]
			var gap := c.travel - mark
			c.pace = c.skill * (1.0 + clampf(-gap / 600.0, 0.0, 0.18) - clampf((gap - 25.0) / 450.0, 0.0, 0.15))
			if c.ramming():
				c.pace = maxf(c.pace, 1.03)
		if linked and _tick % (2 if c == me else 4) == 0:
			car_state.rpc.callv([id] + c.net_state())


@rpc("any_peer", "unreliable_ordered", "call_remote", 1)
func car_state(id: int, p: Vector3, q: Quaternion, v: Vector3, w: Vector3, st: float, tr: float, flags: int) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if fake_lag > 0.0:
		await get_tree().create_timer(fake_lag).timeout
	if not _owns(peer, id) or cars[id].driver != Car.Driver.REMOTE:
		return
	if not (p.is_finite() and q.is_finite() and v.is_finite() and w.is_finite() and is_finite(tr) and q.length() > 0.5):
		return
	cars[id].apply_net(p, q, v.limit_length(200.0), w.limit_length(20.0), clampf(st, -1, 1), tr, flags, rtt / 2.0)


@rpc("any_peer", "unreliable", "call_remote", 2)
func ping(sent: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if fake_lag > 0.0:
		await get_tree().create_timer(fake_lag).timeout
	if id in multiplayer.get_peers():
		pong.rpc_id(id, sent)


@rpc("any_peer", "unreliable", "call_remote", 2)
func pong(sent: int) -> void:
	if fake_lag > 0.0:
		await get_tree().create_timer(fake_lag).timeout
	rtt = lerpf(rtt, clampf((Time.get_ticks_msec() - sent) / 1000.0, 0.0, 0.6), 0.3)
	_show_seats()


func _countdown_sound() -> void:
	var left := clampi(ceili(-clock), 0, 3) if clock < 1.0 else _count
	if left < _count:
		_count = left
		_beep.stream = load("res://sounds/%s.wav" % ("beep" if left > 0 else "go"))
		_beep.play()


func _place(id: int) -> int:
	var place := 1
	for other: int in cars:
		if other == id:
			continue
		if finished.has(other) and finished.has(id):
			place += int(finished[other] < finished[id])
		elif finished.has(other) or (not finished.has(id) and cars[other].travel > cars[id].travel):
			place += 1
	return place


func _process(dt: float) -> void:
	# Обход ошибки Godot 4.8: звуковой поток может читать громкости, которые главный уже освободил,
	# и игра падает. Раз в кадр дожидаемся конца микширования, тогда освобождать безопасно.
	AudioServer.lock()
	AudioServer.unlock()
	if me == null:
		_aim_menu(1.0 - exp(-7.0 * dt))
		return
	var my_id := multiplayer.get_unique_id()
	var big := ""
	var text := tr(hint)
	if clock < 0.0:
		big = str(clampi(ceili(-clock), 1, 3))
	elif clock < 1.0:
		big = tr("СТАРТ!")
	if finished.has(my_id):
		big = tr("ФИНИШ") if cars.size() == 1 else (tr("ПОБЕДА!") if _place(my_id) == 1 else tr("%d МЕСТО") % _place(my_id))
		text = tr("Время %s") % hud.clock(finished[my_id])
		text += "    " + tr("Enter: ещё раз" if not _online else "Enter: в лобби" if _race_over() else "Друг ещё едет")
	elif me.linear_velocity.dot(track.fwd[me.idx]) < -4.0 and me.speed() > 8.0:
		text = tr("Вы едете в обратную сторону")
	news_t -= dt
	if news_t > 0.0:
		big = news
	if finished.has(my_id) and _place(my_id) == 1:
		cam.celebrate()
	if cam.show_t > 2.5:  # крупная надпись закрывала бы машину
		text = big + "    " + text if news_t <= 0.0 else text
		big = ""
	hud.show_results(_results() if finished.has(my_id) else [])
	hud.show_instruments(cam.show_t < 0.0)
	if _online and not multiplayer.get_peers().is_empty() and text.is_empty():
		text = tr("Задержка %d мс") % roundi(rtt * 1000.0)
	var time: float = finished.get(my_id, clock)
	hud.update_race(me, _place(my_id), cars.size(), floori(me.travel / track.length) + 1, LAPS, time, big, text, _board(), dt)
	var k := clampf(me.speed() / Car.NITRO_SPEED - 0.45, 0, 1) * 0.10 + (0.07 if me.nitro_on else 0.0)
	if cam.show_t >= 0.0:
		k = 0.0
	blur.set_shader_parameter("amount", lerpf(blur.get_shader_parameter("amount"), k, 1.0 - exp(-6.0 * dt)))


## Итоги заезда: строки пополняются, пока финишируют остальные.
func _results() -> Array:
	var ids := cars.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return _place(a) < _place(b))
	return ids.map(func(id: int) -> Array:
		var c: Car = cars[id]
		var time := "едет"
		var gap := ""
		if finished.has(id):
			time = hud.clock(finished[id])
			gap = "" if id == ids[0] else tr("+%.2f с") % (finished[id] - finished[ids[0]])
		return [str(_place(id)), c.title, Specs.CARS[c.model].title, time, gap, c == me])


func _board() -> String:
	if cars.size() < 2:
		return ""
	var ids := cars.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return _place(a) < _place(b))
	var out := PackedStringArray()
	for k in ids.size():
		var c: Car = cars[ids[k]]
		var gap := tr("%+d м") % roundi(c.travel - me.travel) if c != me else ""
		if finished.has(ids[k]):
			gap = hud.clock(finished[ids[k]])
		out.append("%d  %s  %s" % [k + 1, tr(c.title), gap])
	return "\n".join(out)


func _unhandled_input(e: InputEvent) -> void:
	if me == null and (e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true)):
		hud.car_step.emit(1 if e.is_action("ui_left") else -1)
	elif e.is_action_pressed("fullscreen"):
		set_fullscreen(not _is_full())
	elif e.is_action_pressed("mute"):
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	elif e.is_action_pressed("menu"):
		if me or lobby:
			to_menu()
	elif e.is_action_pressed("restart") and me:
		if not _online:
			_start([1])
		elif _race_over():
			back_to_lobby.rpc()


# --- Настройка ------------------------------------------------------------

func _bind_keys() -> void:
	# Физические клавиши: раскладка (русская или английская) не важна.
	_action("gas", [KEY_W, KEY_UP], [], JOY_AXIS_TRIGGER_RIGHT, 1)
	_action("brake", [KEY_S, KEY_DOWN], [], JOY_AXIS_TRIGGER_LEFT, 1)
	_action("left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1)
	_action("right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1)
	_action("drift", [KEY_SPACE], [JOY_BUTTON_X])
	_action("nitro", [KEY_SHIFT], [JOY_BUTTON_A])
	_action("reset", [KEY_R], [JOY_BUTTON_Y])
	_action("restart", [KEY_ENTER], [JOY_BUTTON_START])
	_action("fullscreen", [KEY_F11, KEY_F], [])
	_action("mute", [KEY_M], [])
	_action("menu", [KEY_ESCAPE], [JOY_BUTTON_BACK])


func _action(title: String, keys: Array, buttons: Array, axis := -1, side := 0) -> void:
	InputMap.add_action(title, 0.15)
	for k: Key in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(title, e)
	for b: JoyButton in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(title, e)
	if side != 0:
		var e := InputEventJoypadMotion.new()
		e.axis = axis as JoyAxis
		e.axis_value = side
		InputMap.action_add_event(title, e)


func _world() -> void:
	var sun := _sun
	sun.rotation_degrees = Vector3(-34, 52, 0)
	sun.light_energy = 1.55
	sun.light_color = Color(1.0, 0.83, 0.62)
	sun.light_angular_distance = 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 260.0
	add_child(sun)
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/sky.gdshader")
	sky.set_shader_parameter("clouds", Canyon.noise_tex(0.008))
	var env := _env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.ssao_enabled = true
	env.ssao_radius = 2.0
	env.ssao_intensity = 2.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.86, 0.62, 0.45)
	env.fog_sun_scatter = 0.25
	env.fog_density = 0.0011
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
