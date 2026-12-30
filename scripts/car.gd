class_name Car extends RigidBody3D
## Аркадная машина: подвеска на лучах, а скорость и курс задаются напрямую.
## Общие числа для ощущения от езды собраны здесь, характер каждой машины в scripts/specs.gd.

signal bumped(other: Car, force: float, attacking: bool)  # other == null: стена

enum Driver { PLAYER, BOT, REMOTE }

const MAX_SPEED := 83.0  # м/с, 300 км/ч
const NITRO_SPEED := 111.0  # 400 км/ч
const ACCEL := 10.0
const NITRO_ACCEL := 8.0
const BRAKE := 32.0
const REVERSE_SPEED := 14.0
const TURN_RATE := 1.7  # рад/с на малой скорости
const GRIP_ACCEL := 56.0  # предел бокового ускорения без заноса
const DRIFT_ACCEL := 82.0  # то же в заносе: поворачиваем круче
const GRIP := 9.0  # как быстро машина едет туда, куда смотрит
const STEER_IN := 7.0  # скорость поворота руля с клавиатуры, долей в секунду
const YAW_RESPONSE := 16.0  # как быстро кузов слушается руля
const DRIFT_MIN_SPEED := 20.0
const DRIFT_ANGLE := 0.42  # рад, базовый угол заноса
const NITRO_DRAIN := 0.22  # доля бака в секунду
const NITRO_DRIFT_GAIN := 0.16
const NITRO_IDLE_GAIN := 0.02

const BOT_CORNER := 66.0  # боковое ускорение, на которое соперник рассчитывает в повороте
const RESPAWN_SPEED := 45.0
const WRECK_TIME := 2.0  # сколько сбитая машина кувыркается
const GHOST_TIME := 2.0  # сколько после возврата её нельзя задеть

const PICKUP_NITRO := 0.3  # доля бака за синий баллон
const ARMOR_TIME := 5.0
const ARMOR := {mass = 1.5, grip = 0.93, turn = 0.92, drift = 0.95, accel = 0.95}  # броня тяжёлая
const TURBO_TIME := 1.6  # бесплатное нитро после трамплина
const AIR_BEND := 0.0045  # 1/м, самый крутой изгиб, за которым машина следует в полёте
const TURBO_KICK := 9.0  # м/с сразу на трамплине

const RAY_LEN := 0.75
const SPRING := 45000.0
const DAMPING := 4800.0
const GROUND := -0.6  # высота дороги под стоящей машиной относительно её центра
const WHEELS: Array[Vector3] = [Vector3(-0.85, 0, -1.4), Vector3(0.85, 0, -1.4), Vector3(-0.85, 0, 1.4), Vector3(0.85, 0, 1.4)]

var track: Track
var driver := Driver.PLAYER
var color := Color.RED  # на карте и в подписи
var model := "w1"  # файл из cars/
var spec: Dictionary  # множители характера, Specs.CARS[model]
var paint: Variant = null  # перекрасить кузов, если модель это умеет
var locked := true  # стоим на старте

var steer := 0.0
var throttle := 0.0
var brake := 0.0
var want_drift := false
var want_nitro := false

var nitro := 0.5
var nitro_on := false
var drifting := false
var drift_dir := 0.0
var drift_m := 0.0  # длина текущего заноса, метры
var grounded := false
var armor := 0.0  # секунд брони осталось: сбить нельзя, но машина тяжелее
var turbo := 0.0  # секунд ускорения с трамплина
var pickups: Pickups
var slip := 0.0
var idx := 0
var travel := 0.0  # путь по трассе от линии старта, метры
var resets := 0
var title := ""
var own := false  # машина, за которой следит камера этого игрока
var pedal := 0.0  # газ для звука мотора: на старте можно газовать на месте
var scrape := 0.0  # скрежет о стену или другую машину
var audio: Node
var rivals := {}  # все машины гонки, id -> Car
var skill := 1.0  # сила соперника
var pace := 1.0  # skill с поправкой на отрыв от игрока
var aggression := 0.0  # 0 никогда не таранит, 1 обычно
var mercy := 0.0  # столько секунд после нокдауна эту машину не таранят
var wrecked := false
var ghost := false
var v_pre := Vector3.ZERO  # скорость перед шагом физики: по ней считаем силу удара
var bot_side := 0.0
var bot_nitro := true

