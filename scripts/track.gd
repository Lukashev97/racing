class_name Track extends Node3D
## Замкнутая трасса из контрольных точек: полотно, стены, коллизии и поиск прогресса.

const WIDTH := 20.0
const STEP := 4.0
const POINTS: Array[Vector3] = [
	Vector3(0, 0, 150), Vector3(0, 0, -100), Vector3(0, 2, -330), Vector3(90, 8, -500),
	Vector3(280, 14, -540), Vector3(420, 16, -430), Vector3(430, 12, -260), Vector3(540, 8, -130),
	Vector3(720, 10, -130), Vector3(830, 14, 10), Vector3(780, 10, 190), Vector3(600, 4, 240),
	Vector3(480, 2, 330), Vector3(330, 0, 420), Vector3(120, 0, 410), Vector3(20, 0, 300)]
# Трамплины: [номер сечения, место поперёк]. Дальше 120-150 м без крутых поворотов, чтобы было куда сесть.
const RAMPS := [[27, 5.5], [70, -5.5], [128, 5.5], [512, 5.5], [560, -5.5], [632, 5.5]]
const RAMP := Vector3(6, 1.8, 14)

var n: int
var length: float
var seg: float
var pos: PackedVector3Array
var fwd: PackedVector3Array
var right: PackedVector3Array
var up: PackedVector3Array
var ramps: Array[Transform3D] = []
var curv: PackedFloat32Array  # со знаком, + направо, 1/м


func _init() -> void:
	var c := Curve3D.new()
	c.bake_interval = 1.0
	for i in POINTS.size() + 1:
		var a := POINTS[posmod(i - 1, POINTS.size())]
		var b := POINTS[(i + 1) % POINTS.size()]
		c.add_point(POINTS[i % POINTS.size()], (a - b) / 6.0, (b - a) / 6.0)
	length = c.get_baked_length()
	n = roundi(length / STEP)
	seg = length / n
	for i in n:
		pos.append(c.sample_baked(i * seg, true))
	var raw := PackedFloat32Array()
	for i in n:
		fwd.append((pos[(i + 1) % n] - pos[posmod(i - 1, n)]).normalized())
	for i in n:
		var a := fwd[posmod(i - 1, n)]
		var b := fwd[(i + 1) % n]
		raw.append(-Vector2(a.x, -a.z).angle_to(Vector2(b.x, -b.z)) / (2.0 * seg))
	for i in n:
		var s := 0.0
		for k in range(-4, 5):
			s += raw[posmod(i + k, n)]
		curv.append(s / 9.0)
		var r := fwd[i].cross(Vector3.UP).normalized().rotated(fwd[i], clampf(curv[i] * 10.0, -0.13, 0.13))
		right.append(r)
		up.append(r.cross(fwd[i]))
	for p: Array in RAMPS:
		ramps.append(pose(p[0], p[1], 0.0))


func _ready() -> void:
	_strip("road", -1, load("res://shaders/road.gdshader"))
	_strip("left", 0, load("res://shaders/wall.gdshader"))
	_strip("right", 1, load("res://shaders/wall.gdshader"))
	_colliders()
	for at in ramps:
		_ramp(at)
	_scenery()


## Ближайшая точка трассы. hint >= 0 ищет только рядом с прошлой позицией.
func nearest(p: Vector3, hint := -1) -> int:
	var best := 0
	var bd := INF
	var from := 0 if hint < 0 else hint - 10
	for k in (n if hint < 0 else 21):
		var i := posmod(from + k, n)
		var d := p.distance_squared_to(pos[i])
		if d < bd:
			bd = d
			best = i
	return best


## Точное расстояние вдоль трассы от линии старта для точки рядом с i.
func dist_at(i: int, p: Vector3) -> float:
	return i * seg + (p - pos[i]).dot(fwd[i])


func pose(i: int, side := 0.0, height := 0.7) -> Transform3D:
	i = posmod(i, n)
	return Transform3D(Basis(right[i], up[i], -fwd[i]), pos[i] + right[i] * side + up[i] * height)


func _strip(label: String, side: int, shader: Shader) -> void:
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	for j in n + 1:
		var i := j % n
		var c := Color(clampf(absf(curv[i]) * 130.0, 0, 1), 1.0 if curv[i] > 0 else 0.0, 0)
		if side < 0:
			v.append_array([pos[i] - right[i] * WIDTH / 2, pos[i] + right[i] * WIDTH / 2])
			nm.append_array([up[i], up[i]])
			uv.append_array([Vector2(-WIDTH / 2, j * seg), Vector2(WIDTH / 2, j * seg)])
		else:
			var s := side * 2.0 - 1.0
			var top := pos[i] + right[i] * s * WIDTH / 2 + up[i]
			var low := Vector3(top.x, -3.0, top.z)
			v.append_array([top, low])
			nm.append_array([-right[i] * s, -right[i] * s])
			uv.append_array([Vector2(j * seg, 0), Vector2(j * seg, top.y - low.y)])
		col.append_array([c, c])
		if j < n:
			var b := j * 2
			idx.append_array([b, b + 2, b + 1, b + 1, b + 2, b + 3])
	var tan := PackedFloat32Array()
	for p in v.size():
		tan.append_array([right[(p / 2) % n].x, right[(p / 2) % n].y, right[(p / 2) % n].z, 1.0])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_TANGENT] = tan
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nm
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("grain", Canyon.noise_tex(0.012))
	mat.set_shader_parameter("stones", Canyon.noise_tex(0.045, false, false, true))
	mat.set_shader_parameter("bumps", Canyon.noise_tex(0.045, true, false, true))
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	add_child(mi)


