extends RefCounted
## Глава 2. Ночной город: улицы под прямым углом, мокрый асфальт, неон.

const ID := "city"
const TITLE := "Ночной город"
const PRIZE := "revuelto"
const GRIP := 0.95  # мокро
const NIGHT := true
const ROAD := "res://shaders/city_road.gdshader"
const WALL := "res://shaders/city_wall.gdshader"

const CELL := 32.0  # квартал: улицы идут по линиям сетки, дома стоят в клетках
const LAMP := 30.0  # шаг фонарей
const GROUND := -1.5
const CYAN := Color(0.1, 0.85, 1.0)
const PINK := Color(1.0, 0.12, 0.55)
const AMBER := Color(1.0, 0.62, 0.25)

# Углы улиц: [x, z, высота, радиус]. Первый и последний отрезок сходятся на старте в (0, 64).
const CORNERS := [
	[0, -416, 0, 60], [256, -416, 0, 54], [256, -192, 0, 54], [608, -192, 0, 60], [608, -480, 0, 55],
	[896, -480, 0, 60], [896, 64, 0, 65], [576, 64, 0, 55], [576, 320, 0, 60], [224, 320, 0, 90], [0, 224, 0, 60]]
const RAMPS := [[34, 5.5], [247, -5.5], [510, 5.5], [589, -5.5], [723, 5.5]]
const SPOTS := [[0.06, 0.0, Pickups.NITRO], [0.2, 4.0, Pickups.NITRO], [0.33, -4.0, Pickups.ARMOR], [0.42, 0.0, Pickups.NITRO],
	[0.55, 5.0, Pickups.NITRO], [0.66, -5.0, Pickups.NITRO], [0.8, 0.0, Pickups.ARMOR], [0.92, 3.0, Pickups.NITRO]]

const EVENTS := [
	{title = "Огни города", mode = "race", laps = 2, rivals = [0, 1, 2, 3], power = 0.0,
		about = "Гонка на два круга. Повороты под прямым углом, асфальт мокрый",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["drift", 1800, "Проехать 1800 м в заносе"]]},
	{title = "Час пик", mode = "hunt", time = 90.0, rivals = [0, 1, 2, 3], power = 0.0, anger = 2.5,
		about = "90 секунд: побеждает тот, кто собьёт больше всех",
		goals = [["knocks", 2, "Сбить двоих"], ["place", 1, "Сбить больше всех"], ["knocks", 5, "Сбить пятерых"]]},
	{title = "Последний свет", mode = "out", rivals = [0, 1, 2, 3], power = 0.005,
		about = "Первый вылет через 40 секунд, дальше каждые 20 выбывает последний",
		goals = [["place", 3, "Остаться в тройке"], ["place", 1, "Остаться последним на трассе"], ["knocks", 2, "Сбить двоих"]]},
	{title = "Ночь заноса", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = 0.01,
		about = "Гонка на три круга. Занос в каждом повороте копит нитро",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["drift", 3200, "Проехать 3200 м в заносе"]]},
	{title = "По мокрому", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = 0.02, anger = 1.5,
		about = "Гонка на три круга. Соперники быстрее и злее",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["clean", 0, "Ни разу не разбиться"]]},
	{title = "Дуэль с Громом", mode = "race", laps = 3, rivals = [2], power = 0.03, anger = 2.0, boss = true,
		about = "Один на один, три круга. Победите, и его Lamborghini Revuelto ваша",
		goals = [["place", 1, "Победить Грома"], ["knocks", 1, "Сбить Грома"], ["clean", 0, "Ни разу не разбиться"]]},
]

const EN := {
	"Ночной город": "Night City",
	"Огни города": "City lights",
	"Гонка на два круга. Повороты под прямым углом, асфальт мокрый": "A two-lap race. Right-angle corners on wet asphalt",
	"Проехать 1800 м в заносе": "Drift for 1800 m",
	"Час пик": "Rush hour",
	"Сбить пятерых": "Knock down five",
	"Последний свет": "Last light",
	"Ночь заноса": "Drift night",
	"Гонка на три круга. Занос в каждом повороте копит нитро": "A three-lap race. Drifting every corner fills your nitro",
	"Проехать 3200 м в заносе": "Drift for 3200 m",
	"По мокрому": "In the wet",
	"Дуэль с Громом": "Duel with Thunder",
	"Один на один, три круга. Победите, и его Lamborghini Revuelto ваша": "One on one, three laps. Win and his Lamborghini Revuelto is yours",
	"Победить Грома": "Beat Thunder",
	"Сбить Грома": "Knock down Thunder",
}

static var POINTS: Array[Vector3] = _streets()