var _ram: Car = null
var _ram_side := 1.0
var _ram_time := 0.0
var _ram_ready := 0.0
var _ram_strike := 0.0
var _ram_cd := 4.0
var _ram_seen := false  # соперник идёт на таран, пришло по сети
var _tag: Label3D
var _lane := 0.0
var _blocked := false
var _stuck := 0.0
var _wreck_t := 0.0
var _ghost_t := 0.0
var _bump_cd := 0.0
var _kick: Variant = null
var _sparks: GPUParticles3D
var _after_drift := 1.0  # 0 сразу после заноса, 1 когда сцепление вернулось
var _neutral := 0.0
var _bad := 0.0
var _teleport: Variant = null
var _teleport_speed := 0.0
var _net := {}
var _net_age := 0.0
var _snap := false
var _body: Node3D
var _wheels: Array[Node3D] = []
var _wheel_at: Array[Vector3] = []  # где колёса у модели; физика у всех машин одна, WHEELS
var _wheel_r := 0.35
var _smoke: Array[GPUParticles3D] = []
var _flames: Array[MeshInstance3D] = []
var _shield: MeshInstance3D
var _hull: CollisionShape3D
var _hull_full := AABB()  # кузов вместе с колёсами
var _comp := [0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	spec = Specs.CARS[model]
	mass = 1400.0 * spec.mass
	gravity_scale = 0.0 if driver == Driver.REMOTE else 2.0
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	collision_layer = 2
	collision_mask = 3
	contact_monitor = true
	max_contacts_reported = 6
	_lane = bot_side
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.0
	physics_material_override.bounce = 0.1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.95, 0.7, 4.4)
	cs.shape = box
	cs.position.y = 0.1
	add_child(cs)
	_hull = cs
	_build_visual()
	audio = preload("res://scripts/car_audio.gd").new()
	add_child(audio)


func place(xf: Transform3D, i: int, speed := 0.0) -> void:
	idx = i
	_teleport = xf
	_teleport_speed = speed
	wrecked = false


## Ненадолго становимся призраком и твердеем, только когда разъедемся.
func pass_through() -> void:
	_ghost_t = maxf(_ghost_t, 0.3)


func respawn() -> void:
	resets += 1
	_ghost_t = GHOST_TIME
	place(track.pose(idx, clampf(lateral(), -6.0, 6.0)), idx, RESPAWN_SPEED)


## Смещение от середины дороги, метры, + вправо.
func lateral() -> float:
	return (global_position - track.pos[idx]).dot(track.right[idx])


## Машину сбили: кувыркаемся без управления, потом возвращаемся на трассу.
## У чужой машины только включаем «призрак», её полёт придёт по сети.
func wreck(push: Vector3) -> void:
	audio.crash()
	_ghost_t = maxf(_ghost_t, 0.6)
	mercy = 14.0
	if driver == Driver.REMOTE:
		return
	wrecked = true
	nitro_on = false
	drifting = false
	_wreck_t = WRECK_TIME
	var f := -global_basis.z
	var side := signf(push.dot(global_basis.x))
	_kick = [linear_velocity * 0.85 + push.limit_length(8.0) + Vector3.UP * 6.0,
		f * (side if side != 0.0 else 1.0) * 7.0 + Vector3.UP * 2.5]


## Удачный таран: скорость не теряем, получаем нитро.
func reward() -> void:
	if driver != Driver.REMOTE:
		nitro = minf(1.0, nitro + 0.35)
		_kick = [v_pre, angular_velocity]


## Подобрала буст. Вызывается на всех компьютерах, поэтому броню видят все.
func give(kind: int) -> void:
	audio.shot("pickup", -7.0, 1.0 if kind == Pickups.NITRO else 0.75)
	if kind == Pickups.NITRO:
		nitro = minf(1.0, nitro + PICKUP_NITRO)
	else:
		armor = ARMOR_TIME
		_set_armor(true)


func _set_armor(on: bool) -> void:
	spec = Specs.CARS[model]
	if on:
		spec = spec.duplicate()
		for k: String in ARMOR:
			spec[k] *= ARMOR[k]
	mass = 1400.0 * spec.mass
	_shield.visible = on


func _update_boosts(dt: float) -> void:
	if armor > 0.0:
		armor -= dt
		_shield.visible = armor > 2.0 or fmod(armor, 0.3) > 0.12  # мигает перед концом
		if armor <= 0.0:
			_set_armor(false)
	turbo -= dt
	if turbo <= 0.0 and grounded and not wrecked and driver != Driver.REMOTE and linear_velocity.dot(track.fwd[idx]) > 15.0 and track.on_ramp(global_position):
		turbo = TURBO_TIME
		_kick = [linear_velocity.normalized() * maxf(speed(), minf(speed() + TURBO_KICK, NITRO_SPEED * spec.top)), angular_velocity]


func speed() -> float:
	return linear_velocity.length()


