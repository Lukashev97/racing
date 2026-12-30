class_name Canyon extends Node3D
## Каньон вокруг трассы: рельеф считается из формы дороги, картинок в проекте нет.

const CELL := 2.5        # шаг сетки у дороги
const COARSE := 10.0     # шаг грубой сетки и плато вдали
const BLOCK := 60.0      # кусок рельефа: рисуется и отсекается целиком
const REACH := 130.0     # дальше от дороги рельеф грубый
const ROOM := 15.0       # от оси дороги до подножия скал, не меньше
const ARCHES: Array[float] = [0.17, 0.45, 0.72]  # доли круга

var track: Track
var _noise := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _hint := {}  # грубая клетка -> ближайшая точка трассы
var _rng := RandomNumberGenerator.new()


func _init(t: Track) -> void:
	track = t
	_noise.seed = 11
	_noise.frequency = 1.0
	_noise.fractal_octaves = 3
	_ridge.seed = 5
	_ridge.frequency = 1.0
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.fractal_octaves = 3
	var best := {}
	var r := ceili((REACH + COARSE * 2) / COARSE)
	for i in range(0, t.n, 2):
		var c := Vector2i(roundi(t.pos[i].x / COARSE), roundi(t.pos[i].z / COARSE))
		for dz in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var k := c + Vector2i(dx, dz)
				var d := Vector2(k.x * COARSE - t.pos[i].x, k.y * COARSE - t.pos[i].z).length_squared()
				if d < best.get(k, INF):
					best[k] = d
					_hint[k] = i


## Расстояние до оси дороги и высота её плоскости под точкой.
func road_at(x: float, z: float) -> Vector2:
	var h: int = _hint.get(Vector2i(roundi(x / COARSE), roundi(z / COARSE)), -1)
	if h < 0:
		return Vector2(REACH * 2, 6.0)
	var bd := INF
	var b := h
	for k in range(-4, 5):
		var i := posmod(h + k, track.n)
		var q := track.pos[i]
		var d := (q.x - x) * (q.x - x) + (q.z - z) * (q.z - z)
		if d < bd:
			bd = d
			b = i
	var r := track.right[b]
	var side := (x - track.pos[b].x) * r.x + (z - track.pos[b].z) * r.z
	return Vector2(sqrt(bd), track.pos[b].y + clampf(side, -13.0, 13.0) * r.y)


func height(x: float, z: float) -> float:
	var q := road_at(x, z)
	if q.x < ROOM - 3.0:
		return q.y - 0.9
	# Где-то скалы стоят у самой дороги, где-то расступаются.
	var wide := ROOM + 34.0 * smoothstep(0.05, 0.55, _noise.get_noise_2d(x * 0.0035, z * 0.0035))
	var rough := _ridge.get_noise_2d(x * 0.02, z * 0.02)
	var t := q.x - wide - 9.0 * absf(rough) - 3.0 * _noise.get_noise_2d(x * 0.09, z * 0.09) - 3.0
	var tall := 1.0 + 0.55 * _noise.get_noise_2d(x * 0.006 + 40.0, z * 0.006)
	var h := 17.0 * smoothstep(0.0, 6.5, t) + 20.0 * smoothstep(15.0, 23.0, t + 5.0 * rough) + 26.0 * smoothstep(38.0, 50.0, t + 9.0 * rough)
	h *= tall
	var slope := clampf((q.x - ROOM + 3.0) / 14.0, 0.0, 1.0)  # осыпь у подножия
	h += slope * (0.9 + 2.2 * absf(_noise.get_noise_2d(x * 0.05, z * 0.05)))
	h += 1.6 * _noise.get_noise_2d(x * 0.16, z * 0.16) * smoothstep(0.0, 8.0, t)
	return lerpf(q.y, 8.0, smoothstep(30.0, 100.0, q.x)) - 0.9 + h


func build() -> void:
	_terrain()
	_arches()
	_props()