## Скругляет углы: пять точек на поворот, чтобы кривая шла по дуге, а улицы были прямыми.
static func _streets() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3(0, 0, 64)]
	for k in CORNERS.size():
		var at := Vector3(CORNERS[k][0], CORNERS[k][2], CORNERS[k][1])
		var last: Array = CORNERS[k - 1]
		var next: Array = CORNERS[(k + 1) % CORNERS.size()]
		var a := (at - Vector3(last[0], last[2], last[1])).normalized()
		var b := (Vector3(next[0], next[2], next[1]) - at).normalized()
		var r: float = CORNERS[k][3]
		var turn := a.angle_to(b)
		var cut := r * tan(turn / 2)
		var hop := r * turn / 2  # половина дуги
		var mid := at + (b - a).normalized() * (r / cos(turn / 2) - r)
		out.append_array([at - a * (cut + hop), at - a * cut, mid, at + b * cut, at + b * (cut + hop)])
		if k == 5:  # эстакада на длинной улице
			for p: Vector2 in [Vector2(0.3, 1.5), Vector2(0.4, 5.5), Vector2(0.5, 8.0), Vector2(0.6, 5.5), Vector2(0.7, 1.5)]:
				out.append(at.lerp(Vector3(next[0], 0, next[1]), p.x) + Vector3.UP * p.y)
	return out


static func light(sun: DirectionalLight3D, env: Environment) -> void:
	sun.rotation_degrees = Vector3(-48, 140, 0)  # луна
	sun.light_energy = 0.22
	sun.shadow_enabled = false  # лунная тень не видна при фонарях, а кадр дороже на 3 мс
	sun.light_color = Color(0.6, 0.72, 1.0)
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/city_sky.gdshader")
	sky.set_shader_parameter("clouds", Canyon.noise_tex(0.008))
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_energy = 1.7
	env.glow_intensity = 0.9
	env.fog_light_color = Color(0.09, 0.07, 0.16)
	env.fog_sun_scatter = 0.0
	env.fog_density = 0.0022
	env.adjustment_saturation = 1.2


static func build(track: Track) -> void:
	track.posts(CYAN, CYAN)
	var city := Node3D.new()
	track.add_child(city)
	_ground(track, city)
	_houses(track, city)
	_lamps(track, city)
	_signs(track, city)
	_arches(track, city)


static func _ground(track: Track, city: Node3D) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(3200, 3200)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.045, 0.047, 0.055)
	mat.roughness = 0.45
	plane.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.position = Vector3(450, GROUND, -80)
	city.add_child(mi)


