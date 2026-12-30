class_name Pickups extends Node3D
## Бусты на дороге. Синий баллон добавляет нитро, зелёный щит даёт броню.
## Каждая машина подбирает их на том компьютере, который её считает, остальным уходит сообщение.

signal touched(id: int, spot: int)

const NITRO := 0
const ARMOR := 1
# По одному бусту, чтобы за него приходилось бороться: [доля круга, место поперёк дороги, что лежит].
# Доля сдвигается до ближайшей прямой. Щитов мало, иначе пропадают тараны.
const SPOTS := [[0.09, 0.0, NITRO], [0.2, -5.0, NITRO], [0.31, 4.0, ARMOR], [0.42, 0.0, NITRO],
	[0.53, 5.0, NITRO], [0.64, -4.0, NITRO], [0.75, 0.0, ARMOR], [0.87, -3.0, NITRO]]
const BACK_AFTER := 5.0  # секунд: достаётся одному, остальным из той же группы уже нет
const NITRO_COLOR := Color(0.1, 0.55, 1.0)
const ARMOR_COLOR := Color(0.2, 1.0, 0.35)

var track: Track
var cars := {}
var spots := []  # {i, side, kind, at, node, wait}


func _ready() -> void:
	for p: Array in SPOTS:
		var i := int(p[0] * track.n)
		while absf(track.curv[posmod(i, track.n)]) > 0.004:
			i += 1
		i = posmod(i, track.n)
		var node := _model(p[2])
		add_child(node)
		node.transform = track.pose(i, p[1], 0.0)
		spots.append({i = i, side = p[1], kind = p[2], node = node, wait = 0.0})


func reset() -> void:
	for s: Dictionary in spots:
		s.wait = 0.0
		s.node.show()


func take(spot: int) -> void:
	spots[spot].wait = BACK_AFTER
	spots[spot].node.hide()


func _physics_process(dt: float) -> void:
	for k in spots.size():
		var s: Dictionary = spots[k]
		if s.wait > 0.0:
			s.wait -= dt
			s.node.visible = s.wait <= 0.0
			continue
		for id: int in cars:
			var c: Car = cars[id]
			if c.driver == Car.Driver.REMOTE or c.wrecked or absi(c.idx - s.i) > 2:
				continue
			var off: Vector3 = c.global_position - s.node.global_position
			if absf(off.dot(track.fwd[s.i])) < 2.6 and absf(off.dot(track.right[s.i])) < 1.9 and off.y < 2.5:
				touched.emit(id, k)
				break


func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for s: Dictionary in spots:
		s.node.get_child(0).rotation.y = t * 2.5 if s.kind == NITRO else 0.6 * sin(t * 2.0)  # щит с ребра не виден, поэтому качается
		s.node.get_child(0).position.y = 1.0 + 0.12 * sin(t * 3.0 + s.side)


## Полоса, на которую стоит свернуть сопернику за бустом или на трамплин, или его собственная.
func lane_for(c: Car, lane: float) -> float:
	for s: Dictionary in spots:
		var gap := wrapf(s.i * track.seg - c.travel, -track.length / 2, track.length / 2)
		if gap > 6.0 and gap < 110.0 and s.wait <= 0.0 and (s.kind == NITRO and c.nitro < 0.75 or s.kind == ARMOR and c.armor <= 0.0):
			return s.side
	# Трамплин тоже цель, если до него недалеко перестраиваться.
	for r: Array in Track.RAMPS:
		var gap := wrapf(r[0] * track.seg - c.travel, -track.length / 2, track.length / 2)
		if gap > 6.0 and gap < 110.0 and absf(r[1] - lane) < 7.0:
			return r[1]
	return lane


func _model(kind: int) -> Node3D:
	var root := Node3D.new()
	var spin := Node3D.new()
	root.add_child(spin)
	var color := NITRO_COLOR if kind == NITRO else ARMOR_COLOR
	if kind == NITRO:
		var tank := CylinderMesh.new()
		tank.top_radius = 0.34
		tank.bottom_radius = 0.34
		tank.height = 0.95
		_part(spin, tank, color, 1.6, Vector3.ZERO)
		var dome := SphereMesh.new()
		dome.radius = 0.34
		dome.height = 0.5
		_part(spin, dome, color, 1.6, Vector3(0, 0.475, 0))
		var valve := CylinderMesh.new()
		valve.top_radius = 0.11
		valve.bottom_radius = 0.11
		valve.height = 0.3
		_part(spin, valve, Color(0.9, 0.92, 0.95), 0.3, Vector3(0, 0.82, 0))
		var band := CylinderMesh.new()
		band.top_radius = 0.36
		band.bottom_radius = 0.36
		band.height = 0.16
		_part(spin, band, Color.WHITE, 0.8, Vector3(0, 0.1, 0))
		spin.rotation.z = 0.25
	else:
		_part(spin, _shield_mesh(0.9, 0.16), Color(0.85, 0.9, 0.88), 0.15, Vector3.ZERO)
		_part(spin, _shield_mesh(0.74, 0.24), color.darkened(0.35), 0.7, Vector3.ZERO)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.95
	ring.outer_radius = 1.12
	_part(root, ring, color, 2.2, Vector3(0, 0.05, 0)).scale.y = 0.25
	return root


func _part(to: Node3D, mesh: Mesh, color: Color, glow: float, at: Vector3) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = glow
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mi


## Щит: плоский контур с толщиной.
func _shield_mesh(r: float, depth: float) -> Mesh:
	var edge: Array[Vector2] = [Vector2(0, 1.05), Vector2(0.45, 0.85), Vector2(0.9, 0.8), Vector2(0.85, 0.0), Vector2(0.5, -0.65), Vector2(0, -1.1),
		Vector2(-0.5, -0.65), Vector2(-0.85, 0.0), Vector2(-0.9, 0.8), Vector2(-0.45, 0.85)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for k in edge.size():
		var a := edge[k] * r
		var b := edge[(k + 1) % edge.size()] * r
		for z: float in [-depth / 2, depth / 2]:
			for v: Vector3 in [Vector3(0, 0, z * 1.6), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z)]:
				st.add_vertex(v)
		for v: Vector3 in [Vector3(a.x, a.y, -depth / 2), Vector3(b.x, b.y, -depth / 2), Vector3(b.x, b.y, depth / 2),
				Vector3(a.x, a.y, -depth / 2), Vector3(b.x, b.y, depth / 2), Vector3(a.x, a.y, depth / 2)]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()