func _physics_process(dt: float) -> void:
	_bump_cd -= dt
	scrape = move_toward(scrape, 0.0, dt * 7.0)
	mercy -= dt
	_update_ghost(dt)
	_update_hull()
	_update_boosts(dt)
	if wrecked and driver != Driver.REMOTE:
		_wreck_t -= dt
		if _wreck_t <= 0.0:
			idx = track.nearest(global_position, idx)
			respawn()
	if driver == Driver.PLAYER:
		_read_player(dt)
	elif driver == Driver.BOT:
		_think(dt)
	if driver != Driver.REMOTE:
		pedal = throttle
	if locked:
		throttle = 0.0
		brake = 0.0
		steer = 0.0
		want_nitro = false
	if driver == Driver.REMOTE:
		idx = posmod(floori(travel / track.seg), track.n)
	elif _teleport == null:
		_update_progress(dt)
	_animate(dt)
	v_pre = linear_velocity


## На колёсах машину держит подвеска, и коробка кузова не достаёт до дороги. Когда машина
## кувыркается, подвески нет: коробка становится во весь кузов, иначе он уходит в асфальт.
func _update_hull() -> void:
	var tumbling := wrecked or global_basis.y.y < 0.5
	var size := Vector3(1.95, _hull_full.size.y, 4.4) if tumbling else Vector3(1.95, 0.7, 4.4)
	var box: BoxShape3D = _hull.shape
	if box.size != size:
		box.size = size
		_hull.position.y = _hull_full.get_center().y if tumbling else 0.1


func _update_ghost(dt: float) -> void:
	_ghost_t -= dt
	var on := _ghost_t > 0.0 or wrecked
	if ghost and not on:
		# Не становимся твёрдыми внутри другой машины.
		for o: Car in rivals.values():
			if o != self and o.global_position.distance_to(global_position) < 5.0:
				on = true
	if on != ghost:
		ghost = on
		collision_layer = 0 if on else 2
		collision_mask = 1 if on else 3
	_body.visible = not ghost or wrecked or Engine.get_physics_frames() % 16 < 10


func _read_player(dt: float) -> void:
	var s := Input.get_axis("left", "right")
	var rate := STEER_IN if absf(s) > absf(steer) and s * steer >= 0 else 9.0
	steer = move_toward(steer, s, rate * dt)
	throttle = Input.get_action_strength("gas")
	brake = Input.get_action_strength("brake")
	want_drift = Input.is_action_pressed("drift")
	want_nitro = Input.is_action_pressed("nitro")
	if Input.is_action_just_pressed("reset") and not locked:
		respawn()


## Автопилот: держит свою полосу, объезжает машины, тормозит под кривизну впереди.
func _think(dt: float) -> void:
	var sp := speed()
	_choose_lane(sp, dt)
	_stuck = _stuck + dt if sp < 3.0 and not locked and not wrecked else 0.0
	if _stuck > 2.5:
		_stuck = 0.0
		respawn()
	_plan_ram(sp, dt)
	# Курс на точку впереди. В заносе считаем от направления движения, а не от носа.
	var look := 10.0 + sp * 0.45
	if _ram_strike > 0.0:
		look = 14.0
	var to := track.pose(idx + int(look / track.seg), _lane).origin - global_position
	var heading := linear_velocity if drifting else -global_basis.z
	var angle := -Vector2(heading.x, -heading.z).angle_to(Vector2(to.x, -to.z))
	var near := 0.0  # самый крутой изгиб совсем рядом, со знаком
	for k in range(1, int(sp * 0.45 / track.seg) + 2):
		var c := track.curv[posmod(idx + k, track.n)]
		if absf(c) > absf(near):
			near = c
	want_drift = false
	if drifting:
		var turn := 2.0 * sp * sin(angle) / to.length()
		var into: float = (turn * drift_dir * sp / (DRIFT_ACCEL * spec.drift * maxf(1.0, pace)) - 0.55) / 0.45
		steer = clampf(into, -0.4, 1.0) * drift_dir
		want_drift = near * drift_dir > 0.0035
	else:
		steer = clampf(angle * 4.0, -1, 1)
		if absf(near) > 0.005 and sp * sp * absf(near) > GRIP_ACCEL * spec.grip * track.chapter.GRIP * 0.7 and _ram == null:
			want_drift = true
			steer = signf(near)
	var limit: float = NITRO_SPEED * spec.top * 1.2
	var corner: float = spec.drift * minf(BOT_CORNER * pace * pace, DRIFT_ACCEL * maxf(1.0, pace) * 0.9)
	for k in range(0, int(sp * sp / (2.0 * 24.0) / track.seg) + 8):
		var c := absf(track.curv[posmod(idx + k, track.n)])
		limit = minf(limit, sqrt(corner / maxf(c, 0.0001) + 2.0 * 24.0 * k * track.seg))
	throttle = 1.0 if sp < limit and not _blocked else 0.0
	brake = 1.0 if sp > limit + 3.0 else 0.0
	want_nitro = bot_nitro and not _blocked and limit > sp + 8.0 and (nitro_on or nitro > 0.35)
	if _ram != null:
		var gap := _gap_to(_ram)
		# Выравниваем скорость так, чтобы встать борт о борт.
		var match_speed := _ram.speed() + clampf(gap * 1.6, -6.0, 9.0)
		throttle = 1.0 if sp < match_speed else 0.0
		brake = 0.5 if sp > match_speed + 3.0 else 0.0
		want_nitro = sp < match_speed - 1.5


