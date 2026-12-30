extends RefCounted
## Глава 4. Побережье на закате: пляж, мост через бухту, галерея в скале, верхняя дорога над морем.

const ID := "coast"
const TITLE := "Побережье на закате"
const PRIZE := "one1"
const GRIP := 1.0
const NIGHT := false
const ROAD := "res://shaders/coast_road.gdshader"
const WALL := "res://shaders/coast_wall.gdshader"
# Нижняя дорога идёт на север у самой воды, верхняя возвращается на юг по склону. Море на западе.
const POINTS: Array[Vector3] = [
	Vector3(0, 3, 150), Vector3(0, 3, -26), Vector3(18, 3.5, -202), Vector3(62, 9, -370),
	Vector3(35, 12, -537), Vector3(-62, 14, -678), Vector3(-79, 15, -836), Vector3(18, 20, -968),
	Vector3(176, 28, -994), Vector3(299, 36, -898), Vector3(326, 40, -739), Vector3(255, 41, -590),
	Vector3(238, 36, -422), Vector3(317, 34, -273), Vector3(361, 38, -106), Vector3(308, 37, 53),
	Vector3(264, 29, 202), Vector3(282, 17, 361), Vector3(220, 7, 493), Vector3(88, 3.5, 502),
	Vector3(13, 3, 361)]
const RAMPS := [[28, -5.5], [74, 5.5], [128, -5.5], [546, 5.5], [606, -5.5], [812, 5.5]]
const SPOTS := [[0.05, 0.0, Pickups.NITRO], [0.17, 4.0, Pickups.NITRO], [0.27, -4.0, Pickups.ARMOR], [0.4, 0.0, Pickups.NITRO],
	[0.53, -5.0, Pickups.NITRO], [0.65, 4.0, Pickups.NITRO], [0.78, 0.0, Pickups.ARMOR], [0.9, 3.0, Pickups.NITRO]]

const EVENTS := [
	{title = "Вдоль прибоя", mode = "race", laps = 2, rivals = [0, 1, 2, 3], power = 0.03, anger = 1.2,
		about = "Гонка на два круга. Повороты длинные, газ почти не отпускаем",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["ramps", 7, "Прыгнуть с семи трамплинов"]]},
	{title = "Морская охота", mode = "hunt", time = 90.0, rivals = [0, 1, 2, 3], power = 0.03, anger = 2.8,
		about = "90 секунд: побеждает тот, кто собьёт больше всех",
		goals = [["knocks", 2, "Сбить двоих"], ["place", 1, "Сбить больше всех"], ["knocks", 6, "Сбить шестерых"]]},
	{title = "Солнце садится", mode = "out", rivals = [0, 1, 2, 3], power = 0.035, anger = 1.5,
		about = "Первый вылет через 40 секунд, дальше каждые 20 выбывает последний",
		goals = [["place", 3, "Остаться в тройке"], ["place", 1, "Остаться последним на трассе"], ["knocks", 2, "Сбить двоих"]]},
	{title = "Длинная дуга", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = 0.038, anger = 1.5,
		about = "Гонка на три круга. Занос в длинных поворотах копит нитро",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["drift", 3500, "Проехать 3500 м в заносе"]]},
	{title = "Последний луч", mode = "race", laps = 3, rivals = [0, 1, 2, 3], power = 0.04, anger = 2.0,
		about = "Гонка на три круга. Все четверо едут на пределе",
		goals = [["place", 3, "Приехать в тройке"], ["place", 1, "Победить"], ["clean", 0, "Ни разу не разбиться"]]},
	{title = "Дуэль с Кометой", mode = "race", laps = 3, rivals = [0], power = 0.041, anger = 2.5, boss = true,
		about = "Финал, один на один, три круга. Победите, и его Koenigsegg One:1 ваша",
		goals = [["place", 1, "Победить Комету"], ["knocks", 1, "Сбить Комету"], ["clean", 0, "Ни разу не разбиться"]]},
]

