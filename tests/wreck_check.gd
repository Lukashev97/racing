extends SceneTree
## Аварии: godot --headless --path . --fixed-fps 120 -s tests/wreck_check.gd
## Машины едут гонку, каждую постоянно сбивают на ходу. Ни центр, ни кузов не должны уходить под дорогу.


func _initialize() -> void:
	seed(7)
	var track := Track.new()
	root.add_child(track)
	var cars := {}
	for k in 10:
		var c := Car.new()
		c.track = track
		c.driver = Car.Driver.BOT
		c.model = Specs.ORDER[k * 4 % Specs.ORDER.size()]
		c.bot_side = (k % 4 - 1.5) * 4.0
		c.transform = track.pose(k * track.n / 10, c.bot_side, 0.62)
		c.idx = k * track.n / 10
		c.rivals = cars
		c.locked = false
		root.add_child(c)
		c.travel = c.idx * track.seg
		cars[k] = c
	var next := range(10).map(func(k: int) -> float: return 3.0 + k * 0.3)
	var time := 0.0
	var wrecks := 0
	var under := {}  # авария -> true: центр машины оказался под дорогой или за стеной
	var sunk := {}  # кузов ушёл в дорогу глубже 15 см
	var deepest := 0.0
	var frames := 0
	var bad_frames := 0
	while time < 150.0:
		await physics_frame
		time += 1.0 / 120.0
		for k: int in cars:
			var c: Car = cars[k]
			if time > next[k] and not c.wrecked:
				next[k] = time + randf_range(4.5, 7.0)
				wrecks += 1
				var push := Vector3(randf_range(-1, 1), randf_range(-0.3, 0.3), randf_range(-1, 1)).normalized() * randf_range(5, 25)
				c.wreck(push)
				continue
			if not c.wrecked or c._teleport != null:
				continue
			var i := track.nearest(c.global_position, c.idx)
			var up := track.up[i]
			var off := c.global_position - track.pos[i]
			var h := off.dot(up)
			if h < 0.0 or absf(off.dot(track.right[i])) > Track.WIDTH / 2:
				under[[k, int(next[k] * 10)]] = true
			if absf(off.dot(track.right[i])) > Track.WIDTH / 2 - 2.0:
				continue  # у стены углы кузова считать не от чего
			frames += 1
			var low := INF
			for x: float in [-0.9, 0.9]:
				for y: float in [Car.GROUND, c._hull_full.end.y - 0.05]:
					for z: float in [-2.0, 2.0]:
						low = minf(low, h + (c.global_basis * Vector3(x, y, z)).dot(up))
			deepest = minf(deepest, low)
			if low < -0.15:
				bad_frames += 1
	print("  аварий %d, провалились или вылетели %d, кузов глубже 15 см %.1f%% времени, глубже всего %.2f м" % [wrecks, under.size(), 100.0 * bad_frames / maxi(frames, 1), -deepest])
	var ok := wrecks > 100 and under.is_empty() and bad_frames < frames * 0.01
	print("ИТОГ: ", "всё в порядке" if ok else "ошибок 1")
	quit(int(not ok))
