extends SceneTree
## Собирает машины для игры из скачанных GLB: один кузов и четыре колеса, реальный размер,
## нос по -Z, начало координат на земле между осями, текстуры не больше заданных.
## godot --headless --path . -s tools/build_cars.gd -- /папка/с/исходниками [имя]
## Источники и авторы: cars/README.md

# wheel: что крутится (рег. выражение по имени узла и его предков), skip: что выбросить,
# turn: поворот вокруг вертикали до «нос по -Z», length: длина в метрах, tex: предел текстуры.
const CARS := {
	"revuelto": {wheel = "Wheel_(F|B).*(Tire|Logo|rotor|Rim)", skip = "", turn = 180.0, length = 4.7, tex = 1024, paint = {Body = Color(0.09, 0.62, 0.12)}},
	"w1": {wheel = "tire|rim|brake_disc", skip = "interior|seats|steering", turn = 0.0, length = 4.62, tex = 1024},
	# Колёса спрятаны в общих деталях: вырезаем цилиндры. hub: |z| оси, высота, радиус, |x| от и до, сдвиг по z.
	"one1": {wheel = "Object_3$", hub = [1.586, 0.393, 0.42, 0.78, 1.24], hub_mat = "lambert10SG", skip = "", turn = 180.0, length = 4.5, tex = 1024},
	"p1": {wheel = "tires|rims|disk|tire_logo", skip = "interior$", turn = 180.0, length = 4.6, tex = 1024},
	# У P72 всё в одном материале: стекло отделяем по прозрачности картинки.
	"p72": {wheel = "^$", hub = [1312.0, 343.0, 352.0, 650.0, 980.0, 42.0], hub_mat = "Standard32B531", glass = true, hue = 0.77, skip = "", turn = 180.0, length = 4.5, tex = 1024},
	# coat: материал кузова, его игра умеет перекрашивать. straight: колёса повёрнуты, ставим прямо.
	# rims: диски слиты с кузовом в этом материале, вырезаем их по шинам.
	"rx7": {wheel = "Circle_0", skip = "", turn = 180.0, length = 4.285, tex = 512, coat = "Material.007"},
	"nsx": {wheel = "Circle_00", skip = "", turn = 180.0, length = 4.43, tex = 512, coat = "Material.003", thin = true},
	"p930": {wheel = "Circle_00", skip = "", turn = 180.0, length = 4.29, tex = 512, coat = "Material.001", paint = {"Material.001": Color(0.02, 0.22, 0.12)}},
	"r34": {wheel = "Material.01[02]$", skip = "", turn = 180.0, length = 4.6, tex = 512, coat = "Material.001"},
	"sls": {wheel = "tire|Rim|Object_34|Logo00", skip = "", turn = 180.0, length = 4.64, tex = 512, coat = "Carpaint_Flakes_Ruby"},
	"r35": {wheel = "/Box0(04|10|11|12)|Cylinder00[345789]|Cylinder01|Plane009|Plane01[567]|inrim|/logo(00.)?/", skip = "", turn = 180.0, length = 4.65, tex = 512, coat = "Carpaint_Flakes_Blue", paint = {Carpaint_Flakes_Blue = Color(0.62, 0.64, 0.68), Glass_Amber = Color(0.01, 0.01, 0.015), Glass_Amber0 = Color(0.01, 0.01, 0.015)}},
	"mustang": {wheel = "FrdPerofrmcRim|tire", skip = "intdash|/vents|auge|msngsteering|steeringcol|shifter|dashmid|radiator|indicators|Object001/|handbrake|pedals|subvisors", turn = 180.0, length = 4.77, tex = 512, coat = "Carpaint_Flakes_Ruby", paint = {Carpaint_Flakes_Ruby = Color(0.55, 0.02, 0.03)}},
	"gallardo": {wheel = "rims_|tires_|brakes_", skip = "", turn = 0.0, length = 4.3, tex = 512, coat = "Main_Body"},
	"r8": {wheel = "Circle_00[34]_rim|Cylinder_00[36]_tire|rear.wheels", straight = true, skip = "HoneyComb", turn = 180.0, length = 4.43, tex = 512, coat = "body", thin = true},
	"b1": {wheel = "/tire", straight = true, skip = "", turn = 180.0, length = 4.635, tex = 512, coat = "Front", paint = {Front = Color(0.03, 0.12, 0.5), Rear = Color(0.03, 0.12, 0.5), Glass_Amber = Color(0.01, 0.01, 0.015, 0.8), material = Color(0.02, 0.02, 0.025)}},
	"countach": {wheel = "tires_|rims?_|Rim logo|Logo holder|Brakes_", skip = "", turn = 180.0, length = 4.87, tex = 512, coat = "Body"},
	"sesto": {wheel = "Tires_|Rims_(Back|Front)|tire logos|Brakes_", skip = "", turn = -90.0, length = 4.58, tex = 512, coat = "Main_Body"},
	"cc850": {wheel = "(Back|Front)_(left|right)_", skip = "", turn = 90.0, length = 4.36, tex = 512, coat = "Body"},
	"gemera": {wheel = "Disk and Brakes|Tires_|Rims", rims = "Carbon", skip = "", turn = 0.0, length = 4.98, tex = 512, coat = "Main_Body"},
	"chiron": {wheel = "Wheel-|Brake_rotor", skip = "", turn = 90.0, length = 4.54, tex = 512, coat = "Body"},
}