## Насколько машина o впереди нас по трассе, метры.
func _gap_to(o: Car) -> float:
	return wrapf(o.travel - travel, -track.length / 2, track.length / 2)


func ramming() -> bool:
	return _ram != null


func striking() -> bool:
	return _ram_strike > 0.0


## Таран с умом: только на прямой, рядом с целью и с запасом нитро. Сначала соперник
## встаёт борт о борт (метка над ним краснеет), потом бьёт. На одну цель идёт один
## нападающий, а недавно сбитых не трогают.
func _plan_ram(sp: float, dt: float) -> void:
	_ram_cd -= dt
	if aggression <= 0.0:
		return
	if _ram != null:
		_ram_time += dt
		var gap := _gap_to(_ram) if is_instance_valid(_ram) else INF
		var give_up := absf(gap) > 28.0 or _ram_time > 4.5 or not _straight(50.0)
		if give_up or _ram.ghost or wrecked or (_ram_strike > 0.0 and _ram_strike - dt <= 0.0):
			_ram = null
			_ram_strike = 0.0
			_ram_cd = 7.0 / aggression
			_lane = lateral()
			return
		var lat := _ram.lateral()
		if _ram_strike > 0.0:
			_ram_strike -= dt
			_lane = lat - _ram_side * 1.5
			return
		_lane = move_toward(_lane, clampf(lat + _ram_side * 4.2, -8.6, 8.6), 9.0 * dt)
		var room := (lateral() - lat) * _ram_side
		var beside := gap > -2.0 and gap < 3.0 and room > 3.2 and room < 5.5 and grounded and _ram.grounded
		_ram_ready = _ram_ready + dt if beside else 0.0
		if _ram_ready > 0.45:
			_ram_strike = 0.9
		return
	if _ram_cd > 0.0 or nitro < 0.2 or travel < 150.0 or ghost or sp < 35.0 or not _straight(140.0):
		return
	var ids := rivals.keys()
	ids.sort()
	ids.reverse()  # у игроков id положительные, поэтому они первые в списке целей
	for id: int in ids:
		var o: Car = rivals[id]
		if o == self or o.ghost or o.mercy > 0.0 or o.armor > 0.0:
			continue
		var gap := _gap_to(o)
		var lat := o.lateral()
		if gap < -5.0 or gap > 20.0 or absf(sp - o.speed()) > 15.0:
			continue
		if rivals.values().any(func(r: Car) -> bool: return r != self and r._ram == o):
			continue
		_ram_side = 1.0 if lateral() >= lat else -1.0
		if absf(lat + _ram_side * 4.0) > 8.6:
			if absf(gap) < 5.0:
				continue  # с этой стороны стена, а перестроиться сквозь цель нельзя
			_ram_side = -_ram_side
		_ram = o
		_lane = lateral()
		_ram_time = 0.0
		_ram_ready = 0.0
		return


func _straight(dist: float) -> bool:
	for k in range(0, int(dist / track.seg)):
		if absf(track.curv[posmod(idx + k, track.n)]) > 0.005:
			return false
	return true


func _choose_lane(sp: float, dt: float) -> void:
	if _ram != null:
		_blocked = false
		return
	var want := pickups.lane_for(self, bot_side) if pickups else bot_side
	var hunt := want != bot_side  # едем за бустом: соседа сбоку не объезжаем, а отталкиваем
	var my := lateral()
	_blocked = false
	for o: Car in rivals.values():
		if o == self or o.ghost:
			continue
		var gap := _gap_to(o)
		var closing := maxf(0.0, sp - o.speed())
		if gap < -5.0 or gap > 10.0 + closing * 1.4 or hunt and gap < 5.0:
			continue
		var lat := o.lateral()
		if absf(lat - want) < 2.8:
			var side := 1.0 if my >= lat else -1.0
			want = lat + side * 3.3
			if absf(want) > 7.8:
				want = lat - side * 3.3
		if gap > 0.0 and gap < 9.0 and closing > 0.5 and absf(lat - my) < 2.2:
			_blocked = true
	_lane = move_toward(_lane, want, (11.0 if hunt else 7.0) * dt)


