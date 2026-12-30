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
}

var _paint := {}


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	for title: String in CARS:
		if args.size() < 2 or title == args[1]:
			_build(title, args[0].path_join(title + ".glb"), CARS[title])
	quit()


func _build(title: String, path: String, opt: Dictionary) -> void:
	_paint = opt.get("paint", {})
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
	var hubs := []
	for p: Array in parts:
		hubs.append(_bounds(p))
	var ground := INF
	for h: AABB in hubs:
		ground = minf(ground, h.position.y)
	var mid := Vector3((hubs[0].get_center().x + hubs[1].get_center().x) / 2.0, ground, (hubs[0].get_center().z + hubs[2].get_center().z) / 2.0)
	var to_game := Transform3D(Basis.from_scale(Vector3.ONE * k), -mid * k)
	var out := Node3D.new()
	out.name = title
	var mats := {}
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
		var m: Material = r[1]
		if not mats.has(m):
			mats[m] = m
			if m is BaseMaterial3D:
				_shrink(m, limit)
				if m.resource_name in _paint:
					m.albedo_color = _paint[m.resource_name]
		if not tools.has(m):
			tools[m] = SurfaceTool.new()
			tools[m].begin(Mesh.PRIMITIVE_TRIANGLES)
		var one := ArrayMesh.new()
		one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r[0])
		tools[m].append_from(one, 0, to_game)
	var mesh := ArrayMesh.new()
	for m: Material in tools:
		tools[m].set_material(m)
		tools[m].commit(mesh)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = mesh
	out.add_child(node)
	return node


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