const EN := {
	"Побережье на закате": "Sunset Coast",
	"Вдоль прибоя": "Along the surf",
	"Гонка на два круга. Повороты длинные, газ почти не отпускаем": "A two-lap race. Long bends, hardly ever off the throttle",
	"Прыгнуть с семи трамплинов": "Jump off seven ramps",
	"Морская охота": "Sea hunt",
	"Сбить шестерых": "Knock out six",
	"Солнце садится": "Going down",
	"Длинная дуга": "The long arc",
	"Гонка на три круга. Занос в длинных поворотах копит нитро": "A three-lap race. Drifting the long bends fills your nitro",
	"Проехать 3500 м в заносе": "Drift for 3500 m",
	"Последний луч": "Last ray",
	"Гонка на три круга. Все четверо едут на пределе": "A three-lap race. All four rivals are flat out",
	"Дуэль с Кометой": "Duel with Comet",
	"Финал, один на один, три круга. Победите, и его Koenigsegg One:1 ваша": "The final, one on one, three laps. Win and his Koenigsegg One:1 is yours",
	"Победить Комету": "Beat Comet",
	"Сбить Комету": "Knock out Comet",
}

const SUN := Vector3(-9.0, 213, 0)  # низкое солнце над морем: впереди слева на нижней дороге
# Береговая линия: [z, x воды, отсюда до холма, скалы вместо пляжа]. Между строками плавно.
const SHORE := [[620, 90, 110, 0.0], [520, 20, 110, 0.0], [430, -28, 95, 0.0], [330, -52, 90, 0.0], [-150, -52, 95, 0.0], [-235, -22, 70, 0.3],
	[-300, 112, 26, 1.0], [-370, 138, 24, 1.0], [-440, 116, 26, 1.0], [-515, 0, 62, 1.0], [-600, -36, 52, 1.0], [-700, -98, 46, 1.0],
	[-800, -112, 42, 1.0], [-900, -78, 46, 1.0], [-980, -30, 60, 1.0], [-1100, 60, 60, 1.0]]
const CAPE := Vector3(-168, 0, -800)  # мыс с маяком
const BRIDGE := [116, 156]  # сечения моста
const GALLERY := [236, 274]  # сечения галереи
const UPPER := [372, 716]  # верхняя дорога: справа внизу море
const WHITE := Color(0.86, 0.83, 0.78)


static func light(sun: DirectionalLight3D, env: Environment) -> void:
	sun.rotation_degrees = SUN
	sun.light_energy = 1.75
	sun.shadow_enabled = true
	sun.light_color = Color(1.0, 0.66, 0.42)
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/coast_sky.gdshader")
	sky.set_shader_parameter("clouds", Canyon.noise_tex(0.008))
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_energy = 1.0
	env.glow_intensity = 0.7
	env.fog_light_color = Color(0.7, 0.47, 0.46)
	env.fog_sun_scatter = 0.12
	env.fog_density = 0.0005
	env.adjustment_saturation = 1.12


static func build(track: Track) -> void:
	track.posts(Color(1.0, 0.95, 0.85), Color(1.0, 0.8, 0.5))
	var shore := Shore.new(track)
	track.add_child(shore)
	shore.build()