func _colliders() -> void:
	var road := PackedVector3Array()
	var walls := PackedVector3Array()
	for i in n:
		var j := (i + 1) % n
		var w := WIDTH / 2 + 0.5
		_quad(road, pos[i] - right[i] * w, pos[i] + right[i] * w, pos[j] - right[j] * w, pos[j] + right[j] * w)
		for s: float in [-1.0, 1.0]:
			var a: Vector3 = pos[i] + right[i] * s * WIDTH / 2
			var b: Vector3 = pos[j] + right[j] * s * WIDTH / 2
			# Выше видимого бортика, чтобы с трамплина нельзя было улететь за трассу.
			_quad(walls, a - up[i], a + up[i] * 25.0, b - up[j], b + up[j] * 25.0)
	_body(road)
	_body(walls)


func _quad(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	out.append_array([a, c, b, b, c, d])


func _body(faces: PackedVector3Array) -> void:
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	_static(sh, Transform3D.IDENTITY)


func _static(sh: Shape3D, xf: Transform3D) -> void:
	var body := StaticBody3D.new()
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.0
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	body.transform = xf
	add_child(body)


## Машина на трамплине?
func on_ramp(p: Vector3) -> bool:
	return ramps.any(func(at: Transform3D) -> bool:
		var d := (p - at.origin) * at.basis
		return absf(d.x) < RAMP.x / 2 and absf(d.z) < RAMP.z / 2 and absf(d.y) < RAMP.y + 1.5)


func _ramp(at: Transform3D) -> void:
	var h := RAMP / 2
	var prism := ConvexPolygonShape3D.new()
	# Въезд со стороны +Z, срез со стороны -Z.
	prism.points = [Vector3(-h.x, 0, h.z), Vector3(h.x, 0, h.z), Vector3(-h.x, 0, -h.z), Vector3(h.x, 0, -h.z),
		Vector3(-h.x, RAMP.y, -h.z), Vector3(h.x, RAMP.y, -h.z)]
	_static(prism, at)
	var pm := PrismMesh.new()
	pm.left_to_right = 0.0
	pm.size = Vector3(RAMP.z, RAMP.y, RAMP.x)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = _mat(Color(1.0, 0.55, 0.05))
	mi.transform = at * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.UP * RAMP.y / 2)
	add_child(mi)
	# Светящиеся стрелки на въезде: трамплин разгоняет.
	var chevrons: Array[Transform3D] = []
	var slope := atan2(RAMP.y, RAMP.z)
	for k in 4:
		var z := RAMP.z / 2 - 2.2 - k * 3.1
		for s: float in [-1.0, 1.0]:
			var p := Vector3(s * 0.85, (RAMP.z / 2 - z) / RAMP.z * RAMP.y + 0.03, z)
			chevrons.append(at * Transform3D(Basis(Vector3.RIGHT, slope) * Basis(Vector3.UP, -s * 0.7) * Basis.from_scale(Vector3(2.4, 0.04, 0.5)), p))
	var glow := _mat(Color(0.1, 0.6, 1.0))
	glow.emission_enabled = true
	glow.emission = Color(0.1, 0.6, 1.0)
	glow.emission_energy_multiplier = 2.5
	_boxes(chevrons, glow)


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	return m


func _scenery() -> void:
	# Световозвращатели на бортике: по ним чувствуется скорость.
	var posts: Array[Transform3D] = []
	for i in range(0, n, 3):
		for s: float in [-1.0, 1.0]:
			posts.append(pose(i, s * (WIDTH / 2 + 0.15), 1.12).scaled_local(Vector3(0.1, 0.24, 0.16)))
	var glow := _mat(Color(1.0, 0.75, 0.3))
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.5, 0.1)
	glow.emission_energy_multiplier = 1.5
	_boxes(posts, glow)
	_gate()
	var canyon := Canyon.new(self)
	add_child(canyon)
	canyon.build()


## Стартовые ворота.
func _gate() -> void:
	var steel: Array[Transform3D] = []
	for s: float in [-1.0, 1.0]:
		steel.append(pose(0, s * (WIDTH / 2 + 0.8), 4.0).scaled_local(Vector3(0.7, 9.0, 0.7)))
	steel.append(pose(0, 0.0, 8.6).scaled_local(Vector3(WIDTH + 2.4, 0.35, 0.9)))
	steel.append(pose(0, 0.0, 6.5).scaled_local(Vector3(WIDTH + 2.4, 0.35, 0.9)))
	var dark := _mat(Color(0.05, 0.055, 0.065))
	dark.metallic = 0.7
	dark.roughness = 0.4
	_boxes(steel, dark)
	var board: Array[Transform3D] = [pose(0, 0.0, 7.55).scaled_local(Vector3(WIDTH + 1.0, 1.8, 0.4))]
	_boxes(board, _mat(Color(0.75, 0.07, 0.02)))
	var text := Label3D.new()
	text.text = "RACING"
	text.font_size = 220
	text.pixel_size = 0.008
	text.outline_size = 0
	text.shaded = false
	text.transform = pose(0, 0.0, 7.5).translated_local(Vector3(0, 0, 0.25))
	add_child(text)


func _boxes(xfs: Array[Transform3D], mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = BoxMesh.new()
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	add_child(mi)