func _update_progress(dt: float) -> void:
	idx = track.nearest(global_position, idx)
	var d := track.dist_at(idx, global_position)
	travel += wrapf(d - travel, -track.length / 2, track.length / 2)
	var off := global_position - track.pos[idx]
	var lost := absf(off.dot(track.right[idx])) > Track.WIDTH / 2 + 1.0 or off.y < -5.0
	var flipped := global_basis.y.y < 0.5 and not grounded and not wrecked
	_bad = _bad + dt if lost or flipped else 0.0
	if _bad > 1.0:
		_bad = 0.0
		respawn()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var dt := state.step
	if _teleport != null:
		var t: Transform3D = _teleport
		state.transform = t
		state.linear_velocity = -t.basis.z * _teleport_speed
		state.angular_velocity = Vector3.ZERO
		drifting = false
		_teleport = null
		reset_physics_interpolation.call_deferred()
		return
	_read_contacts(state)
	if driver == Driver.REMOTE:
		_follow_net(state, dt)
		return
	if _kick != null:
		state.linear_velocity = _kick[0]
		state.angular_velocity = _kick[1]
		_kick = null
	if wrecked:
		grounded = false
		if state.get_contact_count() > 0:
			state.linear_velocity *= exp(-1.2 * dt)
		return
	var n := _suspension(state)
	grounded = n != Vector3.ZERO
	if grounded:
		_drive(state, n, dt)
	else:
		_fly(state, dt)
	if not nitro_on and not locked:
		nitro = minf(1.0, nitro + (NITRO_DRIFT_GAIN * spec.charge if drifting else NITRO_IDLE_GAIN) * dt)


func _read_contacts(state: PhysicsDirectBodyState3D) -> void:
	for k in state.get_contact_count():
		var n := state.get_contact_local_normal(k)
		var other := state.get_contact_collider_object(k) as Car
		if other == null and absf(n.y) > 0.6:
			continue  # дорога
		var at := state.get_contact_local_position(k)
		_sparks.global_position = at
		_sparks.emitting = v_pre.length() > 12.0
		if _sparks.emitting:
			scrape = 1.0
		if other:
			if n.dot(other.global_position - global_position) < 0.0:
				n = -n
			var mine := v_pre.dot(n)
			var his := -other.v_pre.dot(n)
			_bump(other, mine + his, mine > his)
		else:
			_bump(null, absf(v_pre.dot(n)), false)


func _bump(other: Car, force: float, attacking: bool) -> void:
	if force > 2.5 and _bump_cd <= 0.0 and not ghost:
		_bump_cd = 0.25
		bumped.emit(other, force, attacking)


## Возвращает среднюю нормаль опоры или ноль, если на земле меньше двух колёс.
func _suspension(state: PhysicsDirectBodyState3D) -> Vector3:
	var xf := state.transform
	var sum := Vector3.ZERO
	var hits := 0
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	for i in 4:
		q.from = xf * WHEELS[i]
		q.to = q.from - xf.basis.y * RAY_LEN
		var hit := state.get_space_state().intersect_ray(q)
		if hit.is_empty():
			_comp[i] = 0.0
			continue
		var hn: Vector3 = hit.normal
		if hn.dot(xf.basis.y) < 0:
			hn = -hn
		if hn.dot(xf.basis.y) < 0.6:
			continue
		var r: Vector3 = q.from - xf.origin
		var v := state.linear_velocity + state.angular_velocity.cross(r)
		_comp[i] = RAY_LEN - q.from.distance_to(hit.position)
		state.apply_force(hn * maxf(0.0, SPRING * _comp[i] - DAMPING * v.dot(hn)) * spec.mass, r)
		sum += hn
		hits += 1
	return sum.normalized() if hits >= 2 else Vector3.ZERO


