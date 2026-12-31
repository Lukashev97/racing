class_name Specs
## Характер машин. Числа множители к общим настройкам в car.gd: 1.0 как у McLaren W1.
## top скорость, accel разгон, boost тяга нитро, brake тормоза, grip поворот без заноса,
## drift поворот в заносе, stick как цепко едет за носом, turn отзывчивость на малой скорости,
## angle угол заноса, charge сколько нитро даёт занос, mass масса (тяжёлую труднее сбить).
## loud выравнивает громкость мотора, дБ; turbo: слышен сброс давления. Сами моторы в tools/make_sounds.py.

const CARS := {
	"rx7": {loud = 1.5, turbo = true, author = "Lexyc16", title = "Mazda RX-7", note = "Лёгкая и послушная, с ней удобно начинать", color = Color(0.95, 0.72, 0.08),
		top = 0.875, accel = 0.86, boost = 0.95, brake = 0.95, grip = 1.0, drift = 1.0, stick = 0.95, turn = 1.08, angle = 1.1, charge = 1.15, mass = 0.84},
	"nsx": {loud = 1.0, turbo = false, author = "Lexyc16", title = "Honda NSX", note = "Точная: едет ровно туда, куда повернули", color = Color(0.9, 0.9, 0.9),
		top = 0.89, accel = 0.84, boost = 0.95, brake = 1.0, grip = 1.08, drift = 1.04, stick = 1.2, turn = 1.05, angle = 0.85, charge = 0.85, mass = 0.88},
	"p930": {loud = 1.5, turbo = true, author = "Lexyc16", title = "Porsche 911 Turbo", note = "Мотор сзади: охотно уходит в глубокий занос", color = Color(0.02, 0.22, 0.12),
		top = 0.885, accel = 0.86, boost = 1.05, brake = 0.88, grip = 0.9, drift = 1.02, stick = 0.75, turn = 1.0, angle = 1.3, charge = 1.4, mass = 0.86},
	"r34": {loud = 1.0, turbo = true, author = "Lexyc16", title = "Nissan Skyline GT-R R34", note = "Полный привод: уверенно разгоняется из поворота", color = Color(0.02, 0.08, 0.75),
		top = 0.885, accel = 0.92, boost = 1.0, brake = 0.95, grip = 1.02, drift = 0.96, stick = 1.15, turn = 0.98, angle = 0.85, charge = 0.9, mass = 1.02},
	"sls": {loud = -0.5, turbo = false, author = "Ricy", title = "Mercedes-Benz SLS AMG", note = "Быстрая на прямой, в поворотах тяжеловата", color = Color(0.45, 0.46, 0.48),
		top = 0.915, accel = 0.88, boost = 1.0, brake = 1.0, grip = 0.95, drift = 0.95, stick = 0.95, turn = 0.93, angle = 1.0, charge = 0.85, mass = 1.06},
	"r35": {loud = 2.0, turbo = true, author = "Ricy", title = "Nissan GT-R R35", note = "Цепкая, лучше всех уходит со старта", color = Color(0.62, 0.64, 0.68),
		top = 0.925, accel = 1.02, boost = 1.0, brake = 1.05, grip = 1.03, drift = 0.99, stick = 1.15, turn = 1.0, angle = 0.85, charge = 0.9, mass = 1.1},
	"mustang": {loud = 1.5, turbo = false, author = "Ricy", title = "Ford Mustang GT", note = "Тяжёлая, любит скользить, её трудно сбить", color = Color(0.55, 0.02, 0.03),
		top = 0.92, accel = 0.9, boost = 1.05, brake = 0.85, grip = 0.9, drift = 1.03, stick = 0.75, turn = 0.95, angle = 1.3, charge = 1.45, mass = 1.15},
	"r8": {loud = -2.5, turbo = false, author = "wallon", title = "Audi R8", note = "Спокойная и предсказуемая", color = Color(0.61, 0.38, 0.17),
		top = 0.925, accel = 0.94, boost = 1.0, brake = 1.05, grip = 1.04, drift = 1.0, stick = 1.1, turn = 1.02, angle = 0.95, charge = 1.0, mass = 1.02},
	"gallardo": {loud = -3.0, turbo = false, author = "Desiccated_Lemon", title = "Lamborghini Gallardo", note = "Лёгкая, резко слушается руля", color = Color(0.95, 0.8, 0.1),
		top = 0.93, accel = 0.93, boost = 1.0, brake = 1.0, grip = 1.0, drift = 1.02, stick = 1.0, turn = 1.12, angle = 1.0, charge = 1.1, mass = 0.93},
	"revuelto": {loud = -2.0, turbo = false, author = "ALIEEEN", title = "Lamborghini Revuelto", note = "Полный привод: рвёт с места и выстреливает на нитро", color = Color(0.1, 0.65, 0.15),
		top = 0.94, accel = 1.12, boost = 1.1, brake = 1.05, grip = 1.0, drift = 0.94, stick = 1.1, turn = 0.97, angle = 0.85, charge = 0.9, mass = 1.12},
	"countach": {loud = -2.5, turbo = false, author = "Desiccated_Lemon", title = "Lamborghini Countach", note = "Самое сильное нитро, но широкая", color = Color(0.92, 0.92, 0.92),
		top = 0.965, accel = 1.0, boost = 1.25, brake = 1.0, grip = 0.96, drift = 0.97, stick = 1.0, turn = 0.95, angle = 0.95, charge = 0.9, mass = 1.08},
	"sesto": {loud = -3.5, turbo = false, author = "Desiccated_Lemon", title = "Lamborghini Sesto Elemento", note = "Легче всех: мгновенно поворачивает, но её просто сбить", color = Color(0.08, 0.08, 0.09),
		top = 0.95, accel = 1.1, boost = 1.0, brake = 1.2, grip = 1.12, drift = 1.05, stick = 1.3, turn = 1.15, angle = 0.85, charge = 0.9, mass = 0.8},
	"b1": {loud = 0.5, turbo = true, author = "Ricy", title = "Marussia B1", note = "Ровная в езде и щедрая на нитро в заносе", color = Color(0.03, 0.12, 0.5),
		top = 0.955, accel = 0.95, boost = 1.0, brake = 0.95, grip = 1.0, drift = 1.05, stick = 0.9, turn = 1.04, angle = 1.15, charge = 1.25, mass = 0.95},
	"p72": {loud = 3.5, turbo = false, author = "ROH3D", title = "De Tomaso P72", note = "Королева заноса: скользит глубоко и быстро копит нитро", color = Color(0.5, 0.12, 0.65),
		top = 0.96, accel = 0.96, boost = 1.0, brake = 0.9, grip = 0.88, drift = 1.08, stick = 0.7, turn = 1.05, angle = 1.35, charge = 1.7, mass = 0.96},
	"p1": {loud = -1.0, turbo = true, author = "ALIEEEN", title = "McLaren P1 GTR", note = "Гоночная: цепко держит дорогу, поздно тормозит", color = Color(0.95, 0.85, 0.1),
		top = 0.975, accel = 1.08, boost = 1.0, brake = 1.25, grip = 1.2, drift = 1.1, stick = 1.4, turn = 1.12, angle = 0.8, charge = 0.8, mass = 0.92},
	"w1": {loud = 0.0, turbo = true, author = "Ricy", title = "McLaren W1", note = "Ровная во всём, прощает ошибки", color = Color(0.95, 0.4, 0.05),
		top = 1.0, accel = 1.0, boost = 1.0, brake = 1.0, grip = 1.0, drift = 1.0, stick = 1.0, turn = 1.0, angle = 1.0, charge = 1.0, mass = 1.0},
	"cc850": {loud = 0.5, turbo = true, author = "Desiccated_Lemon", title = "Koenigsegg CC850", note = "Ловкая для гиперкара, копит нитро в заносе", color = Color(0.7, 0.78, 0.88),
		top = 1.02, accel = 0.92, boost = 1.0, brake = 1.0, grip = 0.95, drift = 1.02, stick = 0.85, turn = 1.02, angle = 1.2, charge = 1.35, mass = 0.98},
	"gemera": {loud = 4.0, turbo = true, author = "Desiccated_Lemon", title = "Koenigsegg Gemera", note = "Четыре места и огромная тяга с места", color = Color(0.4, 0.42, 0.48),
		top = 1.0, accel = 1.12, boost = 1.1, brake = 0.98, grip = 0.95, drift = 0.95, stick = 1.05, turn = 0.93, angle = 0.9, charge = 0.95, mass = 1.2},
	"chiron": {loud = -2.5, turbo = true, author = "ALIEEEN", title = "Bugatti Chiron", note = "Тяжелее всех: на прямой её не сдвинуть", color = Color(0.13, 0.54, 1.0),
		top = 1.035, accel = 1.05, boost = 1.05, brake = 0.95, grip = 0.92, drift = 0.92, stick = 1.0, turn = 0.9, angle = 0.9, charge = 0.9, mass = 1.25},
	"one1": {loud = 2.0, turbo = true, author = "jkazulyblanco", title = "Koenigsegg One:1", note = "Самая быстрая на прямой, но неохотно поворачивает", color = Color(0.75, 0.03, 0.05),
		top = 1.05, accel = 0.84, boost = 0.9, brake = 0.95, grip = 0.88, drift = 0.86, stick = 0.9, turn = 0.92, angle = 0.95, charge = 1.0, mass = 1.1},
}
const CLASS := 5  # машин в классе
# По классам, от медленных к быстрым: класс на главу, последняя в классе у босса.
const ORDER: Array[String] = [
	"rx7", "nsx", "p930", "r34", "sls",
	"r35", "mustang", "r8", "gallardo", "revuelto",
	"countach", "sesto", "b1", "p72", "p1",
	"w1", "cc850", "gemera", "chiron", "one1",
]


static func rank(model: String) -> int:
	return ORDER.find(model) / CLASS
