extends Camera3D
## Камера погони: смотрит по направлению движения, поэтому в заносе видно бок машины.

var car: Car
var _look := Vector3.FORWARD
var _boost := 0.0
var _hit := 0.0

const SHOT := 3.5  # секунд на один ракурс показа
const SHOTS := 5
var show_t := -1.0  # >= 0: идёт показ машины после победы
var _shot := -1
var _side := 1.0
var _spot := Vector3.ZERO


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	far = 3000.0


func hit(force: float) -> void:
	_hit = maxf(_hit, clampf(force / 20.0, 0.1, 1.0))


## После победы показываем машину с разных сторон, пока её ведёт автопилот.
func celebrate() -> void:
	if show_t < 0.0:
		show_t = 0.0
		_shot = -1


func snap() -> void:
	show_t = -1.0
	_look = -car.global_basis.z


func _process(dt: float) -> void:
	if not is_instance_valid(car):
		return
	var xf := car.get_global_transform_interpolated()
	if show_t >= 0.0:
		_show(xf, dt)
		return
	var f := -xf.basis.z
	var v := car.linear_velocity
	var dir := f
	if car.wrecked:
		f = _look  # машина кувыркается, камера просто следит
		dir = _look
	elif v.dot(f) > 5.0:
		dir = v.normalized() * 0.7 + f * 0.3
	dir.y *= 0.6
	_look = (_look.lerp(dir.normalized(), 1.0 - exp(-7.0 * dt)) + f * 0.001).normalized()
	_boost = lerpf(_boost, 1.0 if car.nitro_on else 0.0, 1.0 - exp(-4.0 * dt))
	var k := clampf(v.length() / Car.MAX_SPEED, 0, 1.3)
	global_position = xf.origin - _look * (5.4 + 0.7 * k + 0.9 * _boost) + Vector3.UP * 1.75
	var target := xf.origin + _look * 8.0 + Vector3.UP * 0.7
	var shake := (0.004 * k * k + 0.012 * _boost + 0.09 * _hit)
	_hit = move_toward(_hit, 0.0, dt * 2.5)
	target += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * 4.0
	look_at(target)
	fov = lerpf(fov, 62.0 + 16.0 * k + 12.0 * _boost, 1.0 - exp(-6.0 * dt))


func _show(xf: Transform3D, dt: float) -> void:
	var t := fmod(show_t, SHOT) / SHOT
	var shot := int(show_t / SHOT) % SHOTS
	var track := car.track
	if shot != _shot:  # новый ракурс: снимаем с той стороны, где до стены дальше
		_shot = shot
		_side = -1.0 if car.lateral() > 0.0 else 1.0
		var ahead := car.idx + int(car.speed() * 1.3 / track.seg)
		var outer := -1.0 if track.curv[posmod(ahead, track.n)] > 0.0 else 1.0
		_spot = track.pose(ahead, outer * 9.0, 1.6).origin
	show_t += dt
	var at := xf.origin
	var f := (-xf.basis.z).slide(Vector3.UP).normalized()
	var r := f.cross(Vector3.UP)
	var target := at
	var from: Vector3
	var zoom := 50.0
	match shot:
		0:  # спереди, у самой дороги
			from = at + f * lerpf(7.5, 5.2, t) + r * _side * lerpf(1.2, 3.2, t) + Vector3.UP * 0.3
		1:  # облёт вокруг
			var a := _side * lerpf(0.4, 2.0 * PI, smoothstep(0.0, 1.0, t))
			from = at + f.rotated(Vector3.UP, a) * 6.4 + Vector3.UP * 1.5
		2:  # с обочины, машина пролетает мимо
			from = _spot
			zoom = clampf(rad_to_deg(2.0 * atan(3.6 / maxf(from.distance_to(at), 1.0))), 9.0, 65.0)
		3:  # вдоль борта, от заднего колеса к переднему
			from = at + r * _side * 3.6 + f * lerpf(-2.6, 2.4, t)
			target = at + f * lerpf(-1.1, 1.0, t) + Vector3.DOWN * 0.1
			zoom = 48.0
		4:  # сверху
			from = at - f * lerpf(9.0, 5.0, t) + Vector3.UP * lerpf(3.5, 8.5, t)
	# Держимся внутри бортиков и над асфальтом.
	var i := track.nearest(from, car.idx)
	var off := from - track.pos[i]
	from += track.right[i] * (clampf(off.dot(track.right[i]), -9.3, 9.3) - off.dot(track.right[i]))
	from += track.up[i] * maxf(0.0, 0.45 - (from - track.pos[i]).dot(track.up[i]))
	global_position = from
	look_at(target)
	fov = zoom