func _terrain() -> void:
	var mat := rock_material()
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for p in track.pos:
		lo = lo.min(Vector2(p.x, p.z))
		hi = hi.max(Vector2(p.x, p.z))
	var a := Vector2i(((lo - Vector2.ONE * 420.0) / BLOCK).floor())
	var b := Vector2i(((hi + Vector2.ONE * 420.0) / BLOCK).ceil())
	var jobs: Array[Vector2i] = []
	for bz in range(a.y, b.y):
		for bx in range(a.x, b.x):
			jobs.append(Vector2i(bx, bz))
	var meshes := []
	meshes.resize(jobs.size())
	var task := WorkerThreadPool.add_group_task(func(k: int) -> void: meshes[k] = _block(jobs[k]), jobs.size())
	WorkerThreadPool.wait_for_group_task_completion(task)
	for m: Array in meshes:
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
		mesh.surface_set_material(0, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		add_child(mi)


func _block(at: Vector2i) -> Array:
	var o := Vector2(at) * BLOCK
	var near := road_at(o.x + BLOCK / 2, o.y + BLOCK / 2).x < REACH - BLOCK
	var step := CELL if near else COARSE
	var m := roundi(BLOCK / step)
	# Кайма в одну клетку вокруг: по ней считаются нормали, а опущенный край прячет щели.
	var w := m + 3
	var hs := PackedFloat32Array()
	hs.resize(w * w)
	for j in w:
		for i in w:
			hs[j * w + i] = height(o.x + (i - 1) * step, o.y + (j - 1) * step)
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in range(1, w - 1):
		for i in range(1, w - 1):
			v.append(Vector3(o.x + (i - 1) * step, hs[j * w + i], o.y + (j - 1) * step))
			nm.append(Vector3(hs[j * w + i - 1] - hs[j * w + i + 1], 2.0 * step, hs[(j - 1) * w + i] - hs[(j + 1) * w + i]).normalized())
	var s := m + 1
	for j in m:
		for i in m:
			var p := j * s + i
			# Диагональ по меньшему перепаду, иначе обрывы идут зубьями.
			if absf(v[p].y - v[p + s + 1].y) < absf(v[p + 1].y - v[p + s].y):
				idx.append_array([p, p + 1, p + s + 1, p, p + s + 1, p + s])
			else:
				idx.append_array([p, p + 1, p + s, p + 1, p + s + 1, p + s])
	if not near or road_at(o.x + BLOCK / 2, o.y + BLOCK / 2).x > REACH - BLOCK * 2:
		for side in 4:
			for k in m:
				var e := [Vector2i(k, 0), Vector2i(m, k), Vector2i(m - k, m), Vector2i(0, m - k)][side] as Vector2i
				var f := [Vector2i(k + 1, 0), Vector2i(m, k + 1), Vector2i(m - k - 1, m), Vector2i(0, m - k - 1)][side] as Vector2i
				var c := v.size()
				for q: Vector2i in [e, f]:
					var p := q.y * s + q.x
					v.append_array([v[p], v[p] - Vector3.UP * 12.0])
					nm.append_array([nm[p], nm[p]])
				idx.append_array([c, c + 1, c + 2, c + 2, c + 1, c + 3])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_INDEX] = idx
	return arr


static var _made := {}  # одинаковые текстуры считаем один раз


static func noise_tex(freq: float, normal := false, ridged := false, stones := false) -> NoiseTexture2D:
	var key := [freq, normal, ridged, stones]
	if _made.has(key) and _made[key].get_ref():
		return _made[key].get_ref()
	var f := FastNoiseLite.new()
	f.frequency = freq
	f.fractal_octaves = 5
	if ridged:
		f.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	if stones:  # зёрна щебня
		f.noise_type = FastNoiseLite.TYPE_CELLULAR
		f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
		f.fractal_octaves = 2
	var t := NoiseTexture2D.new()
	t.width = 1024 if stones or ridged else 512
	t.height = t.width
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = f
	if normal:
		t.as_normal_map = true
		t.bump_strength = 14.0
	_made[key] = weakref(t)
	return t


static func rock_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rock.gdshader")
	m.set_shader_parameter("grain", noise_tex(0.012))
	m.set_shader_parameter("bumps", noise_tex(0.014, true, true))
	m.set_shader_parameter("cracks", noise_tex(0.009, false, true))
	return m


## Природные арки над дорогой: толстая дуга с рваными краями.
func _arches() -> void:
	var mat := rock_material()
	for part in ARCHES:
		var i := int(part * track.n)
		var xf := track.pose(i, 0.0, 0.0)
		var v := PackedVector3Array()
		var idx := PackedInt32Array()
		var rings := 40
		var sides := 18
		for k in rings + 1:
			var a := PI * (-0.12 + 1.24 * k / rings)
			var mid := Vector3(cos(a) * 31.0, sin(a) * 21.0 - 1.0, 0)
			var out := Vector3(cos(a) * 21.0, sin(a) * 31.0, 0).normalized()
			var thick := 5.0 + 5.0 * absf(cos(a))
			for s in sides:
				var b := TAU * s / sides
				var p := mid + (out * cos(b) + Vector3.BACK * sin(b) * 1.25) * thick
				var w := xf * p
				var push := 1.0 + 0.32 * _ridge.get_noise_3d(w.x * 0.045, w.y * 0.09, w.z * 0.045) + 0.12 * _noise.get_noise_3d(w.x * 0.2, w.y * 0.3, w.z * 0.2)
				v.append(xf * (mid + (p - mid) * push))
				if k < rings:
					var c := k * sides + s
					var d := k * sides + (s + 1) % sides
					idx.append_array([c, d, c + sides, d, d + sides, c + sides])
		_add_mesh(v, idx, mat)


