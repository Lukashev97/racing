extends RefCounted
## Глава 3. Зимний перевал: серпантин вверх, снегопад, укатанный снег и лёд, спуск к замёрзшему озеру.

const ID := "pass"
const TITLE := "Зимний перевал"
const PRIZE := "p1"
const GRIP := 0.88  # снег и лёд
const NIGHT := false
const ROAD := "res://shaders/pass_road.gdshader"
const WALL := "res://shaders/pass_wall.gdshader"

# Углы дороги в плане: [x, z, радиус]. Круг начинается в точке START и идёт на север.
const START := Vector2(0, 60)
const CORNERS := [
	[0, -200, 75], [440, -235, 57], [430, -352, 57], [95, -330, 58], [105, -450, 58], [380, -505, 260],
	[690, -455, 95], [715, -170, 160], [560, 10, 110], [700, 190, 90], [560, 350, 100], [270, 300, 240], [0, 370, 95]]
# Высота: [доля круга, метры]. Между точками ровный уклон, переломы сглажены.
const HEIGHTS := [[0.0, 0.0], [0.09, 1.0], [0.2, 24.0], [0.44, 104.0], [0.49, 105.0], [0.62, 77.0], [0.7, 46.0], [0.83, 8.0], [0.92, 0.0]]
const RAMPS := [[9, 5.5], [96, -5.5], [210, 5.5], [360, -5.5], [456, 5.5], [692, -5.5]]
const SPOTS := [[0.05, 0.0, Pickups.NITRO], [0.17, 4.0, Pickups.NITRO], [0.29, -4.0, Pickups.ARMOR], [0.4, 0.0, Pickups.NITRO],
	[0.53, 5.0, Pickups.NITRO], [0.66, -5.0, Pickups.NITRO], [0.8, 0.0, Pickups.ARMOR], [0.92, 3.0, Pickups.NITRO]]

const EVENTS := [
	{title = "Первый снег", mode = "race", laps = 2, rivals = [0, 1, 2, 3], power = 0.02,
		about = "Гонка на два круга. На снегу машину сносит, входите в поворот заносом",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["ramps", 7, "Прыгнуть с семи трамплинов"]]},
	{title = "Серпантин", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = 0.025,
		about = "Гонка на три круга. Занос в каждом повороте копит нитро",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["drift", 4200, "Проехать 4200 м в заносе"]]},
	{title = "Лавина", mode = "hunt", time = 90.0, rivals = [0, 1, 2, 3], power = 0.01, anger = 3.0,
		about = "90 секунд: побеждает тот, кто собьёт больше всех",
		goals = [["knocks", 3, "Сбить троих"], ["place", 1, "Сбить больше всех"], ["knocks", 5, "Сбить пятерых"]]},
	{title = "Последний на перевале", mode = "out", rivals = [0, 1, 2, 3], power = 0.025, anger = 1.5,
		about = "Первый вылет через 40 секунд, дальше каждые 20 выбывает последний",
		goals = [["place", 3, "Остаться в тройке"], ["place", 1, "Остаться последним на трассе"], ["knocks", 2, "Сбить двоих"]]},
	{title = "Гололёд", mode = "race", laps = 4, rivals = [0, 1, 2, 3], power = 0.03, anger = 1.8,
		about = "Гонка на четыре круга. Соперники быстрее и злее",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["clean", 0, "Ни разу не разбиться"]]},
	{title = "Дуэль с Вихрем", mode = "race", laps = 3, rivals = [1], power = 0.03, anger = 2.2, boss = true,
		about = "Один на один, три круга. Победите, и его McLaren P1 GTR ваш",
		goals = [["place", 1, "Победить Вихря"], ["knocks", 1, "Сбить Вихря"], ["clean", 0, "Ни разу не разбиться"]]},
]

const EN := {
	"Зимний перевал": "Winter Pass",
	"Первый снег": "First snow",
	"Гонка на два круга. На снегу машину сносит, входите в поворот заносом": "A two-lap race. The car slides on snow, so drift into the corners",
	"Прыгнуть с семи трамплинов": "Jump off seven ramps",
	"Серпантин": "Switchbacks",
	"Проехать 4200 м в заносе": "Drift for 4200 m",
	"Лавина": "Avalanche",
	"Сбить троих": "Knock out three",
	"Последний на перевале": "Last over the pass",
	"Гололёд": "Black ice",
	"Гонка на четыре круга. Соперники быстрее и злее": "A four-lap race. Rivals are faster and meaner",
	"Дуэль с Вихрем": "Duel with Whirlwind",
	"Один на один, три круга. Победите, и его McLaren P1 GTR ваш": "One on one, three laps. Win and his McLaren P1 GTR is yours",
	"Победить Вихря": "Beat Whirlwind",
	"Сбить Вихря": "Knock out Whirlwind",
}