func _drive(state: PhysicsDirectBodyState3D, n: Vector3, dt: float) -> void:
	var f := (-state.transform.basis.z).slide(n).normalized()
	var r := f.cross(n)
	var vn := n * state.linear_velocity.dot(n)
	var v := state.linear_velocity - vn
	var sp := v.length()
	var vf := v.dot(f)

	nitro_on = turbo > 0.0 or want_nitro and nitro > 0.0 and not locked and (nitro_on or nitro > 0.08)
	if nitro_on and turbo <= 0.0:
		nitro = maxf(0.0, nitro - NITRO_DRAIN * dt)
	_update_drift(vf, sp, dt)

	# Тяга и торможение
	var top: float = (NITRO_SPEED if nitro_on else MAX_SPEED) * spec.top * pace
	var gas := 1.0 if nitro_on else throttle
	var a := 0.0
	if gas > 0.0 and sp < top:
		a += (ACCEL * spec.accel + (NITRO_ACCEL * spec.boost if nitro_on else 0.0)) * pace * gas * (1.0 - pow(sp / top, 3.0))
	elif gas == 0.0:
		a -= signf(vf) * minf(3.0, absf(vf) / dt)
	if sp > top:
		a -= (sp - top) * 0.5
	if brake > 0.0 and not drifting:
		if vf > 0.5:
			a -= BRAKE * spec.brake * brake
		elif vf > -REVERSE_SPEED:
			a -= 12.0 * brake

	# Курс
	var yaw: float
	slip = v.signed_angle_to(f, n) if vf > 5.0 else 0.0
	if drifting:
		var into := steer * drift_dir
		var turn := minf(TURN_RATE * 1.4, DRIFT_ACCEL * spec.drift * maxf(1.0, pace) / sp) * (0.55 + 0.45 * into)
		v = v.rotated(n, -drift_dir * turn * dt)
		v = v.normalized() * maxf(0.0, sp + (a - 4.0) * dt)
		yaw = -drift_dir * turn + (-drift_dir * (DRIFT_ANGLE * spec.angle + 0.2 * into) - slip) * 5.0
		drift_m += sp * dt
	else:
		_after_drift = minf(1.0, _after_drift + dt / 0.6)
		yaw = -steer * minf(TURN_RATE * spec.turn, GRIP_ACCEL * spec.grip * track.chapter.GRIP * maxf(1.0, pace) / maxf(sp, 1.0)) * clampf(absf(vf) / 6.0, 0, 1) * signf(vf)
		yaw -= slip * 4.0 * (1.0 - _after_drift)
		var lat := v.dot(r)
		var lat2 := lat * exp(-lerpf(2.5, GRIP * spec.stick, _after_drift) * dt)
		# В обычном повороте не теряем скорость, а в сильном боковом скольжении теряем.
		if absf(lat) < absf(vf) * 0.8:
			vf = signf(vf) * sqrt(maxf(0.0, vf * vf + lat * lat - lat2 * lat2))
		vf += (a - signf(vf) * steer * steer * 2.0) * dt
		v = f * vf + r * lat2
	if locked:
		v = Vector3.ZERO
		yaw = 0.0
	state.linear_velocity = v + vn

	var w := state.angular_velocity
	var wn := w.dot(n)
	w = (w - n * wn) * exp(-2.5 * dt) + n * lerpf(wn, yaw, 1.0 - exp(-YAW_RESPONSE * dt))
	state.angular_velocity = w
	state.apply_central_force(-n * sp * sp * 1.5 * spec.mass)


func _update_drift(vf: float, sp: float, dt: float) -> void:
	if not drifting:
		if want_drift and absf(steer) > 0.25 and vf > DRIFT_MIN_SPEED and _after_drift > 0.5:
			drifting = true
			drift_dir = signf(steer)
			drift_m = 0.0
			_neutral = 0.0
		return
	# Занос держится, пока руль повёрнут внутрь или зажата кнопка.
	var into := steer * drift_dir
	_neutral = _neutral + dt if into < 0.15 and not want_drift else 0.0
	if _neutral > 0.12 or into < -0.5 or sp < DRIFT_MIN_SPEED * 0.8 or absf(slip) > 1.3:
		drifting = false
		_after_drift = 0.0


func _fly(state: PhysicsDirectBodyState3D, dt: float) -> void:
	drifting = false
	nitro_on = turbo > 0.0 or want_nitro and nitro_on and nitro > 0.0
	if nitro_on and turbo <= 0.0:
		nitro = maxf(0.0, nitro - NITRO_DRAIN * dt)
	# В воздухе машина сама выравнивается к горизонту.
	var level := state.transform.basis.y.cross(Vector3.UP) * 7.0
	# Полёт слегка следует изгибу дороги, иначе после трамплина садились бы в стену.
	var bend := clampf(track.curv[idx], -AIR_BEND, AIR_BEND) * state.linear_velocity.dot(track.fwd[idx])
	state.linear_velocity = state.linear_velocity.rotated(Vector3.UP, -bend * dt)
	level.y = -steer * 0.5 - bend
	state.angular_velocity = state.angular_velocity.lerp(level, 1.0 - exp(-9.0 * dt))


# --- Сеть -----------------------------------------------------------------

func net_state() -> Array:
	var flags := int(drifting) | int(nitro_on) << 1 | int(grounded) << 2 | int(wrecked) << 3 | int(ghost) << 4 | int(ramming()) << 5 | int(pedal > 0.2) << 6
	return [global_position, global_basis.get_rotation_quaternion(), linear_velocity, angular_velocity, steer, travel, flags]