func _add_mesh(v: PackedVector3Array, idx: PackedInt32Array, mat: Material) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in v:
		st.add_vertex(p)
	for k in idx:
		st.add_index(k)
	st.generate_normals()
	st.set_material(mat)
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	return mesh


## Валуны, кусты и кактусы на осыпях.
func _props() -> void:
	_rng.seed = 21
	var rocks: Array[Transform3D] = []
	var bushes: Array[Transform3D] = []
	var cacti: Array[Transform3D] = []
	for i in track.n:
		for k in 7:
			var side := _rng.randf_range(12.8, 46.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var p := track.pos[i] + track.right[i] * side + track.fwd[i] * _rng.randf_range(-2, 2)
			if road_at(p.x, p.z).x < 12.5:
				continue
			p.y = height(p.x, p.z)
			var slope := absf(height(p.x + 1.5, p.z) - height(p.x - 1.5, p.z)) + absf(height(p.x, p.z + 1.5) - height(p.x, p.z - 1.5))
			if slope > 2.2:
				continue
			var turn := Basis(Vector3.UP, _rng.randf() * TAU)
			var dice := _rng.randf()
			if dice < 0.3:
				var size := _rng.randf_range(0.3, 1.0) if absf(side) < 17.0 else _rng.randf_range(0.5, 2.6)
				rocks.append(Transform3D(turn * Basis.from_scale(Vector3(1.0, _rng.randf_range(0.5, 0.9), _rng.randf_range(0.7, 1.2)) * size), p))
			elif dice < 0.93:
				bushes.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.5, 1.3)), p))
			elif absf(side) > 15.0:
				cacti.append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.8, 1.4)), p - Vector3.UP * 0.2))
	_scatter(_rock_mesh(), rocks, rock_material(), 260.0)
	_scatter(_bush_mesh(), bushes, _plant(Color(0.36, 0.36, 0.16)), 170.0)
	_scatter(_cactus_mesh(), cacti, _plant(Color(0.17, 0.3, 0.13)), 260.0)


## Делит россыпь на участки, чтобы дальние не рисовались.
func _scatter(mesh: Mesh, xfs: Array[Transform3D], mat: Material, far: float) -> void:
	var parts := {}
	for xf in xfs:
		var key := Vector2i(floori(xf.origin.x / 80.0), floori(xf.origin.z / 80.0))
		if not parts.has(key):
			parts[key] = []
		parts[key].append(xf)
	for key: Vector2i in parts:
		var at := Vector3(key.x * 80.0 + 40.0, 0, key.y * 80.0 + 40.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = parts[key].size()
		for i in mm.instance_count:
			var xf: Transform3D = parts[key][i]
			xf.origin -= at
			mm.set_instance_transform(i, xf)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.position = at
		mi.visibility_range_end = far + 60.0
		add_child(mi)


static func _plant(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _rock_mesh() -> Mesh:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 8
	var a := ball.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in v.size():
		v[i] *= 1.0 + 0.55 * _noise.get_noise_3dv(v[i] * 0.9) + 0.2 * _noise.get_noise_3dv(v[i] * 2.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)  # гранёный камень
	for k: int in a[Mesh.ARRAY_INDEX]:
		st.add_vertex(v[k])
	st.generate_normals()
	return st.commit()


func _bush_mesh() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 46:
		var a := _rng.randf() * TAU
		var lean := _rng.randf_range(0.15, 1.25)
		var tip := Vector3(cos(a) * sin(lean), cos(lean), sin(a) * sin(lean)) * _rng.randf_range(0.6, 1.05)
		var w := Vector3(-sin(a), 0, cos(a)) * 0.05
		st.set_normal((tip + Vector3.UP).normalized())
		for p: Vector3 in [-w, w, tip]:
			st.add_vertex(p)
	return st.commit()


func _cactus_mesh() -> Mesh:
	var st := SurfaceTool.new()
	var add := func(r: float, h: float, xf: Transform3D) -> void:
		var c := CapsuleMesh.new()
		c.radius = r
		c.height = h
		c.radial_segments = 10
		c.rings = 3
		st.append_from(c, 0, xf)
	add.call(0.3, 5.0, Transform3D(Basis(), Vector3(0, 2.2, 0)))
	for s: float in [-1.0, 1.0]:
		var y := 2.0 if s < 0 else 2.7
		add.call(0.19, 1.3, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 0.55, y, 0)))
		add.call(0.19, 1.9, Transform3D(Basis(), Vector3(s * 1.05, y + 0.75, 0)))
	return st.commit()