const LAKE := Vector3(300, -6.0, 110)  # замёрзшее озеро внутри круга
const GALLERY := [306, 336]  # сечения противолавинной галереи

static var POINTS: Array[Vector3] = _road()


## Прямые и дуги по CORNERS, сглаженные скользящим средним: входы в повороты плавные, гребни пологие.
static func _road() -> Array[Vector3]:
	var flat := PackedVector2Array([START])
	for k in CORNERS.size():
		var at := Vector2(CORNERS[k][0], CORNERS[k][1])
		var a := (at - Vector2(CORNERS[k - 1][0], CORNERS[k - 1][1])).normalized()
		var next: Array = CORNERS[(k + 1) % CORNERS.size()]
		var b := (Vector2(next[0], next[1]) - at).normalized()
		var r: float = CORNERS[k][2]
		var turn := a.angle_to(b)
		var from := at - a * r * absf(tan(turn / 2))
		var mid := from + a.orthogonal() * -signf(turn) * r
		for j in 25:
			flat.append(mid + (from - mid).rotated(turn * j / 24.0))
	flat.append(START)
	var line := Curve2D.new()
	for p in flat:
		line.add_point(p)
	var count := roundi(line.get_baked_length() / 4.0)
	var out: Array[Vector3] = []
	for i in count:
		var part := float(i) / count
		var k := HEIGHTS.size() - 1
		while HEIGHTS[k][0] > part:
			k -= 1
		var to: float = HEIGHTS[k + 1][0] if k + 1 < HEIGHTS.size() else 1.0
		var high: float = lerpf(HEIGHTS[k][1], HEIGHTS[(k + 1) % HEIGHTS.size()][1], (part - HEIGHTS[k][0]) / (to - HEIGHTS[k][0]))
		var p := line.sample_baked(part * line.get_baked_length())
		out.append(Vector3(p.x, high, p.y))
	for pass_ in 2:
		out = _smooth(out, 4, 15)
	var few: Array[Vector3] = []
	for i in range(0, count - 2, 5):
		few.append(out[i])
	return few


static func _smooth(p: Array[Vector3], wide: int, tall: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in p.size():
		var s := Vector3.ZERO
		for k in range(-tall, tall + 1):
			var q := p[posmod(i + k, p.size())]
			s.y += q.y / (2 * tall + 1)
			if absi(k) <= wide:
				s += Vector3(q.x, 0, q.z) / (2 * wide + 1)
		out.append(s)
	return out


static func light(sun: DirectionalLight3D, env: Environment) -> void:
	sun.rotation_degrees = Vector3(-13, 38, 0)  # низкое зимнее солнце над долиной
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.74, 0.54)
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/pass_sky.gdshader")
	sky.set_shader_parameter("clouds", Canyon.noise_tex(0.008))
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_energy = 0.52
	env.glow_intensity = 0.5
	env.fog_light_color = Color(0.47, 0.57, 0.72)
	env.fog_sun_scatter = 0.2
	env.fog_density = 0.0019
	env.adjustment_saturation = 1.08


static func build(track: Track) -> void:
	track.posts(Color(1.0, 0.3, 0.12), Color(1.0, 0.2, 0.05))
	var hills := Hills.new(track)
	track.add_child(hills)
	hills.build()
	track.add_child(Snow.new())