## Рельеф и предметы. Сетку, россыпи и камни берём у каньона, своя здесь форма берега.
class Shore extends Canyon:
	func _init(t: Track) -> void:
		super(t)


	## Строка береговой линии для этого z.
	func _coast(z: float) -> Vector3:
		var k := 0
		while k < SHORE.size() - 2 and z < SHORE[k + 1][0]:
			k += 1
		var a: Array = SHORE[k]
		var b: Array = SHORE[k + 1]
		var t := smoothstep(a[0], b[0], z)
		return Vector3(lerpf(a[1], b[1], t), lerpf(a[2], b[2], t), lerpf(a[3], b[3], t))


	## Берег без дороги.
	func _wild(x: float, z: float) -> float:
		var c := _coast(z)
		var spur := exp(-pow((z - CAPE.z) / 34.0, 2.0))
		var s := x - c.x + 88.0 * spur + 9.0 * _noise.get_noise_2d(x * 0.013, z * 0.013) * (0.4 + c.z)
		s = minf(s, minf(610.0 - z, z + 1080.0) + 14.0 * _noise.get_noise_2d(x * 0.01, z * 0.01 + 9.0))  # с юга и севера тоже море
		var rough := _ridge.get_noise_2d(x * 0.021, z * 0.021)
		var fine := _noise.get_noise_2d(x * 0.09, z * 0.09)
		var beach := maxf(s * 0.07, -14.0) if s < 0.0 else 2.3 * smoothstep(0.0, 42.0, s)
		var rocks := maxf(s * 0.7, -14.0) if s < 0.0 else (8.5 + 3.0 * rough) * smoothstep(0.0, 8.0, s + 3.0 * fine)
		var h := lerpf(beach, rocks, c.z)
		var t := s - c.y - 7.0 * rough - 4.0 * fine
		var town := smoothstep(-190.0, -120.0, z) * smoothstep(330.0, 200.0, z)  # под городком склон пологий
		var steps := 15.0 * smoothstep(0.0, 9.0, t) + 13.0 * smoothstep(26.0, 36.0, t + 5.0 * rough) + 9.0 * smoothstep(58.0, 72.0, t)
		var hill := lerpf(steps, 37.0 * clampf(t / 150.0, 0.0, 1.0), town)
		hill *= lerpf(1.0, 0.3, smoothstep(120.0, 440.0, z))
		hill += 95.0 * smoothstep(190.0, 560.0, t) * (0.75 + 0.7 * _noise.get_noise_2d(x * 0.004, z * 0.004 + 30.0))
		return h + hill + 1.1 * fine * smoothstep(20.0, 60.0, s)


	## Точка под верхней дорогой, со стороны моря: здесь склон не заслоняет вид.
	func _below(x: float, z: float) -> bool:
		var i: int = _hint.get(Vector2i(roundi(x / COARSE), roundi(z / COARSE)), 0)
		return i > UPPER[0] and i < UPPER[1] and (x - track.pos[i].x) * track.right[i].x + (z - track.pos[i].z) * track.right[i].z > 0.0


	func height(x: float, z: float) -> float:
		var wild := _wild(x, z)
		var q := road_at(x, z)
		if q.x > 110.0:
			return wild
		wild = minf(wild, q.y - 2.5 - 0.2 * (q.x - 13.0) + 60.0 * smoothstep(75.0, 109.0, q.x) + (0.0 if _below(x, z) else 400.0))
		var bay := smoothstep(-268.0, -292.0, z) * smoothstep(-470.0, -446.0, z) * float(x < 170.0)  # здесь мост
		var near := 1.0 - smoothstep(12.5, 30.0, q.x)
		return lerpf(wild, q.y - 0.9, near * (1.0 - bay))


	func build() -> void:
		_terrain()
		var ground := ShaderMaterial.new()
		ground.shader = load("res://shaders/coast_ground.gdshader")
		ground.set_shader_parameter("grain", noise_tex(0.012))
		ground.set_shader_parameter("bumps", noise_tex(0.014, true, true))
		ground.set_shader_parameter("cracks", noise_tex(0.009, false, true))
		for mi: MeshInstance3D in get_children():
			mi.mesh.surface_set_material(0, ground)
			if mi.get_aabb().end.y < -5.0:  # целиком под водой
				mi.free()
		var stone: ShaderMaterial = ground.duplicate()
		stone.set_shader_parameter("bare", 1.0)
		_rng.seed = 44
		_sea()
		_bridge()
		_gallery()
		_town()
		_lighthouse()
		_beach()
		_green(stone)
		_flags()


	func _sea() -> void:
		var from := Vector2(-300, -1200)
		var size := Vector2i(200, 500)  # точек, шаг 4 м
		var deep := PackedFloat32Array()
		deep.resize(size.x * size.y)
		var rows := []
		rows.resize(size.y)
		var task := WorkerThreadPool.add_group_task(func(j: int) -> void:
			var row := PackedFloat32Array()
			for i in size.x:
				row.append(-height(from.x + (i + 0.5) * 4.0, from.y + (j + 0.5) * 4.0))
			rows[j] = row, size.y)
		WorkerThreadPool.wait_for_group_task_completion(task)
		deep.clear()
		for row: PackedFloat32Array in rows:
			deep.append_array(row)
		var map := ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, deep.to_byte_array()))
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/coast_sea.gdshader")
		mat.set_shader_parameter("waves", noise_tex(0.014, true))
		mat.set_shader_parameter("foam_map", noise_tex(0.045, false, false, true))
		mat.set_shader_parameter("depth_map", map)
		mat.set_shader_parameter("area", Vector4(from.x, from.y, size.x * 4.0, size.y * 4.0))
		mat.set_shader_parameter("sun", Basis.from_euler(SUN * PI / 180.0) * Vector3.BACK)
		var plane := PlaneMesh.new()
		plane.size = Vector2(8000, 8000)
		plane.material = mat
		var mi := MeshInstance3D.new()
		mi.mesh = plane
		mi.position = Vector3(150, 0, -250)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


	## Вантовый мост через бухту: опоры в воде, два пилона, ванты к краям дороги.
	func _bridge() -> void:
		var white: Array[Transform3D] = []
		var ropes: Array[Transform3D] = []
		for i in range(BRIDGE[0], BRIDGE[1], 8):
			white.append(track.pose(i, 0.0, -9.6).scaled_local(Vector3(13.0, 17.0, 2.2)))
		for i in range(BRIDGE[0] - 4, BRIDGE[1] + 5):
			white.append(track.pose(i, 0.0, -0.75).scaled_local(Vector3(20.6, 0.9, track.seg * 1.12)))
		for i: int in [BRIDGE[0] + 10, BRIDGE[1] - 10]:
			for s: float in [-1.0, 1.0]:
				white.append(track.pose(i, s * 11.6, 8.0).scaled_local(Vector3(1.5, 46.0, 2.4)))
				for k: int in [-10, -8, -6, -4, -2, 2, 4, 6, 8, 10]:
					var a := track.pose(i, s * 11.4, 30.0 - absi(k) * 0.4).origin
					var b := track.pose(i + k, s * 10.4, 0.7).origin
					ropes.append(Transform3D(Basis.looking_at(b - a, Vector3.RIGHT), (a + b) / 2).scaled_local(Vector3(0.14, 0.14, a.distance_to(b))))
			white.append(track.pose(i, 0.0, 26.5).scaled_local(Vector3(23.0, 1.4, 1.6)))
			white.append(track.pose(i, 0.0, 13.0).scaled_local(Vector3(23.0, 1.0, 1.4)))
		track._boxes(white, track._mat(WHITE))
		track._boxes(ropes, track._mat(Color(0.9, 0.88, 0.85)))


	## Галерея в скале: крыша на столбах, солнце бьёт сквозь них полосами.
	func _gallery() -> void:
		var parts: Array[Transform3D] = []
		for i in range(GALLERY[0], GALLERY[1]):
			parts.append(track.pose(i, 3.6, 8.6).scaled_local(Vector3(31.0, 1.3, track.seg * 1.14)))
			if i % 3 == 0:
				parts.append(track.pose(i, -11.1, 3.0).scaled_local(Vector3(1.3, 10.4, 1.5)))
				parts.append(track.pose(i, 0.0, 7.7).scaled_local(Vector3(23.0, 0.8, 0.9)))
			parts.append(track.pose(i, 17.0, 4.0).scaled_local(Vector3(9.5, 10.0, track.seg * 1.14)))
		track._boxes(parts, track._mat(Color(0.7, 0.64, 0.56)))


	func _multi(mesh: Mesh, at: Array[Transform3D], data: Array[Color], mat: Material) -> void:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = at.size()
		for i in at.size():
			mm.set_instance_transform(i, at[i])
			mm.set_instance_custom_data(i, data[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		add_child(mi)


	## Белый городок на склоне между дорогами, у части домов синие купола.
	func _town() -> void:
		var at: Array[Transform3D] = []
		var data: Array[Color] = []
		var domes: Array[Transform3D] = []
		for gz in range(-190, 300, 13):
			for gx in range(44, 330, 13):
				var x := gx + _rng.randf_range(-3, 3)
				var z := gz + _rng.randf_range(-3, 3)
				var wide := Vector2(_rng.randf_range(7.0, 11.5), _rng.randf_range(7.0, 11.5))
				var skip := _rng.randf() < 0.24 + 0.5 * smoothstep(90.0, 160.0, absf(z - 40.0))
				if skip or road_at(x, z).x < 25.0:
					continue
				var low := INF
				var high := -INF
				for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
					var h := height(x + c.x * wide.x / 2, z + c.y * wide.y / 2)
					low = minf(low, h)
					high = maxf(high, h)
				if high - low > 6.0 or low < 1.5 or x > 230.0 and low > 36.0:
					continue
				var tall := high - low + _rng.randf_range(4.0, 8.5)
				var custom := Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf())
				var turn := Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12))
				at.append(Transform3D(turn * Basis.from_scale(Vector3(wide.x, tall, wide.y)), Vector3(x, low + tall / 2, z)))
				data.append(custom)
				var dice := _rng.randf()
				if dice < 0.4:  # второй этаж меньше первого
					at.append(Transform3D(turn * Basis.from_scale(Vector3(wide.x * 0.6, 3.6, wide.y * 0.65)), Vector3(x + 1.2, low + tall + 1.8, z - 0.8)))
					data.append(custom)
				elif dice < 0.52:
					domes.append(Transform3D(Basis.from_scale(Vector3.ONE * minf(wide.x, wide.y) * 0.42), Vector3(x, low + tall, z)))
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/coast_house.gdshader")
		_multi(BoxMesh.new(), at, data, mat)
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 24
		ball.rings = 12
		var blue := track._mat(Color(0.03, 0.16, 0.45))
		blue.roughness = 0.35
		_scatter(ball, domes, blue, 900.0)


	func _lighthouse() -> void:
		var foot := Vector3(CAPE.x, height(CAPE.x, CAPE.z) - 1.0, CAPE.z)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 6:
			_tube(st, [Vector3(0, k * 4.6, 0), Vector3(0, k * 4.6 + 4.6, 0)], [3.6 - k * 0.28, 3.32 - k * 0.28], Color(0.75, 0.06, 0.05) if k % 2 else WHITE, 20)
		_tube(st, [Vector3(0, 27.4, 0), Vector3(0, 28.2, 0)], [3.0, 3.0], WHITE, 20)
		_tube(st, [Vector3(0, 28.2, 0), Vector3(0, 28.21, 0)], [3.0, 0.1], WHITE, 20)
		_tube(st, [Vector3(0, 31.4, 0), Vector3(0, 33.6, 0)], [2.3, 0.1], Color(0.75, 0.06, 0.05), 20)
		_put(st, foot, 0.0)
		var lamp := CylinderMesh.new()
		lamp.top_radius = 1.5
		lamp.bottom_radius = 1.5
		lamp.height = 3.4
		var glow := track._mat(Color(1.0, 0.8, 0.5))
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.7, 0.35)
		glow.emission_energy_multiplier = 6.0
		lamp.material = glow
		var mi := MeshInstance3D.new()
		mi.mesh = lamp
		mi.position = foot + Vector3.UP * 29.8
		add_child(mi)
		var home: Array[Transform3D] = [Transform3D(Basis.from_scale(Vector3(8, 6, 11)), foot + Vector3(12, 3, 2))]
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/coast_house.gdshader")
		_multi(BoxMesh.new(), home, [Color(0.1, 0.2, 0.3)] as Array[Color], mat)


	func _paint(glow: float) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/coast_plant.gdshader")
		m.set_shader_parameter("glow", glow)
		return m


	func _put(st: SurfaceTool, at: Vector3, glow: float) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = _paint(glow)
		mi.position = at
		add_child(mi)


	static func _tri(st: SurfaceTool, n: Vector3, a: Vector3, b: Vector3, c: Vector3) -> void:
		st.set_normal(n)
		for p: Vector3 in [a, b, c]:
			st.add_vertex(p)


	## Труба по точкам: стволы, столбы, башня.
	static func _tube(st: SurfaceTool, path: Array, wide: Array, color: Color, sides := 6) -> void:
		color.a = 0.0
		st.set_color(color)
		for k in path.size() - 1:
			for s in sides:
				var a := Vector3(cos(TAU * s / sides), 0, sin(TAU * s / sides))
				var b := Vector3(cos(TAU * (s + 1) / sides), 0, sin(TAU * (s + 1) / sides))
				var q := [[path[k] + a * wide[k], a], [path[k] + b * wide[k], b], [path[k + 1] + a * wide[k + 1], a], [path[k + 1] + b * wide[k + 1], b]]
				for i: int in [0, 1, 2, 1, 3, 2]:  # снаружи по часовой стрелке
					st.set_normal(q[i][1])
					st.add_vertex(q[i][0])


	## Мятый шар: кроны, кусты, скалы в море. Снизу темнее.
	func _blob(st: SurfaceTool, at: Vector3, r: Vector3, color: Color, dent := 0.35, sides := 9, rings := 6) -> void:
		var spot := func(i: int, j: int) -> Array:
			var a := TAU * (i % sides) / sides
			var b := PI * j / rings
			var u := Vector3(cos(a) * sin(b), cos(b), sin(a) * sin(b))
			var p := u * r * (1.0 + dent * _noise.get_noise_3dv(u * 1.7 + at))
			return [at + p, (u / r).normalized(), color.darkened(0.55 * smoothstep(0.5, -0.8, u.y))]
		for j in rings:
			for i in sides:
				var q := [spot.call(i, j), spot.call(i + 1, j), spot.call(i, j + 1), spot.call(i + 1, j + 1)]
				for k: int in [0, 2, 1, 1, 2, 3]:
					st.set_color(q[k][2])
					st.set_normal(q[k][1])
					st.add_vertex(q[k][0])


	func _begin() -> SurfaceTool:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		return st


	func _palm_mesh() -> Mesh:
		var st := _begin()
		var path := []
		var wide := []
		for k in 8:
			var t := k / 7.0
			path.append(Vector3(1.5 * t * t, 8.6 * t, 0))
			wide.append(lerpf(0.3, 0.15, t) + (0.12 if k == 0 else 0.0))
		_tube(st, path, wide, Color(0.3, 0.22, 0.15))
		var top: Vector3 = path[-1]
		for f in 15:
			var a := TAU * f / 15.0 + _rng.randf_range(-0.15, 0.15)
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-sin(a), 0, cos(a))
			var lift := _rng.randf_range(0.1, 1.35)  # верхние листья торчат, нижние висят
			var spine := func(t: float) -> Vector3:
				return top + out * 3.9 * t * (1.0 - 0.12 * lift) + Vector3.UP * (lift * 2.0 * t - 3.0 * t * t)
			var tone := Color(0.13, 0.25, 0.06).lerp(Color(0.3, 0.33, 0.09), _rng.randf())
			for k in 13:
				var t := 0.12 + k * 0.068
				var p: Vector3 = spine.call(t)
				var next: Vector3 = spine.call(t + 0.075)
				var long := 1.05 * sin(PI * minf(1.0, t * 0.85 + 0.12))
				tone.a = t
				st.set_color(tone)
				for s: float in [-1.0, 1.0]:
					var tip := (p + next) / 2 + side * s * long + out * 0.35 - Vector3.UP * long * 0.55
					_tri(st, (Vector3.UP + side * s * 0.5).normalized(), p, next, tip)
		return st.commit()


	## Итальянская сосна: голый ствол и плоская крона зонтом.
	func _pine_mesh() -> Mesh:
		var st := _begin()
		var bark := Color(0.27, 0.16, 0.1)
		_tube(st, [Vector3.ZERO, Vector3(0.3, 4.0, 0), Vector3(0.2, 7.0, 0.2)], [0.42, 0.3, 0.22], bark)
		for k in 5:
			var a := TAU * k / 5.0
			var out := Vector3(cos(a) * 2.1, 8.7 + 0.5 * sin(k * 2.4), sin(a) * 2.1)
			_tube(st, [Vector3(0.2, 6.4, 0.2), out], [0.16, 0.08], bark, 4)
			_blob(st, out, Vector3(2.3, 1.05, 2.3), Color(0.085, 0.17, 0.045, 0.12), 0.7)
		_blob(st, Vector3(0.2, 9.6, 0.2), Vector3(2.6, 1.1, 2.6), Color(0.11, 0.2, 0.05, 0.12), 0.7)
		return st.commit()


	func _cypress_mesh() -> Mesh:
		var st := _begin()
		_tube(st, [Vector3.ZERO, Vector3(0, 1.5, 0)], [0.2, 0.2], Color(0.25, 0.17, 0.1))
		_blob(st, Vector3(0, 5.4, 0), Vector3(1.15, 5.0, 1.15), Color(0.05, 0.12, 0.045, 0.1), 0.5, 9, 9)
		return st.commit()


	func _bush_blob() -> Mesh:
		var st := _begin()
		for k in 3:
			var a := TAU * k / 3.0
			_blob(st, Vector3(cos(a) * 0.55, 0.45 + 0.15 * k, sin(a) * 0.55), Vector3(0.85, 0.7, 0.85), Color(0.12, 0.2, 0.06, 0.05).lerp(Color(0.26, 0.27, 0.1, 0.05), k * 0.3), 0.8, 7, 4)
		return st.commit()


	## Пальмы у пляжа, наверху сосны и кипарисы, везде кусты и камни.
	func _green(stone: Material) -> void:
		var palms: Array[Transform3D] = []
		var pines: Array[Transform3D] = []
		var cypresses: Array[Transform3D] = []
		var bushes: Array[Transform3D] = []
		var grass: Array[Transform3D] = []
		var rocks: Array[Transform3D] = []
		var stand := func(x: float, z: float, scale_: float) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * scale_), Vector3(x, height(x, z) - 0.15, z))
		for i in track.n:
			var low := track.pos[i].y < 5.5
			if i >= GALLERY[0] - 3 and i <= GALLERY[1] + 3 or i > BRIDGE[0] - 4 and i < BRIDGE[1] + 4:
				continue
			if low and i % 5 == 0:  # аллея вдоль набережной
				for s: float in [-1.0, 1.0]:
					var p := track.pos[i] + track.right[i] * s * (14.2 + _rng.randf())
					palms.append(stand.call(p.x, p.z, _rng.randf_range(0.85, 1.2)))
			elif not low and i % 4 == 0 and posmod(i / 60, 3) == 1:  # ряд кипарисов со стороны склона
				var p := track.pos[i] - track.right[i] * 14.5
				cypresses.append(stand.call(p.x, p.z, _rng.randf_range(0.8, 1.25)))
			for k in 6:
				var side := _rng.randf_range(13.0, 60.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
				var p := track.pos[i] + track.right[i] * side + track.fwd[i] * _rng.randf_range(-2, 2)
				if road_at(p.x, p.z).x < 13.0:
					continue
				var h := height(p.x, p.z)
				var steep := absf(height(p.x + 1.5, p.z) - height(p.x - 1.5, p.z)) + absf(height(p.x, p.z + 1.5) - height(p.x, p.z - 1.5))
				var dice := _rng.randf()
				if h < 0.4 or steep > 3.4:
					if h > -2.5 and h < 2.0 and dice < 0.25 and steep > 1.0:
						rocks.append(stand.call(p.x, p.z, _rng.randf_range(0.8, 3.0)))
				elif h < 3.2:
					if dice < 0.05 and absf(side) > 18.0:
						palms.append(stand.call(p.x, p.z, _rng.randf_range(0.7, 1.15)))
					elif dice < 0.3 and h > 1.5:
						grass.append(stand.call(p.x, p.z, _rng.randf_range(0.5, 1.0)))
				elif dice < (0.03 if _below(p.x, p.z) else 0.13) and absf(side) > 17.0:
					pines.append(stand.call(p.x, p.z, _rng.randf_range(0.8, 1.3)))
				elif dice < 0.62:
					bushes.append(stand.call(p.x, p.z, _rng.randf_range(0.6, 1.7)))
				elif dice < 0.72:
					rocks.append(stand.call(p.x, p.z, _rng.randf_range(0.4, 1.5)))
				else:
					grass.append(stand.call(p.x, p.z, _rng.randf_range(0.5, 1.1)))
		for k in 420:  # роща на дальних холмах
			var x := _rng.randf_range(150, 640)
			var z := _rng.randf_range(-980, 520)
			if road_at(x, z).x > 60.0 and height(x, z) > 12.0:
				pines.append(stand.call(x, z, _rng.randf_range(0.9, 1.6)))
		var leaf := _paint(0.35)
		_scatter(_palm_mesh(), palms, leaf, 420.0)
		_scatter(_pine_mesh(), pines, leaf, 420.0)
		_scatter(_cypress_mesh(), cypresses, leaf, 420.0)
		_scatter(_bush_blob(), bushes, leaf, 170.0)
		_scatter(_bush_mesh(), grass, _plant(Color(0.42, 0.4, 0.17)), 120.0)
		_scatter(_rock_mesh(), rocks, stone, 260.0)
		_stacks(stone)


	## Скалы, торчащие из моря.
	func _stacks(stone: Material) -> void:
		for q: Array in [[-150, -540, 13, 24], [-172, -562, 7, 12], [-235, -700, 16, 30], [-120, -470, 6, 9], [-190, -905, 11, 19], [-130, -985, 15, 27], [40, -1130, 14, 22], [-210, -330, 9, 12]]:
			var st := _begin()
			_blob(st, Vector3(q[0] * 0.01, 0, q[1] * 0.01), Vector3(q[2], q[3], q[2] * 0.8), Color.WHITE, 0.75, 26, 18)
			st.index()
			st.generate_normals()
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = stone
			mi.position = Vector3(q[0], -2.0, q[1])
			add_child(mi)


	## Зонты с лежаками на песке и яхты в море.
	func _beach() -> void:
		var tones := [Color(0.85, 0.13, 0.1), Color(0.02, 0.38, 0.48), Color(0.95, 0.55, 0.08)]
		for tone: Color in tones:
			var st := _begin()
			_tube(st, [Vector3.ZERO, Vector3(0, 2.5, 0)], [0.05, 0.05], WHITE, 5)
			for k in 10:
				var a := Vector3(cos(TAU * k / 10), 0, sin(TAU * k / 10)) * 1.7
				var b := Vector3(cos(TAU * (k + 1) / 10), 0, sin(TAU * (k + 1) / 10)) * 1.7
				st.set_color(Color(tone if k % 2 else WHITE, 0.0))
				_tri(st, (a + b + Vector3.UP * 3.0).normalized(), Vector3(0, 2.75, 0), a + Vector3.UP * 2.1, b + Vector3.UP * 2.1)
			for s: float in [-1.0, 1.0]:  # лежаки
				st.set_color(Color(WHITE, 0.0))
				var o := Vector3(s * 1.2, 0.4, 0.3)
				for q: Array in [[o + Vector3(-0.35, 0, -0.5), o + Vector3(0.35, 0, -0.5), o + Vector3(-0.35, 0, 1.0), o + Vector3(0.35, 0, 1.0)],
					[o + Vector3(-0.35, 0.6, -1.0), o + Vector3(0.35, 0.6, -1.0), o + Vector3(-0.35, 0, -0.5), o + Vector3(0.35, 0, -0.5)]]:
					_tri(st, Vector3.UP, q[0], q[1], q[2])
					_tri(st, Vector3.UP, q[1], q[3], q[2])
			var at: Array[Transform3D] = []
			for k in 46:
				var z := _rng.randf_range(-170, 400)
				var x := _coast(z).x + _rng.randf_range(13, 34)
				var h := height(x, z)
				if h > 0.7 and h < 2.6 and road_at(x, z).x > 14.0:
					at.append(Transform3D(Basis(Vector3.UP, 1.57 + _rng.randf_range(-0.3, 0.3)), Vector3(x, h - 0.1, z)))
			_scatter(st.commit(), at, _paint(0.5), 260.0)
		var boat := _begin()
		var hull := [Vector3(0, 1.0, -4.6), Vector3(1.35, 0.9, 0), Vector3(1.0, 0.9, 3.8), Vector3(-1.0, 0.9, 3.8), Vector3(-1.35, 0.9, 0)]
		boat.set_color(Color(WHITE, 0.0))
		for k in 5:
			var a: Vector3 = hull[k]
			var b: Vector3 = hull[(k + 1) % 5]
			var low := Vector3(0.6, 0, 0.8)
			var out := ((a + b) * Vector3(1, 0, 0.3)).normalized()
			_tri(boat, out, a, b, a * low - Vector3.UP * 0.3)
			_tri(boat, out, b, b * low - Vector3.UP * 0.3, a * low - Vector3.UP * 0.3)
			_tri(boat, Vector3.UP, a, b, Vector3(0, 1.0, 0))
		_tube(boat, [Vector3(0, 0.9, -0.8), Vector3(0, 12.5, -0.8)], [0.09, 0.05], WHITE, 5)
		boat.set_color(Color(0.95, 0.88, 0.78, 0.0))
		_tri(boat, Vector3.RIGHT, Vector3(0, 12.0, -0.7), Vector3(0.9, 1.9, 3.6), Vector3(0, 1.9, -0.7))
		_tri(boat, Vector3.RIGHT, Vector3(0, 11.0, -0.9), Vector3(0, 1.4, -4.4), Vector3(0.7, 1.8, -1.0))
		var fleet: Array[Transform3D] = []
		for k in 26:
			var z := _rng.randf_range(-1000, 450)
			var x := _coast(z).x - _rng.randf_range(60, 520)
			if k < 6:  # на якоре в бухте
				z = _rng.randf_range(-425, -315)
				x = _rng.randf_range(84, 118)
			if height(x, z) < -3.0 and Vector2(x - CAPE.x, z - CAPE.z).length() > 40.0:
				fleet.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.7, 0.7)).scaled(Vector3.ONE * _rng.randf_range(0.8, 1.3)), Vector3(x, -0.1, z)))
		_scatter(boat.commit(), fleet, _paint(0.9), 1500.0)


	## Флажки над стартовой прямой.
	func _flags() -> void:
		var st := _begin()
		var poles: Array[Transform3D] = []
		var tones := [Color(0.9, 0.12, 0.08), Color(0.95, 0.9, 0.82), Color(0.02, 0.35, 0.6), Color(1.0, 0.6, 0.05)]
		for i in [-40, -32, -24, -16, -8, 8]:
			for s: float in [-1.0, 1.0]:
				poles.append(track.pose(i, s * 11.3, 4.5).scaled_local(Vector3(0.18, 12.0, 0.18)))
			for k in 20:
				var x := -10.8 + k * 1.08
				var sag := func(at: float) -> float: return 9.0 + 1.4 * pow(at / 11.3, 2.0)
				var xf := track.pose(i, 0.0, 0.0)
				var c: Color = tones[k % 4]
				c.a = 0.7
				st.set_color(c)
				_tri(st, xf.basis.z, xf * Vector3(x, sag.call(x), 0), xf * Vector3(x + 1.0, sag.call(x + 1.0), 0), xf * Vector3(x + 0.5, sag.call(x + 0.5) - 1.2, 0.0))
		_put(st, Vector3.ZERO, 0.8)
		track._boxes(poles, track._mat(WHITE))