## latency: сколько секунд назад это состояние было верным.
func apply_net(p: Vector3, q: Quaternion, v: Vector3, w: Vector3, st: float, tr: float, flags: int, latency: float) -> void:
	_net = {p = p, q = q.normalized(), v = v, w = w}
	_net_age = latency
	steer = st
	travel = tr
	drifting = flags & 1
	nitro_on = flags & 2
	grounded = flags & 4
	_snap = _snap or (wrecked and not flags & 8)  # вернулась на трассу: переносим сразу
	wrecked = flags & 8
	_ram_seen = flags & 32
	pedal = 1.0 if flags & 64 else 0.0
	if flags & 16:
		_ghost_t = maxf(_ghost_t, 0.15)


## Чужую машину достраиваем до текущего момента и ведём к этой точке скоростью,
## чтобы она оставалась физическим телом и с ней можно было столкнуться.
func _follow_net(state: PhysicsDirectBodyState3D, dt: float) -> void:
	if _net.is_empty():
		state.linear_velocity = Vector3.ZERO
		return
	_net_age += dt
	var a := minf(_net_age, 0.35)
	var turn := Quaternion.IDENTITY
	var half := Quaternion.IDENTITY
	var w: Vector3 = _net.w
	if w.length() > 0.001:
		turn = Quaternion(w.normalized(), w.length() * a)
		if grounded:
			half = Quaternion(w.normalized(), w.length() * a * 0.5)
	var target: Vector3 = _net.p + half * _net.v * a
	var tq: Quaternion = turn * _net.q
	var err := target - state.transform.origin
	if _snap or err.length() > 12.0:
		_snap = false
		state.transform = Transform3D(Basis(tq), target)
		reset_physics_interpolation.call_deferred()
		err = Vector3.ZERO
	var live := 1.0 if _net_age < 0.35 else 0.0
	# В полёте и кувырке скорость не поворачивает вместе с кузовом.
	state.linear_velocity = (turn if grounded else Quaternion.IDENTITY) * _net.v * live + err * 10.0
	var dq := (tq * state.transform.basis.get_rotation_quaternion().inverse()).normalized()
	if dq.w < 0:
		dq = -dq
	var ang := dq.get_angle()
	state.angular_velocity = w * live + (dq.get_axis() * ang * 10.0 if ang > 0.001 else Vector3.ZERO)


# --- Внешний вид (заглушка до настоящих моделей) --------------------------

func _build_visual() -> void:
	_body = Node3D.new()
	add_child(_body)
	if title != "" and driver != Driver.PLAYER:
		var tag := Label3D.new()
		tag.text = title
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y = 1.7
		tag.pixel_size = 0.009
		tag.font_size = 64
		tag.outline_size = 16
		tag.modulate = color.lerp(Color.WHITE, 0.5)
		tag.visibility_range_end = 130.0
		add_child(tag)
		_tag = tag
	_sparks = _make_sparks()
	_shield = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.material = ShaderMaterial.new()
	ball.material.shader = load("res://shaders/armor.gdshader")
	_shield.mesh = ball
	_shield.scale = Vector3(1.5, 1.05, 2.9)
	_shield.visible = false
	_shield.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(_shield)
	var scene: Node3D = load("res://cars/%s.glb" % model).instantiate()
	var shell: MeshInstance3D = scene.get_node("body")
	scene.remove_child(shell)
	shell.owner = null
	shell.position.y = GROUND
	_body.add_child(shell)
	if paint != null:
		for s in shell.mesh.get_surface_count():
			var m: Material = shell.mesh.surface_get_material(s)
			if m.resource_name.begins_with("Carpaint"):
				m = m.duplicate()
				m.albedo_color = paint
				shell.set_surface_override_material(s, m)
	_hull_full = shell.get_aabb()
	_hull_full.position.y = GROUND
	_hull_full.end.y = GROUND + shell.get_aabb().end.y
	var tail := shell.get_aabb().end.z
	for s: float in [-1.0, 1.0]:
		var fl := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.1
		cone.height = 1.3
		cone.material = _glow(Color(0.15, 0.55, 1), 6.0)
		fl.mesh = cone
		fl.position = Vector3(s * 0.3, GROUND + 0.45, tail + 0.5)
		fl.rotation.x = PI / 2
		fl.visible = false
		_body.add_child(fl)
		_flames.append(fl)
	if track.chapter.NIGHT:
		_night_lights(tail, shell.get_aabb().position.z)
	for i in 4:
		var w: MeshInstance3D = scene.get_node(["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"][i])
		scene.remove_child(w)
		w.owner = null
		var hub := Node3D.new()
		add_child(hub)
		hub.add_child(w)
		_wheel_at.append(Vector3(w.position.x, 0, w.position.z))
		_wheel_r = w.position.y
		w.position = Vector3.ZERO
		_wheels.append(hub)
		if i >= 2:
			_smoke.append(_make_smoke(_wheel_at[i] + Vector3(0, -0.5, 0.2)))
	scene.free()