## Снегопад: хлопья живут в коробке вокруг камеры, шейдер переносит вылетевшие на другую сторону.
class Snow extends MultiMeshInstance3D:
	var _last := Vector3.INF
	var _flow := Vector3.ZERO

	func _init() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/pass_flakes.gdshader")
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		quad.material = mat
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.use_custom_data = true
		multimesh.mesh = quad
		multimesh.instance_count = 3500
		for i in multimesh.instance_count:
			multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	func _process(dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null or dt <= 0.0:
			return
		var v := (cam.global_position - _last) / dt
		_last = cam.global_position
		if v.length() < 200.0:  # камеру переставили: не размазывать хлопья
			_flow = _flow.lerp(v, 1.0 - exp(-8.0 * dt))
		(multimesh.mesh.material as ShaderMaterial).set_shader_parameter("flow", _flow)


## Горы вокруг перевала. Сетка, россыпи и поиск дороги общие с каньоном, свои рельеф и предметы.
class Hills extends Canyon:
	const GRID := 16.0
	var _low := Vector2i.ZERO
	var _wide := 0
	var _base := PackedFloat32Array()  # высота склона: средняя по дороге вокруг, ближняя важнее
	var _away := PackedFloat32Array()  # расстояние до дороги

	func _init(t: Track) -> void:
		super(t)
		var lo := Vector2.INF
		var hi := -Vector2.INF
		for p in t.pos:
			lo = lo.min(Vector2(p.x, p.z))
			hi = hi.max(Vector2(p.x, p.z))
		_low = Vector2i(((lo - Vector2.ONE * 520.0) / GRID).floor())
		var size := Vector2i(((hi + Vector2.ONE * 520.0) / GRID).ceil()) - _low
		_wide = size.x
		_base.resize(size.x * size.y)
		_away.resize(size.x * size.y)
		var few: Array[Vector3] = []
		for i in range(0, t.n, 4):
			few.append(t.pos[i])
		var row := func(j: int) -> void:
			for i in _wide:
				var x := (_low.x + i) * GRID
				var z := (_low.y + j) * GRID
				var sum := 0.0
				var all := 0.0
				var best := INF
				for p in few:
					var d := (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z)
					var w := 1.0 / (d * d + 5000.0)
					sum += p.y * w
					all += w
					best = minf(best, d)
				_base[j * _wide + i] = sum / all
				_away[j * _wide + i] = sqrt(best)
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(row, size.y))

	func _pick(a: PackedFloat32Array, x: float, z: float) -> float:
		var u := x / GRID - _low.x
		var v := z / GRID - _low.y
		var k := int(v) * _wide + int(u)
		u -= floorf(u)
		v -= floorf(v)
		return lerpf(lerpf(a[k], a[k + 1], u), lerpf(a[k + _wide], a[k + _wide + 1], u), v)

	func height(x: float, z: float) -> float:
		var q := road_at(x, z)
		if q.x < 10.7:
			return q.y - 0.9
		var d := q.x if q.x < 80.0 else _pick(_away, x, z)
		var soft := _noise.get_noise_2d(x * 0.03, z * 0.03)
		var rough := _ridge.get_noise_2d(x * 0.012, z * 0.012)
		var h := lerpf(q.y, _pick(_base, x, z), smoothstep(13.0, 36.0, d))
		h += -0.9 + smoothstep(10.7, 13.4, d) * (2.0 + 1.6 * soft)  # отвал от снегоуборщика
		h -= 1.3 * smoothstep(15.0, 23.0, d)
		h += 5.0 * soft * smoothstep(16.0, 60.0, d)
		var open := exp(-Vector2(x - LAKE.x, z - LAKE.z).length_squared() / 110000.0)  # над озером долина открыта
		# Скалы у дороги стоят не везде: между ними виден перевал целиком.
		var wide := 19.0 + 60.0 * smoothstep(-0.12, 0.32, _noise.get_noise_2d(x * 0.0045 + 9.0, z * 0.0045))
		var t := d - wide - 12.0 * absf(rough)
		h += (13.0 * smoothstep(0.0, 8.0, t) + 15.0 * smoothstep(14.0, 25.0, t + 6.0 * rough)) * (1.0 - smoothstep(0.1, 0.5, open))
		# Хребты за дорогой: на юге ниже, чтобы солнце доставало до трассы.
		var peak := smoothstep(0.05, 1.05, 0.5 + 0.5 * _ridge.get_noise_2d(x * 0.0026 + 3.0, z * 0.0026))
		var far := smoothstep(70.0, 420.0, d) * lerpf(0.3, 1.0, smoothstep(420.0, -100.0, z))
		h += far * (50.0 + 210.0 * peak + 26.0 * rough)
		var r := Vector2(x - LAKE.x, z - LAKE.z).length() + 45.0 * _noise.get_noise_2d(x * 0.012, z * 0.012)
		return lerpf(h, LAKE.y - 3.0 + 0.02 * r, smoothstep(185.0, 95.0, r) * smoothstep(22.0, 60.0, d))

	func build() -> void:
		_terrain()
		var snow := _ground_mat()
		for c: MeshInstance3D in get_children():
			c.material_override = snow
		_lake()
		_forest(snow)
		_gallery()
		_village()
		_cable_car()
		_summit()

	func _ground_mat() -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/pass_snow.gdshader")
		m.set_shader_parameter("grain", noise_tex(0.012))
		m.set_shader_parameter("bumps", noise_tex(0.014, true, true))
		m.set_shader_parameter("cracks", noise_tex(0.009, false, true))
		return m

	func _lake() -> void:
		var plane := PlaneMesh.new()
		plane.size = Vector2(420, 420)
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/pass_ice.gdshader")
		mat.set_shader_parameter("grain", noise_tex(0.012))
		mat.set_shader_parameter("cracks", noise_tex(0.009, false, true))
		plane.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = plane
		mi.position = LAKE
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	func _steep(x: float, z: float) -> float:
		return absf(height(x + 1.5, z) - height(x - 1.5, z)) + absf(height(x, z + 1.5) - height(x, z - 1.5))

	## Ели рощами, выше к перевалу реже. Между ними камни под снегом.
	func _forest(snow: Material) -> void:
		_rng.seed = 33
		var trees: Array[Transform3D] = []
		var rocks: Array[Transform3D] = []
		for i in track.n:
			for k in 10:
				var side := (14.5 + 120.0 * pow(_rng.randf(), 1.7)) * (1.0 if _rng.randf() < 0.5 else -1.0)
				var p := track.pos[i] + track.right[i] * side + track.fwd[i] * _rng.randf_range(-2, 2)
				if road_at(p.x, p.z).x < 14.0:
					continue
				p.y = height(p.x, p.z)
				if p.y < LAKE.y + 1.5 or _steep(p.x, p.z) > 3.4:
					continue
				var turn := Basis(Vector3.UP, _rng.randf() * TAU)
				var grove := _noise.get_noise_2d(p.x * 0.011, p.z * 0.011) + 0.35 - 0.006 * maxf(0.0, p.y - 20.0)
				if grove > _rng.randf_range(0.0, 0.5):
					var tall := _rng.randf_range(0.7, 1.5)
					trees.append(Transform3D(turn.scaled(Vector3(1.0, _rng.randf_range(0.95, 1.25), 1.0) * tall), p - Vector3.UP * 0.4))
				elif _rng.randf() < 0.2:
					var size := _rng.randf_range(0.5, 2.4)
					rocks.append(Transform3D(turn * Basis.from_scale(Vector3(1.0, _rng.randf_range(0.5, 0.9), _rng.randf_range(0.7, 1.2)) * size), p))
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 0.95
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_scatter(_spruce_mesh(), trees, mat, 300.0)
		_scatter(_rock_mesh(), rocks, snow, 220.0)

	## Ель: ярусы лап-клиньев, каждая согнута под снегом. Сверху бело, снизу и в глубине тёмная хвоя.
	func _spruce_mesh() -> Mesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var white := Color(0.62, 0.68, 0.77)
		var green := Color(0.03, 0.06, 0.047)
		var put := func(p: Vector3, c: Color, n: Vector3) -> void:
			st.set_color(c)
			st.set_normal(n)
			st.add_vertex(p)
		const TIERS := 7
		for tier in TIERS:
			var up := tier / float(TIERS)
			var y := 1.5 + 6.6 * up
			var reach := 2.35 * (1.0 - up) + 0.35
			var arms := 7 - tier / 2
			for k in arms:
				var a := TAU * (k + 0.5 * (tier % 2) + _rng.randf_range(-0.12, 0.12)) / arms
				var out := Vector3(cos(a), 0, sin(a))
				var wide := Vector3(-out.z, 0, out.x) * reach * 0.42
				var far := reach * _rng.randf_range(0.8, 1.12)
				var root := Vector3.UP * (y + 0.95)
				var mid := out * far * 0.55 + Vector3.UP * (y + 0.42)
				var tip := out * far + Vector3.UP * (y - 0.35)
				var tone := white.lerp(green, _rng.randf_range(0.0, 0.4))
				for s: float in [-1.0, 1.0]:  # две половины лапы скатами, как у палатки
					var edge := mid + wide * s - Vector3.UP * 0.42
					var n := (out * 0.5 + Vector3.UP * 0.75 + wide.normalized() * s * 0.65).normalized()
					for v: Array in [[root, tone.lerp(green, 0.5)], [mid, tone], [edge, green], [mid, tone], [tip, tone.lerp(green, 0.3)], [edge, green]]:
						put.call(v[0], v[1], n)
		for k in 3:  # макушка
			var a := TAU * k / 3.0
			var b := TAU * (k + 1) / 3.0
			for v: Vector3 in [Vector3(0, 9.5, 0), Vector3(cos(a) * 0.3, 8.0, sin(a) * 0.3), Vector3(cos(b) * 0.3, 8.0, sin(b) * 0.3)]:
				put.call(v, white if v.y > 9.0 else green, Vector3(v.x, 0.3, v.z).normalized())
		for k in 5:  # ствол
			var a := Vector3(cos(TAU * k / 5.0), 0, sin(TAU * k / 5.0)) * 0.22
			var b := Vector3(cos(TAU * (k + 1) / 5.0), 0, sin(TAU * (k + 1) / 5.0)) * 0.22
			for v: Vector3 in [a, a + Vector3.UP * 2.6, b, b, a + Vector3.UP * 2.6, b + Vector3.UP * 2.6]:
				put.call(v, Color(0.06, 0.045, 0.035), a.normalized())
		return st.commit()

	## Противолавинная галерея: стена со стороны горы, колонны со стороны долины, снег на крыше.
	func _gallery() -> void:
		var stone: Array[Transform3D] = []
		var snow: Array[Transform3D] = []
		var lamps: Array[Transform3D] = []
		for i in range(GALLERY[0], GALLERY[1]):
			var long := track.seg + 0.25
			stone.append(track.pose(i, 0.6, 8.2).scaled_local(Vector3(25.4, 0.8, long)))
			stone.append(track.pose(i, -11.7, 3.4).scaled_local(Vector3(0.7, 10.0, long)))
			snow.append(track.pose(i, 0.4, 9.0).scaled_local(Vector3(26.2, 1.0, long)))
			if i % 2 == 0:
				stone.append(track.pose(i, 11.6, 3.4).scaled_local(Vector3(0.9, 10.0, 0.9)))
				stone.append(track.pose(i, 0.0, 7.6).scaled_local(Vector3(23.0, 0.8, 0.6)))
			if i % 4 == 0:
				lamps.append(track.pose(i, -10.9, 6.0).scaled_local(Vector3(0.25, 0.25, 1.6)))
		for i: int in GALLERY:  # порталы
			stone.append(track.pose(i, 0.0, 8.9).scaled_local(Vector3(26.6, 2.4, 0.9)))
		var grey := StandardMaterial3D.new()
		grey.albedo_color = Color(0.3, 0.31, 0.33)
		grey.roughness = 0.9
		grey.albedo_texture = noise_tex(0.012)
		grey.uv1_triplanar = true
		grey.uv1_world_triplanar = true
		grey.uv1_scale = Vector3.ONE * 0.12
		track._boxes(stone, grey)
		track._boxes(snow, _snow_mat())
		track._boxes(lamps, _glow(Color(1.0, 0.7, 0.35), 5.0))

	static func _snow_mat() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.74, 0.78, 0.83)
		m.roughness = 0.9
		return m

	static func _glow(c: Color, power: float) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = power
		return m

	## Деревня у старта и приют на перевале: срубы под снежными крышами, окна светятся.
	func _village() -> void:
		var wood: Array[Transform3D] = []
		var base: Array[Transform3D] = []
		var glass: Array[Transform3D] = []
		var roofs: Array[Transform3D] = []
		for h: Array in [[12, -24], [22, 25], [31, -27], [40, 24], [842, 27], [832, -25], [822, 26], [812, -29], [384, 27], [395, 25]]:
			var xf := track.pose(h[0], h[1], 0.0)
			var at := xf.origin
			at.y = INF
			for c: Vector2 in [Vector2(5, 5), Vector2(-5, 5), Vector2(5, -5), Vector2(-5, -5)]:
				at.y = minf(at.y, height(at.x + c.x, at.z + c.y))
			var face := Vector3(xf.basis.x.x, 0, xf.basis.x.z).normalized() * -signf(h[1])  # к дороге
			var home := Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), at)
			var wide := _rng.randf_range(9.0, 12.0)
			base.append(home.translated_local(Vector3(0, 0.6, 0)).scaled_local(Vector3(wide, 3.6, 8.4)))
			wood.append(home.translated_local(Vector3(0, 4.3, 0)).scaled_local(Vector3(wide + 0.4, 4.0, 8.8)))
			wood.append(home.translated_local(Vector3(0, 2.6, 5.0)).scaled_local(Vector3(wide + 0.4, 0.25, 1.6)))
			wood.append(home.translated_local(Vector3(0, 3.4, 5.7)).scaled_local(Vector3(wide + 0.4, 0.18, 0.15)))
			roofs.append(home.translated_local(Vector3(0, 8.2, 0.4)).scaled_local(Vector3(wide + 2.6, 3.8, 11.6)))
			base.append(home.translated_local(Vector3(wide * 0.28, 8.8, -1.5)).scaled_local(Vector3(0.9, 3.4, 0.9)))
			for k in 4:
				glass.append(home.translated_local(Vector3((k - 1.5) * wide * 0.23, 4.5, 4.45)).scaled_local(Vector3(1.1, 1.3, 0.1)))
			glass.append(home.translated_local(Vector3(-wide * 0.25, 1.4, 4.25)).scaled_local(Vector3(1.4, 1.2, 0.1)))
		track._boxes(base, track._mat(Color(0.26, 0.25, 0.25)))
		track._boxes(wood, track._mat(Color(0.17, 0.085, 0.045)))
		track._boxes(glass, _glow(Color(1.0, 0.62, 0.25), 3.0))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = PrismMesh.new()
		mm.instance_count = roofs.size()
		for i in roofs.size():
			mm.set_instance_transform(i, roofs[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _snow_mat()
		add_child(mi)

	## Канатная дорога из деревни на перевал, над всеми витками серпантина.
	func _cable_car() -> void:
		var a := Vector2(55, 120)
		var b := Vector2(565, -590)
		var steel: Array[Transform3D] = []
		var cabins: Array[Transform3D] = []
		var glass: Array[Transform3D] = []
		var way := (b - a).normalized()
		var turn := Basis.looking_at(Vector3(way.x, 0, way.y))
		var tops: Array[Vector3] = []
		for k in 8:
			var p := a.lerp(b, k / 7.0)
			while road_at(p.x, p.y).x < 20.0:
				p += way * 4.0
			var at := Vector3(p.x, height(p.x, p.y), p.y)
			var tall := 24.0
			for j in range(-8, 9):  # трос проходит высоко и над буграми между опорами
				tall = maxf(tall, height(p.x + way.x * j * 8.0, p.y + way.y * j * 8.0) - at.y + 20.0)
			steel.append(Transform3D(turn, at + Vector3.UP * (tall / 2 - 2.0)).scaled_local(Vector3(1.1, tall + 4.0, 1.1)))
			steel.append(Transform3D(turn, at + Vector3.UP * tall).scaled_local(Vector3(8.4, 0.7, 0.9)))
			tops.append(at + Vector3.UP * tall)
		for k in tops.size() - 1:
			for s: float in [-3.8, 3.8]:
				var from := tops[k] + turn.x * s
				var to := tops[k + 1] + turn.x * s
				var last := from
				for j in range(1, 9):
					var u := j / 8.0
					var p := from.lerp(to, u) - Vector3.UP * 14.0 * u * (1.0 - u)
					steel.append(Transform3D(Basis.looking_at(p - last), (p + last) / 2).scaled_local(Vector3(0.12, 0.12, p.distance_to(last))))
					if j == (3 if s < 0 else 6):
						steel.append(Transform3D(turn, p - Vector3.UP * 1.0).scaled_local(Vector3(0.15, 2.0, 0.15)))
						cabins.append(Transform3D(turn, p - Vector3.UP * 3.2).scaled_local(Vector3(2.4, 2.6, 3.2)))
						glass.append(Transform3D(turn, p - Vector3.UP * 2.9).scaled_local(Vector3(2.5, 1.0, 2.7)))
					last = p
		track._boxes(steel, track._mat(Color(0.12, 0.13, 0.15)))
		track._boxes(cabins, track._mat(Color(0.7, 0.05, 0.03)))
		track._boxes(glass, _glow(Color(1.0, 0.75, 0.45), 1.2))

	## Знак с высотой там, где подъём сменяется спуском.
	func _summit() -> void:
		var i := int(0.465 * track.n)
		var xf := track.pose(i, -13.4, 4.6)
		track._boxes([xf.scaled_local(Vector3(5.4, 2.2, 0.2)), xf.translated_local(Vector3(-1.9, -3.0, -0.1)).scaled_local(Vector3(0.18, 6.0, 0.18)),
			xf.translated_local(Vector3(1.9, -3.0, -0.1)).scaled_local(Vector3(0.18, 6.0, 0.18))] as Array[Transform3D], track._mat(Color(0.02, 0.09, 0.3)))
		var text := Label3D.new()
		text.text = "2108 m"
		text.font_size = 160
		text.pixel_size = 0.0085
		text.outline_size = 0
		text.transform = xf.translated_local(Vector3(0, 0, 0.13))
		add_child(text)
