extends Camera3D
## Камера погони: смотрит по направлению движения, поэтому в заносе видно бок машины.

var car: Car
var _look := Vector3.FORWARD
var _boost := 0.0
var _hit := 0.0


func _ready() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	far = 3000.0


func hit(force: float) -> void:
	_hit = maxf(_hit, clampf(force / 20.0, 0.1, 1.0))


func snap() -> void:
	_look = -car.global_basis.z


func _process(dt: float) -> void:
	if not is_instance_valid(car):
		return
	var xf := car.get_global_transform_interpolated()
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