## Дома: коробки в клетках сетки, окна рисует шейдер. Высокие получают верхний ярус.
static func _houses(track: Track, city: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var busy := {}  # клетки, которые задевает дорога
	for i in track.n:
		var p := track.pos[i]
		var c := Vector2i(roundi(p.x / CELL), roundi(p.z / CELL))
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var k := c + Vector2i(dx, dz)
				var gap := Vector2(absf(p.x - k.x * CELL), absf(p.z - k.y * CELL)) - Vector2.ONE * CELL / 2
				if gap.max(Vector2.ZERO).length() < 14.5:
					busy[k] = true
	var at: Array[Transform3D] = []
	var data: Array[Color] = []
	var add := func(x: float, z: float, wide: float, deep: float, base: float, tall: float, custom: Color) -> void:
		at.append(Transform3D(Basis.from_scale(Vector3(wide, tall, deep)), Vector3(x, base + tall / 2, z)))
		data.append(custom)
	for cz in range(-27, 23):
		for cx in range(-13, 42):
			if busy.has(Vector2i(cx, cz)):
				continue
			var custom := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
			var far := absf(cx - 14) + absf(cz + 3)
			var tall := rng.randf_range(16.0, 46.0) + (rng.randf_range(20.0, 90.0) if rng.randf() < 0.3 else 0.0)
			tall += maxf(0.0, far - 20.0) * rng.randf_range(1.0, 4.0)  # край города виден поверх ближних домов
			var x := cx * CELL
			var z := cz * CELL
			var wide := rng.randf_range(26.0, 31.0)
			add.call(x, z, wide, rng.randf_range(26.0, 31.0), GROUND, tall, custom)
			if tall > 55.0:
				add.call(x, z, wide * 0.62, wide * 0.62, GROUND + tall, tall * rng.randf_range(0.15, 0.4), custom)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_custom_data(i, data[i])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city_house.gdshader")
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	city.add_child(mi)


static func _neon(c: Color, power := 4.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.BLACK
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = power
	return m


static func _lamp_light(at: Vector3, c: Color, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c
	l.light_energy = energy
	l.omni_range = reach
	l.distance_fade_enabled = true
	l.distance_fade_begin = 110.0
	l.distance_fade_length = 50.0
	return l


static func _lamps(track: Track, city: Node3D) -> void:
	var steel: Array[Transform3D] = []
	var heads: Array[Transform3D] = []
	var count := roundi(track.length / LAMP)
	for k in count:
		var i := roundi(float(k) / count * track.n)
		var s := 1.0 if k % 2 else -1.0
		steel.append(track.pose(i, s * 11.4, 4.6).scaled_local(Vector3(0.22, 10.0, 0.22)))
		steel.append(track.pose(i, s * 9.6, 9.6).scaled_local(Vector3(3.8, 0.16, 0.2)))
		heads.append(track.pose(i, s * 8.0, 9.48).scaled_local(Vector3(1.5, 0.12, 0.5)))
		city.add_child(_lamp_light(track.pose(i, s * 7.4, 8.6).origin, AMBER, 13.0, 22.0))
	track._boxes(steel, track._mat(Color(0.03, 0.03, 0.035)))
	track._boxes(heads, _neon(Color(1.0, 0.75, 0.45), 9.0))


## Неоновые вывески вдоль улиц и щиты со стрелками перед поворотами.
static func _signs(track: Track, city: Node3D) -> void:
	var words: Array[String] = ["HOTEL", "NITRO", "24 H", "CAFE", "DRIFT", "SUSHI", "TURBO", "CLUB", "TAXI", "BAR"]
	var colors := [PINK, CYAN, Color(0.6, 0.25, 1.0), Color(0.2, 1.0, 0.45), Color(1.0, 0.35, 0.05)]
	for k in 34:
		var i := int((k + 0.5) / 34.0 * track.n)
		if absf(track.curv[i]) > 0.002 or absf(track.pos[i].y) > 1.0:
			continue
		var s := 1.0 if k % 2 else -1.0
		var c: Color = colors[k % colors.size()]
		var text := Label3D.new()
		text.text = "\n".join(words[k % words.size()].split(""))
		text.font_size = 160
		text.pixel_size = 0.014
		text.line_spacing = -46.0
		text.outline_size = 0
		text.modulate = Color(c.r * 3.0, c.g * 3.0, c.b * 3.0)
		text.transform = track.pose(i, s * 13.8, 13.0)
		city.add_child(text)
		var frame: Array[Transform3D] = []
		var high: float = 2.05 * words[k % words.size()].length() + 1.0
		for e: float in [-1.0, 1.0]:
			frame.append(track.pose(i, s * 13.8 + e * 1.5, 13.0).scaled_local(Vector3(0.14, high, 0.14)))
			frame.append(track.pose(i, s * 13.8, 13.0 + e * high / 2).scaled_local(Vector3(3.0, 0.14, 0.14)))
		track._boxes(frame, _neon(colors[(k + 2) % colors.size()], 3.5))
		city.add_child(_lamp_light(track.pose(i, s * 11.5, 8.0).origin, c, 6.0, 18.0))
	var i := 0
	while i < track.n:
		if absf(track.curv[i]) > 0.008:
			var last := i
			while last < track.n and absf(track.curv[last]) > 0.008:
				last += 1
			_board(track, city, i, (i + last) / 2, signf(track.curv[i]))
			i = last
		i += 1


## Щит стоит за внешним краем поворота, лицом к тому, кто подъезжает.
static func _board(track: Track, city: Node3D, from: int, mid: int, side: float) -> void:
	var there := track.pose(mid, -side * 19.0, 0.0).origin
	var face := track.fwd[posmod(from - 6, track.n)]
	face = Vector3(face.x, 0, face.z).normalized()
	var xf := Transform3D(Basis(face.cross(Vector3.UP), Vector3.UP, -face), there + Vector3.UP * 9.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(24, 8)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/city_board.gdshader")
	mat.set_shader_parameter("dir", side)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.transform = xf
	city.add_child(mi)
	track._boxes([xf.translated_local(Vector3(0, 0, -0.35)).scaled_local(Vector3(24.8, 8.8, 0.5)),
		xf.translated_local(Vector3(-8, -7, -0.5)).scaled_local(Vector3(0.6, 9, 0.5)),
		xf.translated_local(Vector3(8, -7, -0.5)).scaled_local(Vector3(0.6, 9, 0.5))] as Array[Transform3D], track._mat(Color(0.03, 0.03, 0.04)))
	city.add_child(_lamp_light(xf.translated_local(Vector3(0, -2, 6)).origin, PINK, 7.0, 22.0))


## Неоновая галерея: световые рамы над улицей.
static func _arches(track: Track, city: Node3D) -> void:
	var a := track.nearest(Vector3(330, 0, -192))
	var b := track.nearest(Vector3(520, 0, -192))
	for tone in 2:
		var bars: Array[Transform3D] = []
		for i in range(a + tone * 3, b, 6):
			for s: float in [-1.0, 1.0]:
				bars.append(track.pose(i, s * 11.0, 4.6).scaled_local(Vector3(0.3, 10.2, 0.3)))
			bars.append(track.pose(i, 0.0, 9.7).scaled_local(Vector3(22.3, 0.3, 0.3)))
			if (i - a) % 4 == 0:  # свет через раму: каждый источник стоит времени кадра
				city.add_child(_lamp_light(track.pose(i, 0.0, 8.0).origin, [CYAN, PINK][tone], 5.0, 15.0))
		track._boxes(bars, _neon([CYAN, PINK][tone], 5.0))