## Фары и ореолы задних фонарей.
func _night_lights(tail: float, nose: float) -> void:
	var beam := SpotLight3D.new()
	beam.visible = driver == Driver.PLAYER  # своим светим по-настоящему, чужим хватает ореолов
	beam.position = Vector3(0, GROUND + 0.75, nose + 0.1)
	beam.rotation.x = -0.07
	beam.spot_range = 70.0
	beam.spot_angle = 34.0
	beam.light_energy = 14.0
	beam.light_color = Color(0.85, 0.92, 1.0)
	beam.distance_fade_enabled = true
	beam.distance_fade_begin = 120.0
	_body.add_child(beam)
	var fade := Gradient.new()
	fade.colors = [Color(1.0, 0.35, 0.2), Color(0.45, 0.01, 0.0), Color.BLACK]
	fade.offsets = [0.0, 0.25, 1.0]
	var dot := GradientTexture2D.new()
	dot.gradient = fade
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = dot
	mat.disable_fog = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.1, 0.7)
	quad.material = mat
	for s: float in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		lamp.mesh = quad
		lamp.position = Vector3(s * 0.72, GROUND + 0.72, tail + 0.12)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_body.add_child(lamp)
	var red := OmniLight3D.new()
	red.position = Vector3(0, GROUND + 0.6, tail + 0.5)
	red.light_color = Color(1.0, 0.08, 0.03)
	red.light_energy = 0.9
	red.omni_range = 5.0
	_body.add_child(red)


func _glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m


func _make_smoke(at: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 40
	p.lifetime = 0.9
	p.emitting = false
	p.position = at
	p.visibility_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 30, 120))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 40.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 3.0
	pm.gravity = Vector3(0, 1.0, 0)
	pm.scale_min = 0.8
	pm.scale_max = 1.6
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.3))
	grow.add_point(Vector2(1, 1))
	pm.scale_curve = CurveTexture.new()
	pm.scale_curve.curve = grow
	var g := Gradient.new()
	g.colors = [Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)]
	pm.color_ramp = GradientTexture1D.new()
	pm.color_ramp.gradient = g
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.85, 0.85, 0.88)
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	m.albedo_texture = soft
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.8
	quad.material = m
	p.draw_pass_1 = quad
	add_child(p)
	return p


func _make_sparks() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 0.7
	p.emitting = false
	p.top_level = true
	p.visibility_aabb = AABB(Vector3(-40, -10, -40), Vector3(80, 20, 80))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 80.0
	pm.initial_velocity_min = 4.0
	pm.initial_velocity_max = 13.0
	pm.gravity = Vector3(0, -18, 0)
	p.process_material = pm
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	var m := BoxMesh.new()
	m.size = Vector3(0.018, 0.2, 0.018)
	m.material = _glow(Color(1.0, 0.6, 0.15), 6.0)
	p.draw_pass_1 = m
	add_child(p)
	return p


func _animate(dt: float) -> void:
	var vf := linear_velocity.dot(-global_basis.z)
	for i in 4:
		var drop: float = 0.15 if driver == Driver.REMOTE else _comp[i]
		var y := -RAY_LEN + drop + _wheel_r
		_wheels[i].position = _wheel_at[i] + Vector3(0, lerpf(_wheels[i].position.y, y, 0.3), 0)
		if i < 2:
			_wheels[i].rotation.y = -steer * 0.45 + (drift_dir * 0.5 if drifting else 0.0)
		_wheels[i].get_child(0).rotate_x(-vf / _wheel_r * dt)
	if _tag:
		var hot := ramming() or _ram_seen
		_tag.text = "! " + title + " !" if hot else title
		_tag.modulate = Color(1, 0.15, 0.1) if hot else color.lerp(Color.WHITE, 0.5)
	var lean := steer * clampf(vf / 50.0, 0, 1) * 0.045
	_body.rotation.z = lerpf(_body.rotation.z, lean, 0.08)
	_body.rotation.x = lerpf(_body.rotation.x, 0.025 if nitro_on else -0.02 * brake, 0.06)
	for s in _smoke:
		s.emitting = drifting and grounded
	for fl in _flames:
		fl.visible = nitro_on
		fl.scale.y = randf_range(0.7, 1.2)