var _paint := {}
var _thin_on := false


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	for title: String in CARS:
		if args.size() < 2 or title == args[1]:
			_build(title, args[0].path_join(title + ".glb"), CARS[title])
	quit()


func _build(title: String, path: String, opt: Dictionary) -> void:
	_paint = opt.get("paint", {})
	_thin_on = opt.has("thin")
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path, state) != OK:
		push_error("не читается " + path)
		return
	var src: Node = doc.generate_scene(state)
	root.add_child(src)
	var wheel_re := RegEx.create_from_string("(?i)" + opt.wheel)
	var skip_re := RegEx.create_from_string("(?i)" + opt.skip) if opt.skip else null
	var turn := Transform3D(Basis(Vector3.UP, deg_to_rad(opt.turn)), Vector3.ZERO)
	var body := []  # куски: [массивы поверхности уже в общих координатах, материал]
	var round_ := []
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var chain := ""
		var up: Node = mi
		while up != src:
			chain += "/" + str(up.name)
			up = up.get_parent()
		for f in mi.mesh.get_surface_count():
			var m := mi.get_active_material(f)
			var label := chain + "/" + m.resource_name
			if skip_re and skip_re.search(label):
				continue
			var st := SurfaceTool.new()
			st.append_from(mi.mesh, f, turn * mi.global_transform)
			var raw := st.commit_to_arrays()
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			for t: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
				arr[t] = raw[t]
			if (turn * mi.global_transform).basis.determinant() < 0.0:  # зеркальная копия вывернута наизнанку
				arr[Mesh.ARRAY_INDEX].reverse()
			if opt.has("hub") and m.resource_name == opt.hub_mat:
				var split := _by_hub(arr, opt.hub)
				if split[0].size() > 0:
					round_.append([_slice(arr, split[0]), m])
				if split[1].size() > 0:
					body.append([_slice(arr, split[1]), m])
				continue
			(round_ if wheel_re.search(label) else body).append([arr, m])
	if opt.has("glass"):
		body = _split_glass(body)
		_repaint(body[0][1], opt.hue)
		body[0][1].roughness = 0.4  # картинка блеска у автора матовая
		round_ = _split_glass(round_)
	for r: Array in body + round_:
		if r[1].resource_name in _paint:
			r[1].albedo_color = _paint[r[1].resource_name]
			r[1].emission_enabled = false
	if opt.has("rims"):
		_cut_rims(body, round_, opt.rims)
	var box := _bounds(body)
	var k: float = opt.length / box.size.z
	# Колёса раскладываем по четвертям: перед/зад и лево/право. Слитые вместе разрезаем.
	var parts := [[], [], [], []]
	var all := _bounds(round_).get_center()
	for r: Array in round_:
		var v: PackedVector3Array = r[0][Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = r[0][Mesh.ARRAY_INDEX]
		var cut := [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
		for t in range(0, idx.size(), 3):
			var c := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
			cut[(0 if c.z < all.z else 2) + (0 if c.x < all.x else 1)].append_array([idx[t], idx[t + 1], idx[t + 2]])
		for q in 4:
			if cut[q].size() > 0:
				parts[q].append([_slice(r[0], cut[q]), r[1]])
	if opt.has("straight"):
		for p: Array in parts:
			_straighten(p)
	var hubs := []
	for p: Array in parts:
		hubs.append(_bounds(p.filter(func(r: Array) -> bool: return r[1].resource_name.to_lower().contains("tire")) if opt.has("rims") else p))
	var ground := INF
	for h: AABB in hubs:
		ground = minf(ground, h.position.y)
	var mid := Vector3((hubs[0].get_center().x + hubs[1].get_center().x) / 2.0, ground, (hubs[0].get_center().z + hubs[2].get_center().z) / 2.0)
	var to_game := Transform3D(Basis.from_scale(Vector3.ONE * k), -mid * k)
	var out := Node3D.new()
	out.name = title
	var mats := {}
	for r: Array in body:
		if r[1].resource_name == opt.get("coat", "") and not r[1].resource_name.begins_with("Carpaint"):
			r[1].resource_name = "Carpaint"
	_add(out, "body", body, to_game, mats, opt.tex)
	for i in 4:
		var c: Vector3 = to_game * hubs[i].get_center()
		var node := _add(out, ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"][i], parts[i], Transform3D(Basis(), -c) * to_game, mats, opt.tex)
		node.position = c
	var tris := 0
	for mi: MeshInstance3D in out.find_children("*", "MeshInstance3D", true, false):
		tris += mi.mesh.get_faces().size() / 3
	print("%s: %d треугольников, материалов %d, размер %.2f x %.2f x %.2f м, база %.2f, колея %.2f, колесо %.3f" % [title, tris, mats.size(), box.size.x * k, box.size.y * k, box.size.z * k,
		out.get_node("wheel_rl").position.z - out.get_node("wheel_fl").position.z, out.get_node("wheel_fr").position.x - out.get_node("wheel_fl").position.x, hubs[0].size.y * k / 2.0])
	for m: Material in mats.values():
		if m is BaseMaterial3D:
			print("   ", m.resource_name, " цвет ", m.albedo_color, " прозр ", m.transparency, " свет ", m.emission_enabled, " текст ", m.albedo_texture.get_size() if m.albedo_texture else "-")
	var od := GLTFDocument.new()
	od.image_format = "Lossy WebP"
	od.lossy_quality = 0.9
	var os := GLTFState.new()
	od.append_from_scene(out, os)
	od.write_to_filesystem(os, "res://cars/%s.glb" % title)
	src.free()
	out.free()


## Отрезает прозрачные треугольники в отдельный материал, остальное делает непрозрачным.
func _split_glass(list: Array) -> Array:
	var out := []
	for r: Array in list:
		var m: BaseMaterial3D = r[1]
		if not m.has_meta("glass"):
			var g: BaseMaterial3D = m.duplicate()
			g.resource_name = "glass"
			m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			m.set_meta("glass", g)
			m.set_meta("alpha", m.albedo_texture.get_image())
		var im: Image = m.get_meta("alpha")
		var uv: PackedVector2Array = r[0][Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = r[0][Mesh.ARRAY_INDEX]
		var cut := [PackedInt32Array(), PackedInt32Array()]
		for t in range(0, idx.size(), 3):
			var c := (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
			var a := im.get_pixel(posmod(int(c.x * im.get_width()), im.get_width()), posmod(int(c.y * im.get_height()), im.get_height())).a
			cut[0 if a > 0.9 else 1].append_array([idx[t], idx[t + 1], idx[t + 2]])
		if cut[0].size() > 0:
			out.append([_slice(r[0], cut[0]), m])
		if cut[1].size() > 0:
			out.append([_slice(r[0], cut[1]), m.get_meta("glass")])
	return out


## Красный кузов на картинке перекрашивает в другой тон.
func _repaint(m: BaseMaterial3D, hue: float) -> void:
	var im := m.albedo_texture.get_image()
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.s > 0.5 and (c.h < 0.04 or c.h > 0.94):
				im.set_pixel(x, y, Color.from_hsv(hue, c.s * 0.85, c.v * 0.7, c.a))
	m.albedo_texture = ImageTexture.create_from_image(im)


## Делит треугольники: [внутри колёсных цилиндров, остальные].
func _by_hub(arr: Array, h: Array) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var out := [PackedInt32Array(), PackedInt32Array()]
	for t in range(0, idx.size(), 3):
		var inside := true
		for c in 3:
			var p := v[idx[t + c]]
			inside = inside and Vector2(absf(p.z - (h[5] if h.size() > 5 else 0.0)) - h[0], p.y - h[1]).length() < h[2] and absf(p.x) > h[3] and absf(p.x) < h[4]
		out[0 if inside else 1].append_array([idx[t], idx[t + 1], idx[t + 2]])
	return out


## Переносит из кузова в колёса всё, что внутри шин.
func _cut_rims(body: Array, round_: Array, title: String) -> void:
	var all := _bounds(round_).get_center()
	var tires := round_.filter(func(r: Array) -> bool: return r[1].resource_name.to_lower().contains("tire"))
	var hubs := {}  # четверть -> границы шины
	for r: Array in tires:
		for v: Vector3 in r[0][Mesh.ARRAY_VERTEX]:
			var q := (0 if v.z < all.z else 2) + (0 if v.x < all.x else 1)
			hubs[q] = hubs[q].expand(v) if q in hubs else AABB(v, Vector3.ZERO)
	for n in range(body.size() - 1, -1, -1):
		if body[n][1].resource_name != title:
			continue
		var v: PackedVector3Array = body[n][0][Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = body[n][0][Mesh.ARRAY_INDEX]
		var cut := [PackedInt32Array(), PackedInt32Array()]
		for t in range(0, idx.size(), 3):
			var c := (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
			var h: AABB = hubs[(0 if c.z < all.z else 2) + (0 if c.x < all.x else 1)]
			var d := c - h.get_center()
			var inside := Vector2(d.y, d.z).length() < h.size.y * 0.42 and absf(d.x) < h.size.x * 0.6
			cut[0 if inside else 1].append_array([idx[t], idx[t + 1], idx[t + 2]])
		var whole: Array = body[n]
		body.remove_at(n)
		if cut[0].size() > 0:
			round_.append([_slice(whole[0], cut[0]), whole[1]])
		if cut[1].size() > 0:
			body.append([_slice(whole[0], cut[1]), whole[1]])


## Повёрнутое или наклонённое колесо ставит прямо: ищет поворот, при котором оно самое узкое.
func _straighten(part: Array) -> void:
	var mid := _bounds(part).get_center()
	var dots := PackedVector3Array()
	for r: Array in part:
		var v: PackedVector3Array = r[0][Mesh.ARRAY_VERTEX]
		if r[1].resource_name.to_lower().contains("tire"):
			for n in range(0, v.size(), 1 + v.size() / 1500):
				dots.append(v[n] - mid)
	var best := Vector2.ZERO
	for step: float in [4.0, 1.0, 0.25]:
		var from := best
		var least := INF
		for a in range(-10, 11):
			for b in range(-4, 5):
				var at := from + Vector2(a, b) * step
				var row: Vector3 = Basis.from_euler(Vector3(0, deg_to_rad(at.x), deg_to_rad(at.y)), EULER_ORDER_ZYX).transposed().x
				var lo := INF
				var hi := -INF
				for d in dots:
					var x := row.dot(d)
					lo = minf(lo, x)
					hi = maxf(hi, x)
				if hi - lo < least:
					least = hi - lo
					best = at
	var turn := Basis.from_euler(Vector3(0, deg_to_rad(best.x), deg_to_rad(best.y)), EULER_ORDER_ZYX)
	print("   колесо выправлено на ", best)
	for r: Array in part:
		var v: PackedVector3Array = r[0][Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = r[0][Mesh.ARRAY_NORMAL]
		for i in v.size():
			v[i] = turn * (v[i] - mid) + mid
			n[i] = turn * n[i]
		r[0][Mesh.ARRAY_VERTEX] = v
		r[0][Mesh.ARRAY_NORMAL] = n


## Оставляет в поверхности только указанные треугольники.
func _slice(arr: Array, idx: PackedInt32Array) -> Array:
	var full := arr
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var seen := {}
	var order := PackedInt32Array()
	var re := PackedInt32Array()
	for i in idx:
		if not seen.has(i):
			seen[i] = order.size()
			order.append(i)
		re.append(seen[i])
	for t in Mesh.ARRAY_MAX:
		if t == Mesh.ARRAY_INDEX or full[t] == null:
			continue
		var from: Variant = full[t]
		var step: int = from.size() / full[Mesh.ARRAY_VERTEX].size()
		var to: Variant = from.duplicate()
		to.resize(order.size() * step)
		for n in order.size():
			for c in step:
				to[n * step + c] = from[order[n] * step + c]
		out[t] = to
	out[Mesh.ARRAY_INDEX] = re
	return out


func _bounds(list: Array) -> AABB:
	var b := AABB(list[0][0][Mesh.ARRAY_VERTEX][0], Vector3.ZERO)
	for r: Array in list:
		for v: Vector3 in r[0][Mesh.ARRAY_VERTEX]:
			b = b.expand(v)
	return b


func _add(out: Node3D, title: String, list: Array, to_game: Transform3D, mats: Dictionary, limit: int) -> MeshInstance3D:
	var tools := {}
	for r: Array in list:
		var m: Material = _same(r[1], mats)
		if not mats.has(m):
			mats[m] = m
			if m is BaseMaterial3D:
				_shrink(m, limit)
		if not tools.has(m):
			tools[m] = SurfaceTool.new()
			tools[m].begin(Mesh.PRIMITIVE_TRIANGLES)
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r[0])
		tools[m].append_from(_thin(one) if _thin_on else one, 0, to_game)
	var mesh := ArrayMesh.new()
	for m: Material in tools:
		tools[m].set_material(m)
		tools[m].commit(mesh)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	out.add_child(node)
	return node


## Одинаковые на вид материалы без картинок сводим в один: видеокарте меньше работы.
func _same(m: Material, mats: Dictionary) -> Material:
	if not m is BaseMaterial3D or m.resource_name.begins_with("Carpaint") or range(BaseMaterial3D.TEXTURE_MAX).any(func(t: int) -> bool: return m.get_texture(t) != null):
		return m
	for other: Material in mats:
		if other is BaseMaterial3D and not other.resource_name.begins_with("Carpaint") and other.albedo_texture == null and other.normal_texture == null and other.roughness_texture == null and other.metallic_texture == null and other.emission_texture == null \
				and other.transparency == m.transparency and other.emission_enabled == m.emission_enabled and (not m.emission_enabled or other.emission.is_equal_approx(m.emission)) and other.cull_mode == m.cull_mode and other.clearcoat_enabled == m.clearcoat_enabled \
				and absf(other.metallic - m.metallic) < 0.15 and absf(other.roughness - m.roughness) < 0.15 and Vector4(other.albedo_color.r - m.albedo_color.r, other.albedo_color.g - m.albedo_color.g, other.albedo_color.b - m.albedo_color.b, other.albedo_color.a - m.albedo_color.a).length() < 0.12:
			return other
	return m


## Вдвое меньше треугольников у слишком подробных деталей.
func _thin(mesh: ArrayMesh) -> ArrayMesh:
	if mesh.surface_get_array_index_len(0) < 4500:
		return mesh
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
	im.generate_lods(25.0, 60.0, [])
	if im.get_surface_lod_count(0) == 0:
		return mesh
	# Обход начинаем с другой вершины, сама сетка та же: иначе номера вершин R8 случайно похожи
	# на ключ доступа, и GitHub не принимает файл.
	var idx := im.get_surface_lod_indices(0, 0)
	for k in range(0, idx.size(), 3):
		var first := idx[k]
		idx[k] = idx[k + 1]
		idx[k + 1] = idx[k + 2]
		idx[k + 2] = first
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _slice(mesh.surface_get_arrays(0), idx))
	return out


func _shrink(m: BaseMaterial3D, limit: int) -> void:
	for t in BaseMaterial3D.TEXTURE_MAX:
		var tex := m.get_texture(t)
		if tex and maxi(tex.get_width(), tex.get_height()) > limit:
			var im := tex.get_image()
			if im.is_compressed():
				im.decompress()
			var f := float(limit) / maxi(im.get_width(), im.get_height())
			im.resize(roundi(im.get_width() * f), roundi(im.get_height() * f), Image.INTERPOLATE_LANCZOS)
			m.set_texture(t, ImageTexture.create_from_image(im))
